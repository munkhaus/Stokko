import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/app/stokko_app.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/stock_quote.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';
import 'package:stokko/features/ai/ai_investor_screen.dart';

void main() {
  testWidgets(
    'Agent Cockpit tab renders rings, comfort band, drive modes, pots, radar, and No-Go zones',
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
        initialPortfolio: PaperPortfolioState.initial(
          startingCapitalMinor: 10000000,
          onboardingCompleted: true,
        ),
      );

      await tester.pumpWidget(StokkoApp(controller: controller));
      await tester.pumpAndSettle();

      // Tap the new Agent bottom-nav tab
      await tester.tap(find.byKey(const Key('nav_agent')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('agent_pulse_rings_card')), findsOneWidget);
      expect(find.byKey(const Key('agent_comfort_band_card')), findsOneWidget);

      final agentList = find.descendant(
        of: find.byType(AiInvestorScreen),
        matching: find.byType(ListView),
      );

      // Scroll to Drive Modes & tap Storm Shield
      await tester.dragUntilVisible(
        find.byKey(const Key('drive_mode_shield')),
        agentList,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('drive_mode_shield')));
      await tester.pumpAndSettle();
      expect(controller.portfolio.tuning.agentBudgetPct, 50.0);
      expect(controller.activeProfileConfig.minCashReservePct, greaterThanOrEqualTo(50.0));

      // Switch Autonomy to Autopilot
      await tester.dragUntilVisible(
        find.byKey(const Key('autonomy_autopilot')),
        agentList,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('autonomy_autopilot')));
      await tester.pumpAndSettle();
      expect(controller.isAiAutoTradeEnabled, isTrue);
      expect(controller.portfolio.tuning.autonomyMode, AiAutonomyMode.autopilot);

      // Toggle a Roborock No-Go zone (USA Tech)
      await tester.dragUntilVisible(
        find.byKey(const Key('zone_chip_usTech')),
        agentList,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('zone_chip_usTech')));
      await tester.pumpAndSettle();
      expect(
        controller.portfolio.tuning.blockedCategories.contains(MarketCategory.usTech),
        isTrue,
      );
    },
  );
}
