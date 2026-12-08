import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import 'stokko_formatters.dart';

/// Compact editorial signal badge with score dot + stance label.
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
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${assessment.score} · $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bespoke tactile segmented track for Short / Medium / Long time horizon
/// (zero default Material ChoiceChip boilerplate, >= 44 dp touch targets, reflow-safe).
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
    final b = Theme.of(context).brightness;
    final isDark = b == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    // At very large accessibility scales (>= 1.6x), wrap cleanly to avoid crowding.
    if (textScale >= 1.6) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: InvestmentHorizon.values.map((h) {
          final active = h == selected;
          return InkWell(
            key: Key('horizon_chip_${h.name}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(h);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: active
                    ? StokkoColors.ink(b)
                    : StokkoColors.subtleTrack(b),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                StokkoLabels.horizonTitle(l10n, h),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: active
                          ? (isDark ? StokkoColors.inkPrimaryLight : Colors.white)
                          : StokkoColors.ink(b),
                    ),
              ),
            ),
          );
        }).toList(growable: false),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.all(4),
      decoration: BoxDecoration(
        color: StokkoColors.subtleTrack(b),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: InvestmentHorizon.values.map((h) {
          final active = h == selected;
          return Expanded(
            child: InkWell(
              key: Key('horizon_chip_${h.name}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(h);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active ? StokkoColors.ink(b) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  StokkoLabels.horizonTitle(l10n, h),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: active
                            ? (isDark
                                ? StokkoColors.inkPrimaryLight
                                : Colors.white)
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

/// Minimal inline provider & freshness status strip (pack-investing-signals).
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
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 4,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              if (onRefresh != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.refresh_rounded,
                  size: 15,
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

/// Compact pill clearly indicating whether an asset's exchange is currently open
/// (receiving live quotes) or closed (showing last close).
class MarketStatusPill extends StatelessWidget {
  const MarketStatusPill({
    super.key,
    required this.isOpen,
    this.detailed = false,
  });

  final bool isOpen;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final b = theme.brightness;
    final color = isOpen
        ? StokkoColors.positive(b)
        : theme.colorScheme.onSurfaceVariant;
    final label = detailed
        ? (isOpen ? l10n.marketOpenFullLabel : l10n.marketClosedFullLabel)
        : (isOpen ? l10n.marketOpenLabel : l10n.marketClosedLabel);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOpen
            ? color.withValues(alpha: 0.14)
            : StokkoColors.subtleTrack(b),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: isOpen ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
