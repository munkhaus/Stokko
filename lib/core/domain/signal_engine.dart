import 'dart:math' as math;

import 'stock_quote.dart';

/// User-selected investment time horizon controlling signal weights.
enum InvestmentHorizon {
  shortTerm,
  mediumTerm,
  longTerm,
}

/// Deterministic quantitative strategy stance (decision-support, not fiduciary advice).
enum SignalStance {
  strongBuy,
  buy,
  hold,
  trim,
  sell,
}

/// Volatility-derived risk bucket.
enum RiskLevel {
  low,
  medium,
  high,
}

/// Transparent factor contributing to the overall 0-100 quantitative score.
class SignalFactor {
  const SignalFactor({
    required this.id,
    required this.score,
    required this.weightPct,
    required this.metricValue,
    required this.isBullish,
  });

  /// Stable key: 'rsi', 'trend', 'momentum', 'volatility', 'valuation', 'bollinger'.
  final String id;

  /// Factor score in [0, 100].
  final int score;

  /// Weight percentage in [0, 100]; all factors sum to 100.
  final int weightPct;

  /// Grounded numeric display string (e.g. "RSI 34.2", "+12.4%", "P/E 21.5").
  final String metricValue;

  final bool isBullish;
}

/// Deterministic horizon-aware quantitative evaluation for a single stock.
class StockSignalAssessment {
  const StockSignalAssessment({
    required this.symbol,
    required this.horizon,
    required this.score,
    required this.stance,
    required this.confidencePct,
    required this.riskLevel,
    required this.targetAllocationPct,
    required this.expectedHorizonReturnPct,
    required this.rsi14,
    required this.sma20,
    required this.sma50,
    required this.annualizedVolatilityPct,
    required this.factors,
  });

  final String symbol;
  final InvestmentHorizon horizon;
  final int score;
  final SignalStance stance;
  final int confidencePct;
  final RiskLevel riskLevel;

  /// Suggested target weight in portfolio (0% to 25% max concentration cap).
  final double targetAllocationPct;

  /// Deterministic heuristic expected return over the selected horizon.
  final double expectedHorizonReturnPct;

  final double rsi14;
  final double sma20;
  final double sma50;
  final double annualizedVolatilityPct;
  final List<SignalFactor> factors;
}

/// 100% deterministic, pure-Dart horizon-aware quantitative signal engine.
/// Zero LLM hallucination: every score, stance, and target weight is derived
/// purely from OHLCV price candles and grounded fundamental inputs.
abstract final class QuantitativeSignalEngine {
  static const double maxSinglePositionWeightPct = 25.0;

  static StockSignalAssessment evaluate(
    StockQuote quote,
    InvestmentHorizon horizon,
  ) {
    final closes = quote.closeSeries;
    final currentPrice = quote.priceMinor / 100.0;
    final series = closes.isEmpty ? <double>[currentPrice] : closes;

    final rsi = computeRsi14(series);
    final ema9 = computeEma(series, 9);
    final ema21 = computeEma(series, 21);
    final sma20 = computeSma(series, 20);
    final sma50 = computeSma(series, 50);
    final volPct = computeAnnualizedVolatilityPct(series);
    final maxDrawdownPct = computeMaxDrawdownPct(series);
    final bollingerPos = computeBollingerPosition(series, 20);
    final mom20Pct = computePeriodReturnPct(series, 20);
    final mom60Pct = computePeriodReturnPct(series, 60);

    final high = quote.periodHighMinor / 100.0;
    final low = quote.periodLowMinor / 100.0;
    final rangePos = (high > low)
        ? ((currentPrice - low) / (high - low)).clamp(0.0, 1.0)
        : 0.5;

    final riskLevel = volPct < 22.0
        ? RiskLevel.low
        : (volPct < 36.0 ? RiskLevel.medium : RiskLevel.high);

    final factors = switch (horizon) {
      InvestmentHorizon.shortTerm => _shortTermFactors(
          rsi: rsi,
          ema9: ema9,
          ema21: ema21,
          bollingerPos: bollingerPos,
          mom20Pct: mom20Pct,
          volPct: volPct,
        ),
      InvestmentHorizon.mediumTerm => _mediumTermFactors(
          currentPrice: currentPrice,
          sma20: sma20,
          sma50: sma50,
          mom60Pct: mom60Pct,
          rsi: rsi,
          maxDrawdownPct: maxDrawdownPct,
        ),
      InvestmentHorizon.longTerm => _longTermFactors(
          currentPrice: currentPrice,
          sma50: sma50,
          rangePos: rangePos,
          volPct: volPct,
          maxDrawdownPct: maxDrawdownPct,
          peRatio: quote.peRatio,
          dividendYieldPct: quote.dividendYieldPct,
          revenueGrowthPct: quote.revenueGrowthPct,
        ),
    };

    var weightedSum = 0.0;
    var totalWeight = 0;
    for (final f in factors) {
      weightedSum += f.score * f.weightPct;
      totalWeight += f.weightPct;
    }
    final score = totalWeight > 0
        ? (weightedSum / totalWeight).round().clamp(0, 100)
        : 50;

    final stance = _stanceFromScore(score);

    // Confidence increases with sufficient candle depth and factor agreement.
    final dataDepthFactor = (series.length / 60.0).clamp(0.45, 1.0);
    final mean = score.toDouble();
    var variance = 0.0;
    for (final f in factors) {
      final diff = f.score - mean;
      variance += diff * diff;
    }
    final stdDev = math.sqrt(variance / math.max(1, factors.length));
    final agreementFactor = (1.0 - (stdDev / 65.0)).clamp(0.45, 1.0);
    final confidencePct =
        (dataDepthFactor * agreementFactor * 96.0).round().clamp(35, 95);

    // Target portfolio allocation respects concentration risk cap (<= 25%).
    final riskMultiplier = switch (riskLevel) {
      RiskLevel.low => 1.0,
      RiskLevel.medium => 0.85,
      RiskLevel.high => 0.65,
    };
    final rawTargetPct = switch (stance) {
      SignalStance.strongBuy => 22.0 * riskMultiplier,
      SignalStance.buy => 15.0 * riskMultiplier,
      SignalStance.hold => 8.0 * riskMultiplier,
      SignalStance.trim => 4.0 * riskMultiplier,
      SignalStance.sell => 0.0,
    };
    final targetAllocationPct =
        rawTargetPct.clamp(0.0, maxSinglePositionWeightPct);

    // Horizon-scaled heuristic expected return for ranking wealth impact.
    final horizonScale = switch (horizon) {
      InvestmentHorizon.shortTerm => 0.14,
      InvestmentHorizon.mediumTerm => 0.32,
      InvestmentHorizon.longTerm => 0.65,
    };
    final expectedReturn = ((score - 48.0) * horizonScale);

    return StockSignalAssessment(
      symbol: quote.symbol,
      horizon: horizon,
      score: score,
      stance: stance,
      confidencePct: confidencePct,
      riskLevel: riskLevel,
      targetAllocationPct: double.parse(targetAllocationPct.toStringAsFixed(1)),
      expectedHorizonReturnPct: double.parse(expectedReturn.toStringAsFixed(1)),
      rsi14: double.parse(rsi.toStringAsFixed(1)),
      sma20: double.parse(sma20.toStringAsFixed(2)),
      sma50: double.parse(sma50.toStringAsFixed(2)),
      annualizedVolatilityPct: double.parse(volPct.toStringAsFixed(1)),
      factors: factors,
    );
  }

  static SignalStance _stanceFromScore(int score) {
    if (score >= 74) return SignalStance.strongBuy;
    if (score >= 60) return SignalStance.buy;
    if (score >= 42) return SignalStance.hold;
    if (score >= 28) return SignalStance.trim;
    return SignalStance.sell;
  }

  static List<SignalFactor> _shortTermFactors({
    required double rsi,
    required double ema9,
    required double ema21,
    required double bollingerPos,
    required double mom20Pct,
    required double volPct,
  }) {
    // Oversold RSI (25-42) is attractive for short-term bounce; >72 is overbought.
    final rsiScore = _clampScore(
      rsi < 30
          ? 88
          : rsi < 45
              ? 78 - ((rsi - 30) * 0.6)
              : rsi < 62
                  ? 62 - ((rsi - 45) * 0.6)
                  : rsi < 74
                      ? 44 - ((rsi - 62) * 1.4)
                      : 20,
    );

    final emaSpreadPct = ema21 > 0 ? ((ema9 - ema21) / ema21) * 100.0 : 0.0;
    final trendScore = _clampScore(54 + (emaSpreadPct * 7.5));

    // Lower Bollinger band (0.0-0.35) favors swing entry; upper (>0.85) favors taking profit.
    final bbScore = _clampScore(84 - (bollingerPos * 62));

    final momScore = _clampScore(50 + (mom20Pct * 1.8) - (volPct * 0.25));

    return <SignalFactor>[
      SignalFactor(
        id: 'rsi',
        score: rsiScore,
        weightPct: 35,
        metricValue: 'RSI ${rsi.toStringAsFixed(1)}',
        isBullish: rsiScore >= 58,
      ),
      SignalFactor(
        id: 'trend',
        score: trendScore,
        weightPct: 30,
        metricValue:
            'EMA9/21 ${emaSpreadPct >= 0 ? '+' : ''}${emaSpreadPct.toStringAsFixed(1)}%',
        isBullish: trendScore >= 55,
      ),
      SignalFactor(
        id: 'bollinger',
        score: bbScore,
        weightPct: 20,
        metricValue: 'Band ${(bollingerPos * 100).round()}%',
        isBullish: bbScore >= 55,
      ),
      SignalFactor(
        id: 'momentum',
        score: momScore,
        weightPct: 15,
        metricValue:
            '1M ${mom20Pct >= 0 ? '+' : ''}${mom20Pct.toStringAsFixed(1)}%',
        isBullish: momScore >= 55,
      ),
    ];
  }

  static List<SignalFactor> _mediumTermFactors({
    required double currentPrice,
    required double sma20,
    required double sma50,
    required double mom60Pct,
    required double rsi,
    required double maxDrawdownPct,
  }) {
    final smaSpreadPct = sma50 > 0 ? ((sma20 - sma50) / sma50) * 100.0 : 0.0;
    final priceVsSma50 =
        sma50 > 0 ? ((currentPrice - sma50) / sma50) * 100.0 : 0.0;
    final trendScore =
        _clampScore(55 + (smaSpreadPct * 4.5) + (priceVsSma50 * 1.5));

    final momScore = _clampScore(52 + (mom60Pct * 1.4));

    // Healthy medium-term RSI sweet spot is 40-65.
    final rsiScore = _clampScore(
      rsi >= 38 && rsi <= 65
          ? 74
          : rsi < 38
              ? 68
              : 34,
    );

    final stabilityScore = _clampScore(84 - (maxDrawdownPct * 1.8));

    return <SignalFactor>[
      SignalFactor(
        id: 'trend',
        score: trendScore,
        weightPct: 35,
        metricValue:
            'SMA20/50 ${smaSpreadPct >= 0 ? '+' : ''}${smaSpreadPct.toStringAsFixed(1)}%',
        isBullish: trendScore >= 55,
      ),
      SignalFactor(
        id: 'momentum',
        score: momScore,
        weightPct: 25,
        metricValue:
            '3M ${mom60Pct >= 0 ? '+' : ''}${mom60Pct.toStringAsFixed(1)}%',
        isBullish: momScore >= 55,
      ),
      SignalFactor(
        id: 'rsi',
        score: rsiScore,
        weightPct: 20,
        metricValue: 'RSI ${rsi.toStringAsFixed(1)}',
        isBullish: rsiScore >= 55,
      ),
      SignalFactor(
        id: 'volatility',
        score: stabilityScore,
        weightPct: 20,
        metricValue: 'DD -${maxDrawdownPct.toStringAsFixed(1)}%',
        isBullish: stabilityScore >= 55,
      ),
    ];
  }

  static List<SignalFactor> _longTermFactors({
    required double currentPrice,
    required double sma50,
    required double rangePos,
    required double volPct,
    required double maxDrawdownPct,
    required double peRatio,
    required double dividendYieldPct,
    required double revenueGrowthPct,
  }) {
    // Valuation: reasonable P/E + growth + dividend yield.
    final peComponent = peRatio <= 0
        ? 45.0
        : peRatio < 18
            ? 84.0
            : peRatio < 28
                ? 72.0
                : peRatio < 40
                    ? 56.0
                    : 34.0;
    final valuationScore = _clampScore(
      peComponent + (dividendYieldPct * 3.5) + (revenueGrowthPct * 0.7) - 6.0,
    );

    // Value zone: buying below top of 6m/52w range gives long-term margin of safety.
    final valueZoneScore = _clampScore(82 - (rangePos * 38));

    // Compounding stability: lower volatility and moderate drawdown.
    final stabilityScore =
        _clampScore(90 - (volPct * 1.15) - (maxDrawdownPct * 0.8));

    final trendAlignment = sma50 > 0
        ? _clampScore(58 + (((currentPrice - sma50) / sma50) * 140))
        : 55;

    return <SignalFactor>[
      SignalFactor(
        id: 'valuation',
        score: valuationScore,
        weightPct: 35,
        metricValue: 'P/E ${peRatio.toStringAsFixed(1)} · +${revenueGrowthPct.toStringAsFixed(0)}% rev',
        isBullish: valuationScore >= 58,
      ),
      SignalFactor(
        id: 'volatility',
        score: stabilityScore,
        weightPct: 25,
        metricValue: 'Vol ${volPct.toStringAsFixed(1)}%',
        isBullish: stabilityScore >= 58,
      ),
      SignalFactor(
        id: 'bollinger',
        score: valueZoneScore,
        weightPct: 25,
        metricValue: 'Range ${(rangePos * 100).round()}%',
        isBullish: valueZoneScore >= 55,
      ),
      SignalFactor(
        id: 'trend',
        score: trendAlignment,
        weightPct: 15,
        metricValue: 'SMA50 ${sma50.toStringAsFixed(1)}',
        isBullish: trendAlignment >= 55,
      ),
    ];
  }

  static int _clampScore(double value) => value.round().clamp(5, 96);

  /// Wilder-style 14-period RSI in [0, 100].
  static double computeRsi14(List<double> closes) {
    if (closes.length < 2) return 50.0;
    final period = math.min(14, closes.length - 1);
    var avgGain = 0.0;
    var avgLoss = 0.0;
    for (var i = 1; i <= period; i++) {
      final delta = closes[i] - closes[i - 1];
      if (delta >= 0) {
        avgGain += delta;
      } else {
        avgLoss += -delta;
      }
    }
    avgGain /= period;
    avgLoss /= period;

    for (var i = period + 1; i < closes.length; i++) {
      final delta = closes[i] - closes[i - 1];
      final gain = delta > 0 ? delta : 0.0;
      final loss = delta < 0 ? -delta : 0.0;
      avgGain = ((avgGain * (period - 1)) + gain) / period;
      avgLoss = ((avgLoss * (period - 1)) + loss) / period;
    }

    if (avgLoss == 0 && avgGain == 0) return 50.0;
    if (avgLoss == 0) return 100.0;
    final rs = avgGain / avgLoss;
    return 100.0 - (100.0 / (1.0 + rs));
  }

  static double computeSma(List<double> closes, int period) {
    if (closes.isEmpty) return 0.0;
    final count = math.min(period, closes.length);
    var sum = 0.0;
    for (var i = closes.length - count; i < closes.length; i++) {
      sum += closes[i];
    }
    return sum / count;
  }

  static double computeEma(List<double> closes, int period) {
    if (closes.isEmpty) return 0.0;
    final k = 2.0 / (period + 1);
    var ema = closes.first;
    for (var i = 1; i < closes.length; i++) {
      ema = (closes[i] * k) + (ema * (1.0 - k));
    }
    return ema;
  }

  /// Position of latest close inside 20-day ±2σ Bollinger Band (0.0 = lower, 1.0 = upper).
  static double computeBollingerPosition(List<double> closes, int period) {
    if (closes.length < 3) return 0.5;
    final count = math.min(period, closes.length);
    final slice = closes.sublist(closes.length - count);
    final mean = slice.reduce((a, b) => a + b) / count;
    var variance = 0.0;
    for (final v in slice) {
      final d = v - mean;
      variance += d * d;
    }
    final std = math.sqrt(variance / count);
    if (std <= 1e-9) return 0.5;
    final lower = mean - (2.0 * std);
    final upper = mean + (2.0 * std);
    return ((closes.last - lower) / (upper - lower)).clamp(0.0, 1.0);
  }

  static double computePeriodReturnPct(List<double> closes, int lookback) {
    if (closes.length < 2) return 0.0;
    final idx = math.max(0, closes.length - 1 - lookback);
    final start = closes[idx];
    if (start <= 0) return 0.0;
    return ((closes.last - start) / start) * 100.0;
  }

  static double computeAnnualizedVolatilityPct(List<double> closes) {
    if (closes.length < 3) return 20.0;
    final returns = <double>[];
    for (var i = 1; i < closes.length; i++) {
      if (closes[i - 1] > 0) {
        returns.add((closes[i] - closes[i - 1]) / closes[i - 1]);
      }
    }
    if (returns.isEmpty) return 20.0;
    final mean = returns.reduce((a, b) => a + b) / returns.length;
    var variance = 0.0;
    for (final r in returns) {
      final d = r - mean;
      variance += d * d;
    }
    final dailyStd = math.sqrt(variance / returns.length);
    return dailyStd * math.sqrt(252.0) * 100.0;
  }

  static double computeMaxDrawdownPct(List<double> closes) {
    if (closes.length < 2) return 0.0;
    var peak = closes.first;
    var maxDd = 0.0;
    for (final c in closes) {
      if (c > peak) peak = c;
      if (peak > 0) {
        final dd = ((peak - c) / peak) * 100.0;
        if (dd > maxDd) maxDd = dd;
      }
    }
    return maxDd;
  }
}
