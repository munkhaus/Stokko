import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/app/stokko_app.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  group('AiAssistantTuning & AiAssistantDiagnostics domain invariants', () {
    test('default tuning leaves base InvestmentProfileConfig untouched', () {
      final base =
          InvestmentProfileConfig.forStatic(InvestmentProfileType.balanced);
      final applied = AiAssistantTuning.defaults.applyTo(base);
      expect(applied.minCashReservePct, base.minCashReservePct);
      expect(applied.maxSinglePositionPct, base.maxSinglePositionPct);
      expect(applied.minBuyScoreThreshold, base.minBuyScoreThreshold);
    });

    test('dialing risk and tempo scales parameters monotonically and caps max stock <= 25%', () {
      final base =
          InvestmentProfileConfig.forStatic(InvestmentProfileType.balanced);
      const cautious = AiAssistantTuning(riskLevel: 1, activityTempo: 1);
      const bold = AiAssistantTuning(riskLevel: 5, activityTempo: 5);

      final cautiousCfg = cautious.applyTo(base);
      final boldCfg = bold.applyTo(base);

      expect(cautiousCfg.minCashReservePct, greaterThan(boldCfg.minCashReservePct));
      expect(boldCfg.maxSinglePositionPct, lessThanOrEqualTo(25.0));
      expect(boldCfg.maxSinglePositionPct, greaterThan(cautiousCfg.maxSinglePositionPct));
      expect(boldCfg.minBuyScoreThreshold, lessThan(cautiousCfg.minBuyScoreThreshold));
    });

    test('JSON roundtrip preserves all custom tuning fields and safety net guardrails attach on buy', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final novo = quotes['NOVO-B.CO']!;
      final eval = QuantitativeSignalEngine.evaluate(
        novo,
        InvestmentHorizon.mediumTerm,
      );

      const customTuning = AiAssistantTuning(
        riskLevel: 4,
        activityTempo: 4,
        customCashBufferPct: 15.0,
        customMaxPositionPct: 20.0,
        safetyNet: AiSafetyNetPreset.standard,
        onlyOpenMarkets: true,
      );
      final initial = PaperPortfolioState.initial(
        startingCapitalMinor: 10000000,
        tuning: customTuning,
        onboardingCompleted: true,
      );

      final restored = PaperPortfolioState.fromJson(initial.toJson());
      expect(restored.tuning.riskLevel, 4);
      expect(restored.tuning.activityTempo, 4);
      expect(restored.tuning.customCashBufferPct, 15.0);
      expect(restored.tuning.customMaxPositionPct, 20.0);
      expect(restored.tuning.safetyNet, AiSafetyNetPreset.standard);
      expect(restored.tuning.onlyOpenMarkets, isTrue);

      final afterBuy = PaperTradingEngine.executeOrder(
        state: restored,
        quote: novo,
        side: TradeSide.buy,
        shares: 10,
        fx: fx,
        allQuotes: quotes,
        assessment: eval,
        nowUtc: DateTime.utc(2026, 12, 10, 12, 0),
      );
      final pos = afterBuy.positions['NOVO-B.CO']!;
      expect(pos.hasGuardrails, isTrue);
      expect(pos.stopLossBaseMinor, isNotNull);
      expect(pos.takeProfitBaseMinor, isNotNull);
      expect(pos.takeProfitBaseMinor!, greaterThan(pos.stopLossBaseMinor!));
    });

    test('diagnoses paused ideas, cash buffer hold, and closed weekend exchanges accurately', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final baseCfg =
          InvestmentProfileConfig.forStatic(InvestmentProfileType.balanced);
      final assessments = <String, StockSignalAssessment>{
        for (final q in quotes.values)
          q.symbol: QuantitativeSignalEngine.evaluate(
            q,
            InvestmentHorizon.mediumTerm,
            profileConfig: baseCfg,
          ),
      };

      // 1. Default state: Autopilot off with suggestions ready -> pausedWithSuggestions
      final pausedState = PaperPortfolioState.initial(
        startingCapitalMinor: 15000000,
        onboardingCompleted: true,
      );
      final plan = PaperTradingEngine.buildWealthPlan(
        state: pausedState,
        quotes: quotes,
        assessments: assessments,
        fx: fx,
        profileConfig: baseCfg,
      );
      final pausedSnap = AiAssistantDiagnostics.evaluate(
        state: pausedState,
        quotes: quotes,
        assessments: assessments,
        wealthPlan: plan,
        effectiveConfig: baseCfg,
        fx: fx,
        isBusy: false,
      );
      expect(pausedSnap.kind, AiAssistantStateKind.pausedWithSuggestions);
      expect(pausedSnap.suggestionCount, greaterThan(0));

      // 2. High cash buffer (50%) with only ~40% cash left after buying stocks
      //    and no pending plan -> cashBufferProtecting (no new buys allowed).
      const highBufferTuning = AiAssistantTuning(customCashBufferPct: 50.0);
      final novo = quotes['NOVO-B.CO']!;
      final novoBase =
          fx.convertMinor(novo.priceMinor, novo.currency, pausedState.baseCurrency);
      final sharesFor60Pct =
          (pausedState.cashMinor * 0.6 / novoBase).floorToDouble();
      final invested = PaperTradingEngine.executeOrder(
        state: pausedState,
        quote: novo,
        side: TradeSide.buy,
        shares: sharesFor60Pct,
        fx: fx,
        allQuotes: quotes,
        assessment: assessments['NOVO-B.CO']!,
        nowUtc: DateTime.utc(2026, 12, 10, 12, 0),
      );
      final lowCashState = invested.copyWith(tuning: highBufferTuning);
      final highBufferCfg = highBufferTuning.applyTo(baseCfg);
      final bufferSnap = AiAssistantDiagnostics.evaluate(
        state: lowCashState,
        quotes: quotes,
        assessments: assessments,
        wealthPlan: const [],
        effectiveConfig: highBufferCfg,
        fx: fx,
        isBusy: false,
      );
      expect(bufferSnap.kind, AiAssistantStateKind.cashBufferProtecting);

      // 3. Only open markets enabled on a Saturday -> marketsClosedWaiting
      final saturdayUtc = DateTime.utc(2026, 12, 12, 19, 0); // Saturday
      const openOnlyTuning = AiAssistantTuning(onlyOpenMarkets: true);
      final saturdayState = pausedState.copyWith(tuning: openOnlyTuning);
      final saturdayPlan = PaperTradingEngine.buildWealthPlan(
        state: saturdayState,
        quotes: quotes,
        assessments: assessments,
        fx: fx,
        profileConfig: baseCfg,
        nowUtc: saturdayUtc,
      );
      expect(saturdayPlan, isEmpty);
      final saturdaySnap = AiAssistantDiagnostics.evaluate(
        state: saturdayState,
        quotes: quotes,
        assessments: assessments,
        wealthPlan: saturdayPlan,
        effectiveConfig: baseCfg,
        fx: fx,
        isBusy: false,
        nowUtc: saturdayUtc,
      );
      expect(saturdaySnap.kind, AiAssistantStateKind.marketsClosedWaiting);
      expect(saturdaySnap.allExchangesClosed, isTrue);
    });
  });

  testWidgets('Consumer home screen supports 1-tap risk dial, autopilot toggle, and Airbnb tuner sheet', (tester) async {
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
        startingCapitalMinor: 15000000,
        onboardingCompleted: true,
      ),
    );

    await tester.pumpWidget(StokkoApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('consumer_ai_assistant_card')), findsOneWidget);
    expect(find.byKey(const Key('home_ai_diagnosis_box')), findsOneWidget);

    // 1. Before Autopilot: manual Run AI ideas CTA is visible
    expect(controller.isAiAutoTradeEnabled, isFalse);
    expect(find.byKey(const Key('home_execute_ai_ideas_button')), findsOneWidget);

    // Toggle Autopilot right on the home screen -> executes immediately & hides manual CTA
    await tester.tap(find.byKey(const Key('home_autopilot_toggle')));
    await tester.pumpAndSettle();
    expect(controller.isAiAutoTradeEnabled, isTrue);
    expect(controller.wealthPlan, isEmpty);
    expect(find.byKey(const Key('home_execute_ai_ideas_button')), findsNothing);

    // 2. Dial risk appetite up to 5 with 1 tap on the quick risk bar -> auto-executes & keeps CTA hidden
    await tester.ensureVisible(find.byKey(const Key('quick_risk_level_5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_risk_level_5')));
    await tester.pumpAndSettle();
    expect(controller.portfolio.tuning.riskLevel, 5);
    expect(controller.wealthPlan, isEmpty);
    expect(find.byKey(const Key('home_execute_ai_ideas_button')), findsNothing);

    // 3. Open Airbnb-style AI Tuner sheet, reset to defaults, and save
    await tester.tap(find.byKey(const Key('home_tune_ai_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai_assistant_tuner_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('ai_tuner_reset_button')));
    await tester.pumpAndSettle();
    final applyBtn = find.byKey(const Key('ai_tuner_apply_button'));
    expect(applyBtn, findsOneWidget);
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ai_assistant_tuner_sheet')), findsNothing);
    expect(controller.portfolio.tuning.riskLevel, 3);
  });
}
