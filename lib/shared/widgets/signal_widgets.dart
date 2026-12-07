import 'package:flutter/material.dart';

import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import 'stokko_formatters.dart';

/// Compact accessible pill displaying the 0-100 score and quantitative stance.
class SignalBadge extends StatelessWidget {
  const SignalBadge({
    super.key,
    required this.assessment,
    this.compact = false,
  });

  final StockSignalAssessment assessment;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final color = StokkoLabels.stanceColor(context, assessment.stance);
    final label = StokkoLabels.stanceLabel(l10n, assessment.stance);

    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${assessment.score} · $label',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

/// Reflow-safe (>= 44 dp touch target) time horizon selector for Short/Medium/Long.
class HorizonSelectorBar extends StatelessWidget {
  const HorizonSelectorBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final InvestmentHorizon selected;
  final ValueChanged<InvestmentHorizon> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: InvestmentHorizon.values.map((h) {
        final isSelected = h == selected;
        return ChoiceChip(
          key: Key('horizon_chip_${h.name}'),
          label: Text(StokkoLabels.horizonTitle(l10n, h)),
          selected: isSelected,
          onSelected: (_) => onSelected(h),
        );
      }).toList(growable: false),
    );
  }
}

/// Mandatory provider & data freshness attribution badge (pack-investing-signals).
class FreshnessChip extends StatelessWidget {
  const FreshnessChip({
    super.key,
    required this.providerName,
    required this.freshness,
    this.onRefresh,
    this.isRefreshing = false,
  });

  final String providerName;
  final DataFreshness freshness;
  final VoidCallback? onRefresh;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final b = Theme.of(context).brightness;
    final dotColor = switch (freshness) {
      DataFreshness.live => StokkoColors.positive(b),
      DataFreshness.delayed15m => Theme.of(context).colorScheme.primary,
      DataFreshness.endOfDay => StokkoColors.warning(b),
      DataFreshness.offlineSnapshot => Theme.of(context).colorScheme.outline,
    };

    final label =
        '$providerName · ${StokkoLabels.freshnessLabel(l10n, freshness)}';

    return InkWell(
      onTap: isRefreshing ? null : onRefresh,
      borderRadius: BorderRadius.circular(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isRefreshing ? l10n.refreshing : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (onRefresh != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.refresh,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
