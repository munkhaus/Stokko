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
}
