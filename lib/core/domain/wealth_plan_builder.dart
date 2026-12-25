import 'dart:math' as math;

import 'currency.dart';
import 'day_trading_engine.dart';
import 'investment_profile.dart';
import 'paper_portfolio.dart';
import 'signal_engine.dart';
import 'stock_quote.dart';

/// Pure-Dart responsible wealth plan optimizer extracted from [PaperTradingEngine]
/// to keep files well below the 1,000-LOC ratchet.
///
/// Implements:
/// 1. Synchronized proactive target weights across Trim/Rebalance and Buy steps
///    (eliminates post-buy sell/buy ping-pong oscillation)
/// 2. Slippage- and fee-exact share sizing matching [PaperTradingEngine.previewOrder]
/// 3. Responsible risk-flag guard (blocks aggressive buys on accounting/news risk flags)
/// 4. Unlocked high-tempo entries (`score >= effectiveMinBuyScore`, down to 52)
/// 5. Active Opportunity Rotation out of stagnant laggards (`score <= 50`) into top leaders
abstract final class WealthPlanBuilder {
  /// Returns true if [assessment] carries fundamental/accounting or structural
  /// news risk flags that must block aggressive / proactive buy entries.
  static bool hasBlockingRiskFlags(
    StockSignalAssessment assessment, {
    required bool isOffensiveOrHighRisk,
  }) {
    if (assessment.riskFlags.isEmpty) return false;
    final hasAccountingOrNewsFlag =
        assessment.riskFlags.contains(SignalRiskFlag.valueTrapDivergence) ||
            assessment.riskFlags.contains(SignalRiskFlag.marginCompression) ||
            assessment.riskFlags.contains(SignalRiskFlag.capexCashDrain) ||
            assessment.riskFlags.contains(SignalRiskFlag.structuralNewsRisk);
    if (isOffensiveOrHighRisk && hasAccountingOrNewsFlag) {
      return true;
    }
    if (assessment.score < 62 && hasAccountingOrNewsFlag) {
      return true;
    }
    return false;
  }

  static int _fillBaseMinor(
    StockQuote quote,
    FxRates fx,
    PortfolioCurrency baseCurrency, {
    required TradeSide side,
  }) {
    final slippageFactor = side == TradeSide.buy
        ? (1.0 + (PaperTradingEngine.defaultSlippageBps / 10000.0))
        : (1.0 - (PaperTradingEngine.defaultSlippageBps / 10000.0));
    final fillNativeMinor = (quote.priceMinor * slippageFactor).round();
    return fx.convertMinor(fillNativeMinor, quote.currency, baseCurrency);
  }

  static List<WealthActionSuggestion> build({
    required PaperPortfolioState state,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required FxRates fx,
    InvestmentProfileConfig? profileConfig,
    int maxActions = 5,
    DateTime? nowUtc,
  }) {
    final totalWealth = state.totalWealthMinor(quotes, fx);
    if (totalWealth <= 0) return const <WealthActionSuggestion>[];
    final profile = profileConfig ??
        state.tuning
            .applyTo(InvestmentProfileConfig.forStatic(state.profileType));

    final isDayTrading = state.profileType == InvestmentProfileType.dayTrading;
    final isOffensive =
        state.profileType == InvestmentProfileType.offensiveTrader;
    final isOffensiveOrHighRisk = isOffensive || state.tuning.riskLevel >= 4;
    final isProactive = isOffensive ||
        state.tuning.riskLevel >= 4 ||
        state.tuning.activityTempo >= 4;

    // Cross-market breadth regime check (when evaluating a real multi-stock
    // universe >= 8 symbols): automatically raise cash cushion & buy selectivity
    // during broad market downturns so even Offensive / high-risk setups adapt.
    var aboveSma20 = 0;
    var validBreadthCount = 0;
    for (final q in quotes.values) {
      final closes = q.closeSeries;
      if (closes.length < 15) continue;
      validBreadthCount++;
      final sma20 = QuantitativeSignalEngine.computeSma(closes, 20);
      if (closes.last >= sma20) aboveSma20++;
    }
    final breadthPct = validBreadthCount > 0
        ? (aboveSma20 / validBreadthCount) * 100.0
        : 50.0;
    final isBearishTape = validBreadthCount >= 8 && breadthPct < 42.0;
    final isReboundOrBullTape = validBreadthCount >= 8 && breadthPct >= 58.0;

    final effectiveMinCashReservePct =
        (isBearishTape && isOffensiveOrHighRisk && state.tuning.customCashBufferPct == null)
            ? math.max(profile.minCashReservePct, 18.0)
            : profile.minCashReservePct;
    // Prevent post-crash loss-streak offsets (+6..+8) from paralyzing re-entry
    // once broad market breadth confirms a recovery (>= 58% above SMA20).
    final effectiveLearningOffset = isReboundOrBullTape
        ? math.min(state.learningState.buyThresholdOffset, 1)
        : state.learningState.buyThresholdOffset;
    final effectiveMinBuyScore = profile.minBuyScoreThreshold +
        effectiveLearningOffset +
        (isBearishTape ? 4 : 0);

    int tasteAdjustedRank(StockSignalAssessment a) {
      final q = quotes[a.symbol];
      if (q == null) return a.score;
      return switch (state.tuning.tasteFocus) {
        AiTasteFocus.balanced => a.score,
        AiTasteFocus.dividend =>
          a.score + (q.dividendYieldPct >= 2.0 ? 5 : 0),
        AiTasteFocus.steadyGiants =>
          a.score + (q.peRatio > 0 && q.peRatio <= 26 ? 4 : 0),
        AiTasteFocus.growth =>
          a.score + (q.revenueGrowthPct >= 10.0 ? 5 : 0),
      };
    }

    // Pre-rank qualifying buy candidates and compute working-budget scale ONCE
    // so Step 1 (over-concentration trim) and Step 3 (buy target) agree 100%.
    final preliminaryBuys = assessments.values
        .where((a) {
          final q = quotes[a.symbol];
          if (q == null) return false;
          if (state.tuning.blockedCategories.contains(q.category)) return false;
          if (state.tuning.blockedSymbols.contains(a.symbol)) return false;
          if (hasBlockingRiskFlags(
            a,
            isOffensiveOrHighRisk: isOffensiveOrHighRisk,
          )) {
            return false;
          }
          return a.score >= effectiveMinBuyScore &&
              a.score >= 52 &&
              a.stance != SignalStance.trim &&
              a.stance != SignalStance.sell;
        })
        .toList()
      ..sort((a, b) => tasteAdjustedRank(b).compareTo(tasteAdjustedRank(a)));

    var budgetScale = 1.0;
    if (isProactive && preliminaryBuys.isNotEmpty) {
      final topSlice = preliminaryBuys.take(maxActions).toList(growable: false);
      var sumTargetPct = 0.0;
      for (final c in topSlice) {
        sumTargetPct += c.targetAllocationPct;
      }
      final desiredInvestedPct =
          (100.0 - effectiveMinCashReservePct).clamp(20.0, 95.0);
      if (sumTargetPct > 0 && sumTargetPct < desiredInvestedPct) {
        budgetScale = (desiredInvestedPct / sumTargetPct).clamp(1.0, 1.45);
      }
    }

    double effectiveTargetPctFor(StockSignalAssessment a) {
      if (a.stance == SignalStance.sell || a.stance == SignalStance.trim) {
        return a.targetAllocationPct;
      }
      return double.parse(
        (a.targetAllocationPct * budgetScale)
            .clamp(0.0, profile.maxSinglePositionPct)
            .toStringAsFixed(1),
      );
    }

    final evalUtc = nowUtc ?? DateTime.now().toUtc();
    // Persisted per-symbol anti-churn timestamps derived directly from trade history.
    final lastBuyUtcBySymbol = <String, DateTime>{};
    final lastSellUtcBySymbol = <String, DateTime>{};
    for (final t in state.trades) {
      if (t.side == TradeSide.buy) {
        final prev = lastBuyUtcBySymbol[t.symbol];
        if (prev == null || t.timestampUtc.isAfter(prev)) {
          lastBuyUtcBySymbol[t.symbol] = t.timestampUtc;
        }
      } else {
        final prev = lastSellUtcBySymbol[t.symbol];
        if (prev == null || t.timestampUtc.isAfter(prev)) {
          lastSellUtcBySymbol[t.symbol] = t.timestampUtc;
        }
      }
    }
    final minHoldBeforeTrim =
        isDayTrading ? const Duration(minutes: 60) : const Duration(hours: 6);
    final reEntryCooldownAfterSell =
        isDayTrading ? const Duration(minutes: 30) : const Duration(hours: 4);

    bool isWithinHoldCooldown(String symbol) {
      final lastBuy = lastBuyUtcBySymbol[symbol];
      if (lastBuy == null) return false;
      final elapsed = evalUtc.difference(lastBuy);
      return !elapsed.isNegative && elapsed < minHoldBeforeTrim;
    }

    bool isWithinReEntryCooldown(String symbol) {
      final lastSell = lastSellUtcBySymbol[symbol];
      if (lastSell == null) return false;
      final elapsed = evalUtc.difference(lastSell);
      return !elapsed.isNegative && elapsed < reEntryCooldownAfterSell;
    }

    final suggestions = <WealthActionSuggestion>[];
    final scheduledSells = <String>{};
    final minCashFloorMinor =
        (totalWealth * (effectiveMinCashReservePct / 100.0)).round();
    var availableTotalCash = state.cashMinor;
    var deployableCash = math.max(0, availableTotalCash - minCashFloorMinor);

    // 1. Check existing holdings for Trim / Sell signals or genuine over-concentration.
    //    Includes hysteresis, hold cooldown, and round-trip fee guards so fluctuating
    //    `budgetScale` never triggers ping-pong trims on healthy Buy/Hold positions.
    for (final pos in state.positions.values) {
      if (state.tuning.lockedSymbols.contains(pos.symbol)) continue;
      final q = quotes[pos.symbol];
      final a = assessments[pos.symbol];
      if (q == null || a == null) continue;
      final midBase =
          fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
      final sellFillBase =
          _fillBaseMinor(q, fx, state.baseCurrency, side: TradeSide.sell);
      if (midBase <= 0 || sellFillBase <= 0) continue;
      final currentVal = pos.marketValueBaseMinor(midBase);
      final currentWeight = (currentVal / totalWealth) * 100.0;
      final targetPct = effectiveTargetPctFor(a);

      final isSignalSell = a.stance == SignalStance.sell;
      final isSignalTrim = a.stance == SignalStance.trim;
      final isBullishStance =
          a.stance == SignalStance.strongBuy || a.stance == SignalStance.buy;
      // Never trim a Buy/StrongBuy below maxSinglePositionPct just because
      // `budgetScale` shifted when other stocks crossed the buy bar.
      final hardCapBreach = currentWeight > profile.maxSinglePositionPct + 2.0;
      final holdOverweightBreach = !isBullishStance &&
          currentWeight > math.max(targetPct + 7.0, profile.maxSinglePositionPct + 1.0);
      final isRebalanceOnly =
          !isSignalSell && !isSignalTrim && (hardCapBreach || holdOverweightBreach);

      if (isRebalanceOnly && isWithinHoldCooldown(pos.symbol)) {
        continue;
      }

      if (isSignalSell || isSignalTrim || hardCapBreach || holdOverweightBreach) {
        final effectiveTrimTargetPct = isBullishStance && hardCapBreach
            ? profile.maxSinglePositionPct
            : targetPct;
        final targetVal =
            (totalWealth * (effectiveTrimTargetPct / 100.0)).round();
        final excessMinor = math.max(0, currentVal - targetVal);
        if (excessMinor >= sellFillBase * 0.25) {
          final sharesToSell = math.min(
            pos.shares,
            ((excessMinor / sellFillBase) * 100).floor() / 100.0,
          );
          if (sharesToSell > 0) {
            final grossSellMinor = (sharesToSell * sellFillBase).round();
            final sellFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
              grossBaseMinor: grossSellMinor,
              quote: q,
              baseCurrency: state.baseCurrency,
              side: TradeSide.sell,
              feeEnabled: state.feeEnabled,
            );
            final sellFeePct = grossSellMinor > 0
                ? (sellFeeMinor / grossSellMinor) * 100.0
                : 0.0;
            if (!isSignalSell && state.feeEnabled && sellFeePct > 2.0) {
              continue;
            }
            // Protect high-friction markets (e.g. UK .L 1.40% / FR .PA 1.30% round-trip)
            // from wasteful rebalance trims unless the hard concentration cap is breached.
            if (isRebalanceOnly && !hardCapBreach && state.feeEnabled) {
              final rtDrag = PaperTradingEngine.roundTripFeeDragPct(
                tradeValueBaseMinor: grossSellMinor,
                quote: q,
                baseCurrency: state.baseCurrency,
                feeEnabled: true,
              );
              if (rtDrag > 1.2) continue;
            }
            scheduledSells.add(pos.symbol);
            availableTotalCash += math.max(0, grossSellMinor - sellFeeMinor);
            deployableCash =
                math.max(0, availableTotalCash - minCashFloorMinor);
            suggestions.add(
              WealthActionSuggestion(
                symbol: pos.symbol,
                side: TradeSide.sell,
                suggestedAmountBaseMinor: grossSellMinor,
                suggestedShares: sharesToSell,
                signalScore: a.score,
                stance: a.stance,
                currentWeightPct:
                    double.parse(currentWeight.toStringAsFixed(1)),
                targetWeightPct: effectiveTrimTargetPct,
                isRebalanceTrim: isRebalanceOnly,
              ),
            );
          }
        }
      }
    }

    // Circuit breakers: Day Trading daily loss limit (-3.0%) or Sleep-Safe drop guard.
    final todayPct = state.todayChangePct(quotes, fx);
    if (isDayTrading && todayPct <= DayTradingEngine.dailyLossLimitPct) {
      return suggestions.take(maxActions).toList(growable: false);
    }
    final effectiveDailyDropLimit = isOffensive
        ? math.min(3.5, state.tuning.sleepSafeDailyDropPct)
        : state.tuning.sleepSafeDailyDropPct;
    if (state.tuning.pauseOnMarketDrop &&
        todayPct <= -effectiveDailyDropLimit) {
      return suggestions.take(maxActions).toList(growable: false);
    }

    final requireOpenMarkets =
        state.tuning.effectiveOnlyOpenMarkets(state.profileType);
    final buyCandidates = preliminaryBuys
        .where(
          (a) =>
              !scheduledSells.contains(a.symbol) &&
              !isWithinReEntryCooldown(a.symbol),
        )
        .toList(growable: false);

    // 2. Active Opportunity Rotation: when deployable cash is low (< 8% of wealth)
    //    in proactive/offensive mode, rotate out of a weak/stagnant Hold (score <= 50)
    //    when a clean high-conviction unowned leader beats it by >= 14 points.
    if (isProactive &&
        deployableCash < (totalWealth * 0.08).round() &&
        buyCandidates.isNotEmpty) {
      final topLeader = buyCandidates.firstWhere(
        (a) {
          if (state.positions.containsKey(a.symbol)) return false;
          final q = quotes[a.symbol];
          if (q == null) return false;
          if (requireOpenMarkets && !q.isMarketOpenAt(evalUtc)) return false;
          return a.score >= effectiveMinBuyScore + 4 && a.riskFlags.isEmpty;
        },
        orElse: () => buyCandidates.first,
      );
      final topLeaderQuote = quotes[topLeader.symbol];
      final topLeaderEligible =
          !state.positions.containsKey(topLeader.symbol) &&
              topLeaderQuote != null &&
              (!requireOpenMarkets || topLeaderQuote.isMarketOpenAt(evalUtc)) &&
              topLeader.score >= effectiveMinBuyScore + 4;

      if (topLeaderEligible) {
        HoldingPosition? weakestHolding;
        StockSignalAssessment? weakestAssessment;
        for (final pos in state.positions.values) {
          if (state.tuning.lockedSymbols.contains(pos.symbol)) continue;
          if (scheduledSells.contains(pos.symbol)) continue;
          if (isWithinHoldCooldown(pos.symbol)) continue;
          final q = quotes[pos.symbol];
          final a = assessments[pos.symbol];
          if (q == null || a == null) continue;
          if (requireOpenMarkets && !q.isMarketOpenAt(evalUtc)) continue;
          if (a.score <= 50 && (topLeader.score - a.score) >= 14) {
            if (weakestAssessment == null ||
                a.score < weakestAssessment.score) {
              weakestHolding = pos;
              weakestAssessment = a;
            }
          }
        }
        if (weakestHolding != null && weakestAssessment != null) {
          final laggardQuote = quotes[weakestHolding.symbol]!;
          final sellFillBase = _fillBaseMinor(
            laggardQuote,
            fx,
            state.baseCurrency,
            side: TradeSide.sell,
          );
          final cleanSellShares =
              double.parse(weakestHolding.shares.toStringAsFixed(4));
          final grossSellMinor = (cleanSellShares * sellFillBase).round();
          final sellFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
            grossBaseMinor: grossSellMinor,
            quote: laggardQuote,
            baseCurrency: state.baseCurrency,
            side: TradeSide.sell,
            feeEnabled: state.feeEnabled,
          );
          final sellFeePct = grossSellMinor > 0
              ? (sellFeeMinor / grossSellMinor) * 100.0
              : 100.0;
          if (!state.feeEnabled || sellFeePct <= 1.8) {
            final currentWeight = (grossSellMinor / totalWealth) * 100.0;
            scheduledSells.add(weakestHolding.symbol);
            availableTotalCash += math.max(0, grossSellMinor - sellFeeMinor);
            deployableCash =
                math.max(0, availableTotalCash - minCashFloorMinor);
            suggestions.add(
              WealthActionSuggestion(
                symbol: weakestHolding.symbol,
                side: TradeSide.sell,
                suggestedAmountBaseMinor: grossSellMinor,
                suggestedShares: cleanSellShares,
                signalScore: weakestAssessment.score,
                stance: weakestAssessment.stance,
                currentWeightPct:
                    double.parse(currentWeight.toStringAsFixed(1)),
                targetWeightPct: 0.0,
              ),
            );
          }
        }
      }
    }

    // 3. Slippage- & fee-exact buy sizing (guaranteed previewOrder.canExecute == true).
    final netEdgeBufferPct =
        state.horizon == InvestmentHorizon.shortTerm ? 0.35 : 0.75;

    for (final a in buyCandidates) {
      if (suggestions.length >= maxActions) break;
      if (scheduledSells.contains(a.symbol)) continue;
      if (deployableCash <=
          PaperTradingEngine.minFeeMinorFor(state.baseCurrency) * 4) {
        break;
      }
      final q = quotes[a.symbol];
      if (q == null) continue;
      if (requireOpenMarkets && !q.isMarketOpenAt(evalUtc)) continue;
      final midBase =
          fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
      final buyFillBase =
          _fillBaseMinor(q, fx, state.baseCurrency, side: TradeSide.buy);
      if (midBase <= 0 || buyFillBase <= 0) continue;

      final effectiveTargetPct = effectiveTargetPctFor(a);
      final existing = state.positions[a.symbol];
      final currentVal =
          existing == null ? 0 : existing.marketValueBaseMinor(midBase);
      final currentWeight = (currentVal / totalWealth) * 100.0;
      if (currentWeight >= effectiveTargetPct - 1.5) continue;

      final targetVal = (totalWealth * (effectiveTargetPct / 100.0)).round();
      final gapMinor = math.max(0, targetVal - currentVal);
      final maxSpendable = math.min(deployableCash, availableTotalCash);
      final estFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: math.min(gapMinor, maxSpendable),
        quote: q,
        baseCurrency: state.baseCurrency,
        side: TradeSide.buy,
        feeEnabled: state.feeEnabled,
      );
      final budgetMinor =
          math.min(gapMinor, math.max(0, maxSpendable - estFeeMinor));
      if (budgetMinor < buyFillBase * 0.25) continue;

      var sharesToBuy = ((budgetMinor / buyFillBase) * 100).floor() / 100.0;
      if (sharesToBuy <= 0) continue;

      var grossBuyMinor = (sharesToBuy * buyFillBase).round();
      var buyFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: grossBuyMinor,
        quote: q,
        baseCurrency: state.baseCurrency,
        side: TradeSide.buy,
        feeEnabled: state.feeEnabled,
      );
      while (sharesToBuy > 0.01 &&
          (grossBuyMinor + buyFeeMinor) > maxSpendable) {
        sharesToBuy = double.parse((sharesToBuy - 0.01).toStringAsFixed(2));
        grossBuyMinor = (sharesToBuy * buyFillBase).round();
        buyFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
          grossBaseMinor: grossBuyMinor,
          quote: q,
          baseCurrency: state.baseCurrency,
          side: TradeSide.buy,
          feeEnabled: state.feeEnabled,
        );
      }
      if (sharesToBuy <= 0 || (grossBuyMinor + buyFeeMinor) > maxSpendable) {
        continue;
      }

      if (state.feeEnabled && grossBuyMinor > 0) {
        final oneWayFeePct = (buyFeeMinor / grossBuyMinor) * 100.0;
        final roundTripPct = PaperTradingEngine.roundTripFeeDragPct(
          tradeValueBaseMinor: grossBuyMinor,
          quote: q,
          baseCurrency: state.baseCurrency,
          feeEnabled: true,
        );
        final frictionAwareBufferPct =
            (state.horizon == InvestmentHorizon.shortTerm &&
                    roundTripPct > 1.1)
                ? 1.50
                : netEdgeBufferPct;
        if (oneWayFeePct > 1.5 ||
            a.expectedHorizonReturnPct <=
                roundTripPct + frictionAwareBufferPct) {
          continue;
        }
      }

      final spent = grossBuyMinor + buyFeeMinor;
      availableTotalCash = math.max(0, availableTotalCash - spent);
      deployableCash = math.max(0, availableTotalCash - minCashFloorMinor);

      suggestions.add(
        WealthActionSuggestion(
          symbol: a.symbol,
          side: TradeSide.buy,
          suggestedAmountBaseMinor: grossBuyMinor,
          suggestedShares: sharesToBuy,
          signalScore: a.score,
          stance: a.stance,
          currentWeightPct: double.parse(currentWeight.toStringAsFixed(1)),
          targetWeightPct: effectiveTargetPct,
        ),
      );
    }

    return suggestions.take(maxActions).toList(growable: false);
  }
}
