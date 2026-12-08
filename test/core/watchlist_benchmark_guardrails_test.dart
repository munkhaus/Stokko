import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  group('Watchlist, S&P 500 Benchmark Alpha & Auto Guardrails', () {
    test('toggleWatchlist adds, removes, and round-trips through JSON persistence', () async {
      final store = InMemoryPortfolioStore();
      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final ctrl = StokkoController(
        store: store,
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
      );

      expect(ctrl.isWatchlisted('NOVO-B.CO'), isTrue);
      expect(ctrl.isWatchlisted('AAPL'), isFalse);

      await ctrl.toggleWatchlist('AAPL');
      expect(ctrl.isWatchlisted('AAPL'), isTrue);

      await ctrl.toggleWatchlist('NOVO-B.CO');
      expect(ctrl.isWatchlisted('NOVO-B.CO'), isFalse);

      // Re-hydrate from persisted state.
      final ctrl2 = StokkoController(
        store: store,
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
      );
      await ctrl2.hydrate();
      expect(ctrl2.isWatchlisted('AAPL'), isTrue);
      expect(ctrl2.isWatchlisted('NOVO-B.CO'), isFalse);
    });

    test('alphaVsSpyPct computes exact excess return over S&P 500 benchmark', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final spy = quotes['SPY']!;
      // Suppose SPY started 5% lower than current live price => SPY return = +5.26%
      final startSpy = (spy.priceMinor / 1.05).round();
      final state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000,
        benchmarkStartPriceMinor: startSpy,
      ).copyWith(
        // Portfolio is up +10.00%
        cashMinor: 11000000,
      );

      final alpha = state.alphaVsSpyPct(quotes, FxRates.fallback);
      expect(alpha, closeTo(5.0, 0.15));
    });

    test('evaluateGuardrails auto-executes simulated sell on Stop-Loss breach', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;
      final assessments = <String, StockSignalAssessment>{
        novo.symbol: QuantitativeSignalEngine.evaluate(
          novo,
          InvestmentHorizon.mediumTerm,
        ),
      };

      var state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000,
      );
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.buy,
        shares: 10,
        fx: FxRates.fallback,
        allQuotes: quotes,
        assessment: assessments[novo.symbol]!,
        nowUtc: DateTime.utc(2026, 12, 7, 10),
      );

      // Set Stop-Loss at -8% and Take-Profit at +18%
      final pos = state.positions[novo.symbol]!;
      final stopMinor = (novo.priceMinor * 0.92).round();
      final takeMinor = (novo.priceMinor * 1.18).round();
      state = state.copyWith(
        positions: <String, HoldingPosition>{
          novo.symbol: pos.copyWith(
            stopLossBaseMinor: stopMinor,
            takeProfitBaseMinor: takeMinor,
          ),
        },
      );

      // Simulate a -10% drop breaching the Stop-Loss
      final crashedNovo = novo.copyWith(
        priceMinor: (novo.priceMinor * 0.90).round(),
        freshness: DataFreshness.live,
        providerName: 'TestFeed',
        fetchedAtUtc: DateTime.utc(2026, 12, 7, 11),
      );
      final updatedQuotes = Map<String, StockQuote>.from(quotes)
        ..[novo.symbol] = crashedNovo;

      final result = PaperTradingEngine.evaluateGuardrails(
        state: state,
        quotes: updatedQuotes,
        assessments: assessments,
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 12, 7, 11),
      );

      expect(result.triggeredSymbols, <String>[novo.symbol]);
      expect(result.state.positions.containsKey(novo.symbol), isFalse);
      expect(result.state.trades.first.side, TradeSide.sell);
      expect(result.state.trades.first.shares, 10.0);
    });

    test('evaluateGuardrails auto-executes simulated sell on Take-Profit breach', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;
      final assessments = <String, StockSignalAssessment>{
        novo.symbol: QuantitativeSignalEngine.evaluate(
          novo,
          InvestmentHorizon.mediumTerm,
        ),
      };

      var state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000,
      );
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.buy,
        shares: 10,
        fx: FxRates.fallback,
        allQuotes: quotes,
        assessment: assessments[novo.symbol]!,
        nowUtc: DateTime.utc(2026, 12, 7, 10),
      );

      final pos = state.positions[novo.symbol]!;
      state = state.copyWith(
        positions: <String, HoldingPosition>{
          novo.symbol: pos.copyWith(
            stopLossBaseMinor: (novo.priceMinor * 0.92).round(),
            takeProfitBaseMinor: (novo.priceMinor * 1.18).round(),
          ),
        },
      );

      // Simulate a +20% rally breaching Take-Profit
      final ralliedNovo = novo.copyWith(
        priceMinor: (novo.priceMinor * 1.20).round(),
        freshness: DataFreshness.live,
        providerName: 'TestFeed',
        fetchedAtUtc: DateTime.utc(2026, 12, 7, 12),
      );
      final updatedQuotes = Map<String, StockQuote>.from(quotes)
        ..[novo.symbol] = ralliedNovo;

      final result = PaperTradingEngine.evaluateGuardrails(
        state: state,
        quotes: updatedQuotes,
        assessments: assessments,
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 12, 7, 12),
      );

      expect(result.triggeredSymbols, <String>[novo.symbol]);
      expect(result.state.positions.containsKey(novo.symbol), isFalse);
      expect(result.state.realizedPnlMinor, greaterThan(0));
    });

    test('portfolioTrendSeriesMajor and todayChange reflect live portfolio direction', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;
      final assessments = <String, StockSignalAssessment>{
        novo.symbol: QuantitativeSignalEngine.evaluate(
          novo,
          InvestmentHorizon.mediumTerm,
        ),
      };

      var state = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000,
      );
      // Flat when 100% cash
      final flatSeries = state.portfolioTrendSeriesMajor(quotes, FxRates.fallback);
      expect(flatSeries.length, 24);
      expect(flatSeries.first, closeTo(100000.0, 0.01));
      expect(flatSeries.last, closeTo(100000.0, 0.01));
      expect(state.todayChangeMinor(quotes, FxRates.fallback), 0);

      // Buy 20 shares and simulate a +5% intraday move
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.buy,
        shares: 20,
        fx: FxRates.fallback,
        allQuotes: quotes,
        assessment: assessments[novo.symbol]!,
        nowUtc: DateTime.utc(2026, 12, 7, 10),
      );
      final upNovo = novo.copyWith(
        priceMinor: (novo.previousCloseMinor * 1.05).round(),
      );
      final upQuotes = Map<String, StockQuote>.from(quotes)
        ..[novo.symbol] = upNovo;

      expect(state.todayChangeMinor(upQuotes, FxRates.fallback), greaterThan(0));
      expect(state.todayChangePct(upQuotes, FxRates.fallback), greaterThan(0));
      final upSeries = state.portfolioTrendSeriesMajor(upQuotes, FxRates.fallback);
      expect(upSeries.length, 24);
      expect(
        upSeries.last,
        closeTo(state.totalWealthMinor(upQuotes, FxRates.fallback) / 100.0, 0.01),
      );
    });

    test('MarketHoursEvaluator accurately identifies open vs closed global exchanges', () {
      // Wednesday Dec 9, 2026 at 10:00 UTC (winter CET = 11:00, EST = 05:00, JST = 19:00)
      final wedMorningUtc = DateTime.utc(2026, 12, 9, 10, 0);
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'OMXC',
          nowUtc: wedMorningUtc,
        ),
        isTrue,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'AZN.L',
          exchange: 'LSE',
          nowUtc: wedMorningUtc,
        ),
        isTrue,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NVDA',
          exchange: 'NASDAQ',
          nowUtc: wedMorningUtc,
        ),
        isFalse,
      );

      // Wednesday Dec 9, 2026 at 17:00 UTC (US 12:00 EST open; Copenhagen 18:00 CET closed)
      final wedAfternoonUtc = DateTime.utc(2026, 12, 9, 17, 0);
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NVDA',
          exchange: 'NASDAQ',
          nowUtc: wedAfternoonUtc,
        ),
        isTrue,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'OMXC',
          nowUtc: wedAfternoonUtc,
        ),
        isFalse,
      );

      // Wednesday Dec 9, 2026 at 02:00 UTC (Tokyo 11:00 JST open)
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: '7203.T',
          exchange: 'TYO',
          nowUtc: DateTime.utc(2026, 12, 9, 2, 0),
        ),
        isTrue,
      );

      // Saturday Dec 12, 2026 at 15:00 UTC (all closed on weekends)
      final saturdayUtc = DateTime.utc(2026, 12, 12, 15, 0);
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'OMXC',
          nowUtc: saturdayUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NVDA',
          exchange: 'NASDAQ',
          nowUtc: saturdayUtc,
        ),
        isFalse,
      );
    });

    test('calculateTradeFeeMinor models DK kurtage, 0.25% FX fee, and UK 0.50% Stamp Duty accurately', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;
      final nvda = quotes['NVDA']!;
      final azn = quotes['AZN.L']!;

      // 10,000 DKK domestic Danish buy: min 29 kr. kurtage, 0 kr. FX fee
      final dkFee = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: 1000000,
        quote: novo,
        baseCurrency: PortfolioCurrency.dkk,
        side: TradeSide.buy,
        feeEnabled: true,
      );
      expect(dkFee, 2900);

      // 40,000 DKK US stock buy: 0.15% (60 kr.) + 0.25% FX (100 kr.) = 160 kr.
      final usFee = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: 4000000,
        quote: nvda,
        baseCurrency: PortfolioCurrency.dkk,
        side: TradeSide.buy,
        feeEnabled: true,
      );
      expect(usFee, 6000 + 10000);

      // 40,000 DKK UK (.L) buy includes 0.50% UK Stamp Duty (200 kr.) on top
      final ukBuyFee = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: 4000000,
        quote: azn,
        baseCurrency: PortfolioCurrency.dkk,
        side: TradeSide.buy,
        feeEnabled: true,
      );
      final ukSellFee = PaperTradingEngine.calculateTradeFeeMinor(
        grossBaseMinor: 4000000,
        quote: azn,
        baseCurrency: PortfolioCurrency.dkk,
        side: TradeSide.sell,
        feeEnabled: true,
      );
      expect(ukBuyFee, 6000 + 10000 + 20000);
      expect(ukSellFee, 6000 + 10000);
    });

    test('buildWealthPlan rejects micro-trades where minimum kurtage exceeds 1.5% hurdle', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final assessments = <String, StockSignalAssessment>{
        for (final q in quotes.values)
          q.symbol: QuantitativeSignalEngine.evaluate(
            q,
            InvestmentHorizon.mediumTerm,
          ),
      };
      // Tiny 1,500 DKK portfolio: 29 kr. min fee is >1.9% even on full balance -> blocked!
      final tinyState = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 150000,
      );
      final plan = PaperTradingEngine.buildWealthPlan(
        state: tinyState,
        quotes: quotes,
        assessments: assessments,
        fx: FxRates.fallback,
      );
      expect(plan, isEmpty);
    });

    test('applyAiFavoritePicks stars top-scoring Buy stocks and logs AI reasoning', () async {
      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final ctrl = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
      );

      final picked = await ctrl.applyAiFavoritePicks(count: 4);
      expect(picked.length, greaterThan(0));
      for (final sym in picked) {
        expect(ctrl.isWatchlisted(sym), isTrue);
        expect(ctrl.isAiFavoritePick(sym), isTrue);
      }
      expect(ctrl.reasoningLog.first.messageDa, contains('top-favoritter'));
    });
  });
}
