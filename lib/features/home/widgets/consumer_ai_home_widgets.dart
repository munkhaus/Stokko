import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../../core/domain/currency.dart';
import '../../../core/domain/investment_profile.dart';
import '../../../core/domain/paper_portfolio.dart';
import '../../../core/services/stokko_controller.dart';
import '../../../core/theme/stokko_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ai_assistant_tuner_sheet.dart';
import '../../../shared/widgets/fintech_visuals.dart';
import '../../../shared/widgets/stokko_formatters.dart';
import '../../../shared/widgets/trade_explanation_visuals.dart';
import '../../trade/stock_detail_sheet.dart';

/// Shared Airbnb-inspired floating surface decoration for home cards.
BoxDecoration stokkoAirbnbCardDecoration(
  Brightness b, {
  Color? borderColor,
}) {
  final isDark = b == Brightness.dark;
  return BoxDecoration(
    color: StokkoColors.cardSurface(b),
    borderRadius: BorderRadius.circular(22),
    border: Border.all(
      color: borderColor ?? StokkoColors.hairline(b),
    ),
    boxShadow: isDark
        ? const <BoxShadow>[]
        : <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF141817).withValues(alpha: 0.045),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
  );
}

/// Airbnb Host "Today"-inspired AI Assistant card placed directly above the fold.
class ConsumerAiAssistantCard extends StatelessWidget {
  const ConsumerAiAssistantCard({
    super.key,
    required this.controller,
    required this.onRunIdeas,
  });

  final StokkoController controller;
  final VoidCallback onRunIdeas;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDa = controller.locale.languageCode == 'da';
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final portfolio = controller.portfolio;
    final tuning = portfolio.tuning;
    final cfg = controller.activeProfileConfig;
    final status = controller.aiAssistantStatus;
    final isAuto = controller.isAiAutoTradeEnabled;
    final accent = AiConsumerLabels.statusAccent(context, status);
    final plan = controller.wealthPlan;

    return Container(
      key: const Key('consumer_ai_assistant_card'),
      padding: const EdgeInsetsDirectional.all(18),
      decoration: stokkoAirbnbCardDecoration(
        b,
        borderColor: accent.withValues(alpha: 0.35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header + right-aligned 1-tap Autopilot switch pill
          Builder(
            builder: (context) {
              final titleRow = Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.aiAssistantTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${AiConsumerLabels.riskLabel(l10n, tuning.riskLevel)} · ${StokkoLabels.horizonTitle(l10n, portfolio.horizon)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final togglePill = InkWell(
                key: const Key('home_autopilot_toggle'),
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.setAiAutoTradeEnabled(!isAuto);
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: (isAuto
                            ? StokkoColors.positive(b)
                            : StokkoColors.subtleTrack(b))
                        .withValues(alpha: isAuto ? 0.14 : 1.0),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isAuto
                          ? StokkoColors.positive(b).withValues(alpha: 0.5)
                          : StokkoColors.hairline(b),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAuto
                            ? Icons.bolt_rounded
                            : Icons.pause_circle_outline_rounded,
                        size: 16,
                        color: isAuto
                            ? StokkoColors.positive(b)
                            : StokkoColors.ink(b),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isAuto
                            ? l10n.aiAutopilotOnShort
                            : l10n.aiAutopilotPausedShort,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isAuto
                              ? StokkoColors.positive(b)
                              : StokkoColors.ink(b),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              if (textScale >= 1.5) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 10),
                    togglePill,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: titleRow),
                  const SizedBox(width: 8),
                  togglePill,
                ],
              );
            },
          ),

          const SizedBox(height: 14),

          // 2. Plain-language "What is happening & why nothing is happening" callout
          Container(
            key: const Key('home_ai_diagnosis_box'),
            padding: const EdgeInsetsDirectional.all(14),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (controller.isEngineBusy)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 1),
                    child: Icon(
                      AiConsumerLabels.statusIcon(status.kind),
                      size: 20,
                      color: accent,
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AiConsumerLabels.statusHeadline(
                          l10n,
                          status,
                          isDanish: isDa,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: StokkoColors.ink(b),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AiConsumerLabels.statusExplanation(
                          l10n,
                          status,
                          liveBusyText: controller.currentActivityText,
                          isDanish: isDa,
                        ),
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

          const SizedBox(height: 14),

          // 3. Effortless 1-Tap Risk Appetite Dial + Quick Parameter Chips
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                '${l10n.riskDialTitle}: ${AiConsumerLabels.riskLabel(l10n, tuning.riskLevel)}',
                style: theme.textTheme.labelLarge,
              ),
              InkWell(
                key: const Key('home_more_controls_link'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.homeMoreControlsCta,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _QuickRiskDialBar(
            currentLevel: tuning.riskLevel,
            compactWrap: textScale >= 1.5,
            onSelectLevel: (level) {
              HapticFeedback.selectionClick();
              final nextTempo = (level == 5 && tuning.activityTempo < 4)
                  ? 4
                  : tuning.activityTempo;
              controller.updateAiTuning(
                tuning.copyWith(
                  riskLevel: level,
                  activityTempo: nextTempo,
                  clearCustomCashBuffer: true,
                  clearCustomMaxPosition: true,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              InkWell(
                key: const Key('home_active_hunt_chip'),
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  HapticFeedback.selectionClick();
                  final isActiveHunt =
                      tuning.activeDriveMode == AiDriveMode.activeHunt ||
                          portfolio.profileType ==
                              InvestmentProfileType.offensiveTrader;
                  controller.applyDriveMode(
                    isActiveHunt
                        ? AiDriveMode.allround
                        : AiDriveMode.activeHunt,
                  );
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: (tuning.activeDriveMode == AiDriveMode.activeHunt ||
                            portfolio.profileType ==
                                InvestmentProfileType.offensiveTrader)
                        ? StokkoColors.warning(b).withValues(alpha: 0.16)
                        : StokkoColors.subtleTrack(b),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color:
                          (tuning.activeDriveMode == AiDriveMode.activeHunt ||
                                  portfolio.profileType ==
                                      InvestmentProfileType.offensiveTrader)
                              ? StokkoColors.warning(b).withValues(alpha: 0.6)
                              : StokkoColors.hairline(b),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 16,
                        color:
                            (tuning.activeDriveMode == AiDriveMode.activeHunt ||
                                    portfolio.profileType ==
                                        InvestmentProfileType.offensiveTrader)
                                ? StokkoColors.warning(b)
                                : StokkoColors.ink(b),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          l10n.homeActiveHuntChipLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: (tuning.activeDriveMode ==
                                        AiDriveMode.activeHunt ||
                                    portfolio.profileType ==
                                        InvestmentProfileType.offensiveTrader)
                                ? StokkoColors.warning(b)
                                : StokkoColors.ink(b),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _ParameterSummaryChip(
                label:
                    '${l10n.cashBufferLabel}: ${cfg.minCashReservePct.toStringAsFixed(0)}%',
                onTap: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
              ),
              _ParameterSummaryChip(
                label:
                    '${l10n.tempoDialTitle}: ${AiConsumerLabels.tempoLabel(l10n, tuning.activityTempo)}',
                onTap: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
              ),
              _ParameterSummaryChip(
                label:
                    '${l10n.maxPositionLabel}: ${cfg.maxSinglePositionPct.toStringAsFixed(0)}%',
                onTap: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
              ),
            ],
          ),

          // 4. Primary Action Button (1-tap Run Ideas when paused, or Adjust Risk/Tempo)
          if (plan.isNotEmpty && !isAuto) ...[
            const SizedBox(height: 14),
            AppPrimaryButton(
              key: const Key('home_execute_ai_ideas_button'),
              label: '${l10n.homeRunIdeasCta} (${plan.length})',
              onPressed: onRunIdeas,
            ),
          ] else if (status.canUnlockMoreByTuning) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('home_adjust_rules_button'),
                onPressed: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(l10n.homeAdjustRulesCta),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickRiskDialBar extends StatelessWidget {
  const _QuickRiskDialBar({
    required this.currentLevel,
    required this.compactWrap,
    required this.onSelectLevel,
  });

  final int currentLevel;
  final bool compactWrap;
  final ValueChanged<int> onSelectLevel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final b = theme.brightness;
    final isDark = b == Brightness.dark;

    const items = <(int, String)>[
      (1, '1'),
      (2, '2'),
      (3, '3'),
      (4, '4'),
      (5, '5'),
    ];

    if (compactWrap) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items.map((entry) {
          final (lvl, text) = entry;
          final active = lvl == currentLevel;
          return InkWell(
            key: Key('quick_risk_level_$lvl'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => onSelectLevel(lvl),
            child: Container(
              constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color:
                    active ? StokkoColors.ink(b) : StokkoColors.subtleTrack(b),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                text,
                style: theme.textTheme.labelLarge?.copyWith(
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

    return Column(
      children: [
        Container(
          padding: const EdgeInsetsDirectional.all(4),
          decoration: BoxDecoration(
            color: StokkoColors.subtleTrack(b),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: items.map((entry) {
              final (lvl, text) = entry;
              final active = lvl == currentLevel;
              return Expanded(
                child: InkWell(
                  key: Key('quick_risk_level_$lvl'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelectLevel(lvl),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? StokkoColors.ink(b) : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      text,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: active
                            ? (isDark
                                ? StokkoColors.inkPrimaryLight
                                : Colors.white)
                            : StokkoColors.ink(b),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.riskLevel1Label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              l10n.riskLevel5Label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ParameterSummaryChip extends StatelessWidget {
  const _ParameterSummaryChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: StokkoColors.subtleTrack(b),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: StokkoColors.ink(b),
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class ConsumerProposalRow extends StatelessWidget {
  const ConsumerProposalRow({
    super.key,
    required this.action,
    required this.controller,
    required this.isDanish,
  });

  final WealthActionSuggestion action;
  final StokkoController controller;
  final bool isDanish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final quote = controller.quotes[action.symbol];
    final assessment = controller.assessments[action.symbol];
    if (quote == null || assessment == null) return const SizedBox.shrink();

    final isBuy = action.side == TradeSide.buy;
    final accent = isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);
    final currency = controller.portfolio.baseCurrency;
    final amountText =
        MoneyFormatter.format(action.suggestedAmountBaseMinor, currency);

    return InkWell(
      key: Key('home_proposal_${action.symbol}'),
      borderRadius: BorderRadius.circular(22),
      onTap: () => showStockDetailSheet(
        context,
        controller: controller,
        symbol: action.symbol,
        initialSide: action.side,
        initialShares: action.suggestedShares,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TickerAvatar(
                  symbol: quote.symbol,
                  category: quote.category,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quote.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${quote.symbol} · ${action.suggestedShares.toStringAsFixed(1)} ${l10n.sharesUnit}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${isBuy ? l10n.buyTab : l10n.sellTab} ~$amountText',
                    style: theme.textTheme.labelMedium?.copyWith(color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TradeScoreThresholdSlider.forSuggestion(
              suggestion: action,
              requiredBuyScore: controller.aiAssistantStatus.requiredBuyScore,
              l10n: l10n,
              assessment: assessment,
              showDriverSummary: true,
            ),
          ],
        ),
      ),
    );
  }
}

class RecentActionsAndActivityCard extends StatelessWidget {
  const RecentActionsAndActivityCard({
    super.key,
    required this.controller,
    required this.decoration,
  });

  final StokkoController controller;
  final BoxDecoration decoration;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDa = controller.locale.languageCode == 'da';
    final currency = controller.portfolio.baseCurrency;
    final requiredBuyScore = controller.aiAssistantStatus.requiredBuyScore;
    final recentTrades = controller.portfolio.trades.take(3).toList();
    final recentLogs = controller.reasoningLog.take(3).toList();

    return Container(
      key: const Key('home_recent_activity_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recentTrades.isNotEmpty) ...[
            for (var i = 0; i < recentTrades.length; i++) ...[
              if (i > 0) Divider(height: 18, color: StokkoColors.hairline(b)),
              Builder(
                builder: (context) {
                  final t = recentTrades[i];
                  final isBuy = t.side == TradeSide.buy;
                  final color =
                      isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);
                  final quoteName =
                      controller.quotes[t.symbol]?.name ?? t.symbol;
                  final local = t.timestampUtc.toLocal();
                  final stamp =
                      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';

                  return InkWell(
                    key: Key('home_recent_trade_${t.id}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showTradeExplanationSheet(
                      context,
                      controller: controller,
                      trade: t,
                      onOpenStockDetail: () => showStockDetailSheet(
                        context,
                        controller: controller,
                        symbol: t.symbol,
                      ),
                    ),
                    child: Padding(
                      padding:
                          const EdgeInsetsDirectional.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isBuy
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  size: 16,
                                  color: color,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '${isBuy ? l10n.buyTab : l10n.sellTab} $quoteName',
                                          style: theme.textTheme.labelLarge,
                                        ),
                                        if (t.executedByAi)
                                          Container(
                                            padding: const EdgeInsetsDirectional
                                                .symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.primary
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '✦ ${l10n.aiTradeBadgeLabel}',
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                color: scheme.primary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${MoneyFormatter.format(t.netBaseMinor, currency)} · ${t.shares.toStringAsFixed(1)} ${l10n.sharesUnit} · $stamp',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TradeScoreThresholdSlider.forExecutedTrade(
                            trade: t,
                            requiredBuyScore: requiredBuyScore,
                            l10n: l10n,
                            liveAssessment: controller.assessments[t.symbol],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
            if (recentLogs.isNotEmpty)
              Divider(height: 20, color: StokkoColors.hairline(b)),
          ],
          if (recentLogs.isEmpty && recentTrades.isEmpty)
            Text(
              l10n.strategyNoHistoryYet,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < recentLogs.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final entry = recentLogs[i];
                  final local = entry.timestampUtc.toLocal();
                  final stamp =
                      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
                  final icon = switch (entry.category) {
                    'fetch' => Icons.cloud_download_outlined,
                    'trade' => Icons.swap_horiz_rounded,
                    'guardrail' => Icons.shield_outlined,
                    'pause' => Icons.pause_circle_outline_rounded,
                    _ => Icons.auto_awesome_outlined,
                  };
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 2),
                        child: Icon(
                          icon,
                          size: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$stamp · ${isDa ? entry.messageDa : entry.messageEn}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}
