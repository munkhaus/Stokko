import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/investment_profile.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';

/// Maps InvestmentProfileType and LocalAiPosture to localized labels & icons.
abstract final class ProfileUiHelper {
  static String title(AppLocalizations l10n, InvestmentProfileType t) =>
      switch (t) {
        InvestmentProfileType.localAiDynamic => l10n.profileLocalAiTitle,
        InvestmentProfileType.conservative => l10n.profileConservativeTitle,
        InvestmentProfileType.balanced => l10n.profileBalancedTitle,
        InvestmentProfileType.growthMomentum => l10n.profileGrowthTitle,
        InvestmentProfileType.activeSwing => l10n.profileSwingTitle,
      };

  static String description(AppLocalizations l10n, InvestmentProfileType t) =>
      switch (t) {
        InvestmentProfileType.localAiDynamic => l10n.profileLocalAiDesc,
        InvestmentProfileType.conservative => l10n.profileConservativeDesc,
        InvestmentProfileType.balanced => l10n.profileBalancedDesc,
        InvestmentProfileType.growthMomentum => l10n.profileGrowthDesc,
        InvestmentProfileType.activeSwing => l10n.profileSwingDesc,
      };

  static IconData icon(InvestmentProfileType t) => switch (t) {
        InvestmentProfileType.localAiDynamic => Icons.auto_awesome_rounded,
        InvestmentProfileType.conservative => Icons.shield_outlined,
        InvestmentProfileType.balanced => Icons.balance_rounded,
        InvestmentProfileType.growthMomentum => Icons.rocket_launch_outlined,
        InvestmentProfileType.activeSwing => Icons.bolt_rounded,
      };

  static String postureLabel(AppLocalizations l10n, LocalAiPosture p) =>
      switch (p) {
        LocalAiPosture.defensiveShield => l10n.localAiPostureDefensive,
        LocalAiPosture.balancedCompounder => l10n.localAiPostureBalanced,
        LocalAiPosture.opportunisticGrowth => l10n.localAiPostureGrowth,
      };
}

/// Compact 1-tap editorial pill showing the active investment profile.
class ActiveProfilePill extends StatelessWidget {
  const ActiveProfilePill({
    super.key,
    required this.controller,
  });

  final StokkoController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final profile = controller.portfolio.profileType;
    final isAi = profile == InvestmentProfileType.localAiDynamic;

    return InkWell(
      key: const Key('active_profile_pill'),
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        showProfileSelectorSheet(context, controller: controller);
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isAi
              ? scheme.primary.withValues(alpha: 0.12)
              : StokkoColors.subtleTrack(b),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isAi
                ? scheme.primary.withValues(alpha: 0.4)
                : StokkoColors.hairline(b),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ProfileUiHelper.icon(profile),
              size: 16,
              color: isAi ? scheme.primary : StokkoColors.ink(b),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                ProfileUiHelper.title(l10n, profile),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: isAi ? scheme.primary : StokkoColors.ink(b),
                    ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive on-device Local AI Autopilot summary card with 1-tap execution.
class LocalAiAutopilotCard extends StatelessWidget {
  const LocalAiAutopilotCard({
    super.key,
    required this.controller,
  });

  final StokkoController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final decision = controller.localAiDecision;
    final cfg = decision.effectiveConfig;
    final planCount = controller.wealthPlan.length;

    return Container(
      key: const Key('local_ai_autopilot_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.localAiCardTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
              Text(
                '${decision.confidencePct}%',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ProfileUiHelper.postureLabel(l10n, decision.posture),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                '${l10n.breadthLabel}: ${decision.marketBreadthPct}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${l10n.cashBufferLabel}: ${cfg.minCashReservePct.toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${l10n.maxPositionLabel}: ${cfg.maxSinglePositionPct.toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (planCount > 0) ...[
            const SizedBox(height: 12),
            AppPrimaryButton(
              key: const Key('local_ai_run_button'),
              label: '${l10n.localAiRunCta} ($planCount)',
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final executed = await controller.executeWealthPlan();
                if (!context.mounted || executed == 0) return;
                messenger.clearSnackBars();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('${l10n.planExecutedNotice} ($executed)'),
                    action: SnackBarAction(
                      label: l10n.undoAction,
                      onPressed: () {
                        controller.undoLastTrade();
                      },
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens the ultra-user-friendly Investment Profile & Local AI Autopilot bottom sheet.
Future<void> showProfileSelectorSheet(
  BuildContext context, {
  required StokkoController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final b = theme.brightness;
        final current = controller.portfolio.profileType;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
              children: [
                Text(
                  l10n.profileSectionTitle,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.profilePickerSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                ...InvestmentProfileType.values.map((p) {
                  final selected = p == current;
                  final cfg = p == InvestmentProfileType.localAiDynamic
                      ? controller.localAiDecision.effectiveConfig
                      : InvestmentProfileConfig.forStatic(p);

                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 10),
                    child: InkWell(
                      key: Key('profile_option_${p.name}'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        await HapticFeedback.selectionClick();
                        await controller.setProfile(p);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: Container(
                        padding: const EdgeInsetsDirectional.all(14),
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primary.withValues(alpha: 0.10)
                              : StokkoColors.cardSurface(b),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : StokkoColors.hairline(b),
                            width: selected ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: selected
                                    ? scheme.primary
                                    : StokkoColors.subtleTrack(b),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                ProfileUiHelper.icon(p),
                                size: 20,
                                color: selected
                                    ? Colors.white
                                    : StokkoColors.ink(b),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ProfileUiHelper.title(l10n, p),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ProfileUiHelper.description(l10n, p),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        '${l10n.cashBufferLabel} ${cfg.minCashReservePct.toStringAsFixed(0)}%',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(color: scheme.primary),
                                      ),
                                      Text(
                                        '${l10n.maxPositionLabel} ${cfg.maxSinglePositionPct.toStringAsFixed(0)}%',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    ),
  );
}
