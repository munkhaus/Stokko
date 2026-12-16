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
import 'package:stokko/features/ai/ai_investor_screen.dart';
import 'package:stokko/shared/widgets/trade_explanation_visuals.dart';

void main() {
  StokkoController buildSeededController({
    Locale locale = const Locale('da'),
    ThemeMode themeMode = ThemeMode.light,
  }) {
    final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
    return StokkoController(
      store: InMemoryPortfolioStore(),
      marketClient: LiveMarketClient(httpClient: offlineHttp),
      intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
      initialLocale: locale,
      initialThemeMode: themeMode,
      initialPortfolio: PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 20000000,
        horizon: InvestmentHorizon.mediumTerm,
        onboardingCompleted: true,
      ),
    );
  }

  testWidgets(
    'Visual score-vs-requirement sliders explain executed trades, radar candidates (above & below bar), and tap-to-open breakdown sheet',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = buildSeededController();

      // Execute one AI plan suggestion (above requirement) and one manual buy on lowest-scoring stock (below requirement).
      if (controller.wealthPlan.isNotEmpty) {
        await controller.executeSingleSuggestion(controller.wealthPlan.first);
      }
      final lowestQuote = controller.quotesSortedByScore.last;
      await controller.executeTrade(
        symbol: lowestQuote.symbol,
        side: TradeSide.buy,
        shares: 2,
      );

      // 1. Tab 4 (Handler): Executed trades show visual score-vs-requirement sliders & open explanation sheet on tap.
      await tester.pumpWidget(
        StokkoApp(controller: controller, initialTabIndex: 4),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TradeScoreThresholdSlider), findsWidgets);
      expect(find.textContaining('Købskrav'), findsWidgets);

      final latestTrade = controller.portfolio.trades.first;
      await tester.tap(
        find.byKey(Key('trade_history_card_${latestTrade.id}')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trade_explanation_sheet')), findsOneWidget);
      expect(
        find.byKey(const Key('trade_sheet_hero_score_slider')),
        findsOneWidget,
      );
      expect(find.text('Hvorfor denne handel?'), findsOneWidget);
      expect(find.text('Faktor-sliders (0–100)'), findsOneWidget);

      // Tap "Åbn aktie & kursgraf" from inside the trade explanation sheet -> opens StockDetailSheet with full 0-100 slider.
      final sheetList = find.byKey(const Key('trade_explanation_sheet'));
      await tester.dragUntilVisible(
        find.byKey(const Key('trade_sheet_open_stock_button')),
        sheetList,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trade_sheet_open_stock_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('detail_score_threshold_slider')),
        findsOneWidget,
      );

      // Close StockDetailSheet
      Navigator.of(tester.element(find.byType(Scaffold).first)).pop();
      await tester.pumpAndSettle();

      // 2. Tab 1 (Min Agent -> Handels-radar): Shows visual 0-100 sliders for both above-bar and below-bar candidates.
      await tester.tap(find.byKey(const Key('nav_agent')));
      await tester.pumpAndSettle();

      final agentList = find.descendant(
        of: find.byType(AiInvestorScreen),
        matching: find.byType(ListView),
      );
      await tester.dragUntilVisible(
        find.byKey(const Key('agent_trade_radar_card')),
        agentList,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('agent_trade_radar_card')), findsOneWidget);
      expect(find.textContaining('under kravet'), findsWidgets);
    },
  );

  testWidgets(
    'Compact 360x800 Dark EN at 2.0x text scale & RTL renders visual trade sliders with zero overflow',
    (tester) async {
      const compactSize = Size(360, 800);
      tester.view.physicalSize = compactSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = buildSeededController(
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
      );
      await controller.executeTrade(
        symbol: 'NVDA',
        side: TradeSide.buy,
        shares: 5,
      );
      await controller.executeTrade(
        symbol: 'NVDA',
        side: TradeSide.sell,
        shares: 2,
      );

      for (final tabIndex in <int>[0, 1, 3, 4]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: compactSize,
              textScaler: TextScaler.linear(2.0),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: StokkoApp(
                key: ValueKey<int>(tabIndex),
                controller: controller,
                initialTabIndex: tabIndex,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'tabIndex=$tabIndex');
      }

      // Also open TradeExplanationSheet at 2.0x text scale on 360x800 Dark EN
      final trade = controller.portfolio.trades.first;
      final cardFinder = find.byKey(Key('trade_history_card_${trade.id}'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trade_explanation_sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
