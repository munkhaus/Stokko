import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/live_market_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';
import 'package:test/test.dart';

void main() {
  group('Portable JSON Backup & Restore', () {
    test('exportBackupJson and importBackupJson roundtrip full portfolio, trades, and tuning', () async {
      final offlineClient = LiveMarketClient(
        httpClient: MockClient((_) async => http.Response('Offline', 503)),
      );
      final sourceStore = InMemoryPortfolioStore();
      final sourceCtrl = StokkoController(
        store: sourceStore,
        marketClient: offlineClient,
      );
      await sourceCtrl.completeOnboarding(
        startingCapitalMinor: 50000000,
        currency: PortfolioCurrency.dkk,
        horizon: InvestmentHorizon.shortTerm,
        profileType: InvestmentProfileType.offensiveTrader,
      );
      await sourceCtrl.applyDriveMode(AiDriveMode.activeHunt);
      await sourceCtrl.executeTrade(
        symbol: 'NOVO-B.CO',
        side: TradeSide.buy,
        shares: 25,
      );

      final exported = await sourceCtrl.exportBackupJson();
      expect(exported, contains('"NOVO-B.CO"'));
      expect(exported, contains('"startingCapitalMinor":50000000'));

      // Restore into a completely fresh controller/store.
      final targetStore = InMemoryPortfolioStore();
      final targetCtrl = StokkoController(
        store: targetStore,
        marketClient: offlineClient,
      );
      expect(targetCtrl.portfolio.positions, isEmpty);

      final ok = await targetCtrl.importBackupJson(exported);
      expect(ok, isTrue);
      expect(targetCtrl.portfolio.startingCapitalMinor, 50000000);
      expect(targetCtrl.portfolio.profileType, InvestmentProfileType.offensiveTrader);
      expect(targetCtrl.portfolio.positions['NOVO-B.CO']?.shares, 25.0);
      expect(targetCtrl.portfolio.trades.length, 1);

      // Verify persistence after restore.
      final rehydrated = StokkoController(
        store: targetStore,
        marketClient: offlineClient,
      );
      await rehydrated.hydrate();
      expect(rehydrated.portfolio.positions['NOVO-B.CO']?.shares, 25.0);
    });

    test('importBackupJson rejects malformed JSON without mutating state', () async {
      final store = InMemoryPortfolioStore();
      final ctrl = StokkoController(store: store);
      await ctrl.completeOnboarding(
        startingCapitalMinor: 25000000,
        currency: PortfolioCurrency.dkk,
        horizon: InvestmentHorizon.mediumTerm,
      );

      expect(await ctrl.importBackupJson('not json'), isFalse);
      expect(await ctrl.importBackupJson('{"foo":"bar"}'), isFalse);
      expect(ctrl.portfolio.startingCapitalMinor, 25000000);
    });

    test('restoreFromBackupFile restores saved store backup', () async {
      final store = InMemoryPortfolioStore();
      final ctrl = StokkoController(store: store);
      await ctrl.completeOnboarding(
        startingCapitalMinor: 30000000,
        currency: PortfolioCurrency.dkk,
        horizon: InvestmentHorizon.shortTerm,
      );
      await ctrl.exportBackupJson();

      await ctrl.resetPortfolio(newStartingCapitalMinor: 10000000);
      expect(ctrl.portfolio.startingCapitalMinor, 10000000);

      final restored = await ctrl.restoreFromBackupFile();
      expect(restored, isTrue);
      expect(ctrl.portfolio.startingCapitalMinor, 30000000);
    });
  });
}
