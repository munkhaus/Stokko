import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  group('LiveMarketClient multi-provider free APIs', () {
    test('parses Frankfurter ECB FX rates accurately', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host == 'api.frankfurter.app') {
          return http.Response(
            jsonEncode({
              'base': 'USD',
              'rates': {'DKK': 7.05, 'EUR': 0.94},
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = LiveMarketClient(httpClient: mockHttp);
      final fx = await client.fetchFxRates();
      expect(fx, isNotNull);
      expect(fx!.usdToDkk, 7.05);
      expect(fx.usdToEur, 0.94);
    });

    test('parses Yahoo Finance chart API + overlays Finnhub live quote when key set', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host.contains('yahoo.com')) {
          return http.Response(
            jsonEncode({
              'chart': {
                'result': [
                  {
                    'meta': {
                      'regularMarketPrice': 225.50,
                      'chartPreviousClose': 220.00,
                      'currency': 'USD',
                      'exchangeName': 'NASDAQ',
                      'longName': 'Apple Inc.',
                    },
                    'timestamp': [1733000000, 1733086400, 1733172800],
                    'indicators': {
                      'quote': [
                        {
                          'open': [218.0, 220.0, 223.0],
                          'high': [221.0, 224.0, 226.0],
                          'low': [217.0, 219.0, 222.0],
                          'close': [220.0, 223.0, 225.5],
                          'volume': [1000000, 1100000, 1200000],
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
        if (request.url.host == 'finnhub.io') {
          return http.Response(jsonEncode({'c': 227.15, 'pc': 220.00}), 200);
        }
        return http.Response('Not found', 404);
      });

      final client = LiveMarketClient(httpClient: mockHttp);
      final yahooOnly = await client.fetchQuote('AAPL');
      expect(yahooOnly, isNotNull);
      expect(yahooOnly!.priceMinor, 22550);
      expect(yahooOnly.providerName, 'Yahoo Finance');
      expect(yahooOnly.freshness, DataFreshness.delayed15m);
      expect(yahooOnly.history.length, 3);

      final withFinnhub = await client.fetchQuote(
        'AAPL',
        config: const MarketApiConfig(finnhubApiKey: 'demo_free_key'),
      );
      expect(withFinnhub, isNotNull);
      expect(withFinnhub!.priceMinor, 22715);
      expect(withFinnhub.providerName, 'Finnhub Live');
      expect(withFinnhub.freshness, DataFreshness.live);
    });

    test('falls back to Stooq CSV when Yahoo Finance is unavailable', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.host == 'stooq.com') {
          return http.Response(
            'Date,Open,High,Low,Close,Volume\n'
            '2026-12-04,130.0,132.0,129.0,131.5,2000000\n'
            '2026-12-05,131.5,135.0,131.0,134.25,2500000\n',
            200,
          );
        }
        return http.Response('Rate limited', 429);
      });

      final client = LiveMarketClient(httpClient: mockHttp);
      final quote = await client.fetchQuote('NVDA');
      expect(quote, isNotNull);
      expect(quote!.priceMinor, 13425);
      expect(quote.providerName, 'Stooq EOD');
      expect(quote.freshness, DataFreshness.endOfDay);
    });

    test('scales London Stock Exchange GBp pence quotes into GBP accurately', () async {
      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'chart': {
              'result': [
                {
                  'meta': {
                    'regularMarketPrice': 10850.0, // 10850 pence = £108.50
                    'chartPreviousClose': 10700.0,
                    'currency': 'GBp',
                    'exchangeName': 'LSE',
                    'longName': 'AstraZeneca PLC',
                  },
                  'timestamp': [1733086400, 1733172800],
                  'indicators': {
                    'quote': [
                      {
                        'open': [10700.0, 10800.0],
                        'high': [10820.0, 10900.0],
                        'low': [10650.0, 10750.0],
                        'close': [10700.0, 10850.0],
                        'volume': [500000, 600000],
                      },
                    ],
                  },
                },
              ],
            },
          }),
          200,
        );
      });

      final client = LiveMarketClient(httpClient: mockHttp);
      final quote = await client.fetchQuote('AZN.L');
      expect(quote, isNotNull);
      expect(quote!.currency, PortfolioCurrency.gbp);
      expect(quote.category, MarketCategory.europe);
      expect(quote.priceMinor, 10850); // £108.50 in minor units!
    });
  });

  group('StokkoController lifecycle & persistence', () {
    test('completeOnboarding, executeTrade, undoLastTrade, and hydrate roundtrip', () async {
      final store = InMemoryPortfolioStore();
      final offlineClient = LiveMarketClient(
        httpClient: MockClient((_) async => http.Response('Offline', 503)),
      );

      final ctrl = StokkoController(
        store: store,
        marketClient: offlineClient,
      );
      await ctrl.completeOnboarding(
        startingCapitalMinor: 25000000, // 250,000 kr.
        currency: PortfolioCurrency.dkk,
        horizon: InvestmentHorizon.longTerm,
      );
      expect(ctrl.portfolio.onboardingCompleted, isTrue);
      expect(ctrl.portfolio.cashMinor, 25000000);
      expect(ctrl.portfolio.horizon, InvestmentHorizon.longTerm);

      await ctrl.executeTrade(
        symbol: 'NOVO-B.CO',
        side: TradeSide.buy,
        shares: 10,
      );
      expect(ctrl.portfolio.positions['NOVO-B.CO']!.shares, 10.0);
      expect(ctrl.canUndoLastTrade, isTrue);

      await ctrl.undoLastTrade();
      expect(ctrl.portfolio.positions.containsKey('NOVO-B.CO'), isFalse);
      expect(ctrl.portfolio.cashMinor, 25000000);

      // Re-execute and verify persistence roundtrip into a fresh controller.
      await ctrl.executeTrade(
        symbol: 'AAPL',
        side: TradeSide.buy,
        shares: 5,
      );

      final restored = StokkoController(
        store: store,
        marketClient: offlineClient,
      );
      await restored.hydrate();
      expect(restored.portfolio.onboardingCompleted, isTrue);
      expect(restored.portfolio.positions['AAPL']!.shares, 5.0);
      expect(restored.portfolio.trades.length, 1);

      // 1-tap batch Wealth Optimizer execution + full Undo.
      final beforePlanCash = restored.portfolio.cashMinor;
      final executedCount = await restored.executeWealthPlan();
      expect(executedCount, greaterThan(0));
      expect(restored.portfolio.cashMinor, lessThan(beforePlanCash));
      expect(restored.projectedHorizonWealthMinor, greaterThan(0));

      await restored.undoLastTrade();
      expect(restored.portfolio.cashMinor, beforePlanCash);
    });
  });
}
