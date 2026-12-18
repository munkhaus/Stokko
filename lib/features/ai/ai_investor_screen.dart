import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/ai_assistant_tuner_sheet.dart';
import '../../shared/widgets/profile_selector_sheet.dart';
import '../../shared/widgets/systematic_news_analysis_card.dart';
import '../home/widgets/consumer_ai_home_widgets.dart';
import '../trade/stock_detail_sheet.dart';
import 'widgets/agent_cockpit_widgets.dart';

/// Consumer-first visual Agent Cockpit Dashboard synthesizing cross-industry UX:
/// - Oura 3-Ring Agent Pulse (Market Weather, Safety, Next Trade Readiness)
/// - Gentler Streak Comfort Band (calm risk balance zone)
/// - EV Drive Modes & 3-tier Cruise-Control Autonomy (Observe / Ask me / Autopilot)
/// - Monzo Pots Working Budget & Nest Sleep-Safe Limit in currency
/// - Flighty 4-Step Trade Radar with 1-tap Approve / Boost
/// - Wealthfront 12-Month Projection Fan Chart
/// - Roborock No-Go Zones, Locked Holdings, Plum Taste Focus & Homey If-Then Rules
/// - Collapsible "Under the Hood" section for power-user AI engine internals
class AiInvestorScreen extends StatelessWidget {
  const AiInvestorScreen({super.key, required this.controller});

  final StokkoController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final b = theme.brightness;
        final isDa = controller.locale.languageCode == 'da';
        final isRunning = controller.isAiAutoTradeEnabled;
        final decision = controller.localAiDecision;
        final cfg = controller.activeProfileConfig;
        final profileType = controller.portfolio.profileType;
        final isAi = profileType == InvestmentProfileType.localAiDynamic;
        final plan = controller.wealthPlan;
        final currency = controller.portfolio.baseCurrency;
        final status = controller.aiAssistantStatus;
        final metrics = controller.cockpitMetrics;
        final statusColor =
            isRunning ? StokkoColors.positive(b) : StokkoColors.warning(b);
        final evalTime = controller.lastEvaluationUtc.toLocal();
        final hh = evalTime.hour.toString().padLeft(2, '0');
        final mm = evalTime.minute.toString().padLeft(2, '0');
        final ss = evalTime.second.toString().padLeft(2, '0');

        final textScale = MediaQuery.textScalerOf(context).scale(1.0);

        return Scaffold(
          appBar: AppBar(
            title: Text(isDa ? 'Min Agent' : 'My Agent'),
            actions: [
              IconButton(
                tooltip: isDa ? 'Finjuster' : 'Fine-tune',
                icon: const Icon(Icons.tune_rounded),
                onPressed: () =>
                    showAiAssistantTunerSheet(context, controller: controller),
              ),
              if (textScale < 1.55)
                TextButton(
                  onPressed: () => showProfileSelectorSheet(
                    context,
                    controller: controller,
                  ),
                  child: Text(l10n.strategySwitchModeCta),
                )
              else
                IconButton(
                  tooltip: l10n.strategySwitchModeCta,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  onPressed: () => showProfileSelectorSheet(
                    context,
                    controller: controller,
                  ),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 36),
            children: [
              // 1. Live Running / Paused Quick Control Header
              Container(
                key: const Key('ai_brain_status_card'),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: stokkoAirbnbCardDecoration(
                  b,
                  borderColor: statusColor.withValues(alpha: 0.45),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isRunning
                                    ? Icons.play_circle_filled_rounded
                                    : Icons.pause_circle_filled_rounded,
                                size: 16,
                                color: statusColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isRunning
                                      ? l10n.aiStatusRunning
                                      : l10n.aiStatusPaused,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          isDa
                              ? 'Sidst tjekket $hh:$mm:$ss'
                              : 'Last check $hh:$mm:$ss',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile.adaptive(
                      key: const Key('ai_auto_trade_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l10n.aiToggleAutoTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        isRunning
                            ? l10n.aiToggleAutoOnDesc
                            : l10n.aiToggleAutoOffDesc,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      value: isRunning,
                      onChanged: controller.setAiAutoTradeEnabled,
                    ),
                  ],
                ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Oura 3-Ring Agent Pulse (2-second glance)
              AgentPulseRingsCard(
                metrics: metrics,
                isDa: isDa,
                isBusy: controller.isEngineBusy,
                headline: AiConsumerLabels.statusHeadline(
                  l10n,
                  status,
                  isDanish: isDa,
                ),
                explanation: AiConsumerLabels.statusExplanation(
                  l10n,
                  status,
                  liveBusyText: controller.currentActivityText,
                  isDanish: isDa,
                ),
              ),
              const SizedBox(height: 14),

              // 3. Gentler Streak Comfort Band
              ComfortBandCard(metrics: metrics, isDa: isDa),
              const SizedBox(height: 14),

              // 4. EV Drive Modes + 3-Tier Autonomy Control
              DriveModesAndAutonomyCard(controller: controller, isDa: isDa),
              const SizedBox(height: 14),

              // 5. Monzo Pots (Working Budget vs Locked Safe Pot) + Sleep-Safe Limit
              MoneyPotsAndBudgetCard(
                controller: controller,
                metrics: metrics,
                isDa: isDa,
              ),
              const SizedBox(height: 14),

              // 6. Flighty & Tibber 4-Step Trade Radar + 1-Tap Approve/Boost
              TradeRadarCard(
                controller: controller,
                metrics: metrics,
                isDa: isDa,
              ),
              if (plan.length > 1 && !isRunning) ...[
                const SizedBox(height: 10),
                AppPrimaryButton(
                  key: const Key('ai_brain_execute_now_button'),
                  label: '${l10n.strategyRunCta} (${plan.length})',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final count = await controller.executeWealthPlan();
                    if (!context.mounted || count == 0) return;
                    messenger.clearSnackBars();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('${l10n.planExecutedNotice} ($count)'),
                        action: SnackBarAction(
                          label: l10n.undoAction,
                          onPressed: controller.undoLastTrade,
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 14),

              // 7. Wealthfront 12-Month Fan Projection
              ProjectionFanCard(
                metrics: metrics,
                currency: currency,
                isDa: isDa,
              ),
              const SizedBox(height: 14),

              // 8. Roborock No-Go Zones + Plum Taste + Locked Holdings + Homey If-Then Rules
              ZonesTasteAndRulesCard(controller: controller, isDa: isDa),
              const SizedBox(height: 14),

              // 9. Plain-Language Agent Diary (Story Timeline)
              AppSectionHeader(
                title: isDa ? 'Agent-dagbog' : 'Agent Diary',
              ),
              Container(
                key: const Key('ai_reasoning_log_list'),
                padding: const EdgeInsetsDirectional.all(14),
                decoration: stokkoAirbnbCardDecoration(b),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0;
                        i < controller.reasoningLog.take(6).length;
                        i++) ...[
                      if (i > 0)
                        Divider(height: 16, color: StokkoColors.hairline(b)),
                      Builder(
                        builder: (context) {
                          final entry = controller.reasoningLog[i];
                          final t = entry.timestampUtc.toLocal();
                          final stamp =
                              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                          final dotColor = switch (entry.category) {
                            'trade' => StokkoColors.positive(b),
                            'guardrail' => StokkoColors.negative(b),
                            'pause' => StokkoColors.warning(b),
                            _ => scheme.primary,
                          };
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(top: 5),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stamp,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isDa ? entry.messageDa : entry.messageEn,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: StokkoColors.ink(b),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 10. Collapsible "Under the Hood" for Power Users
              Container(
                decoration: stokkoAirbnbCardDecoration(b),
                child: Material(
                  type: MaterialType.transparency,
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                    key: const Key('agent_under_the_hood_tile'),
                    leading: Icon(
                      Icons.memory_rounded,
                      color: scheme.primary,
                    ),
                    title: Text(
                      isDa
                          ? 'Under motorhjelmen (Avanceret)'
                          : 'Under the hood (Advanced)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isDa
                          ? 'Selvlærende faktorer, lokal Nyheds-AI & eksakte regler'
                          : 'Self-learning factors, on-device News AI & exact rules',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    childrenPadding:
                        const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 16),
                    children: [
                      // Honest Explanation
                      Container(
                        padding: const EdgeInsetsDirectional.all(12),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.aiWhatIsEngineTitle,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.aiWhatIsEngineBody,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: StokkoColors.ink(b),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Self-Learning AI Loop
                      _SelfLearningSection(
                        controller: controller,
                        isDa: isDa,
                      ),
                      const SizedBox(height: 12),

                      // Optional On-Device MediaPipe News AI
                      _MediaPipeNewsSection(
                        controller: controller,
                        isDa: isDa,
                      ),
                      const SizedBox(height: 12),

                      // Exact Buy / Sell / Pause Rules
                      _ExactRulesCard(
                        cfg: cfg,
                        effectiveBuyScore: status.requiredBuyScore,
                        learningOffset:
                            controller.portfolio.learningState.buyThresholdOffset,
                        isAi: isAi,
                        isDa: isDa,
                        profileType: profileType,
                        decision: decision,
                        vixLevel: controller.macroContext.vixLevel,
                      ),
                      if (plan.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ...plan.map((action) {
                          final isBuy = action.side == TradeSide.buy;
                          final accent = isBuy
                              ? StokkoColors.positive(b)
                              : StokkoColors.negative(b);
                          return Padding(
                            padding:
                                const EdgeInsetsDirectional.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: StokkoColors.hairline(b),
                                ),
                              ),
                              title: Text(
                                '${(isBuy ? l10n.buyTab : l10n.sellTab).toUpperCase()} · ${action.symbol}',
                                style: theme.textTheme.labelLarge
                                    ?.copyWith(color: accent),
                              ),
                              subtitle: Text(
                                '${action.suggestedShares.toStringAsFixed(1)} ${l10n.sharesUnit} (~${MoneyFormatter.format(action.suggestedAmountBaseMinor, currency)})',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showStockDetailSheet(
                                context,
                                controller: controller,
                                symbol: action.symbol,
                                initialSide: action.side,
                                initialShares: action.suggestedShares,
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
                ),
              ),
              const SizedBox(height: 14),
              AppDisclaimerBanner(message: l10n.disclaimerShort),
            ],
          ),
        );
      },
    );
  }
}

class _SelfLearningSection extends StatelessWidget {
  const _SelfLearningSection({
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final learn = controller.portfolio.learningState;

    return Container(
      key: const Key('ai_learning_loop_card'),
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StokkoColors.hairline(b)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.aiLearningTitle,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (learn.hasLearned)
                TextButton(
                  key: const Key('ai_learning_reset_button'),
                  onPressed: controller.resetAiLearning,
                  child: Text(l10n.aiLearningResetCta),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (!learn.hasLearned)
            Text(
              l10n.aiLearningEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  '${l10n.aiLearningTradesLabel}: ${learn.closedTradesLearned}',
                  style: theme.textTheme.labelMedium,
                ),
                Text(
                  '${l10n.aiLearningWinRateLabel}: ${learn.winRatePct.toStringAsFixed(0)}%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: learn.winRatePct >= 50
                        ? StokkoColors.positive(b)
                        : StokkoColors.warning(b),
                  ),
                ),
                Text(
                  '${l10n.aiLearningThresholdLabel}: ${learn.buyThresholdOffset > 0 ? '+${learn.buyThresholdOffset} pt' : '0 pt'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (learn.lastAdjustmentDa.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                isDa ? learn.lastAdjustmentDa : learn.lastAdjustmentEn,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MediaPipeNewsSection extends StatelessWidget {
  const _MediaPipeNewsSection({
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final llm = controller.newsLlmStatus;
    final badgeColor = llm.isReady
        ? StokkoColors.positive(b)
        : llm.downloading
            ? scheme.primary
            : scheme.onSurfaceVariant;
    final statusText = llm.isReady
        ? l10n.newsLlmStatusReady
        : llm.downloading
            ? '${llm.progressPct}%'
            : llm.supported
                ? l10n.newsLlmStatusOptional
                : l10n.newsLlmStatusUnsupported;
    final entries = controller.newsSentiment.entries.toList()
      ..sort((a, c) => c.value.score.compareTo(a.value.score));

    return Container(
      key: const Key('mediapipe_news_llm_card'),
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StokkoColors.hairline(b)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Icons.auto_stories_outlined, size: 18, color: scheme.primary),
              Text(llm.modelName, style: theme.textTheme.labelLarge),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusText,
                  style: theme.textTheme.labelSmall?.copyWith(color: badgeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.newsLlmDesc,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (llm.downloading)
            LinearProgressIndicator(
              value: (llm.progressPct / 100.0).clamp(0.02, 1.0),
              borderRadius: BorderRadius.circular(6),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (llm.supported && llm.isReady)
                  OutlinedButton.icon(
                    key: const Key('mediapipe_delete_model_button'),
                    onPressed: controller.deleteNewsLlmModel,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(l10n.newsLlmDeleteCta),
                  )
                else if (llm.supported)
                  FilledButton.icon(
                    key: const Key('mediapipe_download_model_button'),
                    onPressed: controller.downloadNewsLlmModel,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(l10n.newsLlmDownloadCta),
                  ),
                OutlinedButton.icon(
                  key: const Key('mediapipe_analyze_news_button'),
                  onPressed: controller.isAnalyzingNews
                      ? null
                      : () => controller.analyzeTopStocksNews(),
                  icon: Icon(
                    controller.isAnalyzingNews
                        ? Icons.hourglass_top_rounded
                        : Icons.manage_search_rounded,
                    size: 18,
                  ),
                  label: Text(
                    controller.isAnalyzingNews
                        ? l10n.newsLlmAnalyzingNow
                        : l10n.newsLlmAnalyzeNowCta,
                  ),
                ),
              ],
            ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...entries.take(3).map(
                  (entry) => Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: SystematicNewsAnalysisCard(
                      summary: entry.value,
                      isDanish: isDa,
                      symbolHeader: entry.key,
                      compact: true,
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _ExactRulesCard extends StatelessWidget {
  const _ExactRulesCard({
    required this.cfg,
    required this.effectiveBuyScore,
    required this.learningOffset,
    required this.isAi,
    required this.isDa,
    required this.profileType,
    required this.decision,
    required this.vixLevel,
  });

  final InvestmentProfileConfig cfg;
  final int effectiveBuyScore;
  final int learningOffset;
  final bool isAi;
  final bool isDa;
  final InvestmentProfileType profileType;
  final LocalAiDecision decision;
  final double vixLevel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final learningNoteDa = learningOffset > 0
        ? ' (basis ${cfg.minBuyScoreThreshold} +$learningOffset AI-læring)'
        : '';
    final learningNoteEn = learningOffset > 0
        ? ' (base ${cfg.minBuyScoreThreshold} +$learningOffset AI learning)'
        : '';

    return Container(
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StokkoColors.hairline(b)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.aiRulesTitle, style: theme.textTheme.labelLarge),
          if (isAi) ...[
            const SizedBox(height: 4),
            Text(
              '${ProfileUiHelper.postureLabel(l10n, decision.posture)} · '
              '${l10n.breadthLabel} ${decision.marketBreadthPct}% · '
              'VIX ${vixLevel.toStringAsFixed(1)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            isDa
                ? '• Køb ved score ≥ $effectiveBuyScore/100$learningNoteDa, maks ${cfg.maxSinglePositionPct.toStringAsFixed(0)}% pr. aktie.\n'
                    '• Sælg/reducer ved score < 42 eller aktiv Stop-Loss / Take-Profit.\n'
                    '• Kontant- og krukkegulv: ${cfg.minCashReservePct.toStringAsFixed(0)}%.'
                : '• Buy at score ≥ $effectiveBuyScore/100$learningNoteEn, max ${cfg.maxSinglePositionPct.toStringAsFixed(0)}% per stock.\n'
                    '• Sell/trim at score < 42 or active Stop-Loss / Take-Profit.\n'
                    '• Cash & locked pot floor: ${cfg.minCashReservePct.toStringAsFixed(0)}%.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (profileType == InvestmentProfileType.dayTrading) ...[
            const SizedBox(height: 6),
            Text(
              l10n.dayTradingRulesNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: StokkoColors.warning(b),
              ),
            ),
          ] else if (profileType == InvestmentProfileType.offensiveTrader) ...[
            const SizedBox(height: 6),
            Text(
              l10n.offensiveRulesNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: StokkoColors.warning(b),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
