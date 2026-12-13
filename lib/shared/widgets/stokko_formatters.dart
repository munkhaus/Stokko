import 'package:flutter/material.dart';

import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';

/// Maps domain enums to localized copy and WCAG-compliant semantic colors.
abstract final class StokkoLabels {
  static String horizonTitle(AppLocalizations l10n, InvestmentHorizon h) =>
      switch (h) {
        InvestmentHorizon.shortTerm => l10n.horizonShort,
        InvestmentHorizon.mediumTerm => l10n.horizonMedium,
        InvestmentHorizon.longTerm => l10n.horizonLong,
      };

  static String horizonSubtitle(AppLocalizations l10n, InvestmentHorizon h) =>
      switch (h) {
        InvestmentHorizon.shortTerm => l10n.horizonShortSub,
        InvestmentHorizon.mediumTerm => l10n.horizonMediumSub,
        InvestmentHorizon.longTerm => l10n.horizonLongSub,
      };

  static String stanceLabel(AppLocalizations l10n, SignalStance s) =>
      switch (s) {
        SignalStance.strongBuy => l10n.stanceStrongBuy,
        SignalStance.buy => l10n.stanceBuy,
        SignalStance.hold => l10n.stanceHold,
        SignalStance.trim => l10n.stanceTrim,
        SignalStance.sell => l10n.stanceSell,
      };

  static Color stanceColor(BuildContext context, SignalStance s) {
    final b = Theme.of(context).brightness;
    return switch (s) {
      SignalStance.strongBuy => StokkoColors.positive(b),
      SignalStance.buy => StokkoColors.positive(b),
      SignalStance.hold => Theme.of(context).colorScheme.primary,
      SignalStance.trim => StokkoColors.warning(b),
      SignalStance.sell => StokkoColors.negative(b),
    };
  }

  static String riskLabel(AppLocalizations l10n, RiskLevel r) => switch (r) {
        RiskLevel.low => l10n.riskLow,
        RiskLevel.medium => l10n.riskMedium,
        RiskLevel.high => l10n.riskHigh,
      };

  static String freshnessLabel(AppLocalizations l10n, DataFreshness f) =>
      switch (f) {
        DataFreshness.live => l10n.freshnessLive,
        DataFreshness.delayed15m => l10n.freshnessDelayed,
        DataFreshness.endOfDay => l10n.freshnessEod,
        DataFreshness.offlineSnapshot => l10n.freshnessOffline,
      };

  static String factorName(AppLocalizations l10n, String id) => switch (id) {
        'rsi' => l10n.factorRsi,
        'trend' => l10n.factorTrend,
        'momentum' => l10n.factorMomentum,
        'volatility' => l10n.factorVolatility,
        'valuation' => l10n.factorValuation,
        'bollinger' => l10n.factorBollinger,
        'macro' => l10n.factorMacro,
        'news' => l10n.factorNews,
        _ => id,
      };

  /// Plain-language human explanation of WHY the signal engine recommends
  /// Strong Buy, Buy, Hold, Trim, or Sell — grounded in the top real factors.
  static String decisionExplanation(
    AppLocalizations l10n,
    StockSignalAssessment assessment, {
    required bool isDanish,
  }) {
    final sorted = List<SignalFactor>.from(assessment.factors)
      ..sort((a, b) => b.score.compareTo(a.score));
    final strongest = sorted.isNotEmpty ? sorted.first : null;
    final second = sorted.length > 1 ? sorted[1] : null;
    final weakest = sorted.isNotEmpty ? sorted.last : null;

    String describe(SignalFactor f) =>
        '${factorName(l10n, f.id)} (${f.metricValue})';

    final horizonName = horizonTitle(l10n, assessment.horizon).toLowerCase();

    if (isDanish) {
      return switch (assessment.stance) {
        SignalStance.strongBuy =>
          'Stærkt køb på $horizonName: ${strongest != null ? describe(strongest) : 'stærk trend'}'
              '${second != null ? ' og ${describe(second)}' : ''} trækker scoren op på ${assessment.score}/100.',
        SignalStance.buy =>
          'Køb på $horizonName: Drevet af ${strongest != null ? describe(strongest) : 'positiv trend'}'
              '${second != null ? ' samt ${describe(second)}' : ''}.',
        SignalStance.hold =>
          'Afvent / Hold: Blandede signaler på $horizonName — ${strongest != null ? describe(strongest) : 'trend'} støtter, '
              'men ${weakest != null ? describe(weakest) : 'risiko'} holder igen.',
        SignalStance.trim =>
          'Reducer risiko på $horizonName: ${weakest != null ? describe(weakest) : 'svagere momentum'} presser scoren ned til ${assessment.score}/100 — overvej at tage delvis gevinst.',
        SignalStance.sell =>
          'Salgssignal på $horizonName: Svag udvikling i ${weakest != null ? describe(weakest) : 'trend og momentum'} (score ${assessment.score}/100) — beskyt formuen.',
      };
    }

    return switch (assessment.stance) {
      SignalStance.strongBuy =>
        'Strong buy for $horizonName: ${strongest != null ? describe(strongest) : 'strong trend'}'
            '${second != null ? ' and ${describe(second)}' : ''} lift the score to ${assessment.score}/100.',
      SignalStance.buy =>
        'Buy for $horizonName: Supported by ${strongest != null ? describe(strongest) : 'positive trend'}'
            '${second != null ? ' and ${describe(second)}' : ''}.',
      SignalStance.hold =>
        'Hold / Wait: Mixed signals for $horizonName — ${strongest != null ? describe(strongest) : 'trend'} helps, '
            'while ${weakest != null ? describe(weakest) : 'risk'} holds it back.',
      SignalStance.trim =>
        'Trim exposure for $horizonName: ${weakest != null ? describe(weakest) : 'softer momentum'} lowers the score to ${assessment.score}/100 — consider locking in partial gains.',
      SignalStance.sell =>
        'Sell signal for $horizonName: Weakness in ${weakest != null ? describe(weakest) : 'trend and momentum'} (score ${assessment.score}/100) — protect capital.',
    };
  }

  /// Plain-language explanation of forward-looking divergence & growth-quality flags.
  static String riskFlagExplanation(
    SignalRiskFlag flag, {
    required bool isDanish,
  }) {
    if (isDanish) {
      return switch (flag) {
        SignalRiskFlag.valueTrapDivergence =>
          'Value-trap advarsel: Stærke bagudskuende nøgletal, men svag kursudvikling — markedet indpriser mulig fremtidig risiko.',
        SignalRiskFlag.marginCompression =>
          'Marginpres: Nettomarginen falder år-over-år trods toplinjevækst.',
        SignalRiskFlag.capexCashDrain =>
          'Kapitaltung vækst: Lav fri pengestrøm (FCF) pga. høje investeringer (CapEx).',
        SignalRiskFlag.crowdedConsensus =>
          'Crowded konsensus: Over 85% købsanbefalinger mens aktien falder under SMA50 — øget skuffelsesrisiko.',
        SignalRiskFlag.structuralNewsRisk =>
          'Nyhedsrisiko: Flere negative eller strukturelle risikonyheder tynger casen.',
      };
    }

    return switch (flag) {
      SignalRiskFlag.valueTrapDivergence =>
        'Value-trap warning: Strong trailing financials, but weak price trend — the market may be pricing in future risk.',
      SignalRiskFlag.marginCompression =>
        'Margin pressure: Net margin is contracting year-over-year despite top-line growth.',
      SignalRiskFlag.capexCashDrain =>
        'Capital-heavy growth: Low free cash flow margin due to heavy CapEx spending.',
      SignalRiskFlag.crowdedConsensus =>
        'Crowded consensus: Over 85% Buy ratings while trading below SMA50 — elevated disappointment risk.',
      SignalRiskFlag.structuralNewsRisk =>
        'Headline risk: Multiple bearish or structural risk headlines weigh on the outlook.',
    };
  }
}
