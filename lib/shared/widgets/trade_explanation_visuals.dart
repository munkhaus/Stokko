import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import 'fintech_visuals.dart';
import 'trade_receipt_card.dart';
import 'stokko_formatters.dart';

/// Canonical sell/trim quantitative threshold in [QuantitativeSignalEngine] (`score < 42`).
const int kStokkoSellTrimScoreThreshold = 42;

/// Visual 0–100 score slider with a vertical requirement gate marker ("Krav-markør")
/// explaining why a trade, AI suggestion, or market candidate sits above or below
/// the active buy/sell threshold.
class TradeScoreThresholdSlider extends StatelessWidget {
  const TradeScoreThresholdSlider({
    super.key,
    required this.score,
    required this.threshold,
    this.isSellRule = false,
    this.overrideStatusText,
    this.driverSummary,
    this.showScoreInHeader = true,
    this.showHeader = true,
    this.compact = true,
  });

  /// Factory for a Buy evaluation or Market/Radar candidate (both above and below `kravet`).
  factory TradeScoreThresholdSlider.forBuyOrCandidate({
    Key? key,
    required int score,
    required int requiredBuyScore,
    required AppLocalizations l10n,
    StockSignalAssessment? assessment,
    bool? isReadyToTrade,
    bool showDriverSummary = true,
    bool showScoreInHeader = true,
    bool compact = true,
  }) {
    String? summary;
    if (showDriverSummary) {
      if (score >= requiredBuyScore && isReadyToTrade == false) {
        summary = l10n.tradeWaitOpenMarketReason;
      } else if (assessment != null) {
        summary = _buildAssessmentDriverLine(
          l10n: l10n,
          assessment: assessment,
          isAboveBar: score >= requiredBuyScore,
        );
      }
    }
    return TradeScoreThresholdSlider(
      key: key,
      score: score,
      threshold: requiredBuyScore,
      driverSummary: summary,
      showScoreInHeader: showScoreInHeader,
      compact: compact,
    );
  }

  /// Factory for an AI/Wealth-Optimizer [WealthActionSuggestion] (Buy or Sell/Trim).
  factory TradeScoreThresholdSlider.forSuggestion({
    Key? key,
    required WealthActionSuggestion suggestion,
    required int requiredBuyScore,
    required AppLocalizations l10n,
    StockSignalAssessment? assessment,
    bool showDriverSummary = false,
    bool compact = true,
  }) {
    final isBuy = suggestion.side == TradeSide.buy;
    if (isBuy) {
      return TradeScoreThresholdSlider.forBuyOrCandidate(
        key: key,
        score: suggestion.signalScore,
        requiredBuyScore: requiredBuyScore,
        l10n: l10n,
        assessment: assessment,
        showDriverSummary: showDriverSummary,
        compact: compact,
      );
    }

    final isRebalance = suggestion.signalScore >= kStokkoSellTrimScoreThreshold;
    return TradeScoreThresholdSlider(
      key: key,
      score: suggestion.signalScore,
      threshold: kStokkoSellTrimScoreThreshold,
      isSellRule: true,
      overrideStatusText:
          isRebalance ? l10n.tradeRebalanceOrProfitShort : null,
      driverSummary: showDriverSummary && assessment != null
          ? _buildAssessmentDriverLine(
              l10n: l10n,
              assessment: assessment,
              isAboveBar: false,
            )
          : null,
      compact: compact,
    );
  }

  /// Factory for an executed [TradeRecord] (AI autopilot, 1-tap approval, guardrail, or manual).
  factory TradeScoreThresholdSlider.forExecutedTrade({
    Key? key,
    required TradeRecord trade,
    required int requiredBuyScore,
    required AppLocalizations l10n,
    StockSignalAssessment? liveAssessment,
    bool showDriverSummary = true,
    bool compact = true,
  }) {
    final isBuy = trade.side == TradeSide.buy;
    final score = trade.signalScoreAtTrade;
    final rationale = trade.decisionRationale;
    final isGuardrail = rationale.contains('Stop-Loss') ||
        rationale.contains('Take-Profit');

    String? overrideStatus;
    if (!isBuy) {
      if (isGuardrail) {
        overrideStatus = l10n.tradeSafetyNetTriggeredShort;
      } else if (score >= kStokkoSellTrimScoreThreshold) {
        final isDa = l10n.localeName.startsWith('da');
        final isRebalanceOrLoss = trade.realizedPnlBaseMinor < 0 ||
            rationale.toLowerCase().contains('rebalanc');
        overrideStatus = trade.executedByAi
            ? (isRebalanceOrLoss
                ? (isDa ? 'Rebalancering / tilpasning' : 'Rebalance / trim')
                : l10n.tradeRebalanceOrProfitShort)
            : l10n.tradeManualOrderShort;
      }
    } else if (score < requiredBuyScore && !trade.executedByAi) {
      final deficit = requiredBuyScore - score;
      overrideStatus =
          '−$deficit ${l10n.tradeBelowRequirementShort} (${l10n.tradeManualOrderShort})';
    }

    String? summary;
    if (showDriverSummary) {
      final cleaned = _stripScorePrefix(rationale);
      if (cleaned.isNotEmpty) {
        summary = cleaned;
      } else if (liveAssessment != null) {
        summary = _buildAssessmentDriverLine(
          l10n: l10n,
          assessment: liveAssessment,
          isAboveBar: isBuy ? score >= requiredBuyScore : false,
        );
      }
    }

    return TradeScoreThresholdSlider(
      key: key,
      score: score,
      threshold: isBuy ? requiredBuyScore : kStokkoSellTrimScoreThreshold,
      isSellRule: !isBuy,
      overrideStatusText: overrideStatus,
      driverSummary: summary,
      compact: compact,
    );
  }

  final int score;
  final int threshold;
  final bool isSellRule;
  final String? overrideStatusText;
  final String? driverSummary;
  final bool showScoreInHeader;
  final bool showHeader;
  final bool compact;

  static String _stripScorePrefix(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final stripped = trimmed.replaceFirst(
      RegExp(r'^Score\s+\d+\s*/\s*100\s*[·\-—:]?\s*', caseSensitive: false),
      '',
    );
    return stripped.trim();
  }

  static String _buildAssessmentDriverLine({
    required AppLocalizations l10n,
    required StockSignalAssessment assessment,
    required bool isAboveBar,
  }) {
    if (assessment.factors.isEmpty) return '';
    final sorted = List<SignalFactor>.from(assessment.factors)
      ..sort((a, b) => b.score.compareTo(a.score));
    if (isAboveBar) {
      final top = sorted
          .take(2)
          .map((f) => '${StokkoLabels.factorName(l10n, f.id)} (${f.metricValue})')
          .join(' · ');
      return '${l10n.tradeLiftedByLabel}: $top';
    } else {
      final drag = sorted.reversed
          .take(2)
          .map((f) => '${StokkoLabels.factorName(l10n, f.id)} (${f.metricValue})')
          .join(' · ');
      return '${l10n.tradeHeldBackByLabel}: $drag';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final clampedScore = score.clamp(0, 100);
    final clampedThreshold = threshold.clamp(5, 95);
    final positive = StokkoColors.positive(b);
    final warning = StokkoColors.warning(b);
    final negative = StokkoColors.negative(b);

    final bool meetsDirection = isSellRule
        ? clampedScore < clampedThreshold
        : clampedScore >= clampedThreshold;

    final Color accent;
    if (isSellRule) {
      accent = meetsDirection ? negative : scheme.primary;
    } else {
      accent = meetsDirection ? positive : warning;
    }

    final reqLabel = isSellRule
        ? '${l10n.tradeSellThresholdLabel} $clampedThreshold'
        : '${l10n.tradeBuyRequirementLabel} $clampedThreshold';

    final String deltaText;
    if (overrideStatusText != null && overrideStatusText!.isNotEmpty) {
      deltaText = overrideStatusText!;
    } else if (!isSellRule) {
      final diff = clampedScore - clampedThreshold;
      if (diff > 0) {
        deltaText = '+$diff ${l10n.tradeAboveRequirementShort}';
      } else if (diff == 0) {
        deltaText = l10n.tradeMeetsRequirementShort;
      } else {
        deltaText = '−${diff.abs()} ${l10n.tradeBelowRequirementShort}';
      }
    } else {
      final diff = clampedThreshold - clampedScore;
      deltaText = diff > 0
          ? '−$diff ${l10n.tradeBelowSellThresholdShort}'
          : l10n.tradeRebalanceOrProfitShort;
    }

    return Semantics(
      label: '${l10n.scoreLabel} $clampedScore/100, $reqLabel, $deltaText',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (showScoreInHeader)
                  Text(
                    '${l10n.scoreLabel} $clampedScore/100',
                    style: (compact
                            ? theme.textTheme.labelMedium
                            : theme.textTheme.labelLarge)
                        ?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$reqLabel · $deltaText',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 5 : 7),
          ],
          SizedBox(
            height: compact ? 20 : 26,
            width: double.infinity,
            child: CustomPaint(
              painter: _ScoreThresholdTrackPainter(
                score: clampedScore,
                threshold: clampedThreshold,
                isSellRule: isSellRule,
                isRtl: isRtl,
                compact: compact,
                accentColor: accent,
                positiveColor: positive,
                warningColor: warning,
                trackColor: StokkoColors.subtleTrack(b),
                markerColor: StokkoColors.ink(b),
                surfaceColor: StokkoColors.cardSurface(b),
              ),
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 3),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  '0',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '▲ $reqLabel',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: StokkoColors.ink(b),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '100',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
          if (driverSummary != null && driverSummary!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              driverSummary!,
              maxLines: compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreThresholdTrackPainter extends CustomPainter {
  const _ScoreThresholdTrackPainter({
    required this.score,
    required this.threshold,
    required this.isSellRule,
    required this.isRtl,
    required this.compact,
    required this.accentColor,
    required this.positiveColor,
    required this.warningColor,
    required this.trackColor,
    required this.markerColor,
    required this.surfaceColor,
  });

  final int score;
  final int threshold;
  final bool isSellRule;
  final bool isRtl;
  final bool compact;
  final Color accentColor;
  final Color positiveColor;
  final Color warningColor;
  final Color trackColor;
  final Color markerColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final thumbR = compact ? 6.5 : 8.0;
    final pad = thumbR + 2.5;
    final usableW = math.max(1.0, size.width - pad * 2);
    final cy = size.height / 2;
    final trackH = compact ? 6.5 : 8.5;
    final radius = Radius.circular(trackH);

    double xAt(int v) {
      final t = (v.clamp(0, 100)) / 100.0;
      return isRtl ? (size.width - pad - usableW * t) : (pad + usableW * t);
    }

    RRect spanRect(double a, double b, double height) {
      final left = math.min(a, b);
      final right = math.max(a, b);
      return RRect.fromRectAndRadius(
        Rect.fromLTRB(left, cy - height / 2, right, cy + height / 2),
        radius,
      );
    }

    final x0 = xAt(0);
    final x100 = xAt(100);
    final xScore = xAt(score);
    final xThresh = xAt(threshold);

    // 1. Full 0–100 subtle background track
    canvas.drawRRect(
      spanRect(x0, x100, trackH),
      Paint()..color = trackColor,
    );

    // 2. Target requirement zone tint (above threshold for Buy, below threshold for Sell)
    if (!isSellRule) {
      canvas.drawRRect(
        spanRect(xThresh, x100, trackH),
        Paint()..color = positiveColor.withValues(alpha: 0.16),
      );
    } else {
      canvas.drawRRect(
        spanRect(x0, xThresh, trackH),
        Paint()..color = accentColor.withValues(alpha: 0.15),
      );
    }

    // 3. Deficit gap highlight when a Buy/Candidate sits below the required score
    if (!isSellRule && score < threshold) {
      canvas.drawRRect(
        spanRect(xScore, xThresh, trackH),
        Paint()..color = warningColor.withValues(alpha: 0.24),
      );
    }

    // 4. Active score fill from 0 to score
    if (score > 0) {
      canvas.drawRRect(
        spanRect(x0, xScore, trackH),
        Paint()..color = accentColor.withValues(alpha: 0.85),
      );
    }

    // 5. Vertical requirement gate pin ("Krav-markør")
    final gateHalfH = (trackH / 2) + (compact ? 4.5 : 5.5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          xThresh - 2.4,
          cy - gateHalfH - 1.0,
          xThresh + 2.4,
          cy + gateHalfH + 1.0,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = surfaceColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          xThresh - 1.3,
          cy - gateHalfH,
          xThresh + 1.3,
          cy + gateHalfH,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = markerColor,
    );

    // 6. Tactile score slider knob at xScore
    final knobCenter = Offset(xScore, cy);
    canvas.drawCircle(
      knobCenter,
      thumbR + 2.5,
      Paint()..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      knobCenter,
      thumbR,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      knobCenter,
      thumbR * 0.42,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreThresholdTrackPainter oldDelegate) =>
      oldDelegate.score != score ||
      oldDelegate.threshold != threshold ||
      oldDelegate.isSellRule != isSellRule ||
      oldDelegate.isRtl != isRtl ||
      oldDelegate.accentColor != accentColor;
}

/// Opens a visual trade-explanation bottom sheet for any executed [TradeRecord],
/// displaying the 0–100 score-vs-requirement slider, factor sliders, and execution details.
Future<void> showTradeExplanationSheet(
  BuildContext context, {
  required StokkoController controller,
  required TradeRecord trade,
  VoidCallback? onOpenStockDetail,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: StokkoColors.cardSurface(Theme.of(context).brightness),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _TradeExplanationSheet(
      controller: controller,
      trade: trade,
      onOpenStockDetail: onOpenStockDetail,
    ),
  );
}

class _TradeExplanationSheet extends StatelessWidget {
  const _TradeExplanationSheet({
    required this.controller,
    required this.trade,
    this.onOpenStockDetail,
  });

  final StokkoController controller;
  final TradeRecord trade;
  final VoidCallback? onOpenStockDetail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final quote = controller.quotes[trade.symbol];
    final assessment = controller.assessments[trade.symbol];
    final requiredBuyScore = controller.aiAssistantStatus.requiredBuyScore;
    final isBuy = trade.side == TradeSide.buy;
    final sideColor =
        isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);
    final localTime = trade.timestampUtc.toLocal();
    final dateStamp =
        '${localTime.day.toString().padLeft(2, '0')}/${localTime.month.toString().padLeft(2, '0')} '
        '${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}';

    final sortedFactors = assessment == null
        ? const <SignalFactor>[]
        : (List<SignalFactor>.from(assessment.factors)
          ..sort(
            (a, c) => isBuy
                ? c.score.compareTo(a.score)
                : a.score.compareTo(c.score),
          ));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.50,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return ListView(
          key: const Key('trade_explanation_sheet'),
          controller: scrollController,
          padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
          children: [
            Text(
              l10n.tradeExplainSheetTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TickerAvatar(
                  symbol: trade.symbol,
                  category: quote?.category ?? MarketCategory.usTech,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${isBuy ? l10n.buyTab : l10n.sellTab} · ${quote?.name ?? trade.symbol}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: sideColor,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              trade.executedByAi
                                  ? '✦ ${l10n.aiTradeBadgeLabel}'
                                  : l10n.tradeManualOrderShort,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${trade.symbol} · ${trade.shares.toStringAsFixed(2)} ${l10n.sharesUnit} @ '
                        '${MoneyFormatter.format(trade.executionPriceNativeMinor, trade.nativeCurrency)} · $dateStamp',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Strava-style Trade Receipt Hero Card (mini Buy ▲ -> Sell ▼ / Now ● curve)
            TradeReceiptCard(
              trade: trade,
              allTrades: controller.portfolio.trades,
              quote: quote,
              isDa: controller.locale.languageCode == 'da',
            ),
            const SizedBox(height: 10),

            // Hero 0–100 Score vs Requirement Slider Card
            Container(
              key: const Key('trade_sheet_hero_score_slider'),
              padding: const EdgeInsetsDirectional.all(14),
              decoration: BoxDecoration(
                color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: StokkoColors.hairline(b)),
              ),
              child: TradeScoreThresholdSlider.forExecutedTrade(
                trade: trade,
                requiredBuyScore: requiredBuyScore,
                l10n: l10n,
                liveAssessment: assessment,
                compact: false,
              ),
            ),

            // Visual 0–100 Factor Mini-Sliders
            if (sortedFactors.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                l10n.tradeExplainFactorsTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...sortedFactors.map((f) {
                final fColor = f.isBullish
                    ? StokkoColors.positive(b)
                    : StokkoColors.warning(b);
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: StokkoColors.cardSurface(b),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StokkoColors.hairline(b)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${StokkoLabels.factorName(l10n, f.id)} (${f.weightPct}%) · ${f.metricValue}',
                              style: theme.textTheme.labelMedium,
                            ),
                            Text(
                              '${f.score}/100',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: fColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TradeScoreThresholdSlider(
                          score: f.score,
                          threshold: 55,
                          showHeader: false,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsetsDirectional.all(12),
              decoration: BoxDecoration(
                color: StokkoColors.subtleTrack(b).withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _DetailKvRow(
                    label: l10n.orderTotal,
                    value: MoneyFormatter.format(
                      trade.netBaseMinor,
                      trade.baseCurrency,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DetailKvRow(
                    label: l10n.simulatedFee,
                    value: MoneyFormatter.format(
                      trade.feeBaseMinor,
                      trade.baseCurrency,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _DetailKvRow(
                    label: l10n.tradeHorizonAtExecutionLabel,
                    value: StokkoLabels.horizonTitle(l10n, trade.horizonAtTrade),
                  ),
                  if (!isBuy) ...[
                    const SizedBox(height: 6),
                    _DetailKvRow(
                      label: l10n.realizedPnl,
                      value: MoneyFormatter.format(
                        trade.realizedPnlBaseMinor,
                        trade.baseCurrency,
                        showSign: true,
                      ),
                      valueColor: trade.realizedPnlBaseMinor >= 0
                          ? StokkoColors.positive(b)
                          : StokkoColors.negative(b),
                    ),
                  ],
                ],
              ),
            ),
            if (onOpenStockDetail != null) ...[
              const SizedBox(height: 16),
              AppPrimaryButton(
                key: const Key('trade_sheet_open_stock_button'),
                label: l10n.tradeExplainOpenStockCta,
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpenStockDetail!();
                },
              ),
            ],
            const SizedBox(height: 12),
            AppDisclaimerBanner(message: l10n.disclaimerShort),
          ],
        );
      },
    );
  }
}

class _DetailKvRow extends StatelessWidget {
  const _DetailKvRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
