import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Compact crisp sparkline chart with subtle gradient fade for stock rows.
class SparklineChart extends StatelessWidget {
  const SparklineChart({
    super.key,
    required this.values,
    required this.color,
    this.width = 68,
    this.height = 30,
  });

  final List<double> values;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(values: values, color: color),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final safeSpan = span < 1e-6 ? 1.0 : span;

    final path = Path();
    final fill = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minVal) / safeSpan;
      final y = size.height - (norm * (size.height - 4)) - 2;
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(size.width, size.height);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// A visual Buy (▲) or Sell (▼) execution marker plotted directly on [PriceHistoryChart].
class ChartTradeMarker {
  const ChartTradeMarker({
    required this.index,
    required this.isBuy,
    required this.priceMajor,
    this.count = 1,
  });

  final int index;
  final bool isBuy;
  final double priceMajor;
  final int count;
}

/// Robinhood / Fey-style interactive touch-scrubbing price chart with SMA20 overlay,
/// live crosshair indicator, optional Buy/Sell ▲▼ execution markers, and haptic selection feedback.
class PriceHistoryChart extends StatefulWidget {
  const PriceHistoryChart({
    super.key,
    required this.closes,
    required this.lineColor,
    required this.smaColor,
    this.height = 186,
    this.baseline,
    this.avgCostLine,
    this.avgCostColor,
    this.tradeMarkers = const <ChartTradeMarker>[],
    this.buyMarkerColor = const Color(0xFF059669),
    this.sellMarkerColor = const Color(0xFFDC2626),
    this.showSma = true,
    this.onScrubIndexChanged,
  });

  final List<double> closes;
  final Color lineColor;
  final Color smaColor;
  final double height;
  final double? baseline;
  final double? avgCostLine;
  final Color? avgCostColor;
  final List<ChartTradeMarker> tradeMarkers;
  final Color buyMarkerColor;
  final Color sellMarkerColor;
  final bool showSma;
  final ValueChanged<int?>? onScrubIndexChanged;

  @override
  State<PriceHistoryChart> createState() => _PriceHistoryChartState();
}

class _PriceHistoryChartState extends State<PriceHistoryChart> {
  int? _scrubIndex;

  void _updateScrub(Offset localPosition, double width) {
    if (widget.closes.length < 2 || width <= 0) return;
    final frac = (localPosition.dx / width).clamp(0.0, 1.0);
    final idx = (frac * (widget.closes.length - 1)).round();
    if (idx != _scrubIndex) {
      HapticFeedback.selectionClick();
      setState(() => _scrubIndex = idx);
      widget.onScrubIndexChanged?.call(idx);
    }
  }

  void _clearScrub() {
    if (_scrubIndex != null) {
      setState(() => _scrubIndex = null);
      widget.onScrubIndexChanged?.call(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateScrub(d.localPosition, w),
          onHorizontalDragStart: (d) => _updateScrub(d.localPosition, w),
          onHorizontalDragUpdate: (d) => _updateScrub(d.localPosition, w),
          onHorizontalDragEnd: (_) => _clearScrub(),
          onTapUp: (_) => _clearScrub(),
          child: SizedBox(
            width: double.infinity,
            height: widget.height,
            child: CustomPaint(
              painter: _HistoryChartPainter(
                closes: widget.closes,
                lineColor: widget.lineColor,
                smaColor: widget.smaColor,
                gridColor: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.30),
                baseline: widget.baseline,
                baselineColor: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant
                    .withValues(alpha: 0.55),
                avgCostLine: widget.avgCostLine,
                avgCostColor: widget.avgCostColor ??
                    Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.7),
                tradeMarkers: widget.tradeMarkers,
                buyMarkerColor: widget.buyMarkerColor,
                sellMarkerColor: widget.sellMarkerColor,
                showSma: widget.showSma,
                scrubIndex: _scrubIndex,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HistoryChartPainter extends CustomPainter {
  _HistoryChartPainter({
    required this.closes,
    required this.lineColor,
    required this.smaColor,
    required this.gridColor,
    required this.baseline,
    required this.baselineColor,
    required this.avgCostLine,
    required this.avgCostColor,
    required this.tradeMarkers,
    required this.buyMarkerColor,
    required this.sellMarkerColor,
    required this.showSma,
    required this.scrubIndex,
  });

  final List<double> closes;
  final Color lineColor;
  final Color smaColor;
  final Color gridColor;
  final double? baseline;
  final Color baselineColor;
  final double? avgCostLine;
  final Color avgCostColor;
  final List<ChartTradeMarker> tradeMarkers;
  final Color buyMarkerColor;
  final Color sellMarkerColor;
  final bool showSma;
  final int? scrubIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (closes.length < 2) return;
    var minVal = closes.reduce(math.min);
    var maxVal = closes.reduce(math.max);
    if (baseline != null && baseline! > 0) {
      minVal = math.min(minVal, baseline!);
      maxVal = math.max(maxVal, baseline!);
    }
    if (avgCostLine != null && avgCostLine! > 0) {
      minVal = math.min(minVal, avgCostLine!);
      maxVal = math.max(maxVal, avgCostLine!);
    }
    final span = (maxVal - minVal).abs();
    final safeSpan = span < 1e-6 ? 1.0 : span;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    for (final frac in <double>[0.2, 0.5, 0.8]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double xFor(int i) => (i / (closes.length - 1)) * size.width;
    double yFor(double v) {
      final norm = (v - minVal) / safeSpan;
      return size.height - 14 - (norm * (size.height - 28));
    }

    void drawDashedHLine(double value, Color color, {double strokeWidth = 1.2}) {
      final y = yFor(value);
      final dashPaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth;
      const dashW = 4.0;
      const gapW = 4.0;
      var dx = 0.0;
      while (dx < size.width) {
        canvas.drawLine(
          Offset(dx, y),
          Offset(math.min(dx + dashW, size.width), y),
          dashPaint,
        );
        dx += dashW + gapW;
      }
    }

    if (baseline != null && baseline! > 0) {
      drawDashedHLine(baseline!, baselineColor);
    }
    if (avgCostLine != null && avgCostLine! > 0) {
      drawDashedHLine(
        avgCostLine!,
        avgCostColor.withValues(alpha: 0.72),
        strokeWidth: 1.4,
      );
    }

    final linePath = Path();
    final fillPath = Path();
    for (var i = 0; i < closes.length; i++) {
      final x = xFor(i);
      final y = yFor(closes[i]);
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            lineColor.withValues(alpha: 0.28),
            lineColor.withValues(alpha: 0.01),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // 20-day SMA overlay line (omitted on 1D intraday charts).
    if (showSma && closes.length >= 20) {
      final smaPath = Path();
      var started = false;
      for (var i = 19; i < closes.length; i++) {
        var sum = 0.0;
        for (var j = i - 19; j <= i; j++) {
          sum += closes[j];
        }
        final sma = sum / 20.0;
        final x = xFor(i);
        final y = yFor(sma);
        if (!started) {
          smaPath.moveTo(x, y);
          started = true;
        } else {
          smaPath.lineTo(x, y);
        }
      }
      canvas.drawPath(
        smaPath,
        Paint()
          ..color = smaColor.withValues(alpha: 0.78)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }

    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Active scrub crosshair or pulsing end-point dot.
    final activeIdx = scrubIndex ?? (closes.length - 1);
    final dotX = xFor(activeIdx);
    final dotY = yFor(closes[activeIdx]);

    if (scrubIndex != null) {
      canvas.drawLine(
        Offset(dotX, 0),
        Offset(dotX, size.height),
        Paint()
          ..color = lineColor.withValues(alpha: 0.45)
          ..strokeWidth = 1.4,
      );
    }

    canvas.drawCircle(
      Offset(dotX, dotY),
      7.5,
      Paint()..color = lineColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      Offset(dotX, dotY),
      4.0,
      Paint()..color = lineColor,
    );

    // Draw crisp Buy (▲ green) and Sell (▼ coral) execution arrow markers on the curve.
    for (final m in tradeMarkers) {
      if (m.index < 0 || m.index >= closes.length) continue;
      final mx = xFor(m.index).clamp(10.0, size.width - 10.0);
      final my = yFor(closes[m.index]);
      final color = m.isBuy ? buyMarkerColor : sellMarkerColor;
      final badgeY = m.isBuy
          ? math.min(size.height - 11.0, my + 12.0)
          : math.max(11.0, my - 12.0);

      // Soft halo + crisp circle + directional triangle arrow
      canvas.drawCircle(
        Offset(mx, badgeY),
        8.5,
        Paint()..color = color.withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        Offset(mx, badgeY),
        6.5,
        Paint()..color = color,
      );

      final tri = Path();
      if (m.isBuy) {
        // Upward arrow ▲
        tri
          ..moveTo(mx, badgeY - 3.2)
          ..lineTo(mx - 3.4, badgeY + 2.4)
          ..lineTo(mx + 3.4, badgeY + 2.4)
          ..close();
      } else {
        // Downward arrow ▼
        tri
          ..moveTo(mx, badgeY + 3.2)
          ..lineTo(mx - 3.4, badgeY - 2.4)
          ..lineTo(mx + 3.4, badgeY - 2.4)
          ..close();
      }
      canvas.drawPath(tri, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _HistoryChartPainter oldDelegate) =>
      oldDelegate.closes != closes ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.baseline != baseline ||
      oldDelegate.avgCostLine != avgCostLine ||
      oldDelegate.tradeMarkers != tradeMarkers ||
      oldDelegate.showSma != showSma ||
      oldDelegate.scrubIndex != scrubIndex;
}

/// Editorial portfolio trajectory chart with a dashed starting-capital baseline,
/// smooth directional wash, and a live terminal dot so users immediately see
/// whether their portfolio is heading up or down at a glance.
class PortfolioTrendChart extends StatelessWidget {
  const PortfolioTrendChart({
    super.key,
    required this.values,
    required this.baseline,
    required this.lineColor,
    required this.baselineColor,
    this.height = 68,
  });

  final List<double> values;
  final double baseline;
  final Color lineColor;
  final Color baselineColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _PortfolioTrendPainter(
          values: values,
          baseline: baseline,
          lineColor: lineColor,
          baselineColor: baselineColor,
        ),
      ),
    );
  }
}

class _PortfolioTrendPainter extends CustomPainter {
  _PortfolioTrendPainter({
    required this.values,
    required this.baseline,
    required this.lineColor,
    required this.baselineColor,
  });

  final List<double> values;
  final double baseline;
  final Color lineColor;
  final Color baselineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final rawMin = math.min(values.reduce(math.min), baseline);
    final rawMax = math.max(values.reduce(math.max), baseline);
    final span = (rawMax - rawMin).abs();
    final pad = span < 1e-3 ? math.max(1.0, baseline * 0.02) : span * 0.14;
    final minVal = rawMin - pad;
    final maxVal = rawMax + pad;
    final safeSpan = (maxVal - minVal).abs() < 1e-6 ? 1.0 : (maxVal - minVal);

    double xFor(int i) => (i / (values.length - 1)) * (size.width - 8) + 2;
    double yFor(double v) {
      final norm = (v - minVal) / safeSpan;
      return size.height - 6 - (norm * (size.height - 12));
    }

    // Dashed starting-capital baseline so up vs. down is unmistakable.
    final baseY = yFor(baseline);
    final dashPaint = Paint()
      ..color = baselineColor
      ..strokeWidth = 1.2;
    const dashW = 4.0;
    const gapW = 4.0;
    var dx = 0.0;
    while (dx < size.width) {
      canvas.drawLine(
        Offset(dx, baseY),
        Offset(math.min(dx + dashW, size.width), baseY),
        dashPaint,
      );
      dx += dashW + gapW;
    }

    final linePath = Path();
    final fillPath = Path();
    for (var i = 0; i < values.length; i++) {
      final x = xFor(i);
      final y = yFor(values[i]);
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(xFor(values.length - 1), size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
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
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Live terminal dot with soft outer halo.
    final lastPt = Offset(xFor(values.length - 1), yFor(values.last));
    canvas.drawCircle(
      lastPt,
      6.5,
      Paint()..color = lineColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(lastPt, 3.6, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _PortfolioTrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.baseline != baseline ||
      oldDelegate.lineColor != lineColor;
}
