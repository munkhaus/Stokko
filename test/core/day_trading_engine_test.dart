import 'package:flutter_test/flutter_test.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/day_trading_engine.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';

void main() {
  group('DayTradingEngine & Day Trading Mode', () {
    test('evaluateIntradayBars computes accurate session VWAP and ATR %', () {
      const bars = <IntradayBar>[
        IntradayBar(high: 102, low: 98, close: 100, volume: 1000),
        IntradayBar(high: 104, low: 100, close: 102, volume: 2000),
        IntradayBar(high: 105, low: 101, close: 103, volume: 1000),
      ];
      final snap = DayTradingEngine.evaluateIntradayBars('NVDA', bars);
      expect(snap, isNotNull);
      expect(snap!.barCount, 3);
      // Typical prices: 100 (w=1000), 102 (w=2000), 103 (w=1000) -> VWAP = 407000/4000 = 101.75
      expect(snap.vwap, 101.75);
      expect(snap.lastPrice, 103.0);
      expect(snap.vwapDeviationPct, greaterThan(1.0));
      expect(snap.isHealthyAboveVwap, isTrue);
      expect(snap.intradayAtrPct, greaterThan(0));
    });

    test('Day Trading Buy automatically attaches mechanical -2% SL / +4% TP', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final nvda = quotes['NVDA']!;
      final state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000, // 100,000 DKK
        horizon: InvestmentHorizon.shortTerm,
        profileType: InvestmentProfileType.dayTrading,
        onboardingCompleted: true,
      );
      final assessment = QuantitativeSignalEngine.evaluate(
        nvda,
        InvestmentHorizon.shortTerm,
      );

      final next = PaperTradingEngine.executeOrder(
        state: state,
        quote: nvda,
        side: TradeSide.buy,
        shares: 5,
        fx: FxRates.fallback,
        allQuotes: quotes,
        assessment: assessment,
        nowUtc: DateTime.utc(2026, 6, 16, 15, 0),
      );

      final pos = next.positions['NVDA']!;
      expect(pos.hasGuardrails, isTrue);
      expect(pos.stopLossBaseMinor, isNotNull);
      expect(pos.takeProfitBaseMinor, isNotNull);
      final preview = PaperTradingEngine.previewOrder(
        state: state,
        quote: nvda,
        side: TradeSide.buy,
        shares: 5,
        fx: FxRates.fallback,
        allQuotes: quotes,
      );
      final expectedSl = (preview.fillPriceBaseMinor * 0.98).round();
      final expectedTp = (preview.fillPriceBaseMinor * 1.04).round();
      expect(pos.stopLossBaseMinor, expectedSl);
      expect(pos.takeProfitBaseMinor, expectedTp);
    });

    test('Day Trading buildWealthPlan only buys when exchange is open', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final dayProfile = InvestmentProfileConfig.forStatic(
        InvestmentProfileType.dayTrading,
      );
      final assessments = <String, StockSignalAssessment>{
        for (final q in quotes.values)
          q.symbol: QuantitativeSignalEngine.evaluate(
            q,
            InvestmentHorizon.shortTerm,
            profileConfig: dayProfile,
          ),
      };
      final state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 25000000, // 250,000 DKK
        horizon: InvestmentHorizon.shortTerm,
        profileType: InvestmentProfileType.dayTrading,
        onboardingCompleted: true,
      );

      // Saturday 15:00 UTC -> all exchanges closed -> zero buy suggestions.
      final weekendPlan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: quotes,
        assessments: assessments,
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 6, 20, 15, 0),
      );
      expect(
        weekendPlan.where((a) => a.side == TradeSide.buy),
        isEmpty,
      );

      // Tuesday 15:00 UTC -> US NASDAQ/NYSE open -> buys only from open exchanges.
      final openPlan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: quotes,
        assessments: assessments,
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 6, 16, 15, 0),
      );
      for (final action in openPlan.where((a) => a.side == TradeSide.buy)) {
        final q = quotes[action.symbol]!;
        expect(
          q.isMarketOpenAt(DateTime.utc(2026, 6, 16, 15, 0)),
          isTrue,
        );
      }
    });

    test('Day Trading buildWealthPlan halts new buys on -3% daily loss limit', () {
      final quotes = Map<String, StockQuote>.from(
        SeedMarketCatalog.buildDefaultQuotes(),
      );
      final nvda = quotes['NVDA']!;
      // Simulate NVDA crashing ~-10.7% intraday while held at 60% of portfolio -> portfolio down > -3% today.
      quotes['NVDA'] = StockQuote(
        symbol: nvda.symbol,
        name: nvda.name,
        exchange: nvda.exchange,
        currency: nvda.currency,
        category: nvda.category,
        priceMinor: nvda.priceMinor,
        previousCloseMinor: (nvda.priceMinor * 1.12).round(),
        peRatio: nvda.peRatio,
        dividendYieldPct: nvda.dividendYieldPct,
        revenueGrowthPct: nvda.revenueGrowthPct,
        history: nvda.history,
        providerName: nvda.providerName,
        freshness: nvda.freshness,
        fetchedAtUtc: nvda.fetchedAtUtc,
        high52wMinor: nvda.high52wMinor,
        low52wMinor: nvda.low52wMinor,
      );

      final dayProfile = InvestmentProfileConfig.forStatic(
        InvestmentProfileType.dayTrading,
      );
      final assessments = <String, StockSignalAssessment>{
        for (final q in quotes.values)
          q.symbol: QuantitativeSignalEngine.evaluate(
            q,
            InvestmentHorizon.shortTerm,
            profileConfig: dayProfile,
          ),
      };

      final nvdaBase = FxRates.fallback.convertMinor(
        nvda.priceMinor,
        nvda.currency,
        PortfolioCurrency.dkk,
      );
      final shares = 12000000 / nvdaBase; // ~120,000 DKK position
      final state = PaperPortfolioState(
        baseCurrency: PortfolioCurrency.dkk,
        startingCapitalMinor: 20000000,
        cashMinor: 8000000,
        horizon: InvestmentHorizon.shortTerm,
        profileType: InvestmentProfileType.dayTrading,
        feeEnabled: true,
        onboardingCompleted: true,
        positions: <String, HoldingPosition>{
          'NVDA': HoldingPosition(
            symbol: 'NVDA',
            shares: shares,
            totalCostBaseMinor: 12000000,
          ),
        },
        trades: const <TradeRecord>[],
      );

      expect(
        state.todayChangePct(quotes, FxRates.fallback),
        lessThanOrEqualTo(DayTradingEngine.dailyLossLimitPct),
      );

      final plan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: quotes,
        assessments: assessments,
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 6, 16, 15, 0),
      );
      expect(plan.where((a) => a.side == TradeSide.buy), isEmpty);
    });
  });
}
