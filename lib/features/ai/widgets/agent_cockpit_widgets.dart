import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/domain/currency.dart';
import '../../../core/domain/paper_portfolio.dart';
import '../../../core/domain/stock_quote.dart';
import '../../../core/services/stokko_controller.dart';
import '../../../core/theme/stokko_theme.dart';
import '../../home/widgets/consumer_ai_home_widgets.dart';
import '../../trade/stock_detail_sheet.dart';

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

/// 4. Monzo Pots (Working Budget vs Locked Safe Pot) + Nest Sleep-Safe Limit Card
class MoneyPotsAndBudgetCard extends StatelessWidget {
  const MoneyPotsAndBudgetCard({
    super.key,
    required this.controller,
    required this.metrics,
    required this.isDa,
  });

  final StokkoController controller;
  final AgentCockpitMetrics metrics;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final currency = controller.portfolio.baseCurrency;
    final tuning = controller.portfolio.tuning;
    final total = math.max(1, metrics.totalWealthMinor);

    final lockedFlex = ((metrics.lockedPotMinor / total) * 100).round();
    final cashFlex = ((metrics.availableAgentCashMinor / total) * 100).round();
    final protectedFlex = ((metrics.protectedStocksMinor / total) * 100).round();
    final freeFlex = ((metrics.freeStocksMinor / total) * 100).round();

    final budgetMinor = (total * (tuning.agentBudgetPct / 100.0)).round();
    final lockedTargetMinor = math.max(0, total - budgetMinor);

    return Container(
      key: const Key('agent_money_pots_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Dine penge-krukker & budget'
                      : 'Money Pots & Working Budget',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                MoneyFormatter.format(metrics.totalWealthMinor, currency),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Stacked visual money bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (lockedFlex > 0)
                    Expanded(
                      flex: math.max(1, lockedFlex),
                      child: Container(color: StokkoColors.positive(b)),
                    ),
                  if (protectedFlex > 0)
                    Expanded(
                      flex: math.max(1, protectedFlex),
                      child: Container(color: scheme.primary),
                    ),
                  if (freeFlex > 0)
                    Expanded(
                      flex: math.max(1, freeFlex),
                      child: Container(color: StokkoColors.warning(b)),
                    ),
                  if (cashFlex > 0)
                    Expanded(
                      flex: math.max(1, cashFlex),
                      child: Container(color: StokkoColors.subtleTrack(b)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: StokkoColors.positive(b),
                label: isDa
                    ? 'Låst krukke: ${MoneyFormatter.format(lockedTargetMinor, currency)}'
                    : 'Locked pot: ${MoneyFormatter.format(lockedTargetMinor, currency)}',
              ),
              _LegendDot(
                color: scheme.primary,
                label: isDa
                    ? 'Beskyttede aktier: ${MoneyFormatter.format(metrics.protectedStocksMinor, currency)}'
                    : 'Protected stocks: ${MoneyFormatter.format(metrics.protectedStocksMinor, currency)}',
              ),
              _LegendDot(
                color: StokkoColors.warning(b),
                label: isDa
                    ? 'Frie aktier: ${MoneyFormatter.format(metrics.freeStocksMinor, currency)}'
                    : 'Free stocks: ${MoneyFormatter.format(metrics.freeStocksMinor, currency)}',
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 12),

          // Agent Working Budget slider (Monzo Pots)
          Row(
            children: [
              Expanded(
                child: Text(
                  isDa
                      ? 'Agentens arbejdsbudget'
                      : "Agent's working budget",
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                '${tuning.agentBudgetPct.round()}% (${MoneyFormatter.format(budgetMinor, currency)})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('agent_budget_slider'),
            value: tuning.agentBudgetPct,
            min: 20,
            max: 100,
            divisions: 16,
            onChanged: (v) {
              controller.updateAiTuning(
                tuning.copyWith(agentBudgetPct: v.roundToDouble()),
              );
            },
          ),
          Text(
            isDa
                ? 'Resten (${MoneyFormatter.format(lockedTargetMinor, currency)}) er låst i din trygge krukke og røres aldrig af agenten.'
                : 'The remaining ${MoneyFormatter.format(lockedTargetMinor, currency)} stays locked in your safe pot and is never spent.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 14),

          // Nest-style Sleep-Safe daily drop limit in currency
          Row(
            children: [
              Expanded(
                child: Text(
                  isDa ? 'Nattesøvn-grænse (dagsfald)' : 'Sleep-safe daily limit',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                '-${MoneyFormatter.format(metrics.sleepSafeDropMinor, currency)} (-${tuning.sleepSafeDailyDropPct.toStringAsFixed(1)}%)',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: StokkoColors.warning(b),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('agent_sleep_safe_slider'),
            value: tuning.sleepSafeDailyDropPct,
            min: 1.0,
            max: 10.0,
            divisions: 18,
            onChanged: (v) {
              controller.updateAiTuning(
                tuning.copyWith(
                  sleepSafeDailyDropPct: double.parse(v.toStringAsFixed(1)),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}

/// 5. Flighty & Tibber-inspired 4-Step Trade Radar with 1-tap Approve / Boost
class TradeRadarCard extends StatelessWidget {
  const TradeRadarCard({
    super.key,
    required this.controller,
    required this.metrics,
    required this.isDa,
  });

  final StokkoController controller;
  final AgentCockpitMetrics metrics;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final currency = controller.portfolio.baseCurrency;

    final steps = isDa
        ? const ['Scanner', 'Vurderer', 'Sikkerhed', 'Klar']
        : const ['Scanning', 'Scoring', 'Safety', 'Ready'];

    return Container(
      key: const Key('agent_trade_radar_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.radar_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa ? 'Handels-radar' : 'Trade Radar',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                isDa
                    ? 'Trin ${metrics.radarStep} af 4'
                    : 'Step ${metrics.radarStep} of 4',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Flighty 4-step progress strip
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 2.5,
                      color: (i + 1) <= metrics.radarStep
                          ? StokkoColors.positive(b)
                          : StokkoColors.subtleTrack(b),
                    ),
                  ),
                Column(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (i + 1) <= metrics.radarStep
                            ? StokkoColors.positive(b)
                            : StokkoColors.subtleTrack(b),
                      ),
                      child: Center(
                        child: Icon(
                          (i + 1) < metrics.radarStep
                              ? Icons.check_rounded
                              : (i + 1) == metrics.radarStep
                                  ? Icons.bolt_rounded
                                  : Icons.circle,
                          size: (i + 1) <= metrics.radarStep ? 14 : 6,
                          color: (i + 1) <= metrics.radarStep
                              ? Colors.white
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      steps[i],
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: (i + 1) == metrics.radarStep
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: (i + 1) <= metrics.radarStep
                            ? StokkoColors.ink(b)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),
          if (metrics.radarCandidates.isEmpty)
            Text(
              isDa
                  ? 'Ingen aktive kandidater lige nu — tjek dine No-Go zoner.'
                  : 'No active candidates right now — check your No-Go zones.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            ...metrics.radarCandidates.map((c) {
              final accent = c.isReadyToTrade
                  ? StokkoColors.positive(b)
                  : scheme.primary;
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showStockDetailSheet(
                    context,
                    controller: controller,
                    symbol: c.symbol,
                    initialSide: c.suggestion?.side ?? TradeSide.buy,
                    initialShares: c.suggestion?.suggestedShares,
                  ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: c.isReadyToTrade
                            ? accent.withValues(alpha: 0.45)
                            : StokkoColors.hairline(b),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${c.name} (${c.symbol})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            Text(
                              '${c.score}/${c.requiredScore}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: c.progress,
                            minHeight: 6,
                            backgroundColor: StokkoColors.subtleTrack(b),
                            color: accent,
                          ),
                        ),
                        if (c.suggestion != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isDa
                                      ? 'Klar: ${c.suggestion!.side == TradeSide.buy ? 'Køb' : 'Sælg'} ~${MoneyFormatter.format(c.suggestion!.suggestedAmountBaseMinor, currency)}'
                                      : 'Ready: ${c.suggestion!.side == TradeSide.buy ? 'Buy' : 'Sell'} ~${MoneyFormatter.format(c.suggestion!.suggestedAmountBaseMinor, currency)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                key: Key('radar_approve_${c.symbol}'),
                                onPressed: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  await HapticFeedback.mediumImpact();
                                  final ok = await controller
                                      .executeSingleSuggestion(c.suggestion!);
                                  if (!context.mounted || !ok) return;
                                  messenger.clearSnackBars();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isDa
                                            ? 'Handel godkendt for ${c.name}'
                                            : 'Trade approved for ${c.name}',
                                      ),
                                      action: SnackBarAction(
                                        label: isDa ? 'Fortryd' : 'Undo',
                                        onPressed: () {
                                          controller.undoLastTrade();
                                        },
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.bolt_rounded, size: 16),
                                label: Text(isDa ? 'Godkend' : 'Approve'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// 6. Roborock No-Go Zones + Plum Taste Focus + Locked Holdings + Homey "If -> Then" Rules
class ZonesTasteAndRulesCard extends StatelessWidget {
  const ZonesTasteAndRulesCard({
    super.key,
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  String _categoryLabel(MarketCategory cat) => switch (cat) {
        MarketCategory.danishC25 => isDa ? '🇩🇰 Danmark' : '🇩🇰 Denmark',
        MarketCategory.nordic => isDa ? '🇸🇪 Norden' : '🇸🇪 Nordic',
        MarketCategory.europe => isDa ? '🇪🇺 Europa' : '🇪🇺 Europe',
        MarketCategory.usTech => '🇺🇸 USA Tech',
        MarketCategory.asiaGlobal => isDa ? '🌏 Asien' : '🌏 Asia',
        MarketCategory.etf => isDa ? '🌍 ETF\'er' : '🌍 ETFs',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final tuning = controller.portfolio.tuning;
    final ownedSymbols = controller.portfolio.positions.keys.toList();

    return Container(
      key: const Key('agent_zones_rules_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Roborock No-Go Zones
          Row(
            children: [
              Icon(Icons.public_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Hjemmebane & No-Go zoner'
                      : 'Allowed Markets & No-Go Zones',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isDa
                ? 'Tryk på et marked for at slå det til eller fra for agenten.'
                : 'Tap any market to allow or block the agent from buying there.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MarketCategory.values.map((cat) {
              final allowed = !tuning.blockedCategories.contains(cat);
              return FilterChip(
                key: Key('zone_chip_${cat.name}'),
                selected: allowed,
                label: Text(_categoryLabel(cat)),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  controller.toggleCategoryZone(cat);
                },
              );
            }).toList(growable: false),
          ),

          const SizedBox(height: 16),
          // Plum Taste Focus
          Text(
            isDa ? 'Investerings-smag' : 'Investment Taste',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              (AiTasteFocus.balanced, isDa ? '🧠 AI blander' : '🧠 AI Blend'),
              (AiTasteFocus.dividend, isDa ? '💸 Udbytte' : '💸 Dividend'),
              (
                AiTasteFocus.steadyGiants,
                isDa ? '🛡️ Stabile kæmper' : '🛡️ Steady Giants'
              ),
              (AiTasteFocus.growth, isDa ? '🚀 Vækst' : '🚀 Growth'),
            ].map((item) {
              final selected = tuning.tasteFocus == item.$1;
              return ChoiceChip(
                key: Key('taste_chip_${item.$1.name}'),
                selected: selected,
                label: Text(item.$2),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  controller.updateAiTuning(
                    tuning.copyWith(tasteFocus: item.$1),
                  );
                },
              );
            }).toList(growable: false),
          ),

          // Locked Holdings (if user owns stocks)
          if (ownedSymbols.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              isDa
                  ? 'Fredede aktier (agenten må ikke sælge)'
                  : 'Locked Holdings (agent will never sell)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ownedSymbols.map((sym) {
                final locked = tuning.lockedSymbols.contains(sym);
                return FilterChip(
                  key: Key('lock_holding_$sym'),
                  selected: locked,
                  avatar: Icon(
                    locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                    size: 16,
                  ),
                  label: Text(sym),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    controller.toggleLockSymbol(sym);
                  },
                );
              }).toList(growable: false),
            ),
          ],

          const SizedBox(height: 16),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 8),

          // Homey Flow "Hvis -> Så" simple rule switches
          Text(
            isDa ? 'Simple "Hvis → Så"-regler' : 'Simple "If → Then" Rules',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_pause_on_drop'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Hvis porteføljen falder kraftigt → Hold pause'
                  : 'If portfolio drops sharply → Pause new buys',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.pauseOnMarketDrop,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(pauseOnMarketDrop: v),
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_only_open_markets'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Hvis børsen er lukket → Vent til åbning'
                  : 'If exchange is closed → Wait for open',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.onlyOpenMarkets,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(onlyOpenMarkets: v),
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_auto_safety_net'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Ved nye køb → Sæt automatisk sikkerhedsnet'
                  : 'On new buys → Attach automatic safety net',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.safetyNet != AiSafetyNetPreset.off,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(
                safetyNet:
                    v ? AiSafetyNetPreset.standard : AiSafetyNetPreset.off,
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

/// 7. Wealthfront Path-inspired 12-Month Fan Projection Card in Base Currency
class ProjectionFanCard extends StatelessWidget {
  const ProjectionFanCard({
    super.key,
    required this.metrics,
    required this.currency,
    required this.isDa,
  });

  final AgentCockpitMetrics metrics;
  final PortfolioCurrency currency;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;

    return Container(
      key: const Key('agent_projection_fan_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_graph_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Forventet spænd (næste 12 mdr.)'
                      : 'Illustrative 12-month range',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 84,
            width: double.infinity,
            child: CustomPaint(
              painter: _ProjectionFanPainter(
                primary: scheme.primary,
                positive: StokkoColors.positive(b),
                negative: StokkoColors.negative(b),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Godt år' : 'Good year',
                  value:
                      '+${MoneyFormatter.format(metrics.fanGoodYearDeltaMinor, currency)}',
                  color: StokkoColors.positive(b),
                ),
              ),
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Typisk' : 'Typical',
                  value:
                      '+${MoneyFormatter.format(metrics.fanTypicalYearDeltaMinor, currency)}',
                  color: scheme.primary,
                ),
              ),
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Dårligt år' : 'Tough year',
                  value: MoneyFormatter.format(
                    metrics.fanBadYearDeltaMinor,
                    currency,
                  ),
                  color: StokkoColors.negative(b),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isDa
                ? 'Forventet måneds-udsving: ±${MoneyFormatter.format(metrics.estimatedMonthlySwingMinor, currency)} · ca. ${metrics.estimatedTradesPerMonth} handler/md (illustrative estimater).'
                : 'Typical monthly swing: ±${MoneyFormatter.format(metrics.estimatedMonthlySwingMinor, currency)} · ~${metrics.estimatedTradesPerMonth} trades/mo (illustrative).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FanStat extends StatelessWidget {
  const _FanStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ProjectionFanPainter extends CustomPainter {
  _ProjectionFanPainter({
    required this.primary,
    required this.positive,
    required this.negative,
  });

  final Color primary;
  final Color positive;
  final Color negative;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final startY = h * 0.56;

    // Upper & lower cone fill
    final fanPath = Path()
      ..moveTo(0, startY)
      ..quadraticBezierTo(w * 0.5, h * 0.28, w, h * 0.10)
      ..lineTo(w, h * 0.90)
      ..quadraticBezierTo(w * 0.5, h * 0.72, 0, startY)
      ..close();

    canvas.drawPath(
      fanPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            positive.withValues(alpha: 0.24),
            primary.withValues(alpha: 0.14),
            negative.withValues(alpha: 0.18),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Typical median curve
    final midPath = Path()
      ..moveTo(0, startY)
      ..quadraticBezierTo(w * 0.52, h * 0.45, w, h * 0.34);
    canvas.drawPath(
      midPath,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Start & end dots
    canvas.drawCircle(Offset(4, startY), 4, Paint()..color = primary);
    canvas.drawCircle(Offset(w - 4, h * 0.34), 4.5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _ProjectionFanPainter oldDelegate) => false;
}
