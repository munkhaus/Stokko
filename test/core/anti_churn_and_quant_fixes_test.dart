import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';
import 'package:test/test.dart';

void main() {
  group('P0/P1 Anti-Churn, PreviousClose, Offline Seed Guard & Disambiguation', () {
    test('LiveMarketClient ignores stale 6-month chartPreviousClose and uses prior daily candle', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host.contains('yahoo.com')) {
          return http.Response(
            jsonEncode({
              'chart': {
                'result': [
                  {
                    'meta': {
                      'regularMarketPrice': 202.36,
                      // 6-month-old anchor from Yahoo range=6mo (NOT yesterday!)
                      'chartPreviousClose': 172.77,
                      'currency': 'USD',
                      'exchangeName': 'NYSE',
                      'longName': 'Toyota Motor Corporation',
                    },
                    'timestamp': [1733000000, 1733086400, 1733172800],
                    'indicators': {
                      'quote': [
                        {
                          'open': [200.0, 202.0, 202.4],
                          'high': [201.5, 203.0, 203.2],
                          'low': [199.5, 201.8, 201.9],
                          'close': [201.0, 202.59, 202.36],
                          'volume': [900000, 1100000, 1000000],
                        },
                      ],
                    },
                  },
                ],
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = LiveMarketClient(httpClient: mockHttp);
      final quote = await client.fetchQuote('TM');
      expect(quote, isNotNull);
      expect(quote!.priceMinor, 20236);
      // Must use yesterday's close (202.59), NOT 6-month-old 172.77!
      expect(quote.previousCloseMinor, 20259);
      expect(quote.changePct, closeTo(-0.11, 0.05));
    });

    test('hydrate() never executes Autopilot orders on offline seed prices', () async {
      final store = InMemoryPortfolioStore();
      final savedState = PaperPortfolioState.initial(
        startingCapitalMinor: 50000000,
        profileType: InvestmentProfileType.offensiveTrader,
        aiAutoTradeEnabled: true,
        tuning: AiAssistantTuning.forDriveMode(AiDriveMode.activeHunt).copyWith(
          autonomyMode: AiAutonomyMode.autopilot,
        ),
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      );
      await store.save(
        PersistedStokkoData(
          portfolio: savedState,
          fxRates: FxRates.fallback,
          apiConfig: const MarketApiConfig(),
          localeCode: 'da',
          darkMode: false,
        ),
      );

      final offlineClient = LiveMarketClient(
        httpClient: MockClient((_) async => http.Response('Offline', 503)),
      );
      final ctrl = StokkoController(
        store: store,
        marketClient: offlineClient,
      );
      await ctrl.hydrate();

      // Zero trades may execute against synthetic offline seed quotes on boot!
      expect(ctrl.portfolio.trades, isEmpty);
      expect(ctrl.portfolio.cashMinor, 50000000);
    });

    test('evaluateGuardrails skips offlineSnapshot quotes when skipOfflineQuotes is true', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;
      final state = PaperPortfolioState.initial(
        startingCapitalMinor: 10000000,
        onboardingCompleted: true,
      ).copyWith(
        cashMinor: 5000000,
        positions: <String, HoldingPosition>{
          'NOVO-B.CO': HoldingPosition(
            symbol: 'NOVO-B.CO',
            shares: 10,
            totalCostBaseMinor: 5000000,
            // Force a Stop-Loss breach against the offline seed quote.
            stopLossBaseMinor: novo.priceMinor + 5000,
          ),
        },
      );

      final skipped = PaperTradingEngine.evaluateGuardrails(
        state: state,
        quotes: quotes,
        assessments: const <String, StockSignalAssessment>{},
        fx: FxRates.fallback,
        nowUtc: DateTime.utc(2026, 12, 18, 12, 0),
        skipOfflineQuotes: true,
      );
      expect(skipped.triggeredSymbols, isEmpty);
      expect(skipped.state.positions.containsKey('NOVO-B.CO'), isTrue);
    });

    test('dynamic budgetScale drop and re-entry cooldown prevent AZN.L / TM ping-pong churn', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final tuning = AiAssistantTuning.forDriveMode(AiDriveMode.activeHunt);
      final cfg = tuning.applyTo(
        InvestmentProfileConfig.forStatic(
          InvestmentProfileType.offensiveTrader,
        ),
      );
      final azn = quotes['AZN.L']!;
      final aznBase = fx.convertMinor(
        azn.priceMinor,
        azn.currency,
        PortfolioCurrency.dkk,
      );
      // Position at ~19.5% weight (just bought when budgetScale was 1.45),
      // while unscaled target is 13.5% (so 19.5% > 13.5% + 5.0% in old engine!).
      final shares = ((50000000 * 0.195) / aznBase).floorToDouble();
      final buyTime = DateTime.utc(2026, 12, 18, 11, 30);
      final evalTime = DateTime.utc(2026, 12, 18, 12, 0);

      final state = PaperPortfolioState.initial(
        startingCapitalMinor: 50000000,
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: tuning,
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      ).copyWith(
        cashMinor: 50000000 - (shares * aznBase).round(),
        positions: <String, HoldingPosition>{
          'AZN.L': HoldingPosition(
            symbol: 'AZN.L',
            shares: shares,
            totalCostBaseMinor: (shares * aznBase).round(),
          ),
        },
        trades: <TradeRecord>[
          TradeRecord(
            id: 'TRD-BUY-AZN',
            timestampUtc: buyTime,
            symbol: 'AZN.L',
            side: TradeSide.buy,
            shares: shares,
            executionPriceNativeMinor: azn.priceMinor,
            nativeCurrency: azn.currency,
            baseCurrency: PortfolioCurrency.dkk,
            grossBaseMinor: (shares * aznBase).round(),
            feeBaseMinor: 50000,
            netBaseMinor: (shares * aznBase).round() + 50000,
            realizedPnlBaseMinor: 0,
            horizonAtTrade: InvestmentHorizon.shortTerm,
            signalScoreAtTrade: 62,
            executedByAi: true,
          ),
          TradeRecord(
            id: 'TRD-SELL-DSV',
            timestampUtc: buyTime,
            symbol: 'DSV.CO',
            side: TradeSide.sell,
            shares: 10,
            executionPriceNativeMinor: quotes['DSV.CO']!.priceMinor,
            nativeCurrency: PortfolioCurrency.dkk,
            baseCurrency: PortfolioCurrency.dkk,
            grossBaseMinor: 1400000,
            feeBaseMinor: 2900,
            netBaseMinor: 1397100,
            realizedPnlBaseMinor: -10000,
            horizonAtTrade: InvestmentHorizon.shortTerm,
            signalScoreAtTrade: 58,
            executedByAi: true,
          ),
        ],
      );

      // 6 stocks all qualify so budgetScale drops back toward 1.0 (targetPct = 13.5%).
      final syms = ['AZN.L', 'DSV.CO', 'MC.PA', 'NOVO-B.CO', 'DNB.OL', 'INVE-B.ST'];
      final assessments = <String, StockSignalAssessment>{
        for (final s in syms)
          s: StockSignalAssessment(
            symbol: s,
            horizon: InvestmentHorizon.shortTerm,
            score: 62,
            stance: SignalStance.buy,
            confidencePct: 78,
            riskLevel: RiskLevel.medium,
            targetAllocationPct: 13.5,
            expectedHorizonReturnPct: 4.5,
            rsi14: 44.0,
            sma20: 100.0,
            sma50: 99.0,
            annualizedVolatilityPct: 22.0,
            factors: const <SignalFactor>[],
            dataSourcesUsed: const <String>['Test'],
          ),
      };

      final plan = PaperTradingEngine.buildWealthPlan(
        state: state,
        quotes: <String, StockQuote>{for (final s in syms) s: quotes[s]!},
        assessments: assessments,
        fx: fx,
        profileConfig: cfg,
        nowUtc: evalTime,
      );

      // AZN.L (19.5%, Buy stance, < max 20% + 2%) MUST NOT be trimmed!
      expect(plan.any((a) => a.symbol == 'AZN.L' && a.side == TradeSide.sell), isFalse);
      // DSV.CO (sold 30 min ago) MUST NOT be immediately re-bought!
      expect(plan.any((a) => a.symbol == 'DSV.CO' && a.side == TradeSide.buy), isFalse);
    });

    test('rebalance trims with countForLearning: false do not poison AI learning loop, and add-on buys average entry factors', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final novo = quotes['NOVO-B.CO']!;
      const eval1 = StockSignalAssessment(
        symbol: 'NOVO-B.CO',
        horizon: InvestmentHorizon.shortTerm,
        score: 70,
        stance: SignalStance.buy,
        confidencePct: 80,
        riskLevel: RiskLevel.low,
        targetAllocationPct: 18.0,
        expectedHorizonReturnPct: 6.0,
        rsi14: 42.0,
        sma20: 700.0,
        sma50: 690.0,
        annualizedVolatilityPct: 18.0,
        factors: <SignalFactor>[
          SignalFactor(id: 'rsi', score: 80, weightPct: 50, metricValue: 'RSI 42', isBullish: true),
          SignalFactor(id: 'trend', score: 60, weightPct: 50, metricValue: 'EMA +1%', isBullish: true),
        ],
        dataSourcesUsed: <String>['Test'],
      );
      const eval2 = StockSignalAssessment(
        symbol: 'NOVO-B.CO',
        horizon: InvestmentHorizon.shortTerm,
        score: 64,
        stance: SignalStance.buy,
        confidencePct: 75,
        riskLevel: RiskLevel.low,
        targetAllocationPct: 18.0,
        expectedHorizonReturnPct: 5.0,
        rsi14: 50.0,
        sma20: 700.0,
        sma50: 690.0,
        annualizedVolatilityPct: 18.0,
        factors: <SignalFactor>[
          SignalFactor(id: 'rsi', score: 60, weightPct: 50, metricValue: 'RSI 50', isBullish: true),
          SignalFactor(id: 'trend', score: 80, weightPct: 50, metricValue: 'EMA +2%', isBullish: true),
        ],
        dataSourcesUsed: <String>['Test'],
      );

      var state = PaperPortfolioState.initial(
        startingCapitalMinor: 50000000,
        onboardingCompleted: true,
      );
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.buy,
        shares: 20,
        fx: fx,
        allQuotes: quotes,
        assessment: eval1,
        nowUtc: DateTime.utc(2026, 12, 18, 10, 0),
      );
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.buy,
        shares: 20,
        fx: fx,
        allQuotes: quotes,
        assessment: eval2,
        nowUtc: DateTime.utc(2026, 12, 18, 11, 0),
      );

      // Weighted average of (80, 60) and (60, 80) at equal size should be ~70 each.
      final entryScores = state.positions['NOVO-B.CO']!.entryFactorScores;
      expect(entryScores['rsi'], inInclusiveRange(69, 71));
      expect(entryScores['trend'], inInclusiveRange(69, 71));

      // Rebalance trim excluded from learning must leave closedTradesLearned == 0.
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: novo,
        side: TradeSide.sell,
        shares: 10,
        fx: fx,
        allQuotes: quotes,
        assessment: eval2,
        nowUtc: DateTime.utc(2026, 12, 18, 12, 0),
        executedByAi: true,
        countForLearning: false,
        decisionRationale: 'Rebalancering · Score 64/100',
      );
      expect(state.learningState.closedTradesLearned, 0);
      expect(state.learningState.buyThresholdOffset, 0);
      expect(state.totalFeesPaidMinor, greaterThan(0));
    });

    test('NewsRelevanceFilter rejects foreign ticker homonym collisions like Discovery Mining (DSV) on DSV.CO', () {
      final now = DateTime.utc(2026, 12, 18, 12, 0);
      final candidates = <NewsHeadline>[
        NewsHeadline(
          title:
              'Discovery Mining Ltd. (DSV): A Plain-English Guide to Its High Beta',
          publisher: 'kalkine.ca',
          publishedAtUtc: now.subtract(const Duration(hours: 2)),
          sentimentScore: 0,
          feedProvider: 'Google News',
        ),
        NewsHeadline(
          title: 'Barclays Reaffirms Their Buy Rating on DSV A/S',
          publisher: 'The Globe and Mail',
          publishedAtUtc: now.subtract(const Duration(hours: 1)),
          sentimentScore: 1,
          feedProvider: 'Yahoo Finance RSS',
        ),
      ];

      final filtered = NewsRelevanceFilter.filterDeduplicateAndRank(
        candidates,
        symbol: 'DSV.CO',
        companyName: 'DSV A/S',
        nowUtc: now,
      );
      expect(filtered.length, 1);
      expect(filtered.first.title, contains('DSV A/S'));
      expect(
        NewsRelevanceFilter.isHomonymCollision(
          NewsHeadline(
            title: 'Dun & Bradstreet Holdings (DNB) Q4 Earnings Beat',
            publisher: 'Seeking Alpha',
            publishedAtUtc: now,
            sentimentScore: 1,
          ),
          symbol: 'DNB.OL',
          aliases: NewsRelevanceFilter.buildTargetAliases('DNB.OL', 'DNB Bank ASA'),
        ),
        isTrue,
      );
    });
  });
}
