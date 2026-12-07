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

import '../helpers/ui_audit_harness.dart';

void main() {
  const profiles = <UiAuditProfile>[
    UiAuditProfile(
      id: 'phone_da_light_1x',
      locale: Locale('da'),
      brightness: Brightness.light,
      size: Size(390, 844),
      textScale: 1.0,
    ),
    UiAuditProfile(
      id: 'compact_en_dark_20x',
      locale: Locale('en'),
      brightness: Brightness.dark,
      size: Size(360, 800),
      textScale: 2.0,
    ),
  ];

  testWidgets(
    'Headless multi-profile UI & a11y audit emits zero findings across all 5 flows',
    (tester) async {
      final recorder = UiAuditRecorder();
      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final offlineClient = LiveMarketClient(httpClient: offlineHttp);
      final offlineIntel = MarketIntelligenceClient(httpClient: offlineHttp);

      for (final profile in profiles) {
        final themeMode =
            profile.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;

        // Flow 1: Onboarding
        final onboardingCtrl = StokkoController(
          store: InMemoryPortfolioStore(),
          marketClient: offlineClient,
          intelligenceClient: offlineIntel,
          initialLocale: profile.locale,
          initialThemeMode: themeMode,
        );
        await _auditAppScreen(
          tester,
          recorder: recorder,
          profile: profile,
          screenName: 'onboarding_wealth_setup',
          app: StokkoApp(controller: onboardingCtrl),
        );

        // Prepare seeded active portfolio with a holding + trade for Tabs 1-4.
        final activeCtrl = StokkoController(
          store: InMemoryPortfolioStore(),
          marketClient: offlineClient,
          intelligenceClient: offlineIntel,
          initialLocale: profile.locale,
          initialThemeMode: themeMode,
          initialPortfolio: PaperPortfolioState.initial(
            currency: PortfolioCurrency.dkk,
            startingCapitalMinor: 15000000,
            horizon: InvestmentHorizon.mediumTerm,
            onboardingCompleted: true,
          ),
        );
        await activeCtrl.executeTrade(
          symbol: 'NOVO-B.CO',
          side: TradeSide.buy,
          shares: 15,
        );

        final tabFlows = <(int, String)>[
          (0, 'portfolio_wealth_overview'),
          (1, 'live_market_quotes_and_search'),
          (2, 'horizon_signal_engine_and_optimizer'),
          (3, 'paper_trade_execution_and_settings'),
        ];

        for (final (tabIdx, flowName) in tabFlows) {
          await _auditAppScreen(
            tester,
            recorder: recorder,
            profile: profile,
            screenName: flowName,
            app: StokkoApp(
              controller: activeCtrl,
              initialTabIndex: tabIdx,
            ),
          );
        }
      }

      recorder.writeReport('build/ui_audit/audit_report.json');
      expect(
        recorder.findings,
        isEmpty,
        reason: recorder.findings.map((f) => '${f.profile}/${f.screen}: ${f.message}').join('\n'),
      );
    },
  );
}

Future<void> _auditAppScreen(
  WidgetTester tester, {
  required UiAuditRecorder recorder,
  required UiAuditProfile profile,
  required String screenName,
  required Widget app,
}) async {
  if (!recorder.profiles.contains(profile.id)) {
    recorder.profiles.add(profile.id);
  }
  tester.view.physicalSize = profile.size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final errors = <FlutterErrorDetails>[];
  final previousHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details);
  };

  try {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: profile.size,
          textScaler: TextScaler.linear(profile.textScale),
        ),
        child: app,
      ),
    );
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = previousHandler;
  }

  for (final err in errors) {
    final text = err.exceptionAsString();
    recorder.findings.add(
      UiAuditFinding(
        category: text.contains('overflowed') ? 'overflow' : 'crash',
        screen: screenName,
        profile: profile.id,
        message: text.split('\n').first,
      ),
    );
  }

  for (final finder in <Finder>[
    find.byType(ElevatedButton),
    find.byType(FilledButton),
    find.byType(IconButton),
  ]) {
    for (final element in finder.evaluate()) {
      final box = element.renderObject;
      if (box is RenderBox && box.hasSize) {
        if (box.size.width < 44.0 || box.size.height < 44.0) {
          recorder.findings.add(
            UiAuditFinding(
              category: 'touch_target',
              screen: screenName,
              profile: profile.id,
              message:
                  '${element.widget.runtimeType} is ${box.size.width.toStringAsFixed(0)}x${box.size.height.toStringAsFixed(0)}dp (< 44dp)',
            ),
          );
        }
      }
    }
  }
}
