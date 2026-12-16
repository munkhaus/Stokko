import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

Future<void> _loadRealFonts() async {
  const fontDir = '/opt/flutter/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final name in <String>[
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]) {
    final f = File('$fontDir/$name');
    if (f.existsSync()) {
      final bytes = f.readAsBytesSync();
      roboto.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
  }
  await roboto.load();

  final iconsFile = File('$fontDir/MaterialIcons-Regular.otf');
  if (iconsFile.existsSync()) {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future<ByteData>.value(ByteData.sublistView(iconsFile.readAsBytesSync())),
    );
    await icons.load();
  }
}

Future<void> _captureBoundary(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String outPath,
) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(outPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('Render real-font visual UI simulation screenshots', (tester) async {
    await _loadRealFonts();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const outDir = 'build/ui_audit/screenshots';
    final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
    final marketClient = LiveMarketClient(httpClient: offlineHttp);
    final intelClient = MarketIntelligenceClient(httpClient: offlineHttp);

    // 1. Onboarding (DA, Light)
    final key1 = GlobalKey();
    final onboardingCtrl = StokkoController(
      store: InMemoryPortfolioStore(),
      marketClient: marketClient,
      intelligenceClient: intelClient,
      initialLocale: const Locale('da'),
      initialThemeMode: ThemeMode.light,
    );
    await tester.pumpWidget(
      RepaintBoundary(key: key1, child: StokkoApp(controller: onboardingCtrl)),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key1, '$outDir/01_onboarding_da_light.png');

    // Seed active portfolio with 2 positions for realistic screenshots
    final activeCtrl = StokkoController(
      store: InMemoryPortfolioStore(),
      marketClient: marketClient,
      intelligenceClient: intelClient,
      initialLocale: const Locale('da'),
      initialThemeMode: ThemeMode.light,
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
      shares: 35,
    );
    await activeCtrl.executeTrade(
      symbol: 'NVDA',
      side: TradeSide.buy,
      shares: 20,
    );

    // 2. Portfolio (DA, Light)
    final key2 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key2,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 0),
      ),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key2, '$outDir/02_portfolio_da_light.png');

    // 3. Market (DA, Light)
    final key3 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key3,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 2),
      ),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key3, '$outDir/03_market_da_light.png');

    // 4. Signals (DA, Light)
    final key4 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key4,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 3),
      ),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key4, '$outDir/04_signals_da_light.png');

    // 5. Stock Detail & Interactive Chart Sheet (DA, Light)
    final key5 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key5,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 2),
      ),
    );
    await tester.pumpAndSettle();
    final metaTile = find.byKey(const Key('market_tile_META'));
    final verticalScrollable = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      metaTile,
      300,
      scrollable: verticalScrollable,
    );
    await tester.tap(metaTile);
    await tester.pumpAndSettle();
    await _captureBoundary(
      tester,
      key5,
      '$outDir/05_stock_detail_da_light.png',
    );

    // 6. Portfolio (DA, Dark Mode)
    await activeCtrl.setThemeMode(ThemeMode.dark);
    final key6 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key6,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 0),
      ),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key6, '$outDir/06_portfolio_da_dark.png');

    // 7. Airbnb-style AI Assistant Tuner Sheet (DA, Light Mode)
    await activeCtrl.setThemeMode(ThemeMode.light);
    final key7 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key7,
        child: StokkoApp(controller: activeCtrl, initialTabIndex: 0),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_tune_ai_button')));
    await tester.pumpAndSettle();
    await _captureBoundary(tester, key7, '$outDir/07_ai_tuner_da_light.png');

    // 8. Trades Ledger with Visual 0-100 Score-vs-Requirement Sliders (DA, Light Mode)
    final key8 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key8,
        child: StokkoApp(
          key: const ValueKey<String>('shot_trades'),
          controller: activeCtrl,
          initialTabIndex: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _captureBoundary(
      tester,
      key8,
      '$outDir/08_trades_visual_sliders_da_light.png',
    );

    // 9. Interactive Trade Explanation Sheet ("Hvorfor denne handel?") (DA, Light Mode)
    final firstTrade = activeCtrl.portfolio.trades.first;
    await tester.tap(find.byKey(Key('trade_history_card_${firstTrade.id}')));
    await tester.pumpAndSettle();
    await _captureBoundary(
      tester,
      key8,
      '$outDir/09_trade_explanation_sheet_da_light.png',
    );

    // 10. Min Agent -> Trade Radar showing above-requirement & below-requirement sliders (DA, Light Mode)
    final key10 = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key10,
        child: StokkoApp(
          key: const ValueKey<String>('shot_agent_radar'),
          controller: activeCtrl,
          initialTabIndex: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final radarCard = find.byKey(const Key('agent_trade_radar_card'));
    final agentScroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      radarCard,
      280,
      scrollable: agentScroll,
    );
    await tester.pumpAndSettle();
    await _captureBoundary(
      tester,
      key10,
      '$outDir/10_agent_trade_radar_da_light.png',
    );
  });
}
