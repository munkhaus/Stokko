/// Pure-Dart intelligent on-device learning loop (Contextual Bandit /
/// Multiplicative Factor Weighting + Loss-Streak Self-Correction).
///
/// Learns strictly on-device from the net realized P&L (after brokerage, FX,
/// and stamp duty fees) of every closed paper trade:
/// - Rewards factors that correctly predicted winners OR warned against losers.
/// - Penalizes factors that misled the engine into losing trades.
/// - Tightens the Buy score threshold automatically after consecutive losses.
/// - Clamps all multipliers to [0.65, 1.45] with decaying learning rate to
///   prevent overfitting on single outlier trades.
class AiLearningState {
  const AiLearningState({
    this.closedTradesLearned = 0,
    this.winningTrades = 0,
    this.consecutiveLosses = 0,
    this.buyThresholdOffset = 0,
    this.factorMultipliers = const <String, double>{},
    this.lastAdjustmentDa = '',
    this.lastAdjustmentEn = '',
  });

  static const double minMultiplier = 0.65;
  static const double maxMultiplier = 1.45;
  static const int maxThresholdTighten = 8;

  final int closedTradesLearned;
  final int winningTrades;
  final int consecutiveLosses;

  /// Self-correction offset added to the profile's minBuyScoreThreshold (0..+8).
  final int buyThresholdOffset;

  /// Learned factor weight multipliers keyed by factor id ('trend', 'rsi', etc.).
  final Map<String, double> factorMultipliers;

  final String lastAdjustmentDa;
  final String lastAdjustmentEn;

  double get winRatePct => closedTradesLearned > 0
      ? (winningTrades / closedTradesLearned) * 100.0
      : 0.0;

  double multiplierFor(String factorId) =>
      (factorMultipliers[factorId] ?? 1.0).clamp(minMultiplier, maxMultiplier);

  bool get hasLearned => closedTradesLearned > 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'closedTradesLearned': closedTradesLearned,
        'winningTrades': winningTrades,
        'consecutiveLosses': consecutiveLosses,
        'buyThresholdOffset': buyThresholdOffset,
        'factorMultipliers': factorMultipliers,
        if (lastAdjustmentDa.isNotEmpty) 'lastAdjustmentDa': lastAdjustmentDa,
        if (lastAdjustmentEn.isNotEmpty) 'lastAdjustmentEn': lastAdjustmentEn,
      };

  factory AiLearningState.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AiLearningState();
    final rawMults =
        json['factorMultipliers'] as Map<String, dynamic>? ?? const {};
    final mults = <String, double>{};
    for (final e in rawMults.entries) {
      final v = (e.value as num?)?.toDouble();
      if (v != null && v.isFinite) {
        mults[e.key] = v.clamp(minMultiplier, maxMultiplier);
      }
    }
    return AiLearningState(
      closedTradesLearned:
          (json['closedTradesLearned'] as num?)?.toInt() ?? 0,
      winningTrades: (json['winningTrades'] as num?)?.toInt() ?? 0,
      consecutiveLosses: (json['consecutiveLosses'] as num?)?.toInt() ?? 0,
      buyThresholdOffset:
          ((json['buyThresholdOffset'] as num?)?.toInt() ?? 0)
              .clamp(0, maxThresholdTighten),
      factorMultipliers: mults,
      lastAdjustmentDa: json['lastAdjustmentDa'] as String? ?? '',
      lastAdjustmentEn: json['lastAdjustmentEn'] as String? ?? '',
    );
  }
}

/// Deterministic on-device reinforcement & self-correction engine.
abstract final class AiLearningLoop {
  /// Updates [state] after a closed/partial Sell with exact net realized P&L
  /// (already net of kurtage, FX fees, and stamp duty).
  static AiLearningState learnFromClosedTrade({
    required AiLearningState state,
    required String symbol,
    required int realizedPnlBaseMinor,
    required int soldCostBasisBaseMinor,
    required Map<String, int> entryFactorScores,
  }) {
    if (soldCostBasisBaseMinor <= 0) return state;

    final returnPct = (realizedPnlBaseMinor / soldCostBasisBaseMinor) * 100.0;
    final isWin = realizedPnlBaseMinor > 0;
    final nextCount = state.closedTradesLearned + 1;
    final nextWins = state.winningTrades + (isWin ? 1 : 0);
    final nextConsecLosses = isWin ? 0 : (state.consecutiveLosses + 1);

    // Bounded reward signal in [-1.0, +1.0] (10% net move saturates reward).
    final reward = (returnPct / 10.0).clamp(-1.0, 1.0);
    // Decaying learning rate stabilizes weights as sample size grows.
    final lr = 0.12 / (1.0 + (state.closedTradesLearned * 0.06));

    final nextMults = Map<String, double>.from(state.factorMultipliers);
    String? strongestBoostId;
    var strongestBoostDelta = 0.0;
    String? strongestCutId;
    var strongestCutDelta = 0.0;

    for (final entry in entryFactorScores.entries) {
      final centeredSignal = ((entry.value - 50.0) / 50.0).clamp(-1.0, 1.0);
      final alignment = centeredSignal * reward;
      final current = nextMults[entry.key] ?? 1.0;
      final delta = lr * alignment;
      final updated = (current + delta)
          .clamp(AiLearningState.minMultiplier, AiLearningState.maxMultiplier);
      final rounded = double.parse(updated.toStringAsFixed(3));
      nextMults[entry.key] = rounded;

      final actualDelta = rounded - current;
      if (actualDelta > strongestBoostDelta) {
        strongestBoostDelta = actualDelta;
        strongestBoostId = entry.key;
      }
      if (actualDelta < strongestCutDelta) {
        strongestCutDelta = actualDelta;
        strongestCutId = entry.key;
      }
    }

    // Intelligent risk self-correction: tighten Buy threshold after 2+ losses;
    // gradually relax back toward 0 when winning trades confirm recovery.
    var nextOffset = state.buyThresholdOffset;
    if (nextConsecLosses >= 2) {
      nextOffset = (nextOffset + 2).clamp(0, AiLearningState.maxThresholdTighten);
    } else if (isWin && nextOffset > 0) {
      nextOffset = (nextOffset - 1).clamp(0, AiLearningState.maxThresholdTighten);
    }

    final sign = returnPct >= 0 ? '+' : '';
    final retStr = '$sign${returnPct.toStringAsFixed(1)}%';
    final partsDa = <String>[
      'Lærte af $symbol ($retStr netto)',
      if (strongestBoostId != null && strongestBoostDelta > 0.005)
        'styrkede $strongestBoostId (+${(strongestBoostDelta * 100).round()}%)',
      if (strongestCutId != null && strongestCutDelta < -0.005)
        'nedvægtede $strongestCutId (${(strongestCutDelta * 100).round()}%)',
      if (nextOffset > state.buyThresholdOffset)
        'strammede købskrav (+$nextOffset pt)',
    ];
    final partsEn = <String>[
      'Learned from $symbol ($retStr net)',
      if (strongestBoostId != null && strongestBoostDelta > 0.005)
        'boosted $strongestBoostId (+${(strongestBoostDelta * 100).round()}%)',
      if (strongestCutId != null && strongestCutDelta < -0.005)
        'reduced $strongestCutId (${(strongestCutDelta * 100).round()}%)',
      if (nextOffset > state.buyThresholdOffset)
        'tightened buy bar (+$nextOffset pt)',
    ];

    return AiLearningState(
      closedTradesLearned: nextCount,
      winningTrades: nextWins,
      consecutiveLosses: nextConsecLosses,
      buyThresholdOffset: nextOffset,
      factorMultipliers: nextMults,
      lastAdjustmentDa: partsDa.join(' · '),
      lastAdjustmentEn: partsEn.join(' · '),
    );
  }
}
