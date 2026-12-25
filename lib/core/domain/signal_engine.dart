import 'dart:math' as math;

import 'ai_learning_loop.dart';
import 'investment_profile.dart';
import 'market_intelligence.dart';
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

/// Forward-looking risk flags highlighting divergences between trailing fundamentals
/// and market price action (value traps, margin/ROIC erosion, crowded consensus).
enum SignalRiskFlag {
  valueTrapDivergence,
  marginCompression,
  capexCashDrain,
  crowdedConsensus,
  structuralNewsRisk,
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

  /// Stable key: 'rsi', 'trend', 'momentum', 'volatility', 'valuation', 'bollinger', 'macro', 'news'.
  final String id;

  /// Factor score in [0, 100].
  final int score;

  /// Weight percentage in [0, 100]; all factors sum to 100.
  final int weightPct;

  /// Grounded numeric display string (e.g. "RSI 34.2", "VIX 16.4", "News 68/100").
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
    required this.dataSourcesUsed,
    this.riskFlags = const <SignalRiskFlag>[],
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

  /// Transparent list of free sources powering this evaluation (e.g. Yahoo, FRED, SEC EDGAR, RSS).
  final List<String> dataSourcesUsed;

  /// Forward-looking divergence & growth-quality warnings (empty when clean).
  final List<SignalRiskFlag> riskFlags;
}

/// 100% deterministic, pure-Dart horizon-aware quantitative signal engine.
/// Blends OHLCV technicals, FRED macro regime (VIX / 10Y / curve),
/// SEC EDGAR audited XBRL fundamentals, and RSS financial news sentiment.
abstract final class QuantitativeSignalEngine {
  static const double maxSinglePositionWeightPct = 25.0;

  static StockSignalAssessment evaluate(
    StockQuote quote,
    InvestmentHorizon horizon, {
    MacroContext? macro,
    CompanyFundamentals? fundamentals,
    NewsSentimentSummary? newsSentiment,
    InvestmentProfileConfig? profileConfig,
    AiLearningState? learningState,
  }) {
    final activeMacro = macro ?? MacroContext.fallback;
    final profile = profileConfig ??
        InvestmentProfileConfig.forStatic(InvestmentProfileType.balanced);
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

    final revGrowth = fundamentals?.revenueGrowthYoyPct ?? quote.revenueGrowthPct;
    final netMargin = fundamentals?.netMarginPct;
    final netMarginChangeYoy = fundamentals?.netMarginChangeYoyPct;
    final fcfMargin = fundamentals?.fcfMarginPct;
    final roicProxy = fundamentals?.roicProxyPct;
    final analystBuyPct = fundamentals?.analystBuyPct;
    final effectivePe = (fundamentals?.epsTrailing != null &&
            fundamentals!.epsTrailing! > 0 &&
            currentPrice > 0)
        ? (currentPrice / fundamentals.epsTrailing!).clamp(3.0, 120.0)
        : quote.peRatio;

    final hasNews =
        newsSentiment != null && newsSentiment.headlines.isNotEmpty;
    final newsScore = hasNews ? newsSentiment.score : 52;
    final newsMetric = hasNews
        ? '${newsSentiment.bullishCount}+ / ${newsSentiment.bearishCount}- (${newsSentiment.headlines.length})'
        : 'Neutral (0)';

    final factors = switch (horizon) {
      InvestmentHorizon.shortTerm => _shortTermFactors(
          rsi: rsi,
          ema9: ema9,
          ema21: ema21,
          bollingerPos: bollingerPos,
          mom20Pct: mom20Pct,
          volPct: volPct,
          peRatio: effectivePe,
          dividendYieldPct: quote.dividendYieldPct,
          hasNews: hasNews,
          newsScore: newsScore,
          newsMetric: newsMetric,
          macro: activeMacro,
        ),
      InvestmentHorizon.mediumTerm => _mediumTermFactors(
          currentPrice: currentPrice,
          sma20: sma20,
          sma50: sma50,
          mom60Pct: mom60Pct,
          rsi: rsi,
          maxDrawdownPct: maxDrawdownPct,
          volPct: volPct,
          peRatio: effectivePe,
          dividendYieldPct: quote.dividendYieldPct,
          revenueGrowthPct: revGrowth,
          hasNews: hasNews,
          newsScore: newsScore,
          newsMetric: newsMetric,
          macro: activeMacro,
        ),
      InvestmentHorizon.longTerm => _longTermFactors(
          currentPrice: currentPrice,
          sma50: sma50,
          rangePos: rangePos,
          volPct: volPct,
          maxDrawdownPct: maxDrawdownPct,
          peRatio: effectivePe,
          dividendYieldPct: quote.dividendYieldPct,
          revenueGrowthPct: revGrowth,
          netMarginPct: netMargin,
          netMarginChangeYoyPct: netMarginChangeYoy,
          fcfMarginPct: fcfMargin,
          roicProxyPct: roicProxy,
          analystBuyPct: analystBuyPct,
          hasNews: hasNews,
          newsScore: newsScore,
          newsMetric: newsMetric,
          macro: activeMacro,
        ),
    };

    // Detect forward-looking divergences between trailing fundamentals and price action.
    final riskFlags = <SignalRiskFlag>[];
    final valuationFactor = factors
        .where((f) => f.id == 'valuation')
        .cast<SignalFactor?>()
        .firstWhere((_) => true, orElse: () => null);
    final trendFactor = factors
        .where((f) => f.id == 'trend')
        .cast<SignalFactor?>()
        .firstWhere((_) => true, orElse: () => null);

    final hasValueTrapDivergence = (valuationFactor != null &&
            valuationFactor.score >= 65 &&
            ((trendFactor != null && trendFactor.score <= 42) ||
                mom60Pct <= -12.0)) ||
        (valuationFactor == null &&
            effectivePe > 0 &&
            effectivePe < 24 &&
            revGrowth >= 10.0 &&
            mom60Pct <= -15.0 &&
            currentPrice < sma50);
    if (hasValueTrapDivergence) {
      riskFlags.add(SignalRiskFlag.valueTrapDivergence);
    }
    if (netMarginChangeYoy != null && netMarginChangeYoy <= -2.0) {
      riskFlags.add(SignalRiskFlag.marginCompression);
    }
    if (fcfMargin != null && fcfMargin < 5.0 && revGrowth >= 8.0) {
      riskFlags.add(SignalRiskFlag.capexCashDrain);
    }
    if (analystBuyPct != null &&
        analystBuyPct >= 85.0 &&
        sma50 > 0 &&
        currentPrice < sma50) {
      riskFlags.add(SignalRiskFlag.crowdedConsensus);
    }
    if (newsSentiment != null &&
        newsSentiment.score <= 38 &&
        newsSentiment.bearishCount >= 2) {
      riskFlags.add(SignalRiskFlag.structuralNewsRisk);
    }

    var weightedSum = 0.0;
    var totalWeight = 0.0;
    for (final f in factors) {
      final mult = learningState?.multiplierFor(f.id) ?? 1.0;
      final effWeight = f.weightPct * mult;
      weightedSum += f.score * effWeight;
      totalWeight += effWeight;
    }
    // Apply profile-specific tilts (volatility discipline, asymmetric oversold
    // quality bounce, and valuation bias). Never actively reward extreme >36% vol.
    final effVolWeight =
        volPct > 36.0 ? math.max(1.0, profile.volatilityPenaltyWeight) : profile.volatilityPenaltyWeight;
    final volAdj =
        (24.0 - volPct) * 0.25 * (effVolWeight - 1.0);
    final hasFundamentalOrNewsRisk =
        riskFlags.contains(SignalRiskFlag.valueTrapDivergence) ||
            riskFlags.contains(SignalRiskFlag.marginCompression) ||
            riskFlags.contains(SignalRiskFlag.structuralNewsRisk);
    final double momAdj;
    if (mom60Pct >= 0 || profile.momentumTilt <= 0) {
      // In confirmed growth/bull posture (momentumTilt >= 8.0), let strong
      // leaders keep momentum tailwinds even when RSI runs hot (up to 72).
      final overboughtDamp = (profile.momentumTilt >= 8.0 && activeMacro.vixLevel < 20.0)
          ? (rsi > 74.0 ? 0.45 : 1.0)
          : (rsi > 65.0 ? 0.35 : 1.0);
      final momScale = profile.momentumTilt >= 8.0 ? 0.55 : 0.35;
      momAdj = (mom60Pct.clamp(-25.0, 35.0) / 25.0) *
          profile.momentumTilt *
          momScale *
          overboughtDamp;
    } else {
      // Avoid inverting higher risk levels during broad pullbacks: soften negative
      // momentum drag and reward oversold quality setups (RSI <= 40 with clean fundamentals).
      final pullbackDrag =
          (mom60Pct.clamp(-25.0, 0.0) / 25.0) * profile.momentumTilt * 0.14;
      final oversoldBounceBonus = (!hasFundamentalOrNewsRisk && rsi <= 40.0)
          ? ((40.0 - rsi) / 14.0).clamp(0.0, 1.0) *
              (profile.momentumTilt * 0.45)
          : 0.0;
      momAdj = pullbackDrag + oversoldBounceBonus;
    }
    final clampedValTilt = math.max(0.0, profile.valuationTilt);
    final valAdj =
        (effectivePe > 0 && effectivePe < 22 ? 1.0 : -0.6) * clampedValTilt * 0.4;
    // Dampen trailing-valuation euphoria when price action strongly disagrees.
    final divergencePenalty = hasValueTrapDivergence ? -7.0 : 0.0;
    final rawScore = totalWeight > 0 ? (weightedSum / totalWeight) : 50.0;
    final score = (rawScore + volAdj + momAdj + valAdj + divergencePenalty)
        .round()
        .clamp(5, 98);

    final stance = _stanceFromScore(score);

    final dataSources = <String>[
      quote.providerName,
      activeMacro.source,
      if (fundamentals != null) fundamentals.source,
      if (newsSentiment != null && newsSentiment.headlines.isNotEmpty)
        newsSentiment.source,
      if (profile.type == InvestmentProfileType.localAiDynamic)
        'Stokko Local AI',
    ];

    final dataDepthFactor = (series.length / 60.0).clamp(0.45, 1.0);
    final sourceBonus = (fundamentals != null ? 0.04 : 0.0) +
        (newsSentiment != null && newsSentiment.headlines.isNotEmpty
            ? 0.04
            : 0.0);
    final mean = score.toDouble();
    var variance = 0.0;
    for (final f in factors) {
      final diff = f.score - mean;
      variance += diff * diff;
    }
    final stdDev = math.sqrt(variance / math.max(1, factors.length));
    final agreementFactor = (1.0 - (stdDev / 65.0)).clamp(0.45, 1.0);
    final divergenceConfidencePenalty = hasValueTrapDivergence ? 8 : 0;
    final confidencePct =
        (((dataDepthFactor * agreementFactor + sourceBonus) * 94.0).round() -
                divergenceConfidencePenalty)
            .clamp(35, 95);

    // Target portfolio allocation respects profile max weight and FRED macro fear,
    // without over-shrinking capital when the user explicitly selects a proactive profile.
    final isProactiveProfile =
        profile.type == InvestmentProfileType.offensiveTrader ||
            profile.volatilityPenaltyWeight <= 0.85;
    final macroSizing = isProactiveProfile
        ? math.max(0.86, activeMacro.riskSizingMultiplier)
        : activeMacro.riskSizingMultiplier;
    final riskMultiplier = switch (riskLevel) {
          RiskLevel.low => 1.0,
          RiskLevel.medium => isProactiveProfile ? 0.92 : 0.85,
          RiskLevel.high => isProactiveProfile ? 0.78 : 0.65,
        } *
        macroSizing;
    final double convictionScale;
    if (stance == SignalStance.strongBuy) {
      convictionScale = 1.0;
    } else if (stance == SignalStance.buy) {
      convictionScale = 0.82;
    } else if (score >= 52) {
      convictionScale = 0.58;
    } else if (stance == SignalStance.hold) {
      convictionScale = 0.36;
    } else if (stance == SignalStance.trim) {
      convictionScale = 0.18;
    } else {
      convictionScale = 0.0;
    }
    final rawTargetPct =
        profile.maxSinglePositionPct * convictionScale * riskMultiplier;
    final targetAllocationPct =
        rawTargetPct.clamp(0.0, profile.maxSinglePositionPct);

    final horizonScale = switch (horizon) {
      InvestmentHorizon.shortTerm => 0.26,
      InvestmentHorizon.mediumTerm => 0.36,
      InvestmentHorizon.longTerm => 0.65,
    };
    final expectedReturn = ((score - 45.0) * horizonScale);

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
      dataSourcesUsed: dataSources,
      riskFlags: List<SignalRiskFlag>.unmodifiable(riskFlags),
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
    required double peRatio,
    required double dividendYieldPct,
    required bool hasNews,
    required int newsScore,
    required String newsMetric,
    required MacroContext macro,
  }) {
    final emaSpreadPct = ema21 > 0 ? ((ema9 - ema21) / ema21) * 100.0 : 0.0;
    final inUptrend = emaSpreadPct >= 0.3;
    // Short-term (1-4 week) equity returns are empirically mean-reverting in
    // quality names: favor controlled pullbacks (RSI 30-48, lower Bollinger)
    // in reasonably valued, lower-volatility stocks, and penalize overextended
    // spikes (RSI > 68) rather than buying local tops.
    final rsiScore = _clampScore(
      rsi < 30
          ? 86
          : rsi < 46
              ? 80 - ((rsi - 30) * 0.5)
              : rsi < 62
                  ? (inUptrend
                      ? 70 - ((rsi - 46) * 0.5)
                      : 62 - ((rsi - 46) * 0.7))
                  : rsi < 74
                      ? 48 - ((rsi - 62) * 1.8)
                      : 18,
    );

    final trendScore = _clampScore(54 + (emaSpreadPct * 6.5));
    final bbScore = _clampScore(84 - (bollingerPos * (inUptrend ? 44.0 : 62.0)));
    // Quality-adjusted momentum: penalizes high annualized volatility and
    // extreme P/E valuation so short-term signals prefer resilient compounders.
    final peBonus = peRatio <= 0
        ? 0.0
        : peRatio < 20
            ? 10.0
            : peRatio < 30
                ? 4.0
                : -10.0;
    final momScore = _clampScore(
      54 +
          (mom20Pct.clamp(-12.0, 12.0) * 1.1) -
          ((volPct - 20.0) * 0.75) +
          peBonus +
          (dividendYieldPct * 1.8),
    );
    final macroScore = macro.macroScore;

    // Redistribute absent news weight to quality/entry factors (sum = 100).
    final newsWeight = hasNews ? 15 : 0;
    final rsiWeight = hasNews ? 26 : 31;
    final bbWeight = hasNews ? 15 : 20;
    final momWeight = hasNews ? 14 : 19;

    return <SignalFactor>[
      SignalFactor(
        id: 'rsi',
        score: rsiScore,
        weightPct: rsiWeight,
        metricValue: 'RSI ${rsi.toStringAsFixed(1)}',
        isBullish: rsiScore >= 58,
      ),
      SignalFactor(
        id: 'trend',
        score: trendScore,
        weightPct: 20,
        metricValue:
            'EMA9/21 ${emaSpreadPct >= 0 ? '+' : ''}${emaSpreadPct.toStringAsFixed(1)}%',
        isBullish: trendScore >= 55,
      ),
      SignalFactor(
        id: 'bollinger',
        score: bbScore,
        weightPct: bbWeight,
        metricValue: 'Band ${(bollingerPos * 100).round()}%',
        isBullish: bbScore >= 55,
      ),
      SignalFactor(
        id: 'momentum',
        score: momScore,
        weightPct: momWeight,
        metricValue:
            '1M ${mom20Pct >= 0 ? '+' : ''}${mom20Pct.toStringAsFixed(1)}% · Vol ${volPct.toStringAsFixed(0)}%',
        isBullish: momScore >= 55,
      ),
      SignalFactor(
        id: 'news',
        score: newsScore,
        weightPct: newsWeight,
        metricValue: newsMetric,
        isBullish: newsScore >= 55,
      ),
      SignalFactor(
        id: 'macro',
        score: macroScore,
        weightPct: 10,
        metricValue:
            'VIX ${macro.vixLevel.toStringAsFixed(1)} · 10Y ${macro.treasury10yPct.toStringAsFixed(2)}%',
        isBullish: macroScore >= 55,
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
    required double volPct,
    required double peRatio,
    required double dividendYieldPct,
    required double revenueGrowthPct,
    required bool hasNews,
    required int newsScore,
    required String newsMetric,
    required MacroContext macro,
  }) {
    final smaSpreadPct = sma50 > 0 ? ((sma20 - sma50) / sma50) * 100.0 : 0.0;
    final priceVsSma50 =
        sma50 > 0 ? ((currentPrice - sma50) / sma50) * 100.0 : 0.0;
    final trendScore =
        _clampScore(54 + (smaSpreadPct * 3.8) + (priceVsSma50 * 1.4));
    // Risk-adjusted 3M momentum + quality valuation anchor so medium-term
    // selects durable leaders rather than chasing overextended high-beta spikes.
    final peComponent = peRatio <= 0
        ? 48.0
        : peRatio < 18
            ? 82.0
            : peRatio < 28
                ? 70.0
                : peRatio < 40
                    ? 52.0
                    : 32.0;
    final valuationQualityScore = _clampScore(
      peComponent + (dividendYieldPct * 3.0) + (revenueGrowthPct * 0.5) - 6.0,
    );
    final momScore = _clampScore(
      52 + (mom60Pct.clamp(-20.0, 22.0) * 1.1) - ((volPct - 22.0) * 0.55),
    );
    final rsiScore = _clampScore(
      rsi >= 34 && rsi <= 60
          ? 76
          : rsi < 34
              ? 70
              : 32,
    );
    final stabilityScore =
        _clampScore(90 - (maxDrawdownPct * 1.35) - (volPct * 0.65));
    final macroScore = macro.macroScore;
    final newsWeight = hasNews ? 10 : 0;
    final valWeight = hasNews ? 20 : 25;
    final stabWeight = hasNews ? 18 : 23;

    return <SignalFactor>[
      SignalFactor(
        id: 'trend',
        score: trendScore,
        weightPct: 20,
        metricValue:
            'SMA20/50 ${smaSpreadPct >= 0 ? '+' : ''}${smaSpreadPct.toStringAsFixed(1)}%',
        isBullish: trendScore >= 55,
      ),
      SignalFactor(
        id: 'valuation',
        score: valuationQualityScore,
        weightPct: valWeight,
        metricValue:
            'P/E ${peRatio.toStringAsFixed(1)} · Div ${dividendYieldPct.toStringAsFixed(1)}%',
        isBullish: valuationQualityScore >= 58,
      ),
      SignalFactor(
        id: 'momentum',
        score: momScore,
        weightPct: 12,
        metricValue:
            '3M ${mom60Pct >= 0 ? '+' : ''}${mom60Pct.toStringAsFixed(1)}%',
        isBullish: momScore >= 55,
      ),
      SignalFactor(
        id: 'rsi',
        score: rsiScore,
        weightPct: 10,
        metricValue: 'RSI ${rsi.toStringAsFixed(1)}',
        isBullish: rsiScore >= 55,
      ),
      SignalFactor(
        id: 'volatility',
        score: stabilityScore,
        weightPct: stabWeight,
        metricValue: 'Vol ${volPct.toStringAsFixed(0)}% · DD -${maxDrawdownPct.toStringAsFixed(1)}%',
        isBullish: stabilityScore >= 55,
      ),
      SignalFactor(
        id: 'news',
        score: newsScore,
        weightPct: newsWeight,
        metricValue: newsMetric,
        isBullish: newsScore >= 55,
      ),
      SignalFactor(
        id: 'macro',
        score: macroScore,
        weightPct: 10,
        metricValue:
            'VIX ${macro.vixLevel.toStringAsFixed(1)} · 10Y ${macro.treasury10yPct.toStringAsFixed(2)}%',
        isBullish: macroScore >= 55,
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
    required double? netMarginPct,
    required double? netMarginChangeYoyPct,
    required double? fcfMarginPct,
    required double? roicProxyPct,
    required double? analystBuyPct,
    required bool hasNews,
    required int newsScore,
    required String newsMetric,
    required MacroContext macro,
  }) {
    final peComponent = peRatio <= 0
        ? 45.0
        : peRatio < 18
            ? 84.0
            : peRatio < 28
                ? 72.0
                : peRatio < 40
                    ? 56.0
                    : 34.0;
    final marginAdj = netMarginPct != null ? (netMarginPct - 12.0) * 0.45 : 0.0;
    // Growth quality: penalize margin compression & capital-heavy low-FCF/low-ROIC shifts.
    final marginTrendAdj = netMarginChangeYoyPct != null
        ? netMarginChangeYoyPct.clamp(-10.0, 10.0) * 1.1
        : 0.0;
    final fcfAdj = fcfMarginPct != null
        ? (fcfMarginPct < 5.0
            ? ((fcfMarginPct - 5.0) * 0.6).clamp(-8.0, 0.0)
            : ((fcfMarginPct - 12.0) * 0.35).clamp(0.0, 6.0))
        : 0.0;
    final roicAdj = roicProxyPct != null
        ? ((roicProxyPct - 14.0).clamp(-12.0, 16.0) * 0.45)
        : 0.0;

    // Cap analyst consensus bonus; extreme consensus (>85% Buy) while falling below SMA50
    // signals a crowded trade rather than an extra buy tailwind.
    final isFallingCrowdedConsensus = analystBuyPct != null &&
        analystBuyPct >= 85.0 &&
        sma50 > 0 &&
        currentPrice < sma50;
    final analystAdj = analystBuyPct == null
        ? 0.0
        : isFallingCrowdedConsensus
            ? -3.0
            : (analystBuyPct.clamp(20.0, 80.0) - 55.0) * 0.25;

    final valuationScore = _clampScore(
      peComponent +
          (dividendYieldPct * 3.5) +
          (revenueGrowthPct * 0.7) +
          marginAdj +
          marginTrendAdj +
          fcfAdj +
          roicAdj +
          analystAdj -
          6.0,
    );

    final valueZoneScore = _clampScore(82 - (rangePos * 38));
    final stabilityScore =
        _clampScore(90 - (volPct * 1.15) - (maxDrawdownPct * 0.8));
    final trendAlignment = sma50 > 0
        ? _clampScore(58 + (((currentPrice - sma50) / sma50) * 140))
        : 55;
    final macroScore = macro.macroScore;

    final marginStr =
        netMarginPct != null ? ' · Margin ${netMarginPct.toStringAsFixed(0)}%' : '';
    final roicStr =
        roicProxyPct != null ? ' · ROIC ${roicProxyPct.toStringAsFixed(0)}%' : '';

    final newsWeight = hasNews ? 8 : 0;
    final valWeight = hasNews ? 32 : 36;
    final trendWeight = hasNews ? 15 : 19;

    return <SignalFactor>[
      SignalFactor(
        id: 'valuation',
        score: valuationScore,
        weightPct: valWeight,
        metricValue:
            'P/E ${peRatio.toStringAsFixed(1)} · +${revenueGrowthPct.toStringAsFixed(0)}% rev$marginStr$roicStr',
        isBullish: valuationScore >= 58,
      ),
      SignalFactor(
        id: 'volatility',
        score: stabilityScore,
        weightPct: 20,
        metricValue: 'Vol ${volPct.toStringAsFixed(1)}%',
        isBullish: stabilityScore >= 58,
      ),
      SignalFactor(
        id: 'bollinger',
        score: valueZoneScore,
        weightPct: 15,
        metricValue: 'Range ${(rangePos * 100).round()}%',
        isBullish: valueZoneScore >= 55,
      ),
      SignalFactor(
        id: 'trend',
        score: trendAlignment,
        weightPct: trendWeight,
        metricValue: 'SMA50 ${sma50.toStringAsFixed(1)}',
        isBullish: trendAlignment >= 55,
      ),
      SignalFactor(
        id: 'news',
        score: newsScore,
        weightPct: newsWeight,
        metricValue: newsMetric,
        isBullish: newsScore >= 55,
      ),
      SignalFactor(
        id: 'macro',
        score: macroScore,
        weightPct: 10,
        metricValue:
            'VIX ${macro.vixLevel.toStringAsFixed(1)} · 10Y ${macro.treasury10yPct.toStringAsFixed(2)}%',
        isBullish: macroScore >= 55,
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
