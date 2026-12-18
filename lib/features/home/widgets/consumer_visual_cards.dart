import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/domain/currency.dart';
import '../../../core/domain/paper_portfolio.dart';
import '../../../core/domain/stock_quote.dart';
import '../../../core/services/stokko_controller.dart';
import '../../../core/theme/stokko_theme.dart';
import '../../../shared/widgets/fintech_visuals.dart';

/// Robinhood / gaming-style smoothly rolling currency display with tabular numerals.
class AnimatedRollingMoney extends StatefulWidget {
  const AnimatedRollingMoney({
    super.key,
    required this.amountMinor,
    required this.currency,
    this.textKey,
    this.style,
    this.showSign = false,
  });

  final int amountMinor;
  final PortfolioCurrency currency;
  final Key? textKey;
  final TextStyle? style;
  final bool showSign;

  @override
  State<AnimatedRollingMoney> createState() => _AnimatedRollingMoneyState();
}

class _AnimatedRollingMoneyState extends State<AnimatedRollingMoney> {
  late int _previousMinor;

  @override
  void initState() {
    super.initState();
    _previousMinor = widget.amountMinor;
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingMoney oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountMinor != widget.amountMinor) {
      _previousMinor = oldWidget.amountMinor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = (widget.style ?? Theme.of(context).textTheme.displaySmall)
        ?.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: _previousMinor.toDouble(),
        end: widget.amountMinor.toDouble(),
      ),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          MoneyFormatter.format(
            value.round(),
            widget.currency,
            showSign: widget.showSign,
          ),
          key: widget.textKey,
          style: baseStyle,
        );
      },
    );
  }
}

/// Collector/Flighty-inspired Stop-Loss ↔ Avg Cost ↔ Current Price ↔ Take-Profit visual scale bar.
class PositionGuardrailBar extends StatelessWidget {
  const PositionGuardrailBar({
    super.key,
    required this.position,
    required this.liveBaseMinor,
    required this.isDa,
  });

  final HoldingPosition position;
  final int liveBaseMinor;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final avgMinor = position.averageCostBaseMinor;
    if (avgMinor <= 0 || liveBaseMinor <= 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final slMinor = position.stopLossBaseMinor ?? (avgMinor * 0.94).round();
    final tpMinor = position.takeProfitBaseMinor ?? (avgMinor * 1.14).round();
    final minMinor = math.min(slMinor, avgMinor - 1);
    final maxMinor = math.max(tpMinor, avgMinor + 1);
    final span = (maxMinor - minMinor).toDouble();
    if (span <= 0) return const SizedBox.shrink();

    final avgFrac = ((avgMinor - minMinor) / span).clamp(0.12, 0.88);
    final liveFrac = ((liveBaseMinor - minMinor) / span).clamp(0.02, 0.98);
    final slPct = ((slMinor - avgMinor) / avgMinor) * 100.0;
    final tpPct = ((tpMinor - avgMinor) / avgMinor) * 100.0;
    final isGain = liveBaseMinor >= avgMinor;
    final activeColor =
        isGain ? StokkoColors.positive(b) : StokkoColors.negative(b);

    return Column(
      key: Key('position_guardrail_bar_${position.symbol}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 16,
          width: double.infinity,
          child: CustomPaint(
            painter: _GuardrailBarPainter(
              avgFrac: avgFrac,
              liveFrac: liveFrac,
              activeColor: activeColor,
              slColor: StokkoColors.negative(b),
              tpColor: StokkoColors.positive(b),
              trackColor: StokkoColors.subtleTrack(b),
              tickColor: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              '▼ SL ${slPct.toStringAsFixed(0)}%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: StokkoColors.negative(b),
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            Text(
              isDa ? 'Gns. 0%' : 'Avg 0%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '▲ TP +${tpPct.toStringAsFixed(0)}%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: StokkoColors.positive(b),
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GuardrailBarPainter extends CustomPainter {
  _GuardrailBarPainter({
    required this.avgFrac,
    required this.liveFrac,
    required this.activeColor,
    required this.slColor,
    required this.tpColor,
    required this.trackColor,
    required this.tickColor,
  });

  final double avgFrac;
  final double liveFrac;
  final Color activeColor;
  final Color slColor;
  final Color tpColor;
  final Color trackColor;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const barH = 6.0;
    final top = cy - barH / 2;
    final avgX = avgFrac * size.width;
    final liveX = liveFrac * size.width;

    // Base track
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, top, size.width, barH),
      const Radius.circular(999),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    // Subtle red left zone (SL) and green right zone (TP)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, top, avgX, barH),
        const Radius.circular(999),
      ),
      Paint()..color = slColor.withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(avgX, top, size.width - avgX, barH),
        const Radius.circular(999),
      ),
      Paint()..color = tpColor.withValues(alpha: 0.14),
    );

    // Active progress fill from avg cost to live price
    final fillLeft = math.min(avgX, liveX);
    final fillW = (liveX - avgX).abs().clamp(2.0, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(fillLeft, top, fillW, barH),
        const Radius.circular(999),
      ),
      Paint()..color = activeColor,
    );

    // Average cost vertical reference tick
    canvas.drawLine(
      Offset(avgX, top - 2),
      Offset(avgX, top + barH + 2),
      Paint()
        ..color = tickColor.withValues(alpha: 0.75)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // Glowing live marker dot
    final clampedDotX = liveX.clamp(6.0, size.width - 6.0);
    canvas.drawCircle(
      Offset(clampedDotX, cy),
      7.0,
      Paint()..color = activeColor.withValues(alpha: 0.24),
    );
    canvas.drawCircle(
      Offset(clampedDotX, cy),
      4.2,
      Paint()..color = activeColor,
    );
    canvas.drawCircle(
      Offset(clampedDotX, cy),
      1.8,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _GuardrailBarPainter oldDelegate) =>
      oldDelegate.avgFrac != avgFrac ||
      oldDelegate.liveFrac != liveFrac ||
      oldDelegate.activeColor != activeColor;
}

/// Pure metrics snapshot for the Oura / Apple Fitness-inspired 3 Portfolio Pulse Rings.
class PortfolioPulseMetrics {
  const PortfolioPulseMetrics({
    required this.investedRatio,
    required this.greenHoldingsCount,
    required this.totalHoldingsCount,
    required this.greenRatio,
    required this.diversificationScore,
    required this.categoryCount,
  });

  final double investedRatio;
  final int greenHoldingsCount;
  final int totalHoldingsCount;
  final double greenRatio;
  final double diversificationScore;
  final int categoryCount;

  static PortfolioPulseMetrics compute(StokkoController controller) {
    final portfolio = controller.portfolio;
    final totalWealth = controller.totalWealthMinor;
    final investedRatio = totalWealth > 0
        ? (controller.holdingsValueMinor / totalWealth).clamp(0.0, 1.0)
        : 0.0;

    final positions = portfolio.positions.values.toList(growable: false);
    if (positions.isEmpty) {
      return PortfolioPulseMetrics(
        investedRatio: investedRatio,
        greenHoldingsCount: 0,
        totalHoldingsCount: 0,
        greenRatio: 0.0,
        diversificationScore: 0.0,
        categoryCount: 0,
      );
    }

    var greenCount = 0;
    var maxWeight = 0.0;
    final categories = <MarketCategory>{};
    final holdingsTotal = controller.holdingsValueMinor;
    for (final p in positions) {
      final q = controller.quotes[p.symbol];
      if (q == null) continue;
      categories.add(q.category);
      if (q.changeMinor >= 0) greenCount++;
      if (holdingsTotal > 0) {
        final w = p.marketValueBaseMinor(controller.livePriceInBaseMinor(q)) /
            holdingsTotal;
        if (w > maxWeight) maxWeight = w;
      }
    }
    final greenRatio = greenCount / positions.length;
    // Healthy diversification rewards >= 4 positions, >= 2 market categories, and no single holding > 25%.
    final countFactor = (positions.length / 5.0).clamp(0.25, 1.0);
    final catFactor = (categories.length / 3.0).clamp(0.35, 1.0);
    final concentrationPenalty =
        maxWeight > 0.25 ? ((maxWeight - 0.25) * 1.4).clamp(0.0, 0.55) : 0.0;
    final divScore =
        ((countFactor * 0.55 + catFactor * 0.45) - concentrationPenalty)
            .clamp(0.15, 1.0);

    return PortfolioPulseMetrics(
      investedRatio: investedRatio,
      greenHoldingsCount: greenCount,
      totalHoldingsCount: positions.length,
      greenRatio: greenRatio,
      diversificationScore: divScore,
      categoryCount: categories.length,
    );
  }
}

/// Oura / Apple Fitness-inspired 3 Portfolio Health Rings card.
class PortfolioPulseRingsCard extends StatelessWidget {
  const PortfolioPulseRingsCard({
    super.key,
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final metrics = PortfolioPulseMetrics.compute(controller);
    if (metrics.totalHoldingsCount == 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDark = b == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final investedColor =
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
    final greenColor = metrics.greenRatio >= 0.5
        ? StokkoColors.positive(b)
        : StokkoColors.negative(b);
    final divColor =
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);

    final rings = <Widget>[
      _PulseRingTile(
        progress: metrics.investedRatio,
        color: investedColor,
        centerText: '${(metrics.investedRatio * 100).round()}%',
        label: isDa ? 'Investeret' : 'Invested',
        subtitle: isDa
            ? 'Mål ${controller.portfolio.tuning.agentBudgetPct.round()}%'
            : 'Target ${controller.portfolio.tuning.agentBudgetPct.round()}%',
      ),
      _PulseRingTile(
        progress: metrics.greenRatio,
        color: greenColor,
        centerText:
            '${metrics.greenHoldingsCount}/${metrics.totalHoldingsCount}',
        label: isDa ? 'Grønne i dag' : 'Green today',
        subtitle: '${(metrics.greenRatio * 100).round()}%',
      ),
      _PulseRingTile(
        progress: metrics.diversificationScore,
        color: divColor,
        centerText: '${(metrics.diversificationScore * 100).round()}',
        label: isDa ? 'Spredning' : 'Balance',
        subtitle: isDa
            ? '${metrics.categoryCount} markeder'
            : '${metrics.categoryCount} markets',
      ),
    ];

    return Container(
      key: const Key('portfolio_pulse_rings_card'),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: StokkoColors.hairline(b)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.track_changes_rounded,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isDa ? 'Portefølje-puls' : 'Portfolio pulse',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (textScale >= 1.5)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceEvenly,
              children: rings,
            )
          else
            Row(
              children: [
                for (final ring in rings) Expanded(child: ring),
              ],
            ),
        ],
      ),
    );
  }
}

class _PulseRingTile extends StatelessWidget {
  const _PulseRingTile({
    required this.progress,
    required this.color,
    required this.centerText,
    required this.label,
    required this.subtitle,
  });

  final double progress;
  final Color color;
  final String centerText;
  final String label;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, animVal, _) {
            return SizedBox(
              width: 56,
              height: 56,
              child: CustomPaint(
                painter: _RingArcPainter(
                  progress: animVal,
                  color: color,
                  trackColor: StokkoColors.subtleTrack(b),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(6),
                      child: Text(
                        centerText,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _RingArcPainter extends CustomPainter {
  _RingArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..strokeWidth = stroke
        ..style = PaintingStyle.stroke,
    );

    if (progress > 0.005) {
      final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..strokeWidth = stroke
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Flighty-inspired context-aware smart-state card (Live Open / Morning Brief / After-Hours Summary)
/// highlighting today's top winner and weakest mover with 1-tap navigation to their 1D chart.
class SmartMarketBriefCard extends StatelessWidget {
  const SmartMarketBriefCard({
    super.key,
    required this.controller,
    required this.isDa,
    required this.onOpenSymbol,
  });

  final StokkoController controller;
  final bool isDa;
  final ValueChanged<String> onOpenSymbol;

  @override
  Widget build(BuildContext context) {
    final portfolio = controller.portfolio;
    final heldQuotes = portfolio.positions.keys
        .map((sym) => controller.quotes[sym])
        .whereType<StockQuote>()
        .toList(growable: false);
    if (heldQuotes.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDark = b == Brightness.dark;
    final nowLocal = DateTime.now();

    final anyOpen = heldQuotes.any((q) => q.isMarketOpenNow) ||
        controller.quotes.values.any((q) => q.isMarketOpenNow);
    final isWeekday = nowLocal.weekday <= DateTime.friday;
    final isPreMarket = !anyOpen && isWeekday && nowLocal.hour < 9;

    final sortedByDay = List<StockQuote>.from(heldQuotes)
      ..sort((a, c) => c.changePct.compareTo(a.changePct));
    final best = sortedByDay.first;
    final worst = sortedByDay.length > 1 ? sortedByDay.last : null;

    final todayTradesCount = portfolio.trades.where((t) {
      final l = t.timestampUtc.toLocal();
      return l.year == nowLocal.year &&
          l.month == nowLocal.month &&
          l.day == nowLocal.day;
    }).length;

    final Color accent;
    final IconData stateIcon;
    final String stateBadge;
    final String headline;

    if (anyOpen) {
      accent = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
      stateIcon = Icons.sensors_rounded;
      stateBadge = isDa ? 'LIVE · BØRS ÅBEN' : 'LIVE · MARKET OPEN';
      headline = isDa
          ? 'Dagens top & bund i din portefølje'
          : 'Today\'s movers in your portfolio';
    } else if (isPreMarket) {
      accent = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      stateIcon = Icons.wb_twilight_rounded;
      stateBadge = isDa ? 'MORGEN-BRIEFING' : 'MORNING BRIEF';
      headline = isDa
          ? 'Klar til børsåbning · ${controller.wealthPlan.length} idéer på radaren'
          : 'Ready for market open · ${controller.wealthPlan.length} ideas queued';
    } else {
      accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
      stateIcon = Icons.nights_stay_rounded;
      stateBadge = isDa ? 'DAGENS OPSUMMERING' : 'DAILY WRAP-UP';
      headline = isDa
          ? 'Børsen er lukket · $todayTradesCount handler i dag'
          : 'Market closed · $todayTradesCount trades today';
    }

    return Container(
      key: const Key('smart_market_brief_card'),
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(stateIcon, size: 13, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      stateBadge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                headline,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MoverChip(
                quote: best,
                tag: isDa ? '🏆 Bedst' : '🏆 Top',
                isPositive: best.changePct >= 0,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onOpenSymbol(best.symbol);
                },
              ),
              if (worst != null && worst.symbol != best.symbol)
                _MoverChip(
                  quote: worst,
                  tag: isDa ? 'Svagest' : 'Laggard',
                  isPositive: worst.changePct >= 0,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onOpenSymbol(worst.symbol);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoverChip extends StatelessWidget {
  const _MoverChip({
    required this.quote,
    required this.tag,
    required this.isPositive,
    required this.onTap,
  });

  final StockQuote quote;
  final String tag;
  final bool isPositive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    final color =
        isPositive ? StokkoColors.positive(b) : StokkoColors.negative(b);
    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TickerAvatar(
                symbol: quote.symbol,
                category: quote.category,
                size: 24,
              ),
              const SizedBox(width: 7),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$tag · ${quote.symbol}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${isPositive ? '▲' : '▼'} ${MoneyFormatter.formatPct(quote.changePct)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
