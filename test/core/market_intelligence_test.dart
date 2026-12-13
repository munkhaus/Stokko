import 'dart:convert';

import 'package:test/test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';

void main() {
  group('Free MarketIntelligenceClient feeds', () {
    test('parses FRED CSV macro indicators (VIX, DGS10, T10Y2Y)', () async {
      final mockHttp = MockClient((request) async {
        final id = request.url.queryParameters['id'];
        if (id == 'VIXCLS') {
          return http.Response(
            'observation_date,VIXCLS\n2026-12-03,28.5\n2026-12-04,.\n',
            200,
          );
        }
        if (id == 'DGS10') {
          return http.Response(
            'observation_date,DGS10\n2026-12-04,4.85\n',
            200,
          );
        }
        if (id == 'T10Y2Y') {
          return http.Response(
            'observation_date,T10Y2Y\n2026-12-04,-0.30\n',
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final macro = await client.fetchFredMacroContext();
      expect(macro, isNotNull);
      expect(macro!.vixLevel, 28.5);
      expect(macro.treasury10yPct, 4.85);
      expect(macro.yieldSpread10y2yPct, -0.30);
      expect(macro.regime, MacroRegime.elevatedFear);
      expect(macro.riskSizingMultiplier, lessThan(0.8));
    });

    test('parses SEC EDGAR XBRL CompanyFacts + Finnhub Analyst Consensus', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host == 'data.sec.gov') {
          expect(request.headers['User-Agent'], contains('StokkoApp'));
          return http.Response(
            jsonEncode({
              'facts': {
                'us-gaap': {
                  'Revenues': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2024, 'val': 1000000000},
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 1250000000},
                      ],
                    },
                  },
                  'NetIncomeLoss': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 312500000},
                      ],
                    },
                  },
                  'EarningsPerShareDiluted': {
                    'units': {
                      'USD/shares': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 6.42},
                      ],
                    },
                  },
                },
              },
            }),
            200,
          );
        }
        if (request.url.host == 'finnhub.io') {
          return http.Response(
            jsonEncode([
              {'strongBuy': 18, 'buy': 12, 'hold': 6, 'sell': 2, 'strongSell': 2},
            ]),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final fund = await client.fetchFundamentals(
        'AAPL',
        config: const MarketApiConfig(finnhubApiKey: 'demo_key'),
      );
      expect(fund, isNotNull);
      expect(fund!.revenueGrowthYoyPct, 25.0);
      expect(fund.netMarginPct, 25.0);
      expect(fund.epsTrailing, 6.42);
      expect(fund.analystBuyPct, 75.0);
      expect(fund.source, contains('SEC EDGAR XBRL'));
      expect(fund.source, contains('Finnhub Consensus'));
    });

    test('parses RSS news headlines and computes deterministic sentiment', () async {
      final mockHttp = MockClient((request) async {
        return http.Response(
          '''
          <rss version="2.0"><channel>
            <item>
              <title><![CDATA[NVIDIA beats revenue forecast and raises guidance on strong demand]]></title>
              <source>Reuters</source>
            </item>
            <item>
              <title>Analysts upgrade NVIDIA to outperform after record quarter</title>
              <source>MarketWatch</source>
            </item>
          </channel></rss>
          ''',
          200,
        );
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final news = await client.fetchNewsSentiment(
        'NVDA',
        companyName: 'NVIDIA Corp.',
      );
      expect(news, isNotNull);
      expect(news!.headlines.length, 2);
      expect(news.bullishCount, 2);
      expect(news.score, greaterThan(70));
    });
  });

  group('QuantitativeSignalEngine intelligence integration', () {
    test('elevated FRED VIX lowers target allocation and bullish news raises short-term score', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final aapl = quotes['AAPL']!;

      final calmMacro = MacroContext(
        vixLevel: 13.5,
        treasury10yPct: 3.8,
        yieldSpread10y2yPct: 0.4,
        source: 'FRED (St. Louis Fed)',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );
      final fearMacro = MacroContext(
        vixLevel: 32.0,
        treasury10yPct: 5.1,
        yieldSpread10y2yPct: -0.45,
        source: 'FRED (St. Louis Fed)',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );

      final bullishNews = NewsSentimentSummary(
        symbol: 'AAPL',
        score: 88,
        bullishCount: 4,
        bearishCount: 0,
        headlines: [
          NewsHeadline(
            title: 'Apple beats earnings with record growth',
            publisher: 'Reuters',
            publishedAtUtc: DateTime.utc(2026, 12, 7),
            sentimentScore: 2,
          ),
        ],
        source: 'Yahoo Finance RSS',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );
      final bearishNews = NewsSentimentSummary(
        symbol: 'AAPL',
        score: 18,
        bullishCount: 0,
        bearishCount: 4,
        headlines: [
          NewsHeadline(
            title: 'Apple faces antitrust probe and downgrade warning',
            publisher: 'Reuters',
            publishedAtUtc: DateTime.utc(2026, 12, 7),
            sentimentScore: -2,
          ),
        ],
        source: 'Yahoo Finance RSS',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );

      final evalBull = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.shortTerm,
        macro: calmMacro,
        newsSentiment: bullishNews,
      );
      final evalBear = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.shortTerm,
        macro: fearMacro,
        newsSentiment: bearishNews,
      );

      expect(evalBull.score, greaterThan(evalBear.score));
      expect(evalBull.dataSourcesUsed, contains('FRED (St. Louis Fed)'));
      expect(evalBull.dataSourcesUsed, contains('Yahoo Finance RSS'));
    });

    test('resolves dynamic SEC CIK via company_tickers.json for custom US tickers', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('company_tickers.json')) {
          return http.Response(
            jsonEncode({
              '0': {'cik_str': 2488, 'ticker': 'AMD', 'title': 'ADVANCED MICRO DEVICES INC'},
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final cik = await client.resolveSecCik('AMD');
      expect(cik, '0000002488');
    });

    test('decodes UTF-8 Danish RSS bytes without charset header and HTML entities cleanly', () async {
      const rawXml = '''
<rss><channel>
  <item>
    <title>Novo Nordisk&apos;s &#8217;vækst&#8217; &amp;#x2013; st&aelig;rk &oslash;kning i &aring;r &amp;amp; 10&nbsp;&euro;</title>
    <source>B&oslash;rsen</source>
  </item>
</channel></rss>
''';
      final mockHttp = MockClient((_) async {
        // Deliberately omit charset=utf-8 to simulate real RSS servers where resp.body defaults to Latin-1.
        return http.Response.bytes(
          utf8.encode(rawXml),
          200,
          headers: const <String, String>{'content-type': 'application/rss+xml'},
        );
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final summary = await client.fetchNewsSentiment(
        'NOVO-B.CO',
        companyName: 'Novo Nordisk',
      );
      expect(summary, isNotNull);
      expect(summary!.headlines.length, 1);
      final headline = summary.headlines.first;
      expect(headline.title, contains('vækst'));
      expect(headline.title, contains('stærk økning i år'));
      expect(headline.title, contains('10 €'));
      expect(headline.title, isNot(contains('&#')));
      expect(headline.title, isNot(contains('&amp;')));
      expect(headline.title, isNot(contains('Ã')));
      expect(headline.publisher, 'Børsen');
    });

    test('parses SEC EDGAR growth-quality metrics: margin trend, FCF margin, and ROIC proxy', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host == 'data.sec.gov') {
          return http.Response(
            jsonEncode({
              'facts': {
                'us-gaap': {
                  'Revenues': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2024, 'val': 1000000000},
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 1200000000},
                      ],
                    },
                  },
                  'NetIncomeLoss': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2024, 'val': 260000000},
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 240000000},
                      ],
                    },
                  },
                  'NetCashProvidedByUsedInOperatingActivities': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 300000000},
                      ],
                    },
                  },
                  'PaymentsToAcquirePropertyPlantAndEquipment': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 264000000},
                      ],
                    },
                  },
                  'OperatingIncomeLoss': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 280000000},
                      ],
                    },
                  },
                  'StockholdersEquity': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 1600000000},
                      ],
                    },
                  },
                  'LongTermDebtNoncurrent': {
                    'units': {
                      'USD': [
                        {'form': '10-K', 'fp': 'FY', 'fy': 2025, 'val': 400000000},
                      ],
                    },
                  },
                },
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = MarketIntelligenceClient(httpClient: mockHttp);
      final fund = await client.fetchFundamentals('GOOGL');
      expect(fund, isNotNull);
      expect(fund!.revenueGrowthYoyPct, 20.0);
      expect(fund.netMarginPct, 20.0);
      // 2024 margin = 26%, 2025 margin = 20% -> -6.0 pp compression
      expect(fund.netMarginChangeYoyPct, -6.0);
      // FCF = 300M - 264M = 36M / 1200M = 3.0%
      expect(fund.fcfMarginPct, 3.0);
      // ROIC proxy = 280M / (1600M + 400M) = 14.0%
      expect(fund.roicProxyPct, 14.0);
    });

    test('flags value-trap divergence & crowded consensus when trailing fundamentals are strong but price falls 25%', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final base = quotes['GOOGL'] ?? quotes['AAPL']!;
      // Simulate 65 trading days sliding ~25% from $360 down to $268.85.
      final startDate = DateTime.utc(2026, 9, 1);
      final fallingHistory = List<PriceCandle>.generate(65, (i) {
        final pxMinor = ((360.0 - (i * (91.15 / 64.0))) * 100).round();
        return PriceCandle(
          dateUtc: startDate.add(Duration(days: i)),
          openMinor: pxMinor + 50,
          highMinor: pxMinor + 150,
          lowMinor: pxMinor - 100,
          closeMinor: pxMinor,
          volume: 20000000,
        );
      });
      final fallingQuote = StockQuote(
        symbol: base.symbol,
        name: base.name,
        exchange: base.exchange,
        currency: base.currency,
        category: base.category,
        priceMinor: 26885,
        previousCloseMinor: 27100,
        peRatio: 16.5,
        dividendYieldPct: 0.4,
        revenueGrowthPct: 16.1,
        history: fallingHistory,
        providerName: base.providerName,
        freshness: base.freshness,
        fetchedAtUtc: DateTime.utc(2026, 12, 13),
        high52wMinor: 36000,
        low52wMinor: 26000,
      );
      final strongTrailingFund = CompanyFundamentals(
        symbol: fallingQuote.symbol,
        revenueGrowthYoyPct: 16.1,
        netMarginPct: 28.0,
        netMarginChangeYoyPct: 0.5,
        fcfMarginPct: 18.0,
        roicProxyPct: 22.0,
        epsTrailing: 16.2,
        analystBuyPct: 92.0,
        source: 'SEC EDGAR XBRL + Finnhub Consensus',
        updatedAtUtc: DateTime.utc(2026, 12, 13),
      );

      final eval = QuantitativeSignalEngine.evaluate(
        fallingQuote,
        InvestmentHorizon.longTerm,
        fundamentals: strongTrailingFund,
      );

      expect(eval.riskFlags, contains(SignalRiskFlag.valueTrapDivergence));
      expect(eval.riskFlags, contains(SignalRiskFlag.crowdedConsensus));
      // Long-term factor list includes news factor and still sums to 100%.
      expect(eval.factors.any((f) => f.id == 'news'), isTrue);
      expect(eval.factors.fold<int>(0, (s, f) => s + f.weightPct), 100);
    });

    test('growth quality differentiates high-ROIC/FCF growth from margin-compressing CapEx-heavy growth', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final aapl = quotes['AAPL']!;

      final highQuality = CompanyFundamentals(
        symbol: 'AAPL',
        revenueGrowthYoyPct: 16.0,
        netMarginPct: 26.0,
        netMarginChangeYoyPct: 3.0,
        fcfMarginPct: 24.0,
        roicProxyPct: 32.0,
        epsTrailing: aapl.priceMinor / 100.0 / 22.0,
        analystBuyPct: 75.0,
        source: 'SEC EDGAR XBRL',
        updatedAtUtc: DateTime.utc(2026, 12, 13),
      );
      final lowQuality = CompanyFundamentals(
        symbol: 'AAPL',
        revenueGrowthYoyPct: 16.0,
        netMarginPct: 26.0,
        netMarginChangeYoyPct: -5.0,
        fcfMarginPct: 2.0,
        roicProxyPct: 8.0,
        epsTrailing: aapl.priceMinor / 100.0 / 22.0,
        analystBuyPct: 75.0,
        source: 'SEC EDGAR XBRL',
        updatedAtUtc: DateTime.utc(2026, 12, 13),
      );

      final evalHigh = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.longTerm,
        fundamentals: highQuality,
      );
      final evalLow = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.longTerm,
        fundamentals: lowQuality,
      );

      expect(evalHigh.score, greaterThan(evalLow.score));
      expect(evalLow.riskFlags, contains(SignalRiskFlag.marginCompression));
      expect(evalLow.riskFlags, contains(SignalRiskFlag.capexCashDrain));
    });

    test('structural risk headlines lower long-term score and trigger structuralNewsRisk flag', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final aapl = quotes['AAPL']!;
      final score1 = NewsSentimentAnalyzer.scoreHeadlineText(
        'Alphabet faces margin compression and capex surge amid AI disruption',
      );
      expect(score1, lessThan(0));

      final riskNews = NewsSentimentSummary(
        symbol: 'AAPL',
        score: 22,
        bullishCount: 0,
        bearishCount: 3,
        headlines: [
          NewsHeadline(
            title: 'Search faces AI disruption and market share loss headwinds',
            publisher: 'Reuters',
            publishedAtUtc: DateTime.utc(2026, 12, 13),
            sentimentScore: -2,
          ),
          NewsHeadline(
            title: 'Margin compression deepens on cloud capex surge',
            publisher: 'FT',
            publishedAtUtc: DateTime.utc(2026, 12, 13),
            sentimentScore: -2,
          ),
        ],
        source: 'Yahoo Finance RSS',
        updatedAtUtc: DateTime.utc(2026, 12, 13),
      );

      final evalClean = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.longTerm,
      );
      final evalRisk = QuantitativeSignalEngine.evaluate(
        aapl,
        InvestmentHorizon.longTerm,
        newsSentiment: riskNews,
      );

      expect(evalRisk.score, lessThan(evalClean.score));
      expect(evalRisk.riskFlags, contains(SignalRiskFlag.structuralNewsRisk));
    });
  });
}
