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
  /// Uses profile default (-2%/+4% in Day Trading, -6%/+14% in Offensiv/Risk>=4, off otherwise).
  auto,

  /// No automatic Stop-Loss / Take-Profit (overridden to -6%/+14% on Offensiv Trader).
  off,

  /// Wide room for fluctuations (-12% Stop-Loss / +25% Take-Profit).
  gentle,

  /// Balanced downside & upside triggers (-8% Stop-Loss / +18% Take-Profit).
  standard,

  /// Responsible offensive guardrails (-6% Stop-Loss / +14% Take-Profit, >1:2.3 R:R).
  activeGuard,

  /// Tight downside protection (-4% Stop-Loss / +10% Take-Profit).
  tight,
}

/// Cruise-control inspired autonomy level ("Observer -> Co-pilot -> Autopilot").
enum AiAutonomyMode {
  /// Never trades automatically; only monitors and shows ideas.
  observer,

  /// Prepares actionable 1-tap approval cards and waits for the user's go-ahead.
  copilot,

  /// Trades automatically within the user's budget, safety net, and No-Go zones.
  autopilot,
}

/// EV-inspired 1-tap Drive Modes that configure risk, tempo, safety net, and budget coherently.
enum AiDriveMode {
  /// Calm savings: low risk, tight safety net, generous locked safe pot.
  safeSavings,

  /// Balanced all-round growth & protection.
  allround,

  /// Faster growth: higher risk & tempo, larger active budget.
  growth,

  /// Proactive responsible hunting: high activity, max 20% per stock, mandatory -6% SL / +14% TP.
  activeHunt,

  /// Storm shield: ultra-defensive, tight stop-loss, high locked cash pot.
  shield,
}

/// Simple consumer "taste" focus tilting stock selection without jargon.
enum AiTasteFocus {
  /// Let the AI blend freely across all signals.
  balanced,

  /// Prefer dividend-paying companies.
  dividend,

  /// Prefer steadier, lower-volatility large companies.
  steadyGiants,

  /// Prefer faster-growing companies.
  growth,
}

/// Market weather bucket derived from live VIX and cross-market breadth.
enum MarketWeatherKind {
  calm,
  mixed,
  stormy,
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
    this.autonomyMode = AiAutonomyMode.copilot,
    this.agentBudgetPct = 100.0,
    this.sleepSafeDailyDropPct = 4.0,
    this.pauseOnMarketDrop = true,
    this.tasteFocus = AiTasteFocus.balanced,
    this.blockedCategories = const <MarketCategory>{},
    this.lockedSymbols = const <String>{},
    this.blockedSymbols = const <String>{},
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

  /// Cruise-control autonomy tier (Observer / Co-pilot / Autopilot).
  final AiAutonomyMode autonomyMode;

  /// Monzo Pots-inspired working budget in [20..100]% of total wealth.
  /// The remaining (100 - agentBudgetPct)% stays locked in the user's safe pot.
  final double agentBudgetPct;

  /// Nest-inspired daily drop pause limit in [1..10]% (shown in currency in UI).
  final double sleepSafeDailyDropPct;

  /// Homey-inspired "If market drops sharply -> Pause buys" safety rule.
  final bool pauseOnMarketDrop;

  /// Consumer taste preference (Balanced, Dividend, Steady Giants, Growth).
  final AiTasteFocus tasteFocus;

  /// Roborock-inspired No-Go zones: categories the agent must never buy.
  final Set<MarketCategory> blockedCategories;

  /// Locked holdings the agent must never trim or sell.
  final Set<String> lockedSymbols;

  /// Excluded tickers the agent must never buy.
  final Set<String> blockedSymbols;

  bool get isDefault =>
      riskLevel == 3 &&
      activityTempo == 3 &&
      customCashBufferPct == null &&
      customMaxPositionPct == null &&
      safetyNet == AiSafetyNetPreset.auto &&
      !onlyOpenMarkets &&
      autonomyMode == AiAutonomyMode.copilot &&
      agentBudgetPct == 100.0 &&
      sleepSafeDailyDropPct == 4.0 &&
      pauseOnMarketDrop &&
      tasteFocus == AiTasteFocus.balanced &&
      blockedCategories.isEmpty &&
      lockedSymbols.isEmpty &&
      blockedSymbols.isEmpty;

  /// Locked safe pot percentage (100 - agentBudgetPct), clamped to [0..80]%.
  double get lockedSafePotPct => (100.0 - agentBudgetPct).clamp(0.0, 80.0);

  /// Infers which EV-style Drive Mode best matches the current dials.
  AiDriveMode get activeDriveMode {
    if (safetyNet == AiSafetyNetPreset.tight && riskLevel <= 2) {
      return AiDriveMode.shield;
    }
    if (riskLevel >= 5 &&
        activityTempo >= 5 &&
        safetyNet == AiSafetyNetPreset.activeGuard) {
      return AiDriveMode.activeHunt;
    }
    if (riskLevel <= 2) return AiDriveMode.safeSavings;
    if (riskLevel >= 4) return AiDriveMode.growth;
    return AiDriveMode.allround;
  }

  /// Creates a coherent preset for an EV-style Drive Mode while preserving the
  /// user's No-Go zones, locked holdings, taste focus, and autonomy tier.
  factory AiAssistantTuning.forDriveMode(
    AiDriveMode mode, {
    AiAssistantTuning? current,
  }) {
    final base = current ?? defaults;
    return switch (mode) {
      AiDriveMode.safeSavings => base.copyWith(
          riskLevel: 2,
          activityTempo: 2,
          safetyNet: AiSafetyNetPreset.standard,
          agentBudgetPct: 70.0,
          sleepSafeDailyDropPct: 2.5,
          pauseOnMarketDrop: true,
          clearCustomCashBuffer: true,
          clearCustomMaxPosition: true,
        ),
      AiDriveMode.allround => base.copyWith(
          riskLevel: 3,
          activityTempo: 3,
          safetyNet: AiSafetyNetPreset.standard,
          agentBudgetPct: 85.0,
          sleepSafeDailyDropPct: 4.0,
          pauseOnMarketDrop: true,
          clearCustomCashBuffer: true,
          clearCustomMaxPosition: true,
        ),
      AiDriveMode.growth => base.copyWith(
          riskLevel: 5,
          activityTempo: 4,
          safetyNet: AiSafetyNetPreset.gentle,
          agentBudgetPct: 95.0,
          sleepSafeDailyDropPct: 6.0,
          pauseOnMarketDrop: true,
          clearCustomCashBuffer: true,
          clearCustomMaxPosition: true,
        ),
      AiDriveMode.activeHunt => base.copyWith(
          riskLevel: 5,
          activityTempo: 5,
          safetyNet: AiSafetyNetPreset.activeGuard,
          agentBudgetPct: 95.0,
          customMaxPositionPct: 20.0,
          sleepSafeDailyDropPct: 3.5,
          pauseOnMarketDrop: true,
          clearCustomCashBuffer: true,
        ),
      AiDriveMode.shield => base.copyWith(
          riskLevel: 1,
          activityTempo: 1,
          safetyNet: AiSafetyNetPreset.tight,
          agentBudgetPct: 50.0,
          sleepSafeDailyDropPct: 1.5,
          pauseOnMarketDrop: true,
          clearCustomCashBuffer: true,
          clearCustomMaxPosition: true,
        ),
    };
  }

  /// Applies user dials deterministically to [base] while strictly preserving
  /// baseline values when [isDefault] is true and enforcing the <= 25% cap
  /// (and <= 20% responsible single-stock cap on [InvestmentProfileType.offensiveTrader]).
  InvestmentProfileConfig applyTo(InvestmentProfileConfig base) {
    final clampedRisk = riskLevel.clamp(1, 5);
    final clampedTempo = activityTempo.clamp(1, 5);
    final lockedFloor = lockedSafePotPct;
    if (clampedRisk == 3 &&
        clampedTempo == 3 &&
        customCashBufferPct == null &&
        customMaxPositionPct == null &&
        lockedFloor <= 0.0) {
      return base;
    }

    final riskDelta = clampedRisk - 3; // -2 .. +2
    final tempoDelta = clampedTempo - 3; // -2 .. +2

    final volWeight =
        (base.volatilityPenaltyWeight - (riskDelta * 0.18)).clamp(0.65, 1.60);
    final momTilt =
        (base.momentumTilt + (riskDelta * 3.5)).clamp(-12.0, 12.0);
    final valTilt =
        (base.valuationTilt - (riskDelta * 1.5)).clamp(-6.0, 12.0);

    final nudgedCash =
        (base.minCashReservePct - (riskDelta * 4.0)).clamp(0.0, 50.0);
    final profileHardMax = base.type == InvestmentProfileType.offensiveTrader
        ? 20.0
        : QuantitativeSignalEngine.maxSinglePositionWeightPct;
    final nudgedMaxPos = (base.maxSinglePositionPct + (riskDelta * 2.0)).clamp(
      8.0,
      profileHardMax,
    );

    final baseCash = (customCashBufferPct ?? nudgedCash).clamp(0.0, 50.0);
    final resolvedCash = math.max(baseCash, lockedFloor).clamp(0.0, 80.0);
    final resolvedMaxPos = (customMaxPositionPct ?? nudgedMaxPos).clamp(
      8.0,
      profileHardMax,
    );
    final resolvedMinScore =
        (base.minBuyScoreThreshold - (tempoDelta * 4)).clamp(50, 78);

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

  /// Resolves Stop-Loss and Take-Profit percentages for new buys.
  /// Enforces mandatory -6% SL / +14% TP guardrails on [InvestmentProfileType.offensiveTrader]
  /// and automatically enables -6% / +14% when [safetyNet] is `auto` and [riskLevel] >= 4.
  ({double stopLossPct, double takeProfitPct})? resolvedGuardrailPcts(
    InvestmentProfileType profileType,
  ) {
    final isOffensive = profileType == InvestmentProfileType.offensiveTrader;
    return switch (safetyNet) {
      AiSafetyNetPreset.off =>
        isOffensive ? (stopLossPct: 6.0, takeProfitPct: 14.0) : null,
      AiSafetyNetPreset.gentle => (stopLossPct: 12.0, takeProfitPct: 25.0),
      AiSafetyNetPreset.standard => (stopLossPct: 8.0, takeProfitPct: 18.0),
      AiSafetyNetPreset.activeGuard => (stopLossPct: 6.0, takeProfitPct: 14.0),
      AiSafetyNetPreset.tight => (stopLossPct: 4.0, takeProfitPct: 10.0),
      AiSafetyNetPreset.auto => profileType == InvestmentProfileType.dayTrading
          ? (
              stopLossPct: DayTradingEngine.stopLossPct,
              takeProfitPct: DayTradingEngine.takeProfitPct,
            )
          : (isOffensive || riskLevel >= 4)
              ? (stopLossPct: 6.0, takeProfitPct: 14.0)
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
    AiAutonomyMode? autonomyMode,
    double? agentBudgetPct,
    double? sleepSafeDailyDropPct,
    bool? pauseOnMarketDrop,
    AiTasteFocus? tasteFocus,
    Set<MarketCategory>? blockedCategories,
    Set<String>? lockedSymbols,
    Set<String>? blockedSymbols,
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
      autonomyMode: autonomyMode ?? this.autonomyMode,
      agentBudgetPct:
          (agentBudgetPct ?? this.agentBudgetPct).clamp(20.0, 100.0),
      sleepSafeDailyDropPct:
          (sleepSafeDailyDropPct ?? this.sleepSafeDailyDropPct)
              .clamp(1.0, 10.0),
      pauseOnMarketDrop: pauseOnMarketDrop ?? this.pauseOnMarketDrop,
      tasteFocus: tasteFocus ?? this.tasteFocus,
      blockedCategories: blockedCategories ?? this.blockedCategories,
      lockedSymbols: lockedSymbols ?? this.lockedSymbols,
      blockedSymbols: blockedSymbols ?? this.blockedSymbols,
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
        'autonomyMode': autonomyMode.name,
        'agentBudgetPct': agentBudgetPct,
        'sleepSafeDailyDropPct': sleepSafeDailyDropPct,
        'pauseOnMarketDrop': pauseOnMarketDrop,
        'tasteFocus': tasteFocus.name,
        if (blockedCategories.isNotEmpty)
          'blockedCategories': blockedCategories.map((c) => c.name).toList(),
        if (lockedSymbols.isNotEmpty) 'lockedSymbols': lockedSymbols.toList(),
        if (blockedSymbols.isNotEmpty)
          'blockedSymbols': blockedSymbols.toList(),
      };

  factory AiAssistantTuning.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    final rawCash = (json['customCashBufferPct'] as num?)?.toDouble();
    final rawMax = (json['customMaxPositionPct'] as num?)?.toDouble();
    final rawBudget = (json['agentBudgetPct'] as num?)?.toDouble() ?? 100.0;
    final rawDrop = (json['sleepSafeDailyDropPct'] as num?)?.toDouble() ?? 4.0;
    final blockedCats = <MarketCategory>{
      for (final raw
          in (json['blockedCategories'] as List<dynamic>? ?? const []))
        for (final cat in MarketCategory.values)
          if (cat.name == raw) cat,
    };
    final lockedSyms = <String>{
      for (final s in (json['lockedSymbols'] as List<dynamic>? ?? const []))
        if (s is String && s.isNotEmpty) s,
    };
    final blockedSyms = <String>{
      for (final s in (json['blockedSymbols'] as List<dynamic>? ?? const []))
        if (s is String && s.isNotEmpty) s,
    };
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
      autonomyMode: AiAutonomyMode.values.firstWhere(
        (m) => m.name == json['autonomyMode'],
        orElse: () => AiAutonomyMode.copilot,
      ),
      agentBudgetPct: rawBudget.clamp(20.0, 100.0),
      sleepSafeDailyDropPct: rawDrop.clamp(1.0, 10.0),
      pauseOnMarketDrop: json['pauseOnMarketDrop'] as bool? ?? true,
      tasteFocus: AiTasteFocus.values.firstWhere(
        (t) => t.name == json['tasteFocus'],
        orElse: () => AiTasteFocus.balanced,
      ),
      blockedCategories: blockedCats,
      lockedSymbols: lockedSyms,
      blockedSymbols: blockedSyms,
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
                a.score >= 52 &&
                a.stance != SignalStance.trim &&
                a.stance != SignalStance.sell,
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

/// A single stock on the Flighty-inspired Trade Radar showing how close it is
/// to meeting the agent's buy threshold.
class AgentRadarCandidate {
  const AgentRadarCandidate({
    required this.symbol,
    required this.name,
    required this.score,
    required this.requiredScore,
    required this.category,
    required this.isReadyToTrade,
    this.suggestion,
  });

  final String symbol;
  final String name;
  final int score;
  final int requiredScore;
  final MarketCategory category;
  final bool isReadyToTrade;
  final WealthActionSuggestion? suggestion;

  double get progress => requiredScore > 0
      ? (score / requiredScore).clamp(0.0, 1.0)
      : 0.0;
}

/// Synthesized visual cockpit metrics powering the consumer Agent Dashboard:
/// - 3 Oura-style Rings (Market Weather, Safety, Next Trade Readiness)
/// - Gentler Streak Comfort Band position
/// - Monzo Pots money breakdown (Locked Safe Pot, Protected Stocks, Free Stocks, Agent Cash)
/// - Flighty 4-step Trade Radar
/// - Wealthfront-style 12-month Fan Projection in base currency minor units
class AgentCockpitMetrics {
  const AgentCockpitMetrics({
    required this.marketWeather,
    required this.marketWeatherScore,
    required this.safetyScore,
    required this.nextTradeReadinessPct,
    required this.comfortBandPosition,
    required this.totalWealthMinor,
    required this.lockedPotMinor,
    required this.availableAgentCashMinor,
    required this.protectedStocksMinor,
    required this.freeStocksMinor,
    required this.sleepSafeDropMinor,
    required this.radarStep,
    required this.radarCandidates,
    required this.fanGoodYearDeltaMinor,
    required this.fanTypicalYearDeltaMinor,
    required this.fanBadYearDeltaMinor,
    required this.estimatedMonthlySwingMinor,
    required this.estimatedTradesPerMonth,
  });

  final MarketWeatherKind marketWeather;
  final int marketWeatherScore; // 0..100 (100 = calmest)
  final int safetyScore; // 0..100
  final int nextTradeReadinessPct; // 0..100

  /// 0.0 = ultra calm/room to push, 0.25..0.75 = balanced sweet spot, >0.75 = near upper risk edge.
  final double comfortBandPosition;

  final int totalWealthMinor;
  final int lockedPotMinor;
  final int availableAgentCashMinor;
  final int protectedStocksMinor;
  final int freeStocksMinor;
  final int sleepSafeDropMinor;

  /// 1 = Scanning, 2 = Evaluating, 3 = Safety Check, 4 = Ready to act.
  final int radarStep;
  final List<AgentRadarCandidate> radarCandidates;

  final int fanGoodYearDeltaMinor;
  final int fanTypicalYearDeltaMinor;
  final int fanBadYearDeltaMinor;
  final int estimatedMonthlySwingMinor;
  final String estimatedTradesPerMonth;
}

/// Deterministic calculator for [AgentCockpitMetrics].
abstract final class AgentCockpitCalculator {
  static AgentCockpitMetrics compute({
    required PaperPortfolioState state,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required List<WealthActionSuggestion> wealthPlan,
    required InvestmentProfileConfig effectiveConfig,
    required LocalAiDecision localAiDecision,
    required MacroContext macro,
    required FxRates fx,
    required bool isBusy,
  }) {
    final totalWealth = math.max(1, state.totalWealthMinor(quotes, fx));
    final tuning = state.tuning;

    // 1. Market Weather Ring (VIX + Breadth -> 0..100 calm score)
    final vixPenalty = ((macro.vixLevel - 13.0) * 3.0).clamp(0.0, 55.0);
    final breadthBonus = ((localAiDecision.marketBreadthPct - 50) * 0.45)
        .clamp(-25.0, 25.0);
    final weatherScore = (75.0 - vixPenalty + breadthBonus).round().clamp(12, 98);
    final weatherKind = weatherScore >= 65
        ? MarketWeatherKind.calm
        : weatherScore >= 40
            ? MarketWeatherKind.mixed
            : MarketWeatherKind.stormy;

    // 2. Monzo Pots money breakdown
    final targetLockedMinor =
        (totalWealth * (tuning.lockedSafePotPct / 100.0)).round();
    final lockedPotMinor = math.min(state.cashMinor, targetLockedMinor);
    final availableAgentCashMinor = math.max(0, state.cashMinor - lockedPotMinor);

    var protectedStocksMinor = 0;
    var freeStocksMinor = 0;
    for (final pos in state.positions.values) {
      final q = quotes[pos.symbol];
      if (q == null) continue;
      final liveBase =
          fx.convertMinor(q.priceMinor, q.currency, state.baseCurrency);
      final val = pos.marketValueBaseMinor(liveBase);
      if (pos.hasGuardrails || tuning.lockedSymbols.contains(pos.symbol)) {
        protectedStocksMinor += val;
      } else {
        freeStocksMinor += val;
      }
    }

    // 3. Safety Ring (0..100)
    final cashShare = (state.cashMinor / totalWealth).clamp(0.0, 1.0);
    final totalStocks = protectedStocksMinor + freeStocksMinor;
    final guardedRatio =
        totalStocks > 0 ? (protectedStocksMinor / totalStocks) : 1.0;
    final safetyNetBonus = switch (tuning.safetyNet) {
      AiSafetyNetPreset.tight => 24,
      AiSafetyNetPreset.activeGuard => 21,
      AiSafetyNetPreset.standard => 18,
      AiSafetyNetPreset.gentle => 10,
      AiSafetyNetPreset.auto => 12,
      AiSafetyNetPreset.off => 0,
    };
    final dropGuardBonus = tuning.pauseOnMarketDrop ? 10 : 0;
    final safetyScore = (32 +
            (cashShare * 36) +
            (guardedRatio * 14) +
            safetyNetBonus +
            dropGuardBonus -
            ((tuning.riskLevel - 3) * 5))
        .round()
        .clamp(15, 99);

    // 4. Flighty Radar & Next Trade Readiness Ring
    final requiredScore = effectiveConfig.minBuyScoreThreshold +
        state.learningState.buyThresholdOffset;
    final planBySymbol = <String, WealthActionSuggestion>{
      for (final a in wealthPlan) a.symbol: a,
    };
    final eligibleAssessments = assessments.values.where((a) {
      final q = quotes[a.symbol];
      if (q == null) return false;
      if (tuning.blockedCategories.contains(q.category)) return false;
      if (tuning.blockedSymbols.contains(a.symbol)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final radarCandidates = eligibleAssessments.take(3).map((a) {
      final q = quotes[a.symbol]!;
      final suggestion = planBySymbol[a.symbol];
      return AgentRadarCandidate(
        symbol: a.symbol,
        name: q.name,
        score: a.score,
        requiredScore: requiredScore,
        category: q.category,
        isReadyToTrade: suggestion != null,
        suggestion: suggestion,
      );
    }).toList(growable: false);

    final nextTradeReadinessPct = wealthPlan.isNotEmpty
        ? 100
        : (radarCandidates.isNotEmpty
            ? (radarCandidates.first.progress * 100).round().clamp(10, 98)
            : 20);

    final int radarStep;
    if (isBusy) {
      radarStep = 1;
    } else if (wealthPlan.isNotEmpty) {
      radarStep = 4;
    } else if (nextTradeReadinessPct >= 82) {
      radarStep = 3;
    } else {
      radarStep = 2;
    }

    // 5. Gentler Streak Comfort Band Position (0.0 .. 1.0)
    // Combines invested exposure, user's risk level, and live market turbulence.
    final investedShare = (totalStocks / totalWealth).clamp(0.0, 1.0);
    final turbulencePush = ((100 - weatherScore) / 100.0) * 0.30;
    final riskPush = ((tuning.riskLevel - 1) / 4.0) * 0.42;
    final exposurePush = investedShare * 0.28;
    final comfortBandPosition =
        (0.10 + riskPush + exposurePush + turbulencePush).clamp(0.08, 0.94);

    // 6. Wealthfront-style 12-month Fan Projection in base currency
    final activeFraction = (tuning.agentBudgetPct / 100.0).clamp(0.2, 1.0);
    final typicalAnnualPct =
        (0.045 + (tuning.riskLevel - 1) * 0.016) * activeFraction;
    final spreadAnnualPct =
        (0.055 + (tuning.riskLevel - 1) * 0.032) * activeFraction;
    final fanTypicalYearDeltaMinor = (totalWealth * typicalAnnualPct).round();
    final fanGoodYearDeltaMinor =
        (totalWealth * (typicalAnnualPct + spreadAnnualPct)).round();
    final fanBadYearDeltaMinor =
        (totalWealth * (typicalAnnualPct - spreadAnnualPct * 1.15)).round();
    final estimatedMonthlySwingMinor =
        ((totalWealth * spreadAnnualPct) / 3.46).round();
    final estimatedTradesPerMonth = switch (tuning.activityTempo) {
      1 => '0–1',
      2 => '1–2',
      3 => '2–4',
      4 => '4–7',
      _ => '7–12',
    };

    final sleepSafeDropMinor =
        (totalWealth * (tuning.sleepSafeDailyDropPct / 100.0)).round();

    return AgentCockpitMetrics(
      marketWeather: weatherKind,
      marketWeatherScore: weatherScore,
      safetyScore: safetyScore,
      nextTradeReadinessPct: nextTradeReadinessPct,
      comfortBandPosition: comfortBandPosition,
      totalWealthMinor: totalWealth,
      lockedPotMinor: lockedPotMinor,
      availableAgentCashMinor: availableAgentCashMinor,
      protectedStocksMinor: protectedStocksMinor,
      freeStocksMinor: freeStocksMinor,
      sleepSafeDropMinor: sleepSafeDropMinor,
      radarStep: radarStep,
      radarCandidates: radarCandidates,
      fanGoodYearDeltaMinor: fanGoodYearDeltaMinor,
      fanTypicalYearDeltaMinor: fanTypicalYearDeltaMinor,
      fanBadYearDeltaMinor: fanBadYearDeltaMinor,
      estimatedMonthlySwingMinor: estimatedMonthlySwingMinor,
      estimatedTradesPerMonth: estimatedTradesPerMonth,
    );
  }
}
