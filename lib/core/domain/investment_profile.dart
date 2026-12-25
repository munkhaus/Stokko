/// Pure-Dart Investment Profiles & On-Device Local Dynamic AI Engine.
/// Zero cloud calls, zero API keys, 100% deterministic & numerically grounded.
library;

import 'dart:math' as math;

import 'market_intelligence.dart';
import 'signal_engine.dart';
import 'stock_quote.dart';

/// User-selectable investment strategy profiles.
enum InvestmentProfileType {
  localAiDynamic,
  offensiveTrader,
  dayTrading,
  conservative,
  balanced,
  growthMomentum,
  activeSwing,
}

/// Concrete risk & weighting parameters resolved for a profile.
class InvestmentProfileConfig {
  const InvestmentProfileConfig({
    required this.type,
    required this.maxSinglePositionPct,
    required this.minCashReservePct,
    required this.volatilityPenaltyWeight,
    required this.momentumTilt,
    required this.valuationTilt,
    required this.minBuyScoreThreshold,
  });

  final InvestmentProfileType type;
  final double maxSinglePositionPct;
  final double minCashReservePct;

  /// Multiplier > 1 penalizes volatile stocks harder; < 1 tolerates higher vol.
  final double volatilityPenaltyWeight;

  /// Tilt in [-12 .. +12] applied to momentum/trend vs valuation.
  final double momentumTilt;
  final double valuationTilt;

  /// Minimum quantitative score required before Wealth Optimizer recommends Buy.
  final int minBuyScoreThreshold;

  static InvestmentProfileConfig forStatic(InvestmentProfileType type) =>
      switch (type) {
        InvestmentProfileType.offensiveTrader => const InvestmentProfileConfig(
            type: InvestmentProfileType.offensiveTrader,
            maxSinglePositionPct: 20.0,
            minCashReservePct: 5.0,
            volatilityPenaltyWeight: 0.78,
            momentumTilt: 8.5,
            valuationTilt: 2.0,
            minBuyScoreThreshold: 54,
          ),
        InvestmentProfileType.dayTrading => const InvestmentProfileConfig(
            type: InvestmentProfileType.dayTrading,
            maxSinglePositionPct: 12.0,
            minCashReservePct: 25.0,
            volatilityPenaltyWeight: 0.90,
            momentumTilt: 11.0,
            valuationTilt: -8.0,
            minBuyScoreThreshold: 64,
          ),
        InvestmentProfileType.conservative => const InvestmentProfileConfig(
            type: InvestmentProfileType.conservative,
            maxSinglePositionPct: 15.0,
            minCashReservePct: 20.0,
            volatilityPenaltyWeight: 1.45,
            momentumTilt: -6.0,
            valuationTilt: 10.0,
            minBuyScoreThreshold: 64,
          ),
        InvestmentProfileType.balanced => const InvestmentProfileConfig(
            type: InvestmentProfileType.balanced,
            maxSinglePositionPct: 22.0,
            minCashReservePct: 10.0,
            volatilityPenaltyWeight: 1.0,
            momentumTilt: 0.0,
            valuationTilt: 2.0,
            minBuyScoreThreshold: 60,
          ),
        InvestmentProfileType.growthMomentum => const InvestmentProfileConfig(
            type: InvestmentProfileType.growthMomentum,
            maxSinglePositionPct: 25.0,
            minCashReservePct: 5.0,
            volatilityPenaltyWeight: 0.72,
            momentumTilt: 10.0,
            valuationTilt: -4.0,
            minBuyScoreThreshold: 58,
          ),
        InvestmentProfileType.activeSwing => const InvestmentProfileConfig(
            type: InvestmentProfileType.activeSwing,
            maxSinglePositionPct: 20.0,
            minCashReservePct: 15.0,
            volatilityPenaltyWeight: 0.85,
            momentumTilt: 8.0,
            valuationTilt: -6.0,
            minBuyScoreThreshold: 62,
          ),
        InvestmentProfileType.localAiDynamic => const InvestmentProfileConfig(
            type: InvestmentProfileType.localAiDynamic,
            maxSinglePositionPct: 22.0,
            minCashReservePct: 10.0,
            volatilityPenaltyWeight: 1.0,
            momentumTilt: 4.0,
            valuationTilt: 4.0,
            minBuyScoreThreshold: 60,
          ),
      };
}

/// Adaptive posture selected on-device by the Local AI Engine.
enum LocalAiPosture {
  defensiveShield,
  balancedCompounder,
  opportunisticGrowth,
}

/// Grounded, deterministic output of Stokko's on-device Local AI Engine.
class LocalAiDecision {
  const LocalAiDecision({
    required this.posture,
    required this.effectiveConfig,
    required this.effectiveHorizon,
    required this.marketBreadthPct,
    required this.vixLevel,
    required this.confidencePct,
    required this.topPickSymbol,
  });

  final LocalAiPosture posture;
  final InvestmentProfileConfig effectiveConfig;
  final InvestmentHorizon effectiveHorizon;

  /// Percentage of tracked global stocks trading above their 20-day SMA.
  final int marketBreadthPct;
  final double vixLevel;
  final int confidencePct;
  final String? topPickSymbol;
}

/// 100% On-Device Local Adaptive AI Portfolio Engine.
/// Analyzes cross-market breadth, live FRED/CBOE macro volatility (VIX & 10Y yield),
/// and the user's chosen horizon to dynamically tune risk limits, cash buffer,
/// and factor tilts — zero cloud calls, zero numeric hallucination.
abstract final class LocalAiEngine {
  static LocalAiDecision analyze({
    required Map<String, StockQuote> quotes,
    required MacroContext macro,
    required InvestmentHorizon userHorizon,
  }) {
    var aboveSma20Count = 0;
    var aboveSma50Count = 0;
    var validCount = 0;
    var mom20Sum = 0.0;
    for (final q in quotes.values) {
      final closes = q.closeSeries;
      if (closes.length < 5) continue;
      validCount++;
      final sma20 = QuantitativeSignalEngine.computeSma(closes, 20);
      final sma50 = QuantitativeSignalEngine.computeSma(closes, 50);
      if (closes.last >= sma20) aboveSma20Count++;
      if (closes.last >= sma50) aboveSma50Count++;
      mom20Sum += QuantitativeSignalEngine.computePeriodReturnPct(closes, 20);
    }
    final breadthPct = validCount > 0
        ? ((aboveSma20Count / validCount) * 100.0).round()
        : 50;
    final breadth50Pct = validCount > 0
        ? ((aboveSma50Count / validCount) * 100.0).round()
        : 50;
    final avgMom20Pct = validCount > 0 ? (mom20Sum / validCount) : 0.0;

    // Determine adaptive posture from live VIX, dual-SMA breadth (SMA20 + SMA50),
    // and cross-market 1M momentum:
    // - Defensive Shield in elevated fear or weak breadth
    // - Opportunistic Growth in confirmed bull trends OR sharp V-rebounds
    //   (>= 70% above SMA20 with strong +2.5% 1M breadth thrust, even while SMA50 catches up)
    // - Balanced Compounder otherwise.
    final isStrongRebound = macro.regime != MacroRegime.elevatedFear &&
        breadthPct >= 70 &&
        avgMom20Pct >= 2.5;
    final isConfirmedBull = macro.regime == MacroRegime.riskOn &&
        breadthPct >= 60 &&
        breadth50Pct >= 55 &&
        avgMom20Pct >= 1.0;

    final LocalAiPosture posture;
    if (isConfirmedBull || isStrongRebound) {
      posture = LocalAiPosture.opportunisticGrowth;
    } else if (macro.regime == MacroRegime.elevatedFear ||
        breadthPct < 42 ||
        (breadth50Pct < 40 && avgMom20Pct < -1.5)) {
      posture = LocalAiPosture.defensiveShield;
    } else {
      posture = LocalAiPosture.balancedCompounder;
    }

    final InvestmentProfileConfig effectiveConfig = switch (posture) {
      LocalAiPosture.defensiveShield => const InvestmentProfileConfig(
          type: InvestmentProfileType.localAiDynamic,
          maxSinglePositionPct: 16.0,
          minCashReservePct: 24.0,
          volatilityPenaltyWeight: 1.48,
          momentumTilt: -2.0,
          valuationTilt: 9.5,
          minBuyScoreThreshold: 66,
        ),
      LocalAiPosture.balancedCompounder => const InvestmentProfileConfig(
          type: InvestmentProfileType.localAiDynamic,
          maxSinglePositionPct: 20.0,
          minCashReservePct: 12.0,
          volatilityPenaltyWeight: 1.15,
          momentumTilt: 4.5,
          valuationTilt: 5.5,
          minBuyScoreThreshold: 60,
        ),
      LocalAiPosture.opportunisticGrowth => const InvestmentProfileConfig(
          type: InvestmentProfileType.localAiDynamic,
          maxSinglePositionPct: 24.0,
          minCashReservePct: 5.0,
          volatilityPenaltyWeight: 0.80,
          momentumTilt: 11.0,
          valuationTilt: 1.0,
          minBuyScoreThreshold: 56,
        ),
    };

    // Confidence grows with number of global stocks analyzed and macro clarity.
    final coverage = math.min(1.0, validCount / 20.0);
    final clarity = (breadthPct - 50).abs() / 50.0;
    final confidence = (68.0 + (coverage * 14.0) + (clarity * 12.0))
        .round()
        .clamp(65, 94);

    // In Defensive Shield (bearish/fearful tape), automatically anchor
    // Local AI Dynamic to long-term quality/low-vol valuation factors.
    final effectiveHorizon = posture == LocalAiPosture.defensiveShield
        ? InvestmentHorizon.longTerm
        : userHorizon;

    return LocalAiDecision(
      posture: posture,
      effectiveConfig: effectiveConfig,
      effectiveHorizon: effectiveHorizon,
      marketBreadthPct: breadthPct,
      vixLevel: macro.vixLevel,
      confidencePct: confidence,
      topPickSymbol: null,
    );
  }
}
