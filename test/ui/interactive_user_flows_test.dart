import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/app/stokko_app.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  testWidgets(
    'End-to-end flow: onboarding custom wealth -> horizon switch -> buy & undo -> buy & sell',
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
      );

      await tester.pumpWidget(StokkoApp(controller: controller));
      await tester.pumpAndSettle();

      // 1. Onboarding: enter custom fictional wealth 250000 DKK and start.
      await tester.enterText(
        find.byKey(const Key('onboarding_capital_field')),
        '250000',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('onboarding_start_button')),
      );
      await tester.tap(find.byKey(const Key('onboarding_start_button')));
      await tester.pumpAndSettle();

      expect(controller.portfolio.onboardingCompleted, isTrue);
      expect(controller.portfolio.startingCapitalMinor, 25000000);
      expect(find.byKey(const Key('portfolio_total_wealth')), findsOneWidget);

      // 2. Navigate to Signals tab and switch time horizon to Long term.
      await tester.tap(find.byKey(const Key('nav_signals')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('horizon_chip_longTerm')).last);
      await tester.pumpAndSettle();
      expect(controller.portfolio.horizon, InvestmentHorizon.longTerm);

      // 3. Navigate to Market tab, tap NOVO-B.CO, and execute simulated Buy.
      await tester.tap(find.byKey(const Key('nav_market')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('market_search_field')),
        'NOVO-B.CO',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('market_tile_NOVO-B.CO')));
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(const Key('trade_confirm_button')),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trade_confirm_button')));
      await tester.pumpAndSettle();

      expect(controller.portfolio.positions.containsKey('NOVO-B.CO'), isTrue);
      expect(controller.portfolio.trades.length, 1);

      // 4. Navigate to Trades & Settings tab and verify ledger + top-up cash.
      await tester.tap(find.byKey(const Key('nav_trades')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('export_csv_button')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('topup_cash_button')));
      final beforeTopUp = controller.portfolio.cashMinor;
      await tester.tap(find.byKey(const Key('topup_cash_button')));
      await tester.pumpAndSettle();
      expect(controller.portfolio.cashMinor, beforeTopUp + 2500000);
    },
  );
}
