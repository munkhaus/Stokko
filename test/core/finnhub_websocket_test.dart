import 'package:flutter_test/flutter_test.dart';
import 'package:stokko/core/data/local_portfolio_store.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/investment_profile.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';
import 'package:stokko/core/services/finnhub_websocket_client.dart';
import 'package:stokko/core/services/stokko_controller.dart';

void main() {
  group('FinnhubWebSocketClient & Second-by-Second AI Decisions', () {
    test('parseTradeMessage parses multi-trade frames and deduplicates by symbol', () {
      const frame =
          '{"type":"trade","data":['
          '{"s":"NVDA","p":141.10,"t":1733660001000,"v":100},'
          '{"s":"NVDA","p":141.45,"t":1733660002000,"v":250},'
          '{"s":"AAPL","p":232.80,"t":1733660002000,"v":50}'
          ']}';
      final ticks = FinnhubWebSocketClient.parseTradeMessage(frame);
      expect(ticks, hasLength(2));
      final nvda = ticks.firstWhere((t) => t.symbol == 'NVDA');
      expect(nvda.price, 141.45);
      expect(nvda.volume, 250);
    });

    test('parseTradeMessage ignores ping frames and malformed JSON safely', () {
      expect(
        FinnhubWebSocketClient.parseTradeMessage('{"type":"ping"}'),
        isEmpty,
      );
      expect(
        FinnhubWebSocketClient.parseTradeMessage('not-json'),
        isEmpty,
      );
    });

    test('handleRealtimeTicks updates quote price immediately and triggers auto Stop-Loss', () async {
      final controller = StokkoController(
        store: InMemoryPortfolioStore(),
        initialPortfolio: PaperPortfolioState.initial(
          currency: PortfolioCurrency.dkk,
          startingCapitalMinor: 10000000,
          horizon: InvestmentHorizon.shortTerm,
          profileType: InvestmentProfileType.dayTrading,
          onboardingCompleted: true,
        ),
      );

      // Buy NVDA in Day Trading mode (auto-attaches -2% SL / +4% TP).
      await controller.executeTrade(
        symbol: 'NVDA',
        side: TradeSide.buy,
        shares: 2,
      );
      final pos = controller.portfolio.positions['NVDA']!;
      expect(pos.stopLossBaseMinor, isNotNull);

      final origPriceMajor = controller.quotes['NVDA']!.priceMinor / 100.0;
      // Simulate a sharp -4% live tick -> must trigger Stop-Loss immediately!
      final crashPrice = origPriceMajor * 0.96;
      await controller.handleRealtimeTicks(
        <FinnhubTradeTick>[
          FinnhubTradeTick(
            symbol: 'NVDA',
            price: crashPrice,
            timestampMs: DateTime.utc(2026, 6, 16, 15, 5).millisecondsSinceEpoch,
            volume: 1200,
          ),
        ],
        nowUtc: DateTime.utc(2026, 6, 16, 15, 5),
      );

      expect(controller.realtimeTickCount, 1);
      expect(controller.portfolio.positions.containsKey('NVDA'), isFalse);
      expect(controller.portfolio.trades.first.side, TradeSide.sell);
      expect(controller.portfolio.trades.first.executedByAi, isTrue);
      controller.dispose();
    });
  });
}
