import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/signal_engine.dart';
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
  });
}
