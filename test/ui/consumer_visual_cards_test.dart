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
import 'package:stokko/features/home/widgets/consumer_visual_cards.dart';
import 'package:stokko/shared/widgets/trade_receipt_card.dart';

void main() {
  test('TradeReceiptCard.formatDurationCompact formats minutes, hours, and days', () {
    expect(
      TradeReceiptCard.formatDurationCompact(const Duration(seconds: 30), isDa: true),
      'Lige nu',
    );
    expect(
      TradeReceiptCard.formatDurationCompact(const Duration(minutes: 25), isDa: true),
      '25 min',
    );
    expect(
      TradeReceiptCard.formatDurationCompact(const Duration(hours: 3, minutes: 15), isDa: true),
      '3t 15m',
    );
    expect(
      TradeReceiptCard.formatDurationCompact(const Duration(days: 2, hours: 4), isDa: true),
      '2d 4t',
    );
    expect(
      TradeReceiptCard.formatDurationCompact(const Duration(days: 2, hours: 4), isDa: false),
      '2d 4h',
    );
  });

  testWidgets(
    'Overblik shows animated wealth, Smart Market Brief, Oura Pulse Rings, and Stop-Loss/TP guardrail bars',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final controller = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
        initialLocale: const Locale('da'),
        initialPortfolio: PaperPortfolioState.initial(
          currency: PortfolioCurrency.dkk,
          startingCapitalMinor: 50000000,
          horizon: InvestmentHorizon.shortTerm,
          onboardingCompleted: true,
        ),
      );
      await controller.executeTrade(
        symbol: 'NOVO-B.CO',
        side: TradeSide.buy,
        shares: 20,
      );
      await controller.executeTrade(
        symbol: 'NVDA',
        side: TradeSide.buy,
        shares: 10,
      );

      final metrics = PortfolioPulseMetrics.compute(controller);
      expect(metrics.totalHoldingsCount, 2);
      expect(metrics.investedRatio, greaterThan(0));
      expect(metrics.diversificationScore, greaterThan(0));

      await tester.pumpWidget(
        StokkoApp(controller: controller, initialTabIndex: 0),
      );
      await tester.pumpAndSettle();

      // Animated rolling total wealth exists with exact key
      expect(find.byKey(const Key('portfolio_total_wealth')), findsOneWidget);

      // Scroll to verify Flighty Smart Market Brief, Oura Pulse Rings, and Position Guardrail Bar
      final listView = find.byType(ListView).first;
      await tester.dragUntilVisible(
        find.byKey(const Key('smart_market_brief_card')),
        listView,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('smart_market_brief_card')), findsOneWidget);

      await tester.dragUntilVisible(
        find.byKey(const Key('portfolio_pulse_rings_card')),
        listView,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('portfolio_pulse_rings_card')), findsOneWidget);
      expect(find.text('Portefølje-puls'), findsOneWidget);

      await tester.dragUntilVisible(
        find.byKey(const Key('position_guardrail_bar_NOVO-B.CO')),
        listView,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('position_guardrail_bar_NOVO-B.CO')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Trade detail sheet renders Strava-style TradeReceiptCard for closed sell trade',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final controller = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
        initialLocale: const Locale('da'),
        initialPortfolio: PaperPortfolioState.initial(
          currency: PortfolioCurrency.dkk,
          startingCapitalMinor: 50000000,
          horizon: InvestmentHorizon.shortTerm,
          onboardingCompleted: true,
        ),
      );
      await controller.executeTrade(
        symbol: 'NOVO-B.CO',
        side: TradeSide.buy,
        shares: 10,
      );
      await controller.executeTrade(
        symbol: 'NOVO-B.CO',
        side: TradeSide.sell,
        shares: 5,
      );

      await tester.pumpWidget(
        StokkoApp(controller: controller, initialTabIndex: 4),
      );
      await tester.pumpAndSettle();

      final sellTrade = controller.portfolio.trades.first;
      await tester.tap(find.byKey(Key('trade_history_card_${sellTrade.id}')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trade_receipt_hero_card')), findsOneWidget);
      expect(find.text('Handels-kvittering'), findsOneWidget);
      expect(find.text('Holdetid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
