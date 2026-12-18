import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';
import 'package:stokko/features/trade/stock_detail_sheet.dart';
import 'package:stokko/features/trade/stock_price_chart_card.dart';
import 'package:stokko/l10n/app_localizations.dart';

void main() {
  group('1D intraday candles & StockPriceChartCard', () {
    test('fetchIntradayCandles parses Yahoo 5m 1d JSON and scales GBp pence to GBP', () async {
      final mockHttp = MockClient((req) async {
        expect(req.url.queryParameters['interval'], '5m');
        expect(req.url.queryParameters['range'], '1d');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'chart': <String, dynamic>{
              'result': <dynamic>[
                <String, dynamic>{
                  'meta': <String, dynamic>{'currency': 'GBp'},
                  'timestamp': <int>[1766048400, 1766048700, 1766049000],
                  'indicators': <String, dynamic>{
                    'quote': <dynamic>[
                      <String, dynamic>{
                        'open': <double>[11000, 11050, 11100],
                        'high': <double>[11080, 11120, 11150],
                        'low': <double>[10980, 11010, 11060],
                        'close': <double>[11050, 11100, 11140],
                        'volume': <int>[1200, 1500, 1800],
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
      final bars = await client.fetchIntradayCandles('AZN.L');
      expect(bars.length, 3);
      // 11050 GBp -> £110.50 -> 11050 minor pence in GBP
      expect(bars.first.closeMinor, 11050);
      expect(bars.last.highMinor, 11150);
      expect(bars.last.closeMinor, 11140);
    });

    test('ResolvedStockChartData uses intraday bars for 1D and falls back cleanly offline', () {
      final quote = StockQuote(
        symbol: 'NOVO-B.CO',
        name: 'Novo Nordisk B',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.nordic,
        priceMinor: 61500,
        previousCloseMinor: 60000,
        peRatio: 25,
        dividendYieldPct: 1.5,
        revenueGrowthPct: 18,
        history: List<PriceCandle>.generate(
          30,
          (i) => PriceCandle(
            dateUtc: DateTime.utc(2026, 11, 18).add(Duration(days: i)),
            openMinor: 50000 + i * 200,
            highMinor: 50500 + i * 200,
            lowMinor: 49500 + i * 200,
            closeMinor: 50200 + i * 200,
            volume: 10000,
          ),
        ),
        providerName: 'Yahoo Finance',
        freshness: DataFreshness.delayed15m,
        fetchedAtUtc: DateTime.utc(2026, 12, 18, 12, 0),
      );

      // Offline fallback (no intraday bars yet)
      final offline1d = ResolvedStockChartData.resolve(
        quote: quote,
        intradayBars: const <PriceCandle>[],
        rangeDays: 1,
      );
      expect(offline1d.isIntraday, isTrue);
      expect(offline1d.closes, <double>[600.0, 615.0]);
      expect(offline1d.rangeChangePct, closeTo(2.5, 0.01));

      // Live intraday bars
      final bars = <PriceCandle>[
        PriceCandle(
          dateUtc: DateTime.utc(2026, 12, 18, 8, 0),
          openMinor: 60100,
          highMinor: 60800,
          lowMinor: 59800,
          closeMinor: 60500,
          volume: 5000,
        ),
        PriceCandle(
          dateUtc: DateTime.utc(2026, 12, 18, 9, 0),
          openMinor: 60500,
          highMinor: 61900,
          lowMinor: 60400,
          closeMinor: 61500,
          volume: 7000,
        ),
      ];
      final live1d = ResolvedStockChartData.resolve(
        quote: quote,
        intradayBars: bars,
        rangeDays: 1,
        symbolTrades: <TradeRecord>[
          TradeRecord(
            id: 'tr_b1',
            timestampUtc: DateTime.utc(2026, 12, 18, 8, 5),
            symbol: 'NOVO-B.CO',
            side: TradeSide.buy,
            shares: 10,
            executionPriceNativeMinor: 60500,
            nativeCurrency: PortfolioCurrency.dkk,
            baseCurrency: PortfolioCurrency.dkk,
            grossBaseMinor: 605000,
            feeBaseMinor: 2500,
            netBaseMinor: 607500,
            realizedPnlBaseMinor: 0,
            horizonAtTrade: InvestmentHorizon.shortTerm,
            signalScoreAtTrade: 75,
          ),
          TradeRecord(
            id: 'tr_s1',
            timestampUtc: DateTime.utc(2026, 12, 18, 9, 2),
            symbol: 'NOVO-B.CO',
            side: TradeSide.sell,
            shares: 5,
            executionPriceNativeMinor: 61500,
            nativeCurrency: PortfolioCurrency.dkk,
            baseCurrency: PortfolioCurrency.dkk,
            grossBaseMinor: 307500,
            feeBaseMinor: 2500,
            netBaseMinor: 305000,
            realizedPnlBaseMinor: 2500,
            horizonAtTrade: InvestmentHorizon.shortTerm,
            signalScoreAtTrade: 40,
          ),
        ],
      );
      expect(live1d.rangeLowMinor, 59800);
      expect(live1d.rangeHighMinor, 61900);
      expect(live1d.buyMarkerCount, 1);
      expect(live1d.sellMarkerCount, 1);
      expect(live1d.tradeMarkers.length, 2);
      expect(live1d.scrubbedTimeLabel(0, isDa: true), contains('I dag kl.'));
    });

    testWidgets('StockDetailSheet defaults to 1D intraday view and switches cleanly to 1W/1M/3M', (tester) async {
      final mockHttp = MockClient((req) async {
        if (req.url.queryParameters['interval'] == '5m') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'chart': <String, dynamic>{
                'result': <dynamic>[
                  <String, dynamic>{
                    'meta': <String, dynamic>{'currency': 'DKK'},
                    'timestamp': <int>[1766048400, 1766048700, 1766049000],
                    'indicators': <String, dynamic>{
                      'quote': <dynamic>[
                        <String, dynamic>{
                          'open': <double>[580, 583, 586],
                          'high': <double>[585, 588, 592],
                          'low': <double>[578, 581, 584],
                          'close': <double>[583, 586, 590],
                          'volume': <int>[100, 200, 300],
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
        return http.Response('Offline', 503);
      });

      final controller = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: mockHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: mockHttp),
        initialLocale: const Locale('da'),
        initialPortfolio: PaperPortfolioState.initial(
          currency: PortfolioCurrency.dkk,
          startingCapitalMinor: 50000000,
          horizon: InvestmentHorizon.shortTerm,
          onboardingCompleted: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('da'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StockDetailSheet(
              controller: controller,
              symbol: 'NOVO-B.CO',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1D (I dag) is selected by default and displays today's low/high/prev close
      final chip1d = tester.widget<ChoiceChip>(
        find.byKey(const Key('chart_range_1d')),
      );
      expect(chip1d.selected, isTrue);
      expect(find.textContaining('Dagens lav'), findsOneWidget);
      expect(find.textContaining('Dagens høj'), findsOneWidget);
      expect(find.textContaining('Luk i går'), findsOneWidget);

      // Switching to 1W hides "Luk i går" and shows range Lav/Høj
      await tester.tap(find.byKey(const Key('chart_range_1w')));
      await tester.pumpAndSettle();
      final chip1w = tester.widget<ChoiceChip>(
        find.byKey(const Key('chart_range_1w')),
      );
      expect(chip1w.selected, isTrue);
      expect(find.textContaining('Luk i går'), findsNothing);
    });
  });
}
