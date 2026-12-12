/// Pure-Dart consumer tuning controls and plain-language status diagnostics
/// for Stokko's on-device AI assistant.
///
/// Zero Flutter imports, zero cloud calls, 100% deterministic and bounded within
/// Stokko's domain invariants (e.g. max 25% single-stock concentration cap).
library;

import 'dart:math' as math;

import 'currency.dart';
import 'day_trading_engine.dart';
import 'investment_profile.dart';
import 'market_intelligence.dart';
import 'paper_portfolio.dart';
import 'signal_engine.dart';
import 'stock_quote.dart';

/// Consumer-friendly automatic Stop-Loss / Take-Profit safety net presets.
enum AiSafetyNetPreset {
  /// Uses profile default (-2% / +4% in Day Trading, off otherwise).
  auto,

  /// No automatic Stop-Loss / Take-Profit guardrails on new buys.
  off,

  /// Wide room for fluctuations (-12% Stop-Loss / +25% Take-Profit).
  gentle,

  /// Balanced downside & upside triggers (-8% Stop-Loss / +18% Take-Profit).
  standard,

  /// Tight downside protection (-4% Stop-Loss / +10% Take-Profit).
  tight,
}

/// User-adjustable consumer dials sitting cleanly on top of the active profile.
class AiAssistantTuning {
  const AiAssistantTuning({
    this.riskLevel = 3,
    this.activityTempo = 3,
    this.customCashBufferPct,
    this.customMaxPositionPct,
    this.safetyNet = AiSafetyNetPreset.auto,
    this.onlyOpenMarkets = false,
  });

  static const AiAssistantTuning defaults = AiAssistantTuning();

  /// 1 = Very cautious, 2 = Cautious, 3 = Balanced (default), 4 = Bold, 5 = Aggressive.
  final int riskLevel;

  /// 1 = Ultra picky (rare trades), 3 = Normal (default), 5 = Active (more trades).
  final int activityTempo;

  /// Optional user override for minimum cash buffer in [0..50]%.
  final double? customCashBufferPct;

  /// Optional user override for max weight per single stock in [8..25]%.
  final double? customMaxPositionPct;

  /// Automatic Stop-Loss / Take-Profit safety net applied to new buys.
  final AiSafetyNetPreset safetyNet;

  /// When true, new buys wait until the stock's exchange is open for live trading.
  final bool onlyOpenMarkets;

  bool get isDefault =>
      riskLevel == 3 &&
      activityTempo == 3 &&
      customCashBufferPct == null &&
      customMaxPositionPct == null &&
      safetyNet == AiSafetyNetPreset.auto &&
      !onlyOpenMarkets;

  /// Applies user dials deterministically to [base] while strictly preserving
  /// baseline values when [isDefault] is true and enforcing the <= 25% cap.
  InvestmentProfileConfig applyTo(InvestmentProfileConfig base) {
    final clampedRisk = riskLevel.clamp(1, 5);
    final clampedTempo = activityTempo.clamp(1, 5);
    if (clampedRisk == 3 &&
        clampedTempo == 3 &&
        customCashBufferPct == null &&
        customMaxPositionPct == null) {
      return base;
    }

    final riskDelta = clampedRisk - 3; // -2 .. +2
    final tempoDelta = clampedTempo - 3; // -2 .. +2

    final volWeight =
        (base.volatilityPenaltyWeight - (riskDelta * 0.18)).clamp(0.65, 1.60);
    final momTilt =
        (base.momentumTilt + (riskDelta * 3.5)).clamp(-12.0, 12.0);
    final valTilt =
        (base.valuationTilt - (riskDelta * 2.5)).clamp(-10.0, 12.0);

    final nudgedCash =
        (base.minCashReservePct - (riskDelta * 4.0)).clamp(0.0, 50.0);
    final nudgedMaxPos = (base.maxSinglePositionPct + (riskDelta * 2.0)).clamp(
      8.0,
      QuantitativeSignalEngine.maxSinglePositionWeightPct,
    );

    final resolvedCash = (customCashBufferPct ?? nudgedCash).clamp(0.0, 50.0);
    final resolvedMaxPos = (customMaxPositionPct ?? nudgedMaxPos).clamp(
      8.0,
      QuantitativeSignalEngine.maxSinglePositionWeightPct,
    );
    final resolvedMinScore =
        (base.minBuyScoreThreshold - (tempoDelta * 4)).clamp(48, 78);

    return InvestmentProfileConfig(
      type: base.type,
      maxSinglePositionPct:
          double.parse(resolvedMaxPos.toStringAsFixed(1)),
      minCashReservePct: double.parse(resolvedCash.toStringAsFixed(1)),
      volatilityPenaltyWeight:
          double.parse(volWeight.toStringAsFixed(2)),
      momentumTilt: double.parse(momTilt.toStringAsFixed(1)),
      valuationTilt: double.parse(valTilt.toStringAsFixed(1)),
      minBuyScoreThreshold: resolvedMinScore,
    );
  }

  /// Resolves Stop-Loss and Take-Profit percentages for new buys, or null when off.
  ({double stopLossPct, double takeProfitPct})? resolvedGuardrailPcts(
    InvestmentProfileType profileType,
  ) {
    return switch (safetyNet) {
      AiSafetyNetPreset.off => null,
      AiSafetyNetPreset.gentle => (stopLossPct: 12.0, takeProfitPct: 25.0),
      AiSafetyNetPreset.standard => (stopLossPct: 8.0, takeProfitPct: 18.0),
      AiSafetyNetPreset.tight => (stopLossPct: 4.0, takeProfitPct: 10.0),
      AiSafetyNetPreset.auto => profileType == InvestmentProfileType.dayTrading
          ? (
              stopLossPct: DayTradingEngine.stopLossPct,
              takeProfitPct: DayTradingEngine.takeProfitPct,
            )
          : null,
    };
  }

  bool effectiveOnlyOpenMarkets(InvestmentProfileType profileType) =>
      onlyOpenMarkets || profileType == InvestmentProfileType.dayTrading;

  AiAssistantTuning copyWith({
    int? riskLevel,
    int? activityTempo,
    double? customCashBufferPct,
    bool clearCustomCashBuffer = false,
    double? customMaxPositionPct,
    bool clearCustomMaxPosition = false,
    AiSafetyNetPreset? safetyNet,
    bool? onlyOpenMarkets,
  }) {
    return AiAssistantTuning(
      riskLevel: (riskLevel ?? this.riskLevel).clamp(1, 5),
      activityTempo: (activityTempo ?? this.activityTempo).clamp(1, 5),
      customCashBufferPct: clearCustomCashBuffer
          ? null
          : (customCashBufferPct ?? this.customCashBufferPct)?.clamp(0.0, 50.0),
      customMaxPositionPct: clearCustomMaxPosition
          ? null
          : (customMaxPositionPct ?? this.customMaxPositionPct)?.clamp(
              8.0,
              QuantitativeSignalEngine.maxSinglePositionWeightPct,
            ),
      safetyNet: safetyNet ?? this.safetyNet,
      onlyOpenMarkets: onlyOpenMarkets ?? this.onlyOpenMarkets,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'riskLevel': riskLevel,
        'activityTempo': activityTempo,
        if (customCashBufferPct != null)
          'customCashBufferPct': customCashBufferPct,
        if (customMaxPositionPct != null)
          'customMaxPositionPct': customMaxPositionPct,
        'safetyNet': safetyNet.name,
        'onlyOpenMarkets': onlyOpenMarkets,
      };

  factory AiAssistantTuning.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    final rawCash = (json['customCashBufferPct'] as num?)?.toDouble();
    final rawMax = (json['customMaxPositionPct'] as num?)?.toDouble();
    return AiAssistantTuning(
      riskLevel: ((json['riskLevel'] as num?)?.toInt() ?? 3).clamp(1, 5),
      activityTempo:
          ((json['activityTempo'] as num?)?.toInt() ?? 3).clamp(1, 5),
      customCashBufferPct: rawCash?.clamp(0.0, 50.0),
      customMaxPositionPct: rawMax?.clamp(
        8.0,
        QuantitativeSignalEngine.maxSinglePositionWeightPct,
      ),
      safetyNet: AiSafetyNetPreset.values.firstWhere(
        (p) => p.name == json['safetyNet'],
        orElse: () => AiSafetyNetPreset.auto,
      ),
      onlyOpenMarkets: json['onlyOpenMarkets'] as bool? ?? false,
    );
  }
}

/// High-level consumer reason explaining what the AI assistant is doing right now
/// and why trades are (or aren't) happening.
enum AiAssistantStateKind {
  workingNow,
  pausedWithSuggestions,
  autopilotReadyWithSuggestions,
  dailyLossLimitReached,
  marketsClosedWaiting,
  cashBufferProtecting,
  waitingForBetterOpportunity,
  feeProtectionHolding,
  portfolioBalanced,
}

/// Grounded snapshot of what Stokko's AI assistant is doing right now.
class AiAssistantStatusSnapshot {
  const AiAssistantStatusSnapshot({
    required this.kind,
    required this.autopilotEnabled,
    required this.suggestionCount,
    required this.openExchangeCount,
    required this.totalQuoteCount,
    required this.currentCashPct,
    required this.targetCashBufferPct,
    required this.requiredBuyScore,
    required this.topSuggestedSymbols,
    this.closestCandidateSymbol,
    this.closestCandidateName,
    this.closestCandidateScore,
  });

  final AiAssistantStateKind kind;
  final bool autopilotEnabled;
  final int suggestionCount;
  final int openExchangeCount;
  final int totalQuoteCount;
  final double currentCashPct;
  final double targetCashBufferPct;
  final int requiredBuyScore;
  final List<String> topSuggestedSymbols;
  final String? closestCandidateSymbol;
  final String? closestCandidateName;
  final int? closestCandidateScore;

  bool get allExchangesClosed => openExchangeCount == 0;

  bool get canUnlockMoreByTuning =>
      kind == AiAssistantStateKind.cashBufferProtecting ||
      kind == AiAssistantStateKind.waitingForBetterOpportunity ||
      kind == AiAssistantStateKind.marketsClosedWaiting;
}

/// Pure-Dart diagnostic & plain-language explanation helpers for consumer UI.
abstract final class AiAssistantDiagnostics {
  static AiAssistantStatusSnapshot evaluate({
    required PaperPortfolioState state,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required List<WealthActionSuggestion> wealthPlan,
    required InvestmentProfileConfig effectiveConfig,
    required FxRates fx,
    required bool isBusy,
    DateTime? nowUtc,
  }) {
    final evalUtc = nowUtc ?? DateTime.now().toUtc();
    final openCount =
        quotes.values.where((q) => q.isMarketOpenAt(evalUtc)).length;
    final currentCashPct = state.cashAllocationPct(quotes, fx);
    final effectiveMinBuyScore = effectiveConfig.minBuyScoreThreshold +
        state.learningState.buyThresholdOffset;
    final topSymbols =
        wealthPlan.take(3).map((a) => a.symbol).toList(growable: false);

    StockSignalAssessment? bestNonOwnedOrUnderweight;
    for (final a in assessments.values) {
      if (bestNonOwnedOrUnderweight == null ||
          a.score > bestNonOwnedOrUnderweight.score) {
        bestNonOwnedOrUnderweight = a;
      }
    }
    final bestQuote = bestNonOwnedOrUnderweight != null
        ? quotes[bestNonOwnedOrUnderweight.symbol]
        : null;

    AiAssistantStateKind kind;
    if (isBusy) {
      kind = AiAssistantStateKind.workingNow;
    } else if (wealthPlan.isNotEmpty) {
      kind = state.aiAutoTradeEnabled
          ? AiAssistantStateKind.autopilotReadyWithSuggestions
          : AiAssistantStateKind.pausedWithSuggestions;
    } else {
      final isDayTrading =
          state.profileType == InvestmentProfileType.dayTrading;
      final totalWealth = state.totalWealthMinor(quotes, fx);
      final minCashFloorMinor =
          (totalWealth * (effectiveConfig.minCashReservePct / 100.0)).round();
      final deployableCash = math.max(0, state.cashMinor - minCashFloorMinor);
      final minFee = PaperTradingEngine.minFeeMinorFor(state.baseCurrency);

      final qualifyingBuys = assessments.values
          .where(
            (a) =>
                a.score >= effectiveMinBuyScore &&
                (a.stance == SignalStance.strongBuy ||
                    a.stance == SignalStance.buy),
          )
          .toList(growable: false);

      final requireOpenMarkets =
          state.tuning.effectiveOnlyOpenMarkets(state.profileType);
      final openQualifyingBuys = qualifyingBuys.where((a) {
        final q = quotes[a.symbol];
        return q != null && q.isMarketOpenAt(evalUtc);
      }).toList(growable: false);

      if (isDayTrading &&
          state.todayChangePct(quotes, fx) <=
              DayTradingEngine.dailyLossLimitPct) {
        kind = AiAssistantStateKind.dailyLossLimitReached;
      } else if (deployableCash <= minFee * 4) {
        kind = AiAssistantStateKind.cashBufferProtecting;
      } else if (qualifyingBuys.isEmpty) {
        kind = AiAssistantStateKind.waitingForBetterOpportunity;
      } else if (requireOpenMarkets && openQualifyingBuys.isEmpty) {
        kind = AiAssistantStateKind.marketsClosedWaiting;
      } else {
        // Check whether candidates were skipped due to already owning target weight
        // vs. fee-hurdle protection.
        var anyUnderTargetWeight = false;
        for (final a
            in (requireOpenMarkets ? openQualifyingBuys : qualifyingBuys)) {
          final q = quotes[a.symbol];
          if (q == null) continue;
          final liveBase =
              fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
          final existing = state.positions[a.symbol];
          final currentVal =
              existing == null ? 0 : existing.marketValueBaseMinor(liveBase);
          final currentWeight =
              totalWealth > 0 ? (currentVal / totalWealth) * 100.0 : 0.0;
          if (currentWeight < a.targetAllocationPct - 1.5) {
            anyUnderTargetWeight = true;
            break;
          }
        }
        kind = anyUnderTargetWeight
            ? AiAssistantStateKind.feeProtectionHolding
            : AiAssistantStateKind.portfolioBalanced;
      }
    }

    return AiAssistantStatusSnapshot(
      kind: kind,
      autopilotEnabled: state.aiAutoTradeEnabled,
      suggestionCount: wealthPlan.length,
      openExchangeCount: openCount,
      totalQuoteCount: quotes.length,
      currentCashPct: double.parse(currentCashPct.toStringAsFixed(0)),
      targetCashBufferPct: effectiveConfig.minCashReservePct,
      requiredBuyScore: effectiveMinBuyScore,
      topSuggestedSymbols: topSymbols,
      closestCandidateSymbol: bestNonOwnedOrUnderweight?.symbol,
      closestCandidateName: bestQuote?.name,
      closestCandidateScore: bestNonOwnedOrUnderweight?.score,
    );
  }

  /// Computes the live WealthActionSuggestion list for candidate tuning/horizon
  /// without mutating portfolio state (powers Airbnb-style live tuner preview).
  static List<WealthActionSuggestion> previewPlanForTuning({
    required PaperPortfolioState state,
    required AiAssistantTuning candidateTuning,
    required InvestmentProfileConfig baseConfig,
    required Map<String, StockQuote> quotes,
    required FxRates fx,
    required MacroContext macro,
    required Map<String, CompanyFundamentals> fundamentals,
    required Map<String, NewsSentimentSummary> newsSentiment,
    InvestmentHorizon? candidateHorizon,
  }) {
    final horizon = candidateHorizon ?? state.horizon;
    final effectiveCfg = candidateTuning.applyTo(baseConfig);
    final candidateState = state.copyWith(
      horizon: horizon,
      tuning: candidateTuning,
    );
    final candidateAssessments = <String, StockSignalAssessment>{
      for (final q in quotes.values)
        q.symbol: QuantitativeSignalEngine.evaluate(
          q,
          horizon,
          macro: macro,
          fundamentals: fundamentals[q.symbol],
          newsSentiment: newsSentiment[q.symbol],
          profileConfig: effectiveCfg,
          learningState: state.learningState,
        ),
    };
    return PaperTradingEngine.buildWealthPlan(
      state: candidateState,
      quotes: quotes,
      assessments: candidateAssessments,
      fx: fx,
      profileConfig: effectiveCfg,
    );
  }

  /// Plain, jargon-free 1-sentence explanation of why a stock is rated Buy/Hold/Sell.
  static String consumerReason(
    StockSignalAssessment assessment, {
    required bool isDanish,
  }) {
    final sorted = List<SignalFactor>.from(assessment.factors)
      ..sort((a, b) => b.score.compareTo(a.score));
    final topId = sorted.isNotEmpty ? sorted.first.id : 'trend';
    final weakId = sorted.isNotEmpty ? sorted.last.id : 'volatility';

    String driverDa(String id) => switch (id) {
          'trend' => 'kursen er i en sund opadgående retning',
          'momentum' => 'aktien har stærkt medvind i markedet',
          'valuation' => 'prisen ser fornuftig ud i forhold til indtjeningen',
          'volatility' => 'udsvingene er rolige og stabile',
          'rsi' => 'aktien ser attraktivt prissat ud efter nylig bevægelse',
          'bollinger' => 'kursen ligger i en gunstig købszone',
          'news' => 'nyhedsstrømmen omkring selskabet er positiv',
          'macro' => 'det generelle markedsklima støtter op',
          _ => 'flere nøgletal peger samme vej',
        };

    String driverEn(String id) => switch (id) {
          'trend' => 'the price is in a healthy upward trend',
          'momentum' => 'the stock has strong market momentum',
          'valuation' => 'the price looks reasonable relative to earnings',
          'volatility' => 'price swings remain calm and steady',
          'rsi' => 'recent price movement left an attractive entry level',
          'bollinger' => 'the stock trades in a favorable price zone',
          'news' => 'recent company news coverage leans positive',
          'macro' => 'broader market conditions are supportive',
          _ => 'multiple indicators point in the same direction',
        };

    String dragDa(String id) => switch (id) {
          'trend' => 'kursretningen er begyndt at flade ud',
          'momentum' => 'tempoet i stigningen er aftaget',
          'valuation' => 'aktien er blevet dyr i forhold til indtjeningen',
          'volatility' => 'kursen svinger mere end normalt',
          'rsi' => 'aktien er steget hurtigt på kort tid',
          'news' => 'nyhederne er blandede lige nu',
          _ => 'signalerne trækker i hver sin retning',
        };

    String dragEn(String id) => switch (id) {
          'trend' => 'the price trend has started to soften',
          'momentum' => 'recent upward momentum has cooled off',
          'valuation' => 'the stock looks pricey relative to earnings',
          'volatility' => 'price swings are wider than usual',
          'rsi' => 'the stock rose very quickly in the short term',
          'news' => 'recent news headlines are mixed',
          _ => 'signals pull in mixed directions right now',
        };

    if (isDanish) {
      return switch (assessment.stance) {
        SignalStance.strongBuy || SignalStance.buy =>
          'Vurdering ${assessment.score}/100 — ${driverDa(topId)}.',
        SignalStance.hold =>
          'Vurdering ${assessment.score}/100 — afvent, da ${dragDa(weakId)}.',
        SignalStance.trim || SignalStance.sell =>
          'Vurdering ${assessment.score}/100 — overvej at sælge ned, fordi ${dragDa(weakId)}.',
      };
    }

    return switch (assessment.stance) {
      SignalStance.strongBuy || SignalStance.buy =>
        'Score ${assessment.score}/100 — ${driverEn(topId)}.',
      SignalStance.hold =>
        'Score ${assessment.score}/100 — hold for now while ${dragEn(weakId)}.',
      SignalStance.trim || SignalStance.sell =>
        'Score ${assessment.score}/100 — consider trimming because ${dragEn(weakId)}.',
    };
  }
}
