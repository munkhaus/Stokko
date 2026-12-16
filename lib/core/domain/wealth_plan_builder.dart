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
/// 1. Existing holding Trim/Sell & over-concentration rebalancing
/// 2. Responsible risk-flag guard (blocks aggressive buys on accounting/news risk flags)
/// 3. Unlocked high-tempo entries (`score >= effectiveMinBuyScore`, down to 52)
/// 4. Active Opportunity Rotation out of stagnant laggards (`score <= 50`) into top leaders
/// 5. Proactive working-budget utilization (avoids 75%+ idle cash drag while respecting
///    `minCashReservePct` and `<= maxSinglePositionPct` caps)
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

    final suggestions = <WealthActionSuggestion>[];
    final scheduledSells = <String>{};
    final minCashFloorMinor =
        (totalWealth * (profile.minCashReservePct / 100.0)).round();
    var deployableCash = math.max(0, state.cashMinor - minCashFloorMinor);

    // 1. Check existing holdings for Trim / Sell signals or over-concentration.
    for (final pos in state.positions.values) {
      if (state.tuning.lockedSymbols.contains(pos.symbol)) continue;
      final q = quotes[pos.symbol];
      final a = assessments[pos.symbol];
      if (q == null || a == null) continue;
      final liveBase =
          fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
      if (liveBase <= 0) continue;
      final currentVal = pos.marketValueBaseMinor(liveBase);
      final currentWeight = (currentVal / totalWealth) * 100.0;

      if (a.stance == SignalStance.sell ||
          a.stance == SignalStance.trim ||
          currentWeight > a.targetAllocationPct + 5.0) {
        final targetVal =
            (totalWealth * (a.targetAllocationPct / 100.0)).round();
        final excessMinor = math.max(0, currentVal - targetVal);
        if (excessMinor >= liveBase * 0.25) {
          final sharesToSell = math.min(
            pos.shares,
            double.parse((excessMinor / liveBase).toStringAsFixed(2)),
          );
          if (sharesToSell > 0) {
            final grossSellMinor = (sharesToSell * liveBase).round();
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
            if (a.stance != SignalStance.sell &&
                state.feeEnabled &&
                sellFeePct > 2.0) {
              continue;
            }
            scheduledSells.add(pos.symbol);
            // Freed proceeds become deployable for higher-conviction buys in the same cycle.
            deployableCash += math.max(0, grossSellMinor - sellFeeMinor);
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
                targetWeightPct: a.targetAllocationPct,
              ),
            );
          }
        }
      }
    }

    // Circuit breakers: Day Trading daily loss limit (-3.0%) or Sleep-Safe drop guard.
    final isDayTrading = state.profileType == InvestmentProfileType.dayTrading;
    final isOffensive =
        state.profileType == InvestmentProfileType.offensiveTrader;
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

    // 2. Rank qualifying buy candidates (honoring unlocked tempo thresholds down to 52
    //    while enforcing mandatory fundamental/news risk-flag protection).
    final evalUtc = nowUtc ?? DateTime.now().toUtc();
    final requireOpenMarkets =
        state.tuning.effectiveOnlyOpenMarkets(state.profileType);
    final effectiveMinBuyScore =
        profile.minBuyScoreThreshold + state.learningState.buyThresholdOffset;
    final isOffensiveOrHighRisk =
        isOffensive || state.tuning.riskLevel >= 4;
    final isProactive = isOffensive ||
        state.tuning.riskLevel >= 4 ||
        state.tuning.activityTempo >= 4;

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

    final buyCandidates = assessments.values
        .where((a) {
          final q = quotes[a.symbol];
          if (q == null) return false;
          if (state.tuning.blockedCategories.contains(q.category)) return false;
          if (state.tuning.blockedSymbols.contains(a.symbol)) return false;
          if (scheduledSells.contains(a.symbol)) return false;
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

    // 2b. Active Opportunity Rotation: when deployable cash is low (< 8% of wealth)
    //     in proactive/offensive mode, rotate out of a weak/stagnant Hold (score <= 50)
    //     when a clean high-conviction unowned leader beats it by >= 14 points.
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
      final topLeaderEligible = !state.positions.containsKey(topLeader.symbol) &&
          topLeaderQuote != null &&
          (!requireOpenMarkets || topLeaderQuote.isMarketOpenAt(evalUtc)) &&
          topLeader.score >= effectiveMinBuyScore + 4;

      if (topLeaderEligible) {
        HoldingPosition? weakestHolding;
        StockSignalAssessment? weakestAssessment;
        for (final pos in state.positions.values) {
          if (state.tuning.lockedSymbols.contains(pos.symbol)) continue;
          if (scheduledSells.contains(pos.symbol)) continue;
          final q = quotes[pos.symbol];
          final a = assessments[pos.symbol];
          if (q == null || a == null) continue;
          if (requireOpenMarkets && !q.isMarketOpenAt(evalUtc)) continue;
          if (a.score <= 50 && (topLeader.score - a.score) >= 14) {
            if (weakestAssessment == null || a.score < weakestAssessment.score) {
              weakestHolding = pos;
              weakestAssessment = a;
            }
          }
        }
        if (weakestHolding != null && weakestAssessment != null) {
          final laggardQuote = quotes[weakestHolding.symbol]!;
          final liveBase = fx.convertMinor(
            laggardQuote.priceMinor,
            laggardQuote.currency,
            state.baseCurrency,
          );
          final grossSellMinor = weakestHolding.marketValueBaseMinor(liveBase);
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
            deployableCash += math.max(0, grossSellMinor - sellFeeMinor);
            suggestions.add(
              WealthActionSuggestion(
                symbol: weakestHolding.symbol,
                side: TradeSide.sell,
                suggestedAmountBaseMinor: grossSellMinor,
                suggestedShares:
                    double.parse(weakestHolding.shares.toStringAsFixed(4)),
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

    // 3. Proactive Working-Budget Scaling: when the user selected an offensive/high-risk
    //    mode, scale candidate target weights up smoothly (strictly capped at
    //    profile.maxSinglePositionPct) so 75% of capital doesn't sit idle in cash.
    var budgetScale = 1.0;
    if (isProactive && buyCandidates.isNotEmpty) {
      final topSlice = buyCandidates.take(maxActions).toList(growable: false);
      var sumTargetPct = 0.0;
      for (final c in topSlice) {
        sumTargetPct += c.targetAllocationPct;
      }
      final desiredInvestedPct = (100.0 - profile.minCashReservePct).clamp(
        20.0,
        95.0,
      );
      if (sumTargetPct > 0 && sumTargetPct < desiredInvestedPct) {
        budgetScale = (desiredInvestedPct / sumTargetPct).clamp(1.0, 1.45);
      }
    }

    final netEdgeBufferPct =
        state.horizon == InvestmentHorizon.shortTerm ? 0.35 : 0.75;

    for (final a in buyCandidates) {
      if (suggestions.length >= maxActions) break;
      if (deployableCash <=
          PaperTradingEngine.minFeeMinorFor(state.baseCurrency) * 4) {
        break;
      }
      final q = quotes[a.symbol];
      if (q == null) continue;
      if (requireOpenMarkets && !q.isMarketOpenAt(evalUtc)) continue;
      final liveBase =
          fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
      if (liveBase <= 0) continue;

      final effectiveTargetPct = double.parse(
        (a.targetAllocationPct * budgetScale)
            .clamp(0.0, profile.maxSinglePositionPct)
            .toStringAsFixed(1),
      );
      final existing = state.positions[a.symbol];
      final currentVal =
          existing == null ? 0 : existing.marketValueBaseMinor(liveBase);
      final currentWeight = (currentVal / totalWealth) * 100.0;
      if (currentWeight >= effectiveTargetPct - 1.5) continue;

      final targetVal = (totalWealth * (effectiveTargetPct / 100.0)).round();
      final gapMinor = math.max(0, targetVal - currentVal);
      final estFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: math.min(gapMinor, deployableCash),
        quote: q,
        baseCurrency: state.baseCurrency,
        side: TradeSide.buy,
        feeEnabled: state.feeEnabled,
      );
      final budgetMinor =
          math.min(gapMinor, math.max(0, deployableCash - estFeeMinor));
      if (budgetMinor < liveBase * 0.25) continue;

      final sharesToBuy =
          double.parse((budgetMinor / liveBase).toStringAsFixed(2));
      if (sharesToBuy <= 0) continue;

      final grossBuyMinor = (sharesToBuy * liveBase).round();
      final buyFeeMinor = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: grossBuyMinor,
        quote: q,
        baseCurrency: state.baseCurrency,
        side: TradeSide.buy,
        feeEnabled: state.feeEnabled,
      );
      if (state.feeEnabled && grossBuyMinor > 0) {
        final oneWayFeePct = (buyFeeMinor / grossBuyMinor) * 100.0;
        final roundTripPct = PaperTradingEngine.roundTripFeeDragPct(
          tradeValueBaseMinor: grossBuyMinor,
          quote: q,
          baseCurrency: state.baseCurrency,
          feeEnabled: true,
        );
        if (oneWayFeePct > 1.5 ||
            a.expectedHorizonReturnPct <= roundTripPct + netEdgeBufferPct) {
          continue;
        }
      }

      final spent = grossBuyMinor + buyFeeMinor;
      deployableCash = math.max(0, deployableCash - spent);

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
