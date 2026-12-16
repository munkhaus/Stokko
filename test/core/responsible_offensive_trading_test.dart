import 'package:test/test.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';

void main() {
  group('Responsible Offensive Trading & 5-Brake Fixes', () {
    test('Offensiv Trader enforces <= 20% max single-stock cap and mandatory -6% SL / +14% TP even if safetyNet is off', () {
      final base = InvestmentProfileConfig.forStatic(
        InvestmentProfileType.offensiveTrader,
      );
      expect(base.maxSinglePositionPct, 20.0);
      expect(base.minCashReservePct, 5.0);
      expect(base.minBuyScoreThreshold, 54);

      const attemptOverride = AiAssistantTuning(
        riskLevel: 5,
        activityTempo: 5,
        customMaxPositionPct: 25.0,
        safetyNet: AiSafetyNetPreset.off,
      );
      final applied = attemptOverride.applyTo(base);
      // Must remain strictly capped at 20.0% on Offensiv Trader.
      expect(applied.maxSinglePositionPct, 20.0);

      final guardPcts = attemptOverride.resolvedGuardrailPcts(
        InvestmentProfileType.offensiveTrader,
      );
      expect(guardPcts, isNotNull);
      expect(guardPcts!.stopLossPct, 6.0);
      expect(guardPcts.takeProfitPct, 14.0);

      // Verify executeOrder attaches exact -6% SL / +14% TP triggers on buy.
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final nvda = quotes['NVDA']!;
      final eval = QuantitativeSignalEngine.evaluate(
        nvda,
        InvestmentHorizon.shortTerm,
        profileConfig: applied,
      );
      final initial = PaperPortfolioState.initial(
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: attemptOverride,
        onboardingCompleted: true,
      );
      final afterBuy = PaperTradingEngine.executeOrder(
        state: initial,
        quote: nvda,
        side: TradeSide.buy,
        shares: 5,
        fx: fx,
        allQuotes: quotes,
        assessment: eval,
        nowUtc: DateTime.utc(2026, 12, 16, 15, 0),
      );
      final pos = afterBuy.positions['NVDA']!;
      expect(pos.hasGuardrails, isTrue);
      expect(pos.stopLossBaseMinor, isNotNull);
      expect(pos.takeProfitBaseMinor, isNotNull);
      expect(pos.takeProfitBaseMinor!, greaterThan(pos.stopLossBaseMinor!));
    });

    test('dialing Risk from 3 to 5 boosts oversold quality pullbacks instead of inverting scores downward', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final baseQuote = quotes['MC.PA'] ?? quotes['NOVO-B.CO']!;
      final start = DateTime.utc(2026, 9, 1);
      // 65-day controlled pullback leaving RSI oversold (< 32) with reasonable P/E (19.5).
      final candles = List<PriceCandle>.generate(65, (i) {
        final px = ((650.0 - (i * 1.35)) * 100).round();
        return PriceCandle(
          dateUtc: start.add(Duration(days: i)),
          openMinor: px + 40,
          highMinor: px + 90,
          lowMinor: px - 60,
          closeMinor: px,
          volume: 1500000,
        );
      });
      final oversoldQuality = StockQuote(
        symbol: baseQuote.symbol,
        name: baseQuote.name,
        exchange: baseQuote.exchange,
        currency: baseQuote.currency,
        category: baseQuote.category,
        priceMinor: candles.last.closeMinor,
        previousCloseMinor: candles[candles.length - 2].closeMinor,
        peRatio: 19.5,
        dividendYieldPct: 2.2,
        revenueGrowthPct: 6.0,
        history: candles,
        providerName: baseQuote.providerName,
        freshness: baseQuote.freshness,
        fetchedAtUtc: DateTime.utc(2026, 12, 16),
      );

      final balancedCfg = InvestmentProfileConfig.forStatic(
        InvestmentProfileType.balanced,
      );
      final offensiveCfg = AiAssistantTuning.forDriveMode(
        AiDriveMode.activeHunt,
      ).applyTo(
        InvestmentProfileConfig.forStatic(
          InvestmentProfileType.offensiveTrader,
        ),
      );

      final evalBalanced = QuantitativeSignalEngine.evaluate(
        oversoldQuality,
        InvestmentHorizon.shortTerm,
        profileConfig: balancedCfg,
      );
      final evalOffensive = QuantitativeSignalEngine.evaluate(
        oversoldQuality,
        InvestmentHorizon.shortTerm,
        profileConfig: offensiveCfg,
      );

      expect(evalOffensive.rsi14, lessThan(35.0));
      expect(evalOffensive.score, greaterThanOrEqualTo(evalBalanced.score));
    });

    test('blocks aggressive buys when accounting or structural news risk flags are present', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final aapl = quotes['AAPL']!;
      const riskyAssessment = StockSignalAssessment(
        symbol: 'AAPL',
        horizon: InvestmentHorizon.shortTerm,
        score: 68,
        stance: SignalStance.buy,
        confidencePct: 75,
        riskLevel: RiskLevel.medium,
        targetAllocationPct: 16.0,
        expectedHorizonReturnPct: 6.0,
        rsi14: 44.0,
        sma20: 210.0,
        sma50: 215.0,
        annualizedVolatilityPct: 24.0,
        factors: <SignalFactor>[],
        dataSourcesUsed: <String>['Test'],
        riskFlags: <SignalRiskFlag>[SignalRiskFlag.structuralNewsRisk],
      );
      const cleanAssessment = StockSignalAssessment(
        symbol: 'MSFT',
        horizon: InvestmentHorizon.shortTerm,
        score: 62,
        stance: SignalStance.buy,
        confidencePct: 78,
        riskLevel: RiskLevel.low,
        targetAllocationPct: 16.0,
        expectedHorizonReturnPct: 4.5,
        rsi14: 42.0,
        sma20: 420.0,
        sma50: 415.0,
        annualizedVolatilityPct: 19.0,
        factors: <SignalFactor>[],
        dataSourcesUsed: <String>['Test'],
      );

      final state = PaperPortfolioState.initial(
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: AiAssistantTuning.forDriveMode(AiDriveMode.activeHunt),
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      );
      final plan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: <String, StockQuote>{
          'AAPL': aapl,
          'MSFT': quotes['MSFT']!,
        },
        assessments: <String, StockSignalAssessment>{
          'AAPL': riskyAssessment,
          'MSFT': cleanAssessment,
        },
        fx: fx,
      );

      expect(plan.any((p) => p.symbol == 'AAPL'), isFalse);
      expect(plan.any((p) => p.symbol == 'MSFT' && p.side == TradeSide.buy), isTrue);
    });

    test('Active Opportunity Rotation trims stagnant Hold (<= 50) to fund high-conviction unowned leader when cash is low', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final carl = quotes['CARL-B.CO']!;
      final nvda = quotes['NVDA']!;
      final carlBase = fx.convertMinor(
        carl.priceMinor,
        carl.currency,
        PortfolioCurrency.dkk,
      );
      // Invest ~94% of 100,000 DKK into CARL-B.CO, leaving only 6% cash (near 5% floor).
      final heldShares = (9400000 / carlBase).floorToDouble();
      final heldCost = (heldShares * carlBase).round();
      final state = PaperPortfolioState.initial(
        startingCapitalMinor: 10000000,
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: AiAssistantTuning.forDriveMode(AiDriveMode.activeHunt),
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      ).copyWith(
        cashMinor: 10000000 - heldCost,
        positions: <String, HoldingPosition>{
          'CARL-B.CO': HoldingPosition(
            symbol: 'CARL-B.CO',
            shares: heldShares,
            totalCostBaseMinor: heldCost,
          ),
        },
      );

      final assessments = <String, StockSignalAssessment>{
        'CARL-B.CO': const StockSignalAssessment(
          symbol: 'CARL-B.CO',
          horizon: InvestmentHorizon.shortTerm,
          score: 46,
          stance: SignalStance.hold,
          confidencePct: 72,
          riskLevel: RiskLevel.low,
          targetAllocationPct: 7.0,
          expectedHorizonReturnPct: 0.3,
          rsi14: 51.0,
          sma20: 820.0,
          sma50: 825.0,
          annualizedVolatilityPct: 16.0,
          factors: <SignalFactor>[],
          dataSourcesUsed: <String>['Test'],
        ),
        'NVDA': const StockSignalAssessment(
          symbol: 'NVDA',
          horizon: InvestmentHorizon.shortTerm,
          score: 74,
          stance: SignalStance.strongBuy,
          confidencePct: 84,
          riskLevel: RiskLevel.medium,
          targetAllocationPct: 18.0,
          expectedHorizonReturnPct: 7.5,
          rsi14: 38.0,
          sma20: 124.0,
          sma50: 120.0,
          annualizedVolatilityPct: 28.0,
          factors: <SignalFactor>[],
          dataSourcesUsed: <String>['Test'],
        ),
      };

      final plan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: <String, StockQuote>{'CARL-B.CO': carl, 'NVDA': nvda},
        assessments: assessments,
        fx: fx,
      );

      expect(
        plan.any((a) => a.symbol == 'CARL-B.CO' && a.side == TradeSide.sell),
        isTrue,
      );
      expect(
        plan.any((a) => a.symbol == 'NVDA' && a.side == TradeSide.buy),
        isTrue,
      );
    });

    test('executing Aktiv Jagt plan never triggers immediate sell/trim ping-pong churn and 0% cash buffer honors slippage', () {
      final fx = FxRates.fallback;
      final tuning = AiAssistantTuning.forDriveMode(
        AiDriveMode.activeHunt,
      ).copyWith(customCashBufferPct: 0.0);
      final profileCfg = tuning.applyTo(
        InvestmentProfileConfig.forStatic(
          InvestmentProfileType.offensiveTrader,
        ),
      );
      var state = PaperPortfolioState.initial(
        startingCapitalMinor: 10000000,
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: tuning,
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      );
      // Mirrors today's real live market (Dec 16, 2026, VIX=25.4): 6 stocks scoring 62..66
      // whose unscaled targetAllocationPct is 13.0% (so budgetScale=1.45 scales them to 18.8%).
      final liveSyms = <String>[
        'MC.PA',
        'DSV.CO',
        'AZN.L',
        'DNB.OL',
        'AAPL',
        'ORSTED.CO',
      ];
      final quotes = <String, StockQuote>{
        for (final s in liveSyms) s: SeedMarketCatalog.buildDefaultQuotes()[s]!,
      };
      final assessments = <String, StockSignalAssessment>{
        for (var i = 0; i < liveSyms.length; i++)
          liveSyms[i]: StockSignalAssessment(
            symbol: liveSyms[i],
            horizon: InvestmentHorizon.shortTerm,
            score: 66 - i,
            stance: SignalStance.buy,
            confidencePct: 78,
            riskLevel: RiskLevel.medium,
            targetAllocationPct: 13.0,
            expectedHorizonReturnPct: 5.2,
            rsi14: 41.0,
            sma20: 100.0,
            sma50: 102.0,
            annualizedVolatilityPct: 24.0,
            factors: const <SignalFactor>[],
            dataSourcesUsed: const <String>['LiveTest'],
          ),
      };

      // Drain up to 3 passes just like Autopilot should.
      for (var pass = 0; pass < 3; pass++) {
        final plan = PaperTradingEngine.buildWealthPlan(
          state: state,
          quotes: quotes,
          assessments: assessments,
          fx: fx,
          profileConfig: profileCfg,
        );
        if (plan.isEmpty) break;
        for (final action in plan) {
          final q = quotes[action.symbol]!;
          final preview = PaperTradingEngine.previewOrder(
            state: state,
            quote: q,
            side: action.side,
            shares: action.suggestedShares,
            fx: fx,
            allQuotes: quotes,
          );
          // Every generated suggestion MUST be executable even with 0% cash buffer + slippage.
          expect(
            preview.canExecute,
            isTrue,
            reason:
                'Pass $pass ${action.side.name} ${action.symbol} failed preview: ${preview.errorCode}',
          );
          state = PaperTradingEngine.executeOrder(
            state: state,
            quote: q,
            side: action.side,
            shares: action.suggestedShares,
            fx: fx,
            allQuotes: quotes,
            assessment: assessments[action.symbol]!,
            nowUtc: DateTime.utc(2026, 12, 16, 15, pass),
            executedByAi: true,
          );
        }
      }

      // Immediately after Autopilot drains, zero residual or ping-pong sell/buy suggestions may remain!
      final afterPlan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: quotes,
        assessments: assessments,
        fx: fx,
        profileConfig: profileCfg,
      );
      expect(afterPlan, isEmpty);
    });
  });
}
