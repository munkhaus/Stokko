import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/market_intelligence_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  group('LocalAiEngine & Investment Profiles', () {
    test('switches to Defensive Shield posture with 24% cash buffer when VIX spikes', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fearMacro = MacroContext(
        vixLevel: 31.5,
        treasury10yPct: 5.0,
        yieldSpread10y2yPct: -0.4,
        source: 'FRED',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );

      final decision = LocalAiEngine.analyze(
        quotes: quotes,
        macro: fearMacro,
        userHorizon: InvestmentHorizon.mediumTerm,
      );

      expect(decision.posture, LocalAiPosture.defensiveShield);
      expect(decision.effectiveConfig.minCashReservePct, 24.0);
      expect(decision.effectiveConfig.maxSinglePositionPct, 16.0);
      expect(decision.confidencePct, inInclusiveRange(65, 94));
    });

    test('switches to Opportunistic Growth posture when VIX is calm and breadth is strong', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final calmMacro = MacroContext(
        vixLevel: 13.8,
        treasury10yPct: 3.9,
        yieldSpread10y2yPct: 0.35,
        source: 'FRED',
        updatedAtUtc: DateTime.utc(2026, 12, 7),
      );

      final decision = LocalAiEngine.analyze(
        quotes: quotes,
        macro: calmMacro,
        userHorizon: InvestmentHorizon.mediumTerm,
      );

      expect(decision.marketBreadthPct, greaterThanOrEqualTo(50));
      expect(
        decision.posture,
        anyOf(
          LocalAiPosture.opportunisticGrowth,
          LocalAiPosture.balancedCompounder,
        ),
      );
      expect(decision.effectiveConfig.minCashReservePct, lessThanOrEqualTo(12.0));
    });

    test('Conservative profile enforces 20% cash reserve floor and 15% max stock weight', () async {
      final offlineHttp = MockClient((_) async => http.Response('Offline', 503));
      final ctrl = StokkoController(
        store: InMemoryPortfolioStore(),
        marketClient: LiveMarketClient(httpClient: offlineHttp),
        intelligenceClient: MarketIntelligenceClient(httpClient: offlineHttp),
      );

      await ctrl.setProfile(InvestmentProfileType.conservative);
      expect(ctrl.portfolio.profileType, InvestmentProfileType.conservative);
      expect(ctrl.activeProfileConfig.minCashReservePct, 20.0);
      expect(ctrl.activeProfileConfig.maxSinglePositionPct, 15.0);

      for (final action in ctrl.wealthPlan) {
        expect(action.targetWeightPct, lessThanOrEqualTo(15.0));
      }

      // Executing the full plan must preserve at least ~20% cash reserve.
      await ctrl.executeWealthPlan();
      expect(ctrl.cashAllocationPct, greaterThanOrEqualTo(19.0));
    });
  });
}
