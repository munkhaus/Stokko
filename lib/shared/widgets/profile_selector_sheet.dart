import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../features/ai/ai_investor_screen.dart';
import '../../l10n/app_localizations.dart';
import 'trade_explanation_visuals.dart';

/// Maps InvestmentProfileType and LocalAiPosture to localized labels & icons.
abstract final class ProfileUiHelper {
  static String title(AppLocalizations l10n, InvestmentProfileType t) =>
      switch (t) {
        InvestmentProfileType.localAiDynamic => l10n.profileLocalAiTitle,
        InvestmentProfileType.offensiveTrader => l10n.profileOffensiveTitle,
        InvestmentProfileType.conservative => l10n.profileConservativeTitle,
        InvestmentProfileType.balanced => l10n.profileBalancedTitle,
        InvestmentProfileType.growthMomentum => l10n.profileGrowthTitle,
        InvestmentProfileType.activeSwing => l10n.profileSwingTitle,
        InvestmentProfileType.dayTrading => l10n.profileDayTradingTitle,
      };

  static String description(AppLocalizations l10n, InvestmentProfileType t) =>
      switch (t) {
        InvestmentProfileType.localAiDynamic => l10n.profileLocalAiDesc,
        InvestmentProfileType.offensiveTrader => l10n.profileOffensiveDesc,
        InvestmentProfileType.conservative => l10n.profileConservativeDesc,
        InvestmentProfileType.balanced => l10n.profileBalancedDesc,
        InvestmentProfileType.growthMomentum => l10n.profileGrowthDesc,
        InvestmentProfileType.activeSwing => l10n.profileSwingDesc,
        InvestmentProfileType.dayTrading => l10n.profileDayTradingDesc,
      };

  static IconData icon(InvestmentProfileType t) => switch (t) {
        InvestmentProfileType.localAiDynamic => Icons.auto_awesome_rounded,
        InvestmentProfileType.offensiveTrader =>
          Icons.local_fire_department_outlined,
        InvestmentProfileType.conservative => Icons.shield_outlined,
        InvestmentProfileType.balanced => Icons.balance_rounded,
        InvestmentProfileType.growthMomentum => Icons.rocket_launch_outlined,
        InvestmentProfileType.activeSwing => Icons.bolt_rounded,
        InvestmentProfileType.dayTrading => Icons.speed_rounded,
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

/// Interactive transparent strategy card for ALL 5 investment modes
/// (Local AI Autopilot + Conservative / Balanced / Growth / Active Swing).
/// Clearly shows: (1) active mode & rules, (2) exact next planned trades,
/// and (3) recent executed trades with 1-tap Undo.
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
    final profileType = controller.portfolio.profileType;
    final isAi = profileType == InvestmentProfileType.localAiDynamic;
    final decision = controller.localAiDecision;
    final cfg = controller.activeProfileConfig;
    final plan = controller.wealthPlan;
    final recentTrades = controller.portfolio.trades.take(3).toList();
    final currency = controller.portfolio.baseCurrency;

    return Container(
      key: const Key('local_ai_autopilot_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAi
              ? scheme.primary.withValues(alpha: 0.45)
              : StokkoColors.hairline(b),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ProfileUiHelper.icon(profileType),
                size: 18,
                color: isAi ? scheme.primary : StokkoColors.ink(b),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAi
                      ? l10n.localAiCardTitle
                      : ProfileUiHelper.title(l10n, profileType),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isAi ? scheme.primary : StokkoColors.ink(b),
                  ),
                ),
              ),
              TextButton(
                key: const Key('strategy_card_switch_mode'),
                onPressed: () => showProfileSelectorSheet(
                  context,
                  controller: controller,
                ),
                child: Text(l10n.strategySwitchModeCta),
              ),
            ],
          ),
          Text(
            isAi
                ? '${ProfileUiHelper.postureLabel(l10n, decision.posture)} (${decision.confidencePct}%)'
                : ProfileUiHelper.description(l10n, profileType),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                key: const Key('strategy_card_running_badge'),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (controller.isAiAutoTradeEnabled
                          ? StokkoColors.positive(b)
                          : StokkoColors.warning(b))
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  controller.isAiAutoTradeEnabled
                      ? l10n.aiStatusRunning
                      : l10n.aiStatusPaused,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: controller.isAiAutoTradeEnabled
                        ? StokkoColors.positive(b)
                        : StokkoColors.warning(b),
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('open_ai_brain_screen_button'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AiInvestorScreen(controller: controller),
                    ),
                  );
                },
                icon: const Icon(Icons.psychology_alt_outlined, size: 18),
                label: Text(l10n.aiBrainOpenCta),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (isAi)
                Text(
                  '${l10n.breadthLabel}: ${decision.marketBreadthPct}% · VIX ${controller.macroContext.vixLevel.toStringAsFixed(1)}',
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
          const SizedBox(height: 12),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 10),
          // 1. WHAT THIS MODE WILL DO NEXT
          Text(
            l10n.strategyNextActionsTitle,
            key: const Key('strategy_next_actions_header'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: StokkoColors.ink(b),
            ),
          ),
          const SizedBox(height: 6),
          if (plan.isEmpty)
            Text(
              l10n.strategyNothingPlanned,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else ...[
            ...plan.take(3).map((action) {
              final isBuy = action.side == TradeSide.buy;
              final actionColor =
                  isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: actionColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        (isBuy ? l10n.buyTab : l10n.sellTab).toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: actionColor,
                        ),
                      ),
                    ),
                    Text(
                      '${action.symbol} · ${action.suggestedShares.toStringAsFixed(1)} ${l10n.sharesUnit}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: StokkoColors.ink(b),
                      ),
                    ),
                    Text(
                      '(~${MoneyFormatter.format(action.suggestedAmountBaseMinor, currency)} · ${l10n.scoreLabel} ${action.signalScore})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (!controller.isAiAutoTradeEnabled) ...[
              const SizedBox(height: 8),
              AppPrimaryButton(
                key: const Key('local_ai_run_button'),
                label:
                    '${isAi ? l10n.localAiRunCta : l10n.strategyRunCta} (${plan.length})',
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
          const SizedBox(height: 12),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 10),
          // 2. WHAT HAS ALREADY BEEN DONE
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.strategyRecentActionsTitle,
                  key: const Key('strategy_recent_actions_header'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: StokkoColors.ink(b),
                  ),
                ),
              ),
              if (controller.canUndoLastTrade)
                TextButton(
                  key: const Key('strategy_undo_recent_button'),
                  onPressed: controller.undoLastTrade,
                  child: Text(l10n.undoAction),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (recentTrades.isEmpty)
            Text(
              l10n.strategyNoHistoryYet,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            ...recentTrades.map((t) {
              final isBuy = t.side == TradeSide.buy;
              final actionColor =
                  isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          (isBuy ? l10n.buyTab : l10n.sellTab).toUpperCase(),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: actionColor,
                          ),
                        ),
                        Text(
                          '${t.symbol} · ${t.shares.toStringAsFixed(1)} ${l10n.sharesUnit}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: StokkoColors.ink(b),
                          ),
                        ),
                        Text(
                          MoneyFormatter.format(t.netBaseMinor, currency),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (t.executedByAi)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              '✦ ${l10n.aiTradeBadgeLabel}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TradeScoreThresholdSlider.forExecutedTrade(
                      trade: t,
                      requiredBuyScore:
                          controller.aiAssistantStatus.requiredBuyScore,
                      l10n: l10n,
                      liveAssessment: controller.assessments[t.symbol],
                    ),
                  ],
                ),
              );
            }),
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
