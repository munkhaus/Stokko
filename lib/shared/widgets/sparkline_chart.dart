import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Compact crisp sparkline chart for stock rows.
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
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minVal) / safeSpan;
      final y = size.height - (norm * (size.height - 4)) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// Detailed 90-day price & SMA20 chart with gradient area fill.
class PriceHistoryChart extends StatelessWidget {
  const PriceHistoryChart({
    super.key,
    required this.closes,
    required this.lineColor,
    required this.smaColor,
    this.height = 176,
  });

  final List<double> closes;
  final Color lineColor;
  final Color smaColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _HistoryChartPainter(
          closes: closes,
          lineColor: lineColor,
          smaColor: smaColor,
          gridColor: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _HistoryChartPainter extends CustomPainter {
  _HistoryChartPainter({
    required this.closes,
    required this.lineColor,
    required this.smaColor,
    required this.gridColor,
  });

  final List<double> closes;
  final Color lineColor;
  final Color smaColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (closes.length < 2) return;
    final minVal = closes.reduce(math.min);
    final maxVal = closes.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final safeSpan = span < 1e-6 ? 1.0 : span;

    // Subtle horizontal guide lines.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    for (final frac in <double>[0.2, 0.5, 0.8]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double yFor(double v) {
      final norm = (v - minVal) / safeSpan;
      return size.height - 8 - (norm * (size.height - 16));
    }

    final linePath = Path();
    final fillPath = Path();
    for (var i = 0; i < closes.length; i++) {
      final x = (i / (closes.length - 1)) * size.width;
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

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          lineColor.withValues(alpha: 0.24),
          lineColor.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // 20-day SMA overlay line.
    if (closes.length >= 20) {
      final smaPath = Path();
      var started = false;
      for (var i = 19; i < closes.length; i++) {
        var sum = 0.0;
        for (var j = i - 19; j <= i; j++) {
          sum += closes[j];
        }
        final sma = sum / 20.0;
        final x = (i / (closes.length - 1)) * size.width;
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
          ..color = smaColor.withValues(alpha: 0.8)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }

    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HistoryChartPainter oldDelegate) =>
      oldDelegate.closes != closes || oldDelegate.lineColor != lineColor;
}
