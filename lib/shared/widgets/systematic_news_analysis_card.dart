import 'package:flutter/material.dart';

import '../../core/domain/market_intelligence.dart';
import '../../core/domain/news_llm_interpreter.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';

/// Helper mapping systematic news stances & categories to localized labels/colors.
abstract final class NewsAnalysisUiHelper {
  static String stanceLabel(AppLocalizations l10n, NewsStance s) => switch (s) {
        NewsStance.bullish => l10n.newsStanceBullish,
        NewsStance.neutral => l10n.newsStanceNeutral,
        NewsStance.bearish => l10n.newsStanceBearish,
      };

  static Color stanceColor(Brightness b, ColorScheme scheme, NewsStance s) =>
      switch (s) {
        NewsStance.bullish => StokkoColors.positive(b),
        NewsStance.bearish => StokkoColors.negative(b),
        NewsStance.neutral => scheme.onSurfaceVariant,
      };

  static String categoryLabel(AppLocalizations l10n, NewsCategory c) =>
      switch (c) {
        NewsCategory.earnings => l10n.newsCatEarnings,
        NewsCategory.analyst => l10n.newsCatAnalyst,
        NewsCategory.product => l10n.newsCatProduct,
        NewsCategory.macro => l10n.newsCatMacro,
        NewsCategory.risk => l10n.newsCatRisk,
        NewsCategory.general => l10n.newsCatGeneral,
      };
}

/// Systematic, transparent view of Qwen2.5-0.5B (MediaPipe) news interpretation:
/// 1. Engine badge + Stance/Score + Primary Theme
/// 2. Plain-language conclusion + Key Drivers
/// 3. Headlines systematically grouped by financial theme
class SystematicNewsAnalysisCard extends StatelessWidget {
  const SystematicNewsAnalysisCard({
    super.key,
    required this.summary,
    required this.isDanish,
    this.symbolHeader,
    this.compact = false,
  });

  final NewsSentimentSummary summary;
  final bool isDanish;
  final String? symbolHeader;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final analysis = summary.structuredAnalysis ??
        NewsLlmInterpreter.buildDeterministicAnalysis(
          summary,
          isDanish: isDanish,
        );
    final stanceColor = NewsAnalysisUiHelper.stanceColor(
      b,
      scheme,
      analysis.stance,
    );
    final grouped = analysis.byCategory;

    return Container(
      key: Key(
        symbolHeader == null
            ? 'detail_mediapipe_news_summary'
            : 'ai_news_result_$symbolHeader',
      ),
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: analysis.usedOnDeviceLlm
            ? scheme.primary.withValues(alpha: 0.07)
            : StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: analysis.usedOnDeviceLlm
              ? scheme.primary.withValues(alpha: 0.30)
              : StokkoColors.hairline(b),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header: optional symbol + Model badge + Verdict + Theme
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (symbolHeader != null)
                Text(
                  symbolHeader!,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: (analysis.usedOnDeviceLlm
                          ? scheme.primary
                          : scheme.onSurfaceVariant)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      analysis.usedOnDeviceLlm
                          ? Icons.auto_awesome_rounded
                          : Icons.analytics_outlined,
                      size: 13,
                      color: analysis.usedOnDeviceLlm
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      analysis.modelName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: analysis.usedOnDeviceLlm
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: stanceColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${NewsAnalysisUiHelper.stanceLabel(l10n, analysis.stance)} · ${analysis.score}/100',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: stanceColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: StokkoColors.subtleTrack(b),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  NewsAnalysisUiHelper.categoryLabel(
                    l10n,
                    analysis.primaryCategory,
                  ),
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
          // 1b. Multi-source attribution pills (MiFID II / Pack source transparency)
          if (summary.sourceProviders.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  Icons.hub_outlined,
                  size: 13,
                  color: scheme.onSurfaceVariant,
                ),
                ...summary.sourceProviders
                    .take(compact ? 3 : 6)
                    .map(
                      (src) => Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: StokkoColors.subtleTrack(b),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          src,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                if (summary.sourceProviders.length > (compact ? 3 : 6))
                  Text(
                    '+${summary.sourceProviders.length - (compact ? 3 : 6)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),

          // 2. Conclusion
          Text(
            analysis.summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: StokkoColors.ink(b),
              fontWeight: FontWeight.w500,
            ),
          ),

          if (analysis.bearCase != null && analysis.bearCase!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${isDanish ? 'Modargument / Risiko' : 'Bear case / Risk'}: ${analysis.bearCase!}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: StokkoColors.warning(b),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          // 3. Key drivers extracted deterministically or by Qwen2.5-0.5B
          if (analysis.keyDrivers.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              l10n.newsLlmDriversLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: analysis.keyDrivers
                  .take(compact ? 2 : 3)
                  .map(
                    (d) => Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: StokkoColors.subtleTrack(b),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '• $d',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: StokkoColors.ink(b),
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],

          // 4. Systematic grouping by financial theme
          if (grouped.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.newsLlmGroupedByThemeLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            ...grouped.entries.take(compact ? 2 : 6).map((entry) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${NewsAnalysisUiHelper.categoryLabel(l10n, entry.key)} (${entry.value.length})',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...entry.value.take(compact ? 2 : 4).map((item) {
                      final dot = NewsAnalysisUiHelper.stanceColor(
                        b,
                        scheme,
                        item.stance,
                      );
                      final ageSuffix = _formatRelativeAge(
                        item.publishedAtUtc,
                        referenceUtc: summary.updatedAtUtc,
                        isDanish: isDanish,
                      );
                      final attribution = ageSuffix != null
                          ? '${item.publisher} · $ageSuffix'
                          : item.publisher;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: 6,
                                end: 8,
                              ),
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: dot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${item.title} ($attribution)',
                                maxLines: compact ? 2 : 3,
                                overflow: TextOverflow.ellipsis,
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
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  static String? _formatRelativeAge(
    DateTime? publishedAtUtc, {
    required DateTime referenceUtc,
    required bool isDanish,
  }) {
    if (publishedAtUtc == null) return null;
    final diff = referenceUtc.difference(publishedAtUtc);
    if (diff.inMinutes < 2) return null;
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) {
      return isDanish ? '${diff.inHours}t' : '${diff.inHours}h';
    }
    return '${diff.inDays}d';
  }
}
