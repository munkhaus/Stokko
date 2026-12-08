import 'package:flutter_test/flutter_test.dart';
import 'package:stokko/core/domain/ai_learning_loop.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';

void main() {
  group('AiLearningLoop (On-Device Self-Correction)', () {
    test('boosts factors that predicted a winning trade and records adjustment', () {
      const initial = AiLearningState();
      final updated = AiLearningLoop.learnFromClosedTrade(
        state: initial,
        symbol: 'NVDA',
        realizedPnlBaseMinor: 80000, // +8% net win
        soldCostBasisBaseMinor: 1000000,
        entryFactorScores: const <String, int>{
          'trend': 88,
          'momentum': 82,
          'rsi': 35, // was bearish/cautious
        },
      );

      expect(updated.closedTradesLearned, 1);
      expect(updated.winningTrades, 1);
      expect(updated.consecutiveLosses, 0);
      expect(updated.multiplierFor('trend'), greaterThan(1.0));
      expect(updated.multiplierFor('momentum'), greaterThan(1.0));
      expect(updated.multiplierFor('rsi'), lessThan(1.0));
      expect(updated.lastAdjustmentDa, contains('NVDA'));
    });

    test('penalizes misleading bullish factors and rewards warning factors on a loss', () {
      const initial = AiLearningState();
      final updated = AiLearningLoop.learnFromClosedTrade(
        state: initial,
        symbol: 'META',
        realizedPnlBaseMinor: -70000, // -7% net loss
        soldCostBasisBaseMinor: 1000000,
        entryFactorScores: const <String, int>{
          'momentum': 90, // misled engine into buying
          'rsi': 20, // warned stock was overbought/risky
        },
      );

      expect(updated.multiplierFor('momentum'), lessThan(1.0));
      expect(updated.multiplierFor('rsi'), greaterThan(1.0));
      expect(updated.consecutiveLosses, 1);
      expect(updated.buyThresholdOffset, 0);
    });

    test('tightens buyThresholdOffset after 2+ consecutive losses and relaxes on win', () {
      var state = const AiLearningState();
      for (var i = 0; i < 3; i++) {
        state = AiLearningLoop.learnFromClosedTrade(
          state: state,
          symbol: 'LOSS$i',
          realizedPnlBaseMinor: -50000,
          soldCostBasisBaseMinor: 1000000,
          entryFactorScores: const <String, int>{'trend': 80},
        );
      }
      expect(state.consecutiveLosses, 3);
      expect(state.buyThresholdOffset, 4);

      // A winning trade resets streak and begins relaxing the buy bar.
      final recovered = AiLearningLoop.learnFromClosedTrade(
        state: state,
        symbol: 'WIN1',
        realizedPnlBaseMinor: 60000,
        soldCostBasisBaseMinor: 1000000,
        entryFactorScores: const <String, int>{'trend': 80},
      );
      expect(recovered.consecutiveLosses, 0);
      expect(recovered.buyThresholdOffset, 3);
    });

    test('clamps all multipliers within [0.65, 1.45] after 50 extreme trades and round-trips JSON', () {
      var state = const AiLearningState();
      for (var i = 0; i < 50; i++) {
        state = AiLearningLoop.learnFromClosedTrade(
          state: state,
          symbol: 'EXTREME$i',
          realizedPnlBaseMinor: 250000,
          soldCostBasisBaseMinor: 1000000,
          entryFactorScores: const <String, int>{'trend': 99, 'rsi': 1},
        );
      }

      expect(
        state.multiplierFor('trend'),
        inInclusiveRange(
          AiLearningState.minMultiplier,
          AiLearningState.maxMultiplier,
        ),
      );
      expect(
        state.multiplierFor('rsi'),
        inInclusiveRange(
          AiLearningState.minMultiplier,
          AiLearningState.maxMultiplier,
        ),
      );

      final portfolio = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        learningState: state,
      );
      final restored = PaperPortfolioState.fromJson(portfolio.toJson());
      expect(restored.learningState.closedTradesLearned, 50);
      expect(
        restored.learningState.multiplierFor('trend'),
        closeTo(state.multiplierFor('trend'), 0.001),
      );
    });
  });
}
