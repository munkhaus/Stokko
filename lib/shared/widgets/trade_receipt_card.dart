import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';

/// Strava-inspired visual "Trade Receipt" card displayed inside the trade detail sheet:
/// shows the price journey from Buy ▲ to Sell ▼ (or Buy ▲ to Now ●), hold duration,
/// percentage move, realized/live gain, and execution fee receipt details.
class TradeReceiptCard extends StatelessWidget {
  const TradeReceiptCard({
    super.key,
    required this.trade,
    required this.allTrades,
    required this.quote,
    required this.isDa,
  });

  final TradeRecord trade;
  final List<TradeRecord> allTrades;
  final StockQuote? quote;
  final bool isDa;

  static String formatDurationCompact(Duration d, {required bool isDa}) {
    final safe = d.isNegative ? Duration.zero : d;
    if (safe.inMinutes < 2) return isDa ? 'Lige nu' : 'Just now';
    if (safe.inMinutes < 60) {
      return isDa ? '${safe.inMinutes} min' : '${safe.inMinutes}m';
    }
    if (safe.inHours < 24) {
      final remMin = safe.inMinutes % 60;
      if (remMin == 0) return isDa ? '${safe.inHours}t' : '${safe.inHours}h';
      return isDa
          ? '${safe.inHours}t ${remMin}m'
          : '${safe.inHours}h ${remMin}m';
    }
    final days = safe.inDays;
    final remH = safe.inHours % 24;
    if (remH == 0) return isDa ? '${days}d' : '${days}d';
    return '${days}d $remH${isDa ? 't' : 'h'}';
  }

  TradeRecord? _findMatchingPriorBuy() {
    if (trade.side != TradeSide.sell) return null;
    TradeRecord? best;
    for (final candidate in allTrades) {
      if (candidate.symbol != trade.symbol) continue;
      if (candidate.side != TradeSide.buy) continue;
      if (candidate.timestampUtc.isAfter(trade.timestampUtc)) continue;
      if (best == null ||
          candidate.timestampUtc.isAfter(best.timestampUtc)) {
        best = candidate;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isBuy = trade.side == TradeSide.buy;
    final priorBuy = _findMatchingPriorBuy();
    final nowUtc = DateTime.now().toUtc();

    final double startPrice;
    final double endPrice;
    final DateTime startTimeUtc;
    final DateTime endTimeUtc;
    final String startLabel;
    final String endLabel;

    if (!isBuy && priorBuy != null) {
      startPrice = priorBuy.executionPriceNativeMinor / 100.0;
      endPrice = trade.executionPriceNativeMinor / 100.0;
      startTimeUtc = priorBuy.timestampUtc;
      endTimeUtc = trade.timestampUtc;
      startLabel = isDa ? '▲ Køb' : '▲ Buy';
      endLabel = isDa ? '▼ Salg' : '▼ Sell';
    } else if (isBuy &&
        quote != null &&
        quote!.currency == trade.nativeCurrency) {
      startPrice = trade.executionPriceNativeMinor / 100.0;
      endPrice = quote!.priceMinor / 100.0;
      startTimeUtc = trade.timestampUtc;
      endTimeUtc = nowUtc;
      startLabel = isDa ? '▲ Køb' : '▲ Buy';
      endLabel = isDa ? '● Nu' : '● Now';
    } else {
      startPrice = trade.executionPriceNativeMinor / 100.0;
      endPrice = startPrice;
      startTimeUtc = trade.timestampUtc;
      endTimeUtc = trade.timestampUtc;
      startLabel = isBuy ? (isDa ? '▲ Køb' : '▲ Buy') : (isDa ? '▼ Salg' : '▼ Sell');
      endLabel = isDa ? 'Udført' : 'Filled';
    }

    final pctMove =
        startPrice > 0 ? ((endPrice - startPrice) / startPrice) * 100.0 : 0.0;
    final isPositive = !isBuy
        ? trade.realizedPnlBaseMinor >= 0
        : pctMove >= 0;
    final accentColor =
        isPositive ? StokkoColors.positive(b) : StokkoColors.negative(b);

    // Build mini price journey points from quote history between startTime and endTime.
    final points = <double>[startPrice];
    if (quote != null && quote!.history.isNotEmpty) {
      for (final c in quote!.history) {
        if (c.dateUtc.isAfter(startTimeUtc) && c.dateUtc.isBefore(endTimeUtc)) {
          points.add(c.closeMajor);
        }
      }
    }
    if (points.length == 1) {
      // Smooth 4-point visual arc between start and end when intraday history isn't dense.
      final mid1 = startPrice + (endPrice - startPrice) * 0.35;
      final mid2 = startPrice + (endPrice - startPrice) * 0.72;
      points
        ..add(mid1)
        ..add(mid2);
    }
    points.add(endPrice);

    final duration = endTimeUtc.difference(startTimeUtc);
    final durationLabel = formatDurationCompact(duration, isDa: isDa);
    final durationTitle = !isBuy
        ? (priorBuy != null
            ? (isDa ? 'Holdetid' : 'Held for')
            : (isDa ? 'Tid siden salg' : 'Age'))
        : (isDa ? 'Åben i' : 'Open for');
    final durationDisplay = !isBuy && priorBuy == null
        ? formatDurationCompact(nowUtc.difference(trade.timestampUtc), isDa: isDa)
        : durationLabel;

    final resultText = !isBuy
        ? MoneyFormatter.format(
            trade.realizedPnlBaseMinor,
            trade.baseCurrency,
            showSign: true,
          )
        : MoneyFormatter.format(trade.netBaseMinor, trade.baseCurrency);
    final resultTitle = !isBuy
        ? (isDa ? 'Realiseret' : 'Realized')
        : (isDa ? 'Handelsværdi' : 'Order value');

    final localTime = trade.timestampUtc.toLocal();
    final exactStamp =
        '${localTime.day.toString().padLeft(2, '0')}/${localTime.month.toString().padLeft(2, '0')} '
        '${isDa ? 'kl. ' : ''}'
        '${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}';

    return Container(
      key: const Key('trade_receipt_hero_card'),
      padding: const EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 15,
                    color: accentColor,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      isDa ? 'Handels-kvittering' : 'Trade receipt',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${isPositive ? '▲' : '▼'} ${MoneyFormatter.formatPct(pctMove)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
            width: double.infinity,
            child: CustomPaint(
              painter: _TradeJourneyPainter(
                values: points,
                lineColor: accentColor,
                startColor: StokkoColors.positive(b),
                endColor: isBuy ? accentColor : StokkoColors.negative(b),
                endIsSell: !isBuy,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                '$startLabel · ${MoneyFormatter.format((startPrice * 100).round(), trade.nativeCurrency)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: StokkoColors.positive(b),
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$endLabel · ${MoneyFormatter.format((endPrice * 100).round(), trade.nativeCurrency)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isBuy ? accentColor : StokkoColors.negative(b),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: accentColor.withValues(alpha: 0.20)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _ReceiptStat(
                label: durationTitle,
                value: durationDisplay,
                valueColor: scheme.onSurface,
              ),
              _ReceiptStat(
                label: resultTitle,
                value: resultText,
                valueColor: !isBuy ? accentColor : scheme.onSurface,
              ),
              _ReceiptStat(
                label: isDa ? 'Gebyr' : 'Fee',
                value: MoneyFormatter.format(
                  trade.feeBaseMinor,
                  trade.baseCurrency,
                ),
                valueColor: scheme.onSurfaceVariant,
              ),
              _ReceiptStat(
                label: isDa ? 'Tidspunkt' : 'Executed',
                value: exactStamp,
                valueColor: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiptStat extends StatelessWidget {
  const _ReceiptStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w800,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TradeJourneyPainter extends CustomPainter {
  _TradeJourneyPainter({
    required this.values,
    required this.lineColor,
    required this.startColor,
    required this.endColor,
    required this.endIsSell,
  });

  final List<double> values;
  final Color lineColor;
  final Color startColor;
  final Color endColor;
  final bool endIsSell;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final safeSpan = span < 1e-6 ? 1.0 : span;

    const padX = 10.0;
    const padY = 12.0;
    double xFor(int i) =>
        padX + (i / (values.length - 1)) * (size.width - padX * 2);
    double yFor(double v) {
      if (span < 1e-6) return size.height / 2;
      final norm = (v - minVal) / safeSpan;
      return size.height - padY - (norm * (size.height - padY * 2));
    }

    final line = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = xFor(i);
      final y = yFor(values[i]);
      if (i == 0) {
        line.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        line.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(xFor(values.length - 1), size.height);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            lineColor.withValues(alpha: 0.24),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Start marker (▲ Buy)
    final sx = xFor(0);
    final sy = yFor(values.first);
    canvas.drawCircle(Offset(sx, sy), 7.5, Paint()..color = startColor);
    final upTri = Path()
      ..moveTo(sx, sy - 3.2)
      ..lineTo(sx - 3.3, sy + 2.4)
      ..lineTo(sx + 3.3, sy + 2.4)
      ..close();
    canvas.drawPath(upTri, Paint()..color = Colors.white);

    // End marker (▼ Sell or ● Now)
    final ex = xFor(values.length - 1);
    final ey = yFor(values.last);
    canvas.drawCircle(
      Offset(ex, ey),
      9.5,
      Paint()..color = endColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(Offset(ex, ey), 7.0, Paint()..color = endColor);
    if (endIsSell) {
      final dnTri = Path()
        ..moveTo(ex, ey + 3.2)
        ..lineTo(ex - 3.3, ey - 2.4)
        ..lineTo(ex + 3.3, ey - 2.4)
        ..close();
      canvas.drawPath(dnTri, Paint()..color = Colors.white);
    } else {
      canvas.drawCircle(Offset(ex, ey), 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _TradeJourneyPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}
