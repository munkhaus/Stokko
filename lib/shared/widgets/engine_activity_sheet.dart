import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import 'ai_assistant_tuner_sheet.dart';

/// Compact 1-tap live status bar placed right above the bottom NavigationBar.
/// Shows what Stokko's AI assistant is doing right now in plain consumer language.
class EngineActivityBottomBar extends StatelessWidget {
  const EngineActivityBottomBar({
    super.key,
    required this.controller,
  });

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
        final busy = controller.isEngineBusy;
        final status = controller.aiAssistantStatus;
        final dotColor = AiConsumerLabels.statusAccent(context, status);
        final summaryText = AiConsumerLabels.bottomBarSummary(
          l10n,
          status,
          liveBusyText: controller.currentActivityText,
          isDanish: isDa,
        );

        return Material(
          color: StokkoColors.cardSurface(b),
          child: InkWell(
            key: const Key('engine_activity_bar'),
            onTap: () {
              HapticFeedback.selectionClick();
              showEngineActivitySheet(context, controller: controller);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: StokkoColors.hairline(b)),
                ),
              ),
              child: Row(
                children: [
                  if (busy)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    )
                  else
                    Container(
                      width: 10,
                      height: 10,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: dotColor.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      summaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: StokkoColors.ink(b),
                        fontWeight: busy ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (controller.isRealtimeStreamActive) ...[
                    Container(
                      key: const Key('engine_live_stream_badge'),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: StokkoColors.positive(b).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '⚡ LIVE',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: StokkoColors.positive(b),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    l10n.aiBottomBarOpenLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Opens a live bottom popup showing what Stokko's engine is doing right now,
/// what trades it is considering, and a real-time timestamped activity feed.
Future<void> showEngineActivitySheet(
  BuildContext context, {
  required StokkoController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _EngineActivitySheetBody(controller: controller),
  );
}

class _EngineActivitySheetBody extends StatelessWidget {
  const _EngineActivitySheetBody({required this.controller});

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
        final busy = controller.isEngineBusy;
        final plan = controller.wealthPlan;
        final log = controller.reasoningLog;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.42,
          maxChildSize: 0.90,
          builder: (context, scrollController) {
            return ListView(
              key: const Key('engine_activity_sheet'),
              controller: scrollController,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
              children: [
                // Header
                Row(
                  children: [
                    Icon(
                      Icons.radar_rounded,
                      size: 22,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.enginePopupTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 1. Live right-now status & plain-language diagnosis box
                Builder(
                  builder: (context) {
                    final status = controller.aiAssistantStatus;
                    final accent =
                        AiConsumerLabels.statusAccent(context, status);
                    return Container(
                      key: const Key('engine_activity_live_status'),
                      padding: const EdgeInsetsDirectional.all(14),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (busy)
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: accent,
                              ),
                            )
                          else
                            Icon(
                              AiConsumerLabels.statusIcon(status.kind),
                              size: 20,
                              color: accent,
                            ),
                          const SizedBox(width: 12),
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
                                    fontWeight: FontWeight.w700,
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
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Quick live-trigger buttons + Tune AI
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const Key('engine_popup_refresh_quotes_btn'),
                      onPressed: controller.isRefreshing
                          ? null
                          : () => controller.refreshLiveQuotes(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(l10n.refreshQuotes),
                    ),
                    OutlinedButton.icon(
                      key: const Key('engine_popup_tune_ai_btn'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        showAiAssistantTunerSheet(
                          context,
                          controller: controller,
                        );
                      },
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text(l10n.homeTuneAiCta),
                    ),
                    OutlinedButton.icon(
                      key: const Key('engine_popup_analyze_news_btn'),
                      onPressed: controller.isAnalyzingNews
                          ? null
                          : () => controller.analyzeTopStocksNews(),
                      icon: const Icon(Icons.manage_search_rounded, size: 18),
                      label: Text(
                        controller.isAnalyzingNews
                            ? l10n.newsLlmAnalyzingNow
                            : l10n.newsLlmAnalyzeNowCta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. What the engine is considering right now
                Text(
                  l10n.enginePopupConsideringTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (plan.isEmpty)
                  Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: StokkoColors.cardSurface(b),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StokkoColors.hairline(b)),
                    ),
                    child: Text(
                      l10n.enginePopupConsideringEmpty,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: plan.take(4).map((a) {
                      final isBuy = a.side == TradeSide.buy;
                      final c = isBuy
                          ? StokkoColors.positive(b)
                          : StokkoColors.negative(b);
                      return Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          '${isBuy ? l10n.buyTab : l10n.sellTab} ${a.symbol} · ${a.signalScore}/100',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: c,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                const SizedBox(height: 16),

                // 3. Live timestamped engine activity timeline
                Text(
                  l10n.enginePopupTimelineTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (log.isEmpty)
                  Text(
                    l10n.enginePopupTimelineEmpty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  ...log.take(12).map((entry) {
                    final t = entry.timestampUtc.toLocal();
                    final hh = t.hour.toString().padLeft(2, '0');
                    final mm = t.minute.toString().padLeft(2, '0');
                    final ss = t.second.toString().padLeft(2, '0');
                    final icon = switch (entry.category) {
                      'fetch' => Icons.cloud_download_outlined,
                      'trade' => Icons.swap_horiz_rounded,
                      'guardrail' => Icons.shield_outlined,
                      'pause' => Icons.pause_circle_outline_rounded,
                      _ => Icons.psychology_alt_outlined,
                    };
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 16, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            '$hh:$mm:$ss',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isDa ? entry.messageDa : entry.messageEn,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: StokkoColors.ink(b),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }
}
