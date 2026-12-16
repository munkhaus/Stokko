import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/domain/currency.dart';
import '../../../core/domain/investment_profile.dart';
import '../../../core/domain/paper_portfolio.dart';
import '../../../core/domain/stock_quote.dart';
import '../../../core/services/stokko_controller.dart';
import '../../../core/theme/stokko_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/trade_explanation_visuals.dart';
import '../../home/widgets/consumer_ai_home_widgets.dart';
import '../../trade/stock_detail_sheet.dart';

part 'agent_cockpit_secondary_cards.dart';

/// 1. Oura / Apple Watch-inspired 3-Ring Agent Pulse Card
/// Shows Market Weather, Safety Score, and Next Trade Readiness at a 2-second glance.
class AgentPulseRingsCard extends StatelessWidget {
  const AgentPulseRingsCard({
    super.key,
    required this.metrics,
    required this.isDa,
    required this.headline,
    required this.explanation,
    required this.isBusy,
  });

  final AgentCockpitMetrics metrics;
  final bool isDa;
  final String headline;
  final String explanation;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;

    final weatherColor = switch (metrics.marketWeather) {
      MarketWeatherKind.calm => StokkoColors.positive(b),
      MarketWeatherKind.mixed => StokkoColors.warning(b),
      MarketWeatherKind.stormy => StokkoColors.negative(b),
    };
    final weatherWord = switch (metrics.marketWeather) {
      MarketWeatherKind.calm => isDa ? 'Roligt' : 'Calm',
      MarketWeatherKind.mixed => isDa ? 'Blandet' : 'Mixed',
      MarketWeatherKind.stormy => isDa ? 'Uroligt' : 'Stormy',
    };
    final weatherIcon = switch (metrics.marketWeather) {
      MarketWeatherKind.calm => Icons.wb_sunny_rounded,
      MarketWeatherKind.mixed => Icons.cloud_queue_rounded,
      MarketWeatherKind.stormy => Icons.thunderstorm_rounded,
    };

    final safetyColor = metrics.safetyScore >= 65
        ? StokkoColors.positive(b)
        : metrics.safetyScore >= 40
            ? StokkoColors.warning(b)
            : StokkoColors.negative(b);

    final readyColor = metrics.nextTradeReadinessPct >= 90
        ? StokkoColors.positive(b)
        : scheme.primary;

    return Container(
      key: const Key('agent_pulse_rings_card'),
      padding: const EdgeInsetsDirectional.all(18),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _PulseRingTile(
                  progress: metrics.marketWeatherScore / 100.0,
                  color: weatherColor,
                  icon: weatherIcon,
                  valueLabel: weatherWord,
                  title: isDa ? 'Markedsvejr' : 'Market weather',
                ),
              ),
              Expanded(
                child: _PulseRingTile(
                  progress: metrics.safetyScore / 100.0,
                  color: safetyColor,
                  icon: Icons.shield_outlined,
                  valueLabel: '${metrics.safetyScore}%',
                  title: isDa ? 'Sikkerhed' : 'Safety',
                ),
              ),
              Expanded(
                child: _PulseRingTile(
                  progress: metrics.nextTradeReadinessPct / 100.0,
                  color: readyColor,
                  icon: Icons.track_changes_rounded,
                  valueLabel: '${metrics.nextTradeReadinessPct}%',
                  title: isDa ? 'Næste handel' : 'Next trade',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isBusy)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: StokkoColors.ink(b),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        explanation,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
    required this.icon,
    required this.valueLabel,
    required this.title,
  });

  final double progress;
  final Color color;
  final IconData icon;
  final String valueLabel;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 74,
          height: 74,
          child: CustomPaint(
            painter: _ArcRingPainter(
              progress: progress.clamp(0.05, 1.0),
              color: color,
              trackColor: StokkoColors.subtleTrack(b),
            ),
            child: Center(
              child: Icon(icon, size: 24, color: color),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          valueLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: StokkoColors.ink(b),
          ),
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ArcRingPainter extends CustomPainter {
  _ArcRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

/// 2. Gentler Streak-inspired Comfort Band Card
/// Replaces stressful red alerts with an organic safe zone showing portfolio balance.
class ComfortBandCard extends StatelessWidget {
  const ComfortBandCard({
    super.key,
    required this.metrics,
    required this.isDa,
  });

  final AgentCockpitMetrics metrics;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    final pos = metrics.comfortBandPosition;

    final String statusTitle;
    final String statusBody;
    final Color accent;
    if (pos < 0.30) {
      statusTitle = isDa ? 'Meget rolig zone' : 'Very calm zone';
      statusBody = isDa
          ? 'Din opsætning ligger helt roligt — der er god plads til lidt mere fart, hvis du ønsker det.'
          : 'Your setup is very calm — plenty of room to add a bit more pace if you want.';
      accent = StokkoColors.positive(b);
    } else if (pos <= 0.72) {
      statusTitle = isDa ? 'Midt i din trygge zone' : 'Right in your comfort zone';
      statusBody = isDa
          ? 'God balance mellem vækst og ro i maven. Agenten arbejder roligt inden for dine grænser.'
          : 'Healthy balance between growth and peace of mind. The agent is working within your limits.';
      accent = StokkoColors.positive(b);
    } else {
      statusTitle = isDa ? 'Tæt på din øvre grænse' : 'Near your upper limit';
      statusBody = isDa
          ? 'Udsvingene er højere lige nu — agenten passer ekstra på og skruer ned, hvis uroen stiger.'
          : 'Swings are livelier right now — the agent is staying watchful and will ease off if turbulence rises.';
      accent = StokkoColors.warning(b);
    }

    return Container(
      key: const Key('agent_comfort_band_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.spa_outlined, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    isDa ? 'Trygheds-båndet' : 'Comfort Band',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusTitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: CustomPaint(
              painter: _ComfortBandPainter(
                position: pos,
                calmColor: StokkoColors.positive(b),
                warnColor: StokkoColors.warning(b),
                trackColor: StokkoColors.subtleTrack(b),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  isDa ? 'Rolig' : 'Calm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  isDa ? 'Optimal balance' : 'Sweet spot',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: StokkoColors.positive(b),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  isDa ? 'Høj fart' : 'High pace',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statusBody,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComfortBandPainter extends CustomPainter {
  _ComfortBandPainter({
    required this.position,
    required this.calmColor,
    required this.warnColor,
    required this.trackColor,
  });

  final double position;
  final Color calmColor;
  final Color warnColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;

    // Flowing organic green comfort ribbon
    final bandPath = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.28, h * 0.30, w * 0.52, h * 0.44)
      ..quadraticBezierTo(w * 0.78, h * 0.58, w, h * 0.24)
      ..lineTo(w, h * 0.62)
      ..quadraticBezierTo(w * 0.78, h * 0.92, w * 0.52, h * 0.80)
      ..quadraticBezierTo(w * 0.28, h * 0.68, 0, h * 0.96)
      ..close();

    final bandPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          calmColor.withValues(alpha: 0.22),
          calmColor.withValues(alpha: 0.34),
          warnColor.withValues(alpha: 0.26),
        ],
        stops: const [0.0, 0.68, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(bandPath, bandPaint);

    // Center dotted trajectory line
    final centerPaint = Paint()
      ..color = calmColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final centerPath = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.28, h * 0.49, w * 0.52, h * 0.62)
      ..quadraticBezierTo(w * 0.78, h * 0.75, w, h * 0.43);
    canvas.drawPath(centerPath, centerPaint);

    // Glowing position dot
    final x = (position.clamp(0.06, 0.94)) * w;
    final y = h * (0.78 - position * 0.34);
    final dotColor = position > 0.72 ? warnColor : calmColor;

    canvas.drawCircle(
      Offset(x, y),
      13,
      Paint()..color = dotColor.withValues(alpha: 0.20),
    );
    canvas.drawCircle(
      Offset(x, y),
      7,
      Paint()..color = dotColor,
    );
    canvas.drawCircle(
      Offset(x, y),
      3,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _ComfortBandPainter oldDelegate) =>
      oldDelegate.position != position ||
      oldDelegate.calmColor != calmColor ||
      oldDelegate.warnColor != warnColor;
}

/// 3. Tesla/Rivian-inspired Drive Modes + Cruise-Control Autonomy Tier Card
class DriveModesAndAutonomyCard extends StatelessWidget {
  const DriveModesAndAutonomyCard({
    super.key,
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final tuning = controller.portfolio.tuning;
    final activeMode = tuning.activeDriveMode;
    final autonomy = controller.isAiAutoTradeEnabled
        ? AiAutonomyMode.autopilot
        : (tuning.autonomyMode == AiAutonomyMode.autopilot
            ? AiAutonomyMode.copilot
            : tuning.autonomyMode);

    return Container(
      key: const Key('agent_drive_modes_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isDa ? 'Køreprogram' : 'Drive Mode',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isDa
                ? 'Ét tryk tilpasser risiko, tempo, sikkerhedsnet og arbejdsbudget.'
                : 'One tap adjusts risk, pace, safety net, and working budget together.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _DriveModeTile(
            key: const Key('drive_mode_activeHunt'),
            icon: Icons.local_fire_department_outlined,
            title: isDa
                ? 'Aktiv Jagt · Offensiv + Sikkerhedsnet'
                : 'Active Hunt · Offensive + Guardrails',
            subtitle: isDa
                ? '95% budget · Maks 20% pr. aktie · Auto -6% SL / +14% TP'
                : '95% budget · Max 20% per stock · Auto -6% SL / +14% TP',
            selected: activeMode == AiDriveMode.activeHunt ||
                controller.portfolio.profileType ==
                    InvestmentProfileType.offensiveTrader,
            accent: StokkoColors.warning(b),
            onTap: () {
              HapticFeedback.selectionClick();
              controller.applyDriveMode(AiDriveMode.activeHunt);
            },
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: [
              _DriveModeTile(
                key: const Key('drive_mode_safeSavings'),
                icon: Icons.savings_outlined,
                title: isDa ? 'Tryg Opsparing' : 'Safe Savings',
                subtitle: isDa ? 'Rolig · 70% budget' : 'Calm · 70% budget',
                selected: activeMode == AiDriveMode.safeSavings,
                accent: StokkoColors.positive(b),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.applyDriveMode(AiDriveMode.safeSavings);
                },
              ),
              _DriveModeTile(
                key: const Key('drive_mode_allround'),
                icon: Icons.balance_rounded,
                title: isDa ? 'Allround' : 'Allround',
                subtitle: isDa ? 'Balance · 85% budget' : 'Balanced · 85% budget',
                selected: activeMode == AiDriveMode.allround,
                accent: scheme.primary,
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.applyDriveMode(AiDriveMode.allround);
                },
              ),
              _DriveModeTile(
                key: const Key('drive_mode_growth'),
                icon: Icons.rocket_launch_outlined,
                title: isDa ? 'Fart på' : 'Growth',
                subtitle: isDa ? 'Vækst · 95% budget' : 'Growth · 95% budget',
                selected: activeMode == AiDriveMode.growth,
                accent: StokkoColors.warning(b),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.applyDriveMode(AiDriveMode.growth);
                },
              ),
              _DriveModeTile(
                key: const Key('drive_mode_shield'),
                icon: Icons.shield_outlined,
                title: isDa ? 'Stormskjold' : 'Storm Shield',
                subtitle: isDa ? 'Maks ro · 50% låst' : 'Max calm · 50% locked',
                selected: activeMode == AiDriveMode.shield,
                accent: StokkoColors.positive(b),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.applyDriveMode(AiDriveMode.shield);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isDa ? 'Hvor meget må agenten selv?' : 'How much can the agent do?',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _AutonomyPill(
                  key: const Key('autonomy_observer'),
                  icon: Icons.visibility_outlined,
                  label: isDa ? 'Kig med' : 'Observe',
                  selected: autonomy == AiAutonomyMode.observer,
                  accent: scheme.onSurfaceVariant,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.setAutonomyMode(AiAutonomyMode.observer);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AutonomyPill(
                  key: const Key('autonomy_copilot'),
                  icon: Icons.handshake_outlined,
                  label: isDa ? 'Spørg mig' : 'Ask me',
                  selected: autonomy == AiAutonomyMode.copilot,
                  accent: scheme.primary,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.setAutonomyMode(AiAutonomyMode.copilot);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _AutonomyPill(
                  key: const Key('autonomy_autopilot'),
                  icon: Icons.bolt_rounded,
                  label: 'Autopilot',
                  selected: autonomy == AiAutonomyMode.autopilot,
                  accent: StokkoColors.positive(b),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.setAutonomyMode(AiAutonomyMode.autopilot);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DriveModeTile extends StatelessWidget {
  const _DriveModeTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : StokkoColors.subtleTrack(b).withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : StokkoColors.hairline(b),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? accent : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? accent : StokkoColors.ink(b),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AutonomyPill extends StatelessWidget {
  const _AutonomyPill({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.15)
              : StokkoColors.subtleTrack(b).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : StokkoColors.hairline(b),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? accent : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected ? accent : StokkoColors.ink(b),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

