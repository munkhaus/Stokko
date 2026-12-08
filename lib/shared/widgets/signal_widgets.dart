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

/// High-visibility pill clearly indicating whether an asset's exchange is
/// currently open (live green halo + border) or closed (muted moon badge).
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
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen
            ? color.withValues(alpha: 0.16)
            : StokkoColors.subtleTrack(b),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isOpen
              ? color.withValues(alpha: 0.55)
              : StokkoColors.hairline(b),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isOpen)
            Container(
              width: 12,
              height: 12,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.28),
                shape: BoxShape.circle,
              ),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            )
          else
            Icon(
              Icons.bedtime_outlined,
              size: 12,
              color: color,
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

/// Visual live exchange board showing which major global markets are open now
/// (Denmark/Nordic, Europe, USA, Asia) with 1-tap region filtering.
class GlobalExchangeStatusStrip extends StatelessWidget {
  const GlobalExchangeStatusStrip({
    super.key,
    required this.onSelectRegion,
    this.activeRegionId,
    this.nowUtc,
  });

  final void Function(String regionId) onSelectRegion;
  final String? activeRegionId;
  final DateTime? nowUtc;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final b = theme.brightness;
    final now = nowUtc ?? DateTime.now().toUtc();

    final regions = <({String id, String flag, String name, String ex, String sym})>[
      (id: 'danish', flag: '🇩🇰', name: 'DK', ex: 'CPH', sym: 'NOVO-B.CO'),
      (id: 'europe', flag: '🇪🇺', name: 'EU', ex: 'XETRA', sym: 'SAP.DE'),
      (id: 'usTech', flag: '🇺🇸', name: 'USA', ex: 'NASDAQ', sym: 'AAPL'),
      (id: 'asia', flag: '🇯🇵', name: 'ASIA', ex: 'TSE', sym: '7203.T'),
    ];

    return SingleChildScrollView(
      key: const Key('global_exchange_status_strip'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: regions.map((r) {
          final isOpen = MarketHoursEvaluator.isExchangeOpen(
            exchange: r.ex,
            symbol: r.sym,
            nowUtc: now,
          );
          final selected = activeRegionId == r.id;
          final liveColor = StokkoColors.positive(b);
          final closedColor = theme.colorScheme.onSurfaceVariant;
          final accent = isOpen ? liveColor : closedColor;

          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: InkWell(
              key: Key('exchange_tile_${r.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelectRegion(r.id),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52, minWidth: 96),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isOpen
                      ? liveColor.withValues(alpha: selected ? 0.20 : 0.10)
                      : (selected
                          ? StokkoColors.subtleTrack(b)
                          : StokkoColors.cardSurface(b)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    width: selected ? 1.6 : 1.0,
                    color: isOpen
                        ? liveColor.withValues(alpha: selected ? 0.9 : 0.45)
                        : (selected
                            ? StokkoColors.ink(b)
                            : StokkoColors.hairline(b)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(r.flag, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 5),
                        Text(
                          r.name,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: StokkoColors.ink(b),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isOpen)
                          Container(
                            width: 10,
                            height: 10,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: liveColor.withValues(alpha: 0.30),
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: liveColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Icons.bedtime_outlined,
                            size: 11,
                            color: closedColor,
                          ),
                        const SizedBox(width: 4),
                        Text(
                          isOpen
                              ? l10n.marketOpenLabel
                              : l10n.marketClosedLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: accent,
                            fontWeight:
                                isOpen ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
