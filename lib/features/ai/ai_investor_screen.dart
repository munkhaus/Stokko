import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/profile_selector_sheet.dart';
import '../../shared/widgets/stokko_formatters.dart';
import '../../shared/widgets/systematic_news_analysis_card.dart';
import '../trade/stock_detail_sheet.dart';

/// Dedicated transparent "AI Investor & Reasoning" screen showing:
/// 1. Live Running / Paused toggle & honest explanation of the on-device engine
/// 2. Visual 3-step reasoning pipeline & exact numerical Buy / Sell / Pause rules
/// 3. Concrete upcoming trades with plain-language WHY explanations
/// 4. Live timestamped reasoning log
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
        final statusColor =
            isRunning ? StokkoColors.positive(b) : StokkoColors.warning(b);
        final evalTime = controller.lastEvaluationUtc.toLocal();
        final hh = evalTime.hour.toString().padLeft(2, '0');
        final mm = evalTime.minute.toString().padLeft(2, '0');
        final ss = evalTime.second.toString().padLeft(2, '0');

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.aiBrainScreenTitle),
            actions: [
              TextButton(
                onPressed: () =>
                    showProfileSelectorSheet(context, controller: controller),
                child: Text(l10n.strategySwitchModeCta),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 32),
            children: [
              // 1. Live Running vs. Paused Control Card
              Container(
                key: const Key('ai_brain_status_card'),
                padding: const EdgeInsetsDirectional.all(16),
                decoration: BoxDecoration(
                  color: StokkoColors.cardSurface(b),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.45),
                  ),
                ),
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
                              Text(
                                isRunning
                                    ? l10n.aiStatusRunning
                                    : l10n.aiStatusPaused,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          isDa ? 'Sidst tjekket $hh:$mm:$ss' : 'Last check $hh:$mm:$ss',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
              const SizedBox(height: 14),

              // 2. Honest Explanation: What IS the Local AI Engine?
              Container(
                padding: const EdgeInsetsDirectional.all(14),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.memory_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.aiWhatIsEngineTitle,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.aiWhatIsEngineBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: StokkoColors.ink(b),
                      ),
                    ),
                  ],
                ),
              ),

              // 2.5 Self-Learning AI Loop (On-Device Feedback & Self-Correction)
              AppSectionHeader(
                title: l10n.aiLearningTitle,
                trailing: controller.portfolio.learningState.hasLearned
                    ? TextButton(
                        key: const Key('ai_learning_reset_button'),
                        onPressed: controller.resetAiLearning,
                        child: Text(l10n.aiLearningResetCta),
                      )
                    : null,
              ),
              Builder(
                builder: (context) {
                  final learn = controller.portfolio.learningState;
                  return Container(
                    key: const Key('ai_learning_loop_card'),
                    padding: const EdgeInsetsDirectional.all(14),
                    decoration: BoxDecoration(
                      color: StokkoColors.cardSurface(b),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: StokkoColors.hairline(b)),
                    ),
                    child: !learn.hasLearned
                        ? Text(
                            l10n.aiLearningEmpty,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 14,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    '${l10n.aiLearningTradesLabel}: ${learn.closedTradesLearned}',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  Text(
                                    '${l10n.aiLearningWinRateLabel}: ${learn.winRatePct.toStringAsFixed(0)}%',
                                    style: theme.textTheme.labelLarge?.copyWith(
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
                              if (learn.factorMultipliers.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: learn.factorMultipliers.entries
                                      .map((e) {
                                    final pct = ((e.value - 1.0) * 100).round();
                                    final pillColor = pct > 0
                                        ? StokkoColors.positive(b)
                                        : pct < 0
                                            ? StokkoColors.warning(b)
                                            : scheme.onSurfaceVariant;
                                    return Container(
                                      padding:
                                          const EdgeInsetsDirectional.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            pillColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${StokkoLabels.factorName(l10n, e.key)} ${pct >= 0 ? '+' : ''}$pct%',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(color: pillColor),
                                      ),
                                    );
                                  }).toList(growable: false),
                                ),
                              ],
                              if (learn.lastAdjustmentDa.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  isDa
                                      ? learn.lastAdjustmentDa
                                      : learn.lastAdjustmentEn,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                  );
                },
              ),

              // 2.75 Optional On-Device MediaPipe News AI (Qwen2.5-0.5B)
              AppSectionHeader(title: l10n.newsLlmTitle),
              Builder(
                builder: (context) {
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
                  return Container(
                    key: const Key('mediapipe_news_llm_card'),
                    padding: const EdgeInsetsDirectional.all(14),
                    decoration: BoxDecoration(
                      color: StokkoColors.cardSurface(b),
                      borderRadius: BorderRadius.circular(16),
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
                            Icon(
                              Icons.auto_stories_outlined,
                              size: 18,
                              color: scheme.primary,
                            ),
                            Text(
                              llm.modelName,
                              style: theme.textTheme.labelLarge,
                            ),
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
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: badgeColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.newsLlmDesc,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (llm.downloading) ...[
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: (llm.progressPct / 100.0).clamp(0.02, 1.0),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ] else ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (llm.supported && llm.isReady)
                                OutlinedButton.icon(
                                  key: const Key(
                                    'mediapipe_delete_model_button',
                                  ),
                                  onPressed: controller.deleteNewsLlmModel,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: Text(l10n.newsLlmDeleteCta),
                                )
                              else if (llm.supported)
                                FilledButton.icon(
                                  key: const Key(
                                    'mediapipe_download_model_button',
                                  ),
                                  onPressed: controller.downloadNewsLlmModel,
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 18,
                                  ),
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
                        ],
                      ],
                    ),
                  );
                },
              ),

              // 2.8 Systematic News Interpretation Results (grouped by theme & stance)
              AppSectionHeader(title: l10n.newsLlmResultsTitle),
              Builder(
                builder: (context) {
                  final entries = controller.newsSentiment.entries.toList()
                    ..sort((a, c) => c.value.score.compareTo(a.value.score));
                  if (entries.isEmpty) {
                    return Container(
                      key: const Key('mediapipe_news_results_empty'),
                      padding: const EdgeInsetsDirectional.all(14),
                      decoration: BoxDecoration(
                        color: StokkoColors.cardSurface(b),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: StokkoColors.hairline(b)),
                      ),
                      child: Text(
                        l10n.newsLlmResultsEmpty,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: entries.take(5).map((entry) {
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 10),
                        child: SystematicNewsAnalysisCard(
                          summary: entry.value,
                          isDanish: isDa,
                          symbolHeader: entry.key,
                          compact: true,
                        ),
                      );
                    }).toList(growable: false),
                  );
                },
              ),

              // 3. Exact Numerical Buy / Sell / Pause Rules
              AppSectionHeader(title: l10n.aiRulesTitle),
              Container(
                padding: const EdgeInsetsDirectional.all(14),
                decoration: BoxDecoration(
                  color: StokkoColors.cardSurface(b),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StokkoColors.hairline(b)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RuleItem(
                      icon: Icons.add_circle_outline_rounded,
                      color: StokkoColors.positive(b),
                      title: l10n.aiRuleBuyTitle,
                      body: isDa
                          ? 'Køber når en aktie har score >= ${cfg.minBuyScoreThreshold}/100 (Køb / Stærkt køb), '
                              'forventet afkast overstiger samlet kurtage (0,10–0,15%, min. 29 kr.) + 0,25% valutaveksling + 1,0% margin, '
                              'og aktien fylder under maks. ${cfg.maxSinglePositionPct.toStringAsFixed(0)}%.'
                          : 'Buys when a stock scores >= ${cfg.minBuyScoreThreshold}/100 (Buy / Strong Buy), '
                              'expected return clears round-trip commission (0.10–0.15%, min. 29 kr./\$2) + 0.25% FX + 1.0% margin, '
                              'and position stays under ${cfg.maxSinglePositionPct.toStringAsFixed(0)}% of wealth.',
                    ),
                    Divider(height: 20, color: StokkoColors.hairline(b)),
                    _RuleItem(
                      icon: Icons.remove_circle_outline_rounded,
                      color: StokkoColors.negative(b),
                      title: l10n.aiRuleSellTitle,
                      body: isDa
                          ? 'Sælger eller reducerer når en ejet aktie falder under score 45 (Reducer/Sælg) — undgår dog småtrim hvor gebyrer udgør > 2% — '
                              'ELLER hvis en aktiv Auto Stop-Loss / Take-Profit rammes.'
                          : 'Sells or trims when an owned stock drops below score 45 (Trim/Sell) — skipping tiny trims where fees exceed 2% — '
                              'OR when an active Auto Stop-Loss / Take-Profit guardrail triggers.',
                    ),
                    Divider(height: 20, color: StokkoColors.hairline(b)),
                    _RuleItem(
                      icon: Icons.pause_circle_outline_rounded,
                      color: scheme.primary,
                      title: l10n.aiRulePauseTitle,
                      body: isDa
                          ? 'Holder pause når Auto-pilot er slået fra, når kontantbufferen på ${cfg.minCashReservePct.toStringAsFixed(0)}% er nået, '
                              'eller når alle ejede aktier ligger i Hold/Køb.${isAi ? ' I AI-mode skiftes automatisk til Defensiv skjold (24% kontant) hvis VIX >= 24 eller markedsbredde < 40%.' : ''}'
                          : 'Pauses when Auto-pilot is off, when the ${cfg.minCashReservePct.toStringAsFixed(0)}% cash reserve is reached, '
                              'or when all holdings are in Hold/Buy.${isAi ? ' In AI mode, it shifts to Defensive Shield (24% cash) if VIX >= 24 or breadth < 40%.' : ''}',
                    ),
                    if (profileType == InvestmentProfileType.dayTrading) ...[
                      Divider(height: 20, color: StokkoColors.hairline(b)),
                      _RuleItem(
                        icon: Icons.speed_rounded,
                        color: StokkoColors.warning(b),
                        title: l10n.profileDayTradingTitle,
                        body: l10n.dayTradingRulesNote,
                      ),
                    ],
                  ],
                ),
              ),

              // 4. Current Market Posture + Concrete Next Decisions
              AppSectionHeader(title: l10n.strategyNextActionsTitle),
              if (isAi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: Text(
                    '${ProfileUiHelper.postureLabel(l10n, decision.posture)} · '
                    '${l10n.breadthLabel} ${decision.marketBreadthPct}% · '
                    'VIX ${controller.macroContext.vixLevel.toStringAsFixed(1)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (plan.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Text(
                      l10n.strategyNothingPlanned,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              else ...[
                ...plan.map((action) {
                  final isBuy = action.side == TradeSide.buy;
                  final accent = isBuy
                      ? StokkoColors.positive(b)
                      : StokkoColors.negative(b);
                  final a = controller.assessments[action.symbol];
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showStockDetailSheet(
                          context,
                          controller: controller,
                          symbol: action.symbol,
                          initialSide: action.side,
                          initialShares: action.suggestedShares,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${(isBuy ? l10n.buyTab : l10n.sellTab).toUpperCase()} · ${action.symbol}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: accent),
                                  ),
                                  Text(
                                    '${action.suggestedShares.toStringAsFixed(1)} ${l10n.sharesUnit} (~${MoneyFormatter.format(action.suggestedAmountBaseMinor, currency)})',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              if (a != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  StokkoLabels.decisionExplanation(
                                    l10n,
                                    a,
                                    isDanish: isDa,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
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

              // 5. Live Timestamped Reasoning Log
              AppSectionHeader(title: l10n.aiReasoningLogTitle),
              Container(
                key: const Key('ai_reasoning_log_list'),
                padding: const EdgeInsetsDirectional.all(14),
                decoration: BoxDecoration(
                  color: StokkoColors.cardSurface(b),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StokkoColors.hairline(b)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0;
                        i < controller.reasoningLog.take(8).length;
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
                                padding: const EdgeInsetsDirectional.only(
                                  top: 5,
                                ),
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
                                      style: theme.textTheme.bodySmall?.copyWith(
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
              AppDisclaimerBanner(message: l10n.disclaimerShort),
            ],
          ),
        );
      },
    );
  }
}

class _RuleItem extends StatelessWidget {
  const _RuleItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(color: color),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
