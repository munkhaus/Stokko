import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import 'stokko_formatters.dart';

/// Trade Republic / Revolut-style branded squircle ticker avatar with
/// deterministic sector/symbol gradient and crisp monogram.
class TickerAvatar extends StatelessWidget {
  const TickerAvatar({
    super.key,
    required this.symbol,
    required this.category,
    this.size = 42,
  });

  final String symbol;
  final MarketCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = _paletteFor(symbol, category);
    final clean = symbol.split('.').first.replaceAll('-', '');
    final initials = clean.length >= 2 ? clean.substring(0, 2) : clean;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.first.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
      ),
    );
  }

  static List<Color> _paletteFor(String symbol, MarketCategory category) {
    final upper = symbol.toUpperCase();
    if (upper.startsWith('NOVO')) {
      return const <Color>[Color(0xFF003B73), Color(0xFF0E6BA8)];
    }
    if (upper.startsWith('NVDA')) {
      return const <Color>[Color(0xFF1B7A3E), Color(0xFF2FA858)];
    }
    if (upper.startsWith('AAPL')) {
      return const <Color>[Color(0xFF1F2937), Color(0xFF4B5563)];
    }
    if (upper.startsWith('MSFT')) {
      return const <Color>[Color(0xFF1D4ED8), Color(0xFF3B82F6)];
    }
    if (upper.startsWith('TSLA')) {
      return const <Color>[Color(0xFFB91C1C), Color(0xFFDC2626)];
    }
    if (upper.startsWith('AMZN')) {
      return const <Color>[Color(0xFFB45309), Color(0xFFD97706)];
    }
    return switch (category) {
      MarketCategory.danishC25 => const <Color>[
          Color(0xFF0F766E),
          Color(0xFF14B8A6),
        ],
      MarketCategory.nordic => const <Color>[
          Color(0xFF0369A1),
          Color(0xFF0EA5E9),
        ],
      MarketCategory.europe => const <Color>[
          Color(0xFF1E3A8A),
          Color(0xFF3B82F6),
        ],
      MarketCategory.usTech => const <Color>[
          Color(0xFF4338CA),
          Color(0xFF6366F1),
        ],
      MarketCategory.asiaGlobal => const <Color>[
          Color(0xFF9D174D),
          Color(0xFFEC4899),
        ],
      MarketCategory.etf => const <Color>[
          Color(0xFF92400E),
          Color(0xFFD97706),
        ],
    };
  }
}

/// Revolut / Lunar-style percentage delta pill with direction triangle + tabular numerals.
class ChangePill extends StatelessWidget {
  const ChangePill({
    super.key,
    required this.changePct,
    this.onDarkHero = false,
  });

  final double changePct;
  final bool onDarkHero;

  @override
  Widget build(BuildContext context) {
    final isUp = changePct >= 0;
    final b = Theme.of(context).brightness;
    final fg = onDarkHero
        ? (isUp ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5))
        : (isUp ? StokkoColors.positive(b) : StokkoColors.negative(b));
    final bg = onDarkHero
        ? Colors.white.withValues(alpha: 0.14)
        : fg.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
            size: 16,
            color: fg,
          ),
          Text(
            MoneyFormatter.formatPct(changePct),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

/// Fey / Public.com-style custom-painted radial arc gauge for 0-100 signal score.
class SignalScoreGauge extends StatelessWidget {
  const SignalScoreGauge({
    super.key,
    required this.assessment,
    this.size = 64,
  });

  final StockSignalAssessment assessment;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = StokkoLabels.stanceColor(context, assessment.stance);
    final track =
        Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.35);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadialGaugePainter(
          progress: (assessment.score / 100.0).clamp(0.0, 1.0),
          color: color,
          trackColor: track,
        ),
        child: Center(
          child: Text(
            '${assessment.score}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }
}

class _RadialGaugePainter extends CustomPainter {
  _RadialGaugePainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 4;
    const stroke = 5.5;
    const startAngle = math.pi * 0.75;
    const totalSweep = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);
    canvas.drawArc(rect, startAngle, totalSweep * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RadialGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
