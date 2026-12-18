import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/app/stokko_app.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';
import 'package:stokko/features/trades/trade_time_format.dart';

TradeRecord _makeTrade({
  required String id,
  required DateTime timestampUtc,
  required String symbol,
  required TradeSide side,
}) {
  return TradeRecord(
    id: id,
    timestampUtc: timestampUtc,
    symbol: symbol,
    side: side,
    shares: 10,
    executionPriceNativeMinor: 50000,
    nativeCurrency: PortfolioCurrency.dkk,
    baseCurrency: PortfolioCurrency.dkk,
    grossBaseMinor: 500000,
    feeBaseMinor: 2500,
    netBaseMinor: side == TradeSide.buy ? 502500 : 497500,
    realizedPnlBaseMinor: side == TradeSide.sell ? 12500 : 0,
    horizonAtTrade: InvestmentHorizon.shortTerm,
    signalScoreAtTrade: 72,
    executedByAi: true,
  );
}

void main() {
  group('TradeTimeFormat', () {
    final now = DateTime(2026, 12, 18, 13, 30);

    test('formats day headers in Danish and English', () {
      expect(
        TradeTimeFormat.formatDayHeader(now, nowLocal: now, isDa: true),
        'I dag · 18. dec',
      );
      expect(
        TradeTimeFormat.formatDayHeader(
          DateTime(2026, 12, 17, 10, 0),
          nowLocal: now,
          isDa: true,
        ),
        'I går · 17. dec',
      );
      expect(
        TradeTimeFormat.formatDayHeader(
          DateTime(2026, 12, 14, 10, 0),
          nowLocal: now,
          isDa: true,
        ),
        'Man · 14. dec',
      );
      expect(
        TradeTimeFormat.formatDayHeader(
          DateTime(2025, 11, 3, 10, 0),
          nowLocal: now,
          isDa: false,
        ),
        '3 Nov 2025',
      );
    });

    test('formats trade timestamps with relative age for today and date for earlier days', () {
      expect(
        TradeTimeFormat.formatTradeTimestamp(
          DateTime(2026, 12, 18, 13, 30),
          nowLocal: now,
          isDa: true,
        ),
        'kl. 13:30 · lige nu',
      );
      expect(
        TradeTimeFormat.formatTradeTimestamp(
          DateTime(2026, 12, 18, 13, 15),
          nowLocal: now,
          isDa: true,
        ),
        'kl. 13:15 · for 15 min siden',
      );
      expect(
        TradeTimeFormat.formatTradeTimestamp(
          DateTime(2026, 12, 18, 10, 5),
          nowLocal: now,
          isDa: true,
        ),
        'kl. 10:05 · for 3t siden',
      );
      expect(
        TradeTimeFormat.formatTradeTimestamp(
          DateTime(2026, 12, 17, 14, 5),
          nowLocal: now,
          isDa: true,
        ),
        'I går · kl. 14:05',
      );
      expect(
        TradeTimeFormat.formatTradeTimestamp(
          DateTime(2026, 12, 15, 9, 42),
          nowLocal: now,
          isDa: false,
        ),
        '15 Dec · 09:42',
      );
    });

    test('groups consecutive trades by local day with buy/sell counts', () {
      final trades = <TradeRecord>[
        _makeTrade(
          id: 't1',
          timestampUtc: DateTime(2026, 12, 18, 12, 0).toUtc(),
          symbol: 'NOVO-B.CO',
          side: TradeSide.buy,
        ),
        _makeTrade(
          id: 't2',
          timestampUtc: DateTime(2026, 12, 18, 9, 30).toUtc(),
          symbol: 'DSV.CO',
          side: TradeSide.sell,
        ),
        _makeTrade(
          id: 't3',
          timestampUtc: DateTime(2026, 12, 17, 15, 10).toUtc(),
          symbol: 'MC.PA',
          side: TradeSide.buy,
        ),
      ];
      final groups = TradeTimeFormat.groupTradesByLocalDay(trades);
      expect(groups.length, 2);
      expect(groups[0].dayKey, '2026-12-18');
      expect(groups[0].buyCount, 1);
      expect(groups[0].sellCount, 1);
      expect(groups[1].dayKey, '2026-12-17');
      expect(groups[1].buyCount, 1);
      expect(groups[1].sellCount, 0);
      expect(
        TradeTimeFormat.formatDaySummary(
          buyCount: groups[0].buyCount,
          sellCount: groups[0].sellCount,
          isDa: true,
        ),
        '1 køb · 1 salg',
      );
    });
  });

  testWidgets(
    'Handler screen shows day headers, trade timestamps, and buy/sell filters',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final nowLocal = DateTime.now();
      final yesterdayLocal = nowLocal.subtract(const Duration(days: 1));
      final trades = <TradeRecord>[
        _makeTrade(
          id: 'buy_today',
          timestampUtc: nowLocal.subtract(const Duration(minutes: 10)).toUtc(),
          symbol: 'NOVO-B.CO',
          side: TradeSide.buy,
        ),
        _makeTrade(
          id: 'sell_yesterday',
          timestampUtc: yesterdayLocal.toUtc(),
          symbol: 'DSV.CO',
          side: TradeSide.sell,
        ),
      ];

      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final basePortfolio = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 50000000,
        horizon: InvestmentHorizon.shortTerm,
        onboardingCompleted: true,
      ).copyWith(trades: trades);

      final controller = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
        initialLocale: const Locale('da'),
        initialPortfolio: basePortfolio,
      );

      await tester.pumpWidget(
        StokkoApp(controller: controller, initialTabIndex: 4),
      );
      await tester.pumpAndSettle();

      // Both day headers and both timestamps are visible
      expect(
        find.byKey(Key('trade_day_header_${TradeTimeFormat.dayKey(nowLocal)}')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          Key('trade_day_header_${TradeTimeFormat.dayKey(yesterdayLocal)}'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('trade_timestamp_buy_today')), findsOneWidget);
      expect(
        find.byKey(const Key('trade_timestamp_sell_yesterday')),
        findsOneWidget,
      );
      expect(find.textContaining('I dag'), findsWidgets);
      expect(find.textContaining('I går'), findsWidgets);

      // Filter to Sells only -> hides buy_today, keeps sell_yesterday
      await tester.tap(find.byKey(const Key('trade_filter_sell')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trade_history_card_buy_today')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('trade_history_card_sell_yesterday')),
        findsOneWidget,
      );

      // Filter to Buys only -> shows buy_today, hides sell_yesterday
      await tester.tap(find.byKey(const Key('trade_filter_buy')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trade_history_card_buy_today')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('trade_history_card_sell_yesterday')),
        findsNothing,
      );

      // Filter back to All
      await tester.tap(find.byKey(const Key('trade_filter_all')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trade_history_card_buy_today')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('trade_history_card_sell_yesterday')),
        findsOneWidget,
      );

      // Filter by time window: 1T (lastHour) shows only the trade from 10 minutes ago
      await tester.tap(find.byKey(const Key('trade_window_lastHour')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trade_history_card_buy_today')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('trade_history_card_sell_yesterday')),
        findsNothing,
      );

      // Filter by time window: Yesterday shows only yesterday's sell
      await tester.ensureVisible(
        find.byKey(const Key('trade_window_yesterday')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trade_window_yesterday')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('trade_history_card_buy_today')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('trade_history_card_sell_yesterday')),
        findsOneWidget,
      );
    },
  );

  test('recency tiers and relative badges handle 1 hour ago, yesterday, and 1W', () {
    final now = DateTime(2026, 12, 18, 14, 0);
    expect(
      TradeTimeFormat.recencyTierOf(
        DateTime(2026, 12, 18, 13, 55),
        nowLocal: now,
      ),
      TradeRecencyTier.justNow,
    );
    expect(
      TradeTimeFormat.recencyTierOf(
        DateTime(2026, 12, 18, 13, 25),
        nowLocal: now,
      ),
      TradeRecencyTier.lastHour,
    );
    expect(
      TradeTimeFormat.formatRelativeBadge(
        DateTime(2026, 12, 18, 13, 0),
        nowLocal: now,
        isDa: true,
      ),
      '1 time siden',
    );
    expect(
      TradeTimeFormat.recencyTierOf(
        DateTime(2026, 12, 17, 11, 0),
        nowLocal: now,
      ),
      TradeRecencyTier.yesterday,
    );
    expect(
      TradeTimeFormat.recencyTierOf(
        DateTime(2026, 12, 15, 11, 0),
        nowLocal: now,
      ),
      TradeRecencyTier.thisWeek,
    );
  });
}
