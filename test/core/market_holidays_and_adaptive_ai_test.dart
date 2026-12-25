import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:test/test.dart';

void main() {
  group('MarketHoursEvaluator holidays & Yahoo session bounds', () {
    test('marks DK, Nordic, EU, UK, and US exchanges CLOSED on Christmas Day 2026', () {
      // Friday Dec 25, 2026 at 12:45 UTC (13:45 CET) — regular weekday hours,
      // but official Christmas holiday across DK/EU/UK/US.
      final xmasEuUtc = DateTime.utc(2026, 12, 25, 12, 45);
      final xmasUsUtc = DateTime.utc(2026, 12, 25, 16, 0);

      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'CPH',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'SAP.DE',
          exchange: 'XETRA',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'MC.PA',
          exchange: 'PAR',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'AZN.L',
          exchange: 'LSE',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'INVE-B.ST',
          exchange: 'STO',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'DNB.OL',
          exchange: 'OSL',
          nowUtc: xmasEuUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'AAPL',
          exchange: 'NASDAQ',
          nowUtc: xmasUsUtc,
        ),
        isFalse,
      );
    });

    test('handles regional holidays accurately (Grundlovsdag Jun 5, Easter 2026, normal weekdays)', () {
      // Grundlovsdag (Friday June 5, 2026): DK closed, Germany open at 10:00 UTC.
      final grundlovsdagUtc = DateTime.utc(2026, 6, 5, 10, 0);
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'CPH',
          nowUtc: grundlovsdagUtc,
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'SAP.DE',
          exchange: 'XETRA',
          nowUtc: grundlovsdagUtc,
        ),
        isTrue,
      );

      // Good Friday (April 3, 2026): DK, EU, and US all closed.
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'CPH',
          nowUtc: DateTime.utc(2026, 4, 3, 10, 0),
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'AAPL',
          exchange: 'NASDAQ',
          nowUtc: DateTime.utc(2026, 4, 3, 16, 0),
        ),
        isFalse,
      );

      // Easter Monday (April 6, 2026): DK closed, US open.
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'CPH',
          nowUtc: DateTime.utc(2026, 4, 6, 10, 0),
        ),
        isFalse,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'AAPL',
          exchange: 'NASDAQ',
          nowUtc: DateTime.utc(2026, 4, 6, 16, 0),
        ),
        isTrue,
      );

      // Regular Tuesday Dec 15, 2026 at 10:00 UTC: DK & EU open.
      final regularTue = DateTime.utc(2026, 12, 15, 10, 0);
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'NOVO-B.CO',
          exchange: 'CPH',
          nowUtc: regularTue,
        ),
        isTrue,
      );
      expect(
        MarketHoursEvaluator.isExchangeOpen(
          symbol: 'SAP.DE',
          exchange: 'XETRA',
          nowUtc: regularTue,
        ),
        isTrue,
      );
    });

    test('LiveMarketClient parses Yahoo currentTradingPeriod.regular and respects early-close / closed sessions', () async {
      final sessionStart = DateTime.utc(2026, 12, 24, 14, 30);
      final sessionEnd = DateTime.utc(2026, 12, 24, 18, 0); // Early close 13:00 EST
      final mockHttp = MockClient((request) async {
        if (request.url.host.contains('yahoo.com')) {
          return http.Response(
            jsonEncode({
              'chart': {
                'result': [
                  {
                    'meta': {
                      'regularMarketPrice': 210.50,
                      'previousClose': 209.00,
                      'currency': 'USD',
                      'exchangeName': 'NMS',
                      'longName': 'Apple Inc.',
                      'currentTradingPeriod': {
                        'regular': {
                          'start': sessionStart.millisecondsSinceEpoch ~/ 1000,
                          'end': sessionEnd.millisecondsSinceEpoch ~/ 1000,
                        },
                      },
                    },
                    'timestamp': [1798012800, 1798099200],
                    'indicators': {
                      'quote': [
                        {
                          'open': [208.0, 209.5],
                          'high': [210.0, 211.0],
                          'low': [207.5, 209.0],
                          'close': [209.0, 210.5],
                          'volume': [1000000, 900000],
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
      final quote = await client.fetchQuote('AAPL');
      expect(quote, isNotNull);
      expect(quote!.regularSessionStartUtc, sessionStart);
      expect(quote.regularSessionEndUtc, sessionEnd);

      // Freshly fetched quote during early-close session vs after early close:
      final freshQuote = quote.copyWith(
        fetchedAtUtc: DateTime.utc(2026, 12, 24, 18, 30),
      );
      expect(freshQuote.isMarketOpenAt(DateTime.utc(2026, 12, 24, 16, 0)), isTrue);
      // 19:00 UTC is normally US trading hours, but early close ended at 18:00 UTC!
      expect(freshQuote.isMarketOpenAt(DateTime.utc(2026, 12, 24, 19, 0)), isFalse);
    });
  });

  group('Volatility-adaptive Stop-Loss, Trailing Profit Lock & Dynamic AI', () {
    test('widens Stop-Loss on high-volatility stocks and ratchets Trailing Stop upward on >= +7% winners', () {
      final quotes = Map<String, StockQuote>.from(
        SeedMarketCatalog.buildDefaultQuotes(),
      );
      final fx = FxRates.fallback;
      final dsv = quotes['DSV.CO']!;

      // High-volatility (40% annual) assessment on Offensiv Trader (-6% base SL).
      const highVolAssess = StockSignalAssessment(
        symbol: 'DSV.CO',
        horizon: InvestmentHorizon.shortTerm,
        score: 68,
        stance: SignalStance.buy,
        confidencePct: 80,
        riskLevel: RiskLevel.high,
        targetAllocationPct: 16.0,
        expectedHorizonReturnPct: 6.0,
        rsi14: 44.0,
        sma20: 1400.0,
        sma50: 1350.0,
        annualizedVolatilityPct: 40.0,
        factors: <SignalFactor>[],
        dataSourcesUsed: <String>['Test'],
      );

      final initial = PaperPortfolioState.initial(
        startingCapitalMinor: 20000000,
        profileType: InvestmentProfileType.offensiveTrader,
        tuning: AiAssistantTuning.forDriveMode(AiDriveMode.activeHunt),
        onboardingCompleted: true,
      );

      final afterBuy = PaperTradingEngine.executeOrder(
        state: initial,
        quote: dsv,
        side: TradeSide.buy,
        shares: 10,
        fx: fx,
        allQuotes: quotes,
        assessment: highVolAssess,
        nowUtc: DateTime.utc(2026, 12, 15, 10, 0),
      );
      final pos = afterBuy.positions['DSV.CO']!;
      final entryPrice = pos.averageCostBaseMinor;
      final slDropPct = ((entryPrice - pos.stopLossBaseMinor!) / entryPrice) * 100.0;
      // 40% annual vol => 2-week sigma ~7.8% => SL widened well beyond blind -6% noise!
      expect(slDropPct, greaterThan(9.0));
      expect(slDropPct, lessThanOrEqualTo(14.5));

      // Now price rallies +13% above average cost -> trailing SL must ratchet above break-even!
      final ralliedPrice = (entryPrice * 1.13).round();
      quotes['DSV.CO'] = dsv.copyWith(
        priceMinor: ralliedPrice,
        freshness: DataFreshness.delayed15m,
      );
      final guardRes = PaperTradingEngine.evaluateGuardrails(
        state: afterBuy,
        quotes: quotes,
        assessments: <String, StockSignalAssessment>{'DSV.CO': highVolAssess},
        fx: fx,
        nowUtc: DateTime.utc(2026, 12, 18, 10, 0),
      );
      expect(guardRes.triggeredSymbols, isEmpty);
      final updatedPos = guardRes.state.positions['DSV.CO']!;
      expect(updatedPos.stopLossBaseMinor!, greaterThan(pos.stopLossBaseMinor!));
      expect(updatedPos.stopLossBaseMinor!, greaterThanOrEqualTo(entryPrice));
    });

    test('extends Take-Profit headroom and tightens trailing Stop-Loss during broad Autopilot bull run', () {
      // Build 10 uptrending quotes (100% above SMA20 -> broad bull breadth).
      final base = SeedMarketCatalog.buildDefaultQuotes();
      final bullQuotes = <String, StockQuote>{};
      final start = DateTime.utc(2026, 9, 1);
      for (final entry in base.entries.take(10)) {
        final q = entry.value;
        final candles = List<PriceCandle>.generate(30, (i) {
          final px = (10000 + (i * 150));
          return PriceCandle(
            dateUtc: start.add(Duration(days: i)),
            openMinor: px - 50,
            highMinor: px + 80,
            lowMinor: px - 80,
            closeMinor: px,
            volume: 1000000,
          );
        });
        bullQuotes[q.symbol] = q.copyWith(
          priceMinor: candles.last.closeMinor,
          previousCloseMinor: candles[candles.length - 2].closeMinor,
          history: candles,
          freshness: DataFreshness.delayed15m,
        );
      }

      final sym = bullQuotes.keys.first;
      final q = bullQuotes[sym]!;
      final fx = FxRates.fallback;
      final liveBase = fx.convertMinor(q.priceMinor, q.currency, PortfolioCurrency.dkk);
      final initialTp = (liveBase * 1.01).round(); // Within 4% of TP
      final initialSl = (liveBase * 0.85).round();

      final state = PaperPortfolioState.initial(
        startingCapitalMinor: 20000000,
        profileType: InvestmentProfileType.localAiDynamic,
        aiAutoTradeEnabled: true,
        onboardingCompleted: true,
      ).copyWith(
        positions: <String, HoldingPosition>{
          sym: HoldingPosition(
            symbol: sym,
            shares: 10,
            totalCostBaseMinor: (liveBase * 8.5).round(),
            stopLossBaseMinor: initialSl,
            takeProfitBaseMinor: initialTp,
          ),
        },
      );

      final bullAssess = StockSignalAssessment(
        symbol: sym,
        horizon: InvestmentHorizon.mediumTerm,
        score: 70,
        stance: SignalStance.buy,
        confidencePct: 82,
        riskLevel: RiskLevel.medium,
        targetAllocationPct: 16.0,
        expectedHorizonReturnPct: 8.0,
        rsi14: 58.0,
        sma20: 120.0,
        sma50: 110.0,
        annualizedVolatilityPct: 22.0,
        factors: const <SignalFactor>[],
        dataSourcesUsed: const <String>['Test'],
      );

      final res = PaperTradingEngine.evaluateGuardrails(
        state: state,
        quotes: bullQuotes,
        assessments: <String, StockSignalAssessment>{sym: bullAssess},
        fx: fx,
        nowUtc: DateTime.utc(2026, 12, 18, 12, 0),
      );

      // Should NOT clip the bull winner — instead extend TP ceiling and raise trailing SL!
      expect(res.triggeredSymbols, isEmpty);
      final updated = res.state.positions[sym]!;
      expect(updated.takeProfitBaseMinor!, greaterThan(initialTp));
      expect(updated.stopLossBaseMinor!, greaterThan(initialSl));
    });

    test('redistributes absent news weight cleanly while preserving sum(weightPct) == 100', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final novo = quotes['NOVO-B.CO']!;

      for (final h in InvestmentHorizon.values) {
        final noNews = QuantitativeSignalEngine.evaluate(novo, h);
        final newsFactorNoNews =
            noNews.factors.firstWhere((f) => f.id == 'news');
        expect(newsFactorNoNews.weightPct, 0);
        expect(
          noNews.factors.fold<int>(0, (s, f) => s + f.weightPct),
          100,
        );

        final withNews = QuantitativeSignalEngine.evaluate(
          novo,
          h,
          newsSentiment: NewsSentimentSummary(
            symbol: 'NOVO-B.CO',
            score: 76,
            bullishCount: 3,
            bearishCount: 0,
            headlines: <NewsHeadline>[
              NewsHeadline(
                title: 'Novo Nordisk raises guidance',
                publisher: 'Reuters',
                publishedAtUtc: DateTime.utc(2026, 12, 18),
                sentimentScore: 1,
              ),
            ],
            source: 'RSS',
            updatedAtUtc: DateTime.utc(2026, 12, 18),
          ),
        );
        final newsFactorWithNews =
            withNews.factors.firstWhere((f) => f.id == 'news');
        expect(newsFactorWithNews.weightPct, greaterThan(0));
        expect(
          withNews.factors.fold<int>(0, (s, f) => s + f.weightPct),
          100,
        );
      }
    });

    test('LocalAiEngine shifts to Defensive Shield + longTerm quality anchor when fear spikes', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fearMacro = MacroContext(
        vixLevel: 30.0,
        treasury10yPct: 4.8,
        yieldSpread10y2yPct: -0.3,
        source: 'FRED',
        updatedAtUtc: DateTime.utc(2026, 12, 18),
      );
      final decision = LocalAiEngine.analyze(
        quotes: quotes,
        macro: fearMacro,
        userHorizon: InvestmentHorizon.shortTerm,
      );
      expect(decision.posture, LocalAiPosture.defensiveShield);
      expect(decision.effectiveHorizon, InvestmentHorizon.longTerm);
      expect(decision.effectiveConfig.minCashReservePct, 24.0);
    });
  });
}
