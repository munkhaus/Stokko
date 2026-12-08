import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../core/services/stokko_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../../shared/widgets/stokko_formatters.dart';

/// Opens the Stock Detail & 1-2 Tap Paper Trade modal sheet.
Future<void> showStockDetailSheet(
  BuildContext context, {
  required StokkoController controller,
  required String symbol,
  TradeSide initialSide = TradeSide.buy,
  double? initialShares,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => StockDetailSheet(
      controller: controller,
      symbol: symbol,
      initialSide: initialSide,
      initialShares: initialShares,
    ),
  );
}

class StockDetailSheet extends StatefulWidget {
  const StockDetailSheet({
    super.key,
    required this.controller,
    required this.symbol,
    this.initialSide = TradeSide.buy,
    this.initialShares,
  });

  final StokkoController controller;
  final String symbol;
  final TradeSide initialSide;
  final double? initialShares;

  @override
  State<StockDetailSheet> createState() => _StockDetailSheetState();
}

class _StockDetailSheetState extends State<StockDetailSheet> {
  late TradeSide _side;
  bool _byAmount = false;
  int _chartRangeDays = 90;
  int? _scrubIndex;
  late TextEditingController _inputController;

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
    final defaultShares = widget.initialShares ?? 5.0;
    _inputController = TextEditingController(
      text: defaultShares == defaultShares.roundToDouble()
          ? defaultShares.toInt().toString()
          : defaultShares.toStringAsFixed(2),
    );
    unawaited(widget.controller.refreshStockIntelligence(widget.symbol));
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  double _resolvedShares(StockQuote quote) {
    final parsed =
        double.tryParse(_inputController.text.replaceAll(',', '.').trim()) ??
            0.0;
    if (parsed <= 0) return 0.0;
    if (!_byAmount) return parsed;
    final priceBaseMinor = widget.controller.livePriceInBaseMinor(quote);
    if (priceBaseMinor <= 0) return 0.0;
    final amountMinor = (parsed * 100).round();
    return double.parse((amountMinor / priceBaseMinor).toStringAsFixed(4));
  }

  void _applyQuickPct(double fraction, StockQuote quote) {
    final portfolio = widget.controller.portfolio;
    if (_side == TradeSide.buy) {
      final feeBuffer = portfolio.feeEnabled
          ? PaperTradingEngine.minFeeMinorFor(portfolio.baseCurrency)
          : 0;
      final usableCash = math.max(0, portfolio.cashMinor - feeBuffer);
      final targetMinor = (usableCash * fraction).round();
      if (_byAmount) {
        _inputController.text = (targetMinor / 100.0).toStringAsFixed(0);
      } else {
        final fillBase = (widget.controller.livePriceInBaseMinor(quote) * 1.001)
            .round();
        final shares = fillBase > 0 ? targetMinor / fillBase : 0.0;
        _inputController.text = shares.toStringAsFixed(2);
      }
    } else {
      final held = portfolio.positions[quote.symbol]?.shares ?? 0.0;
      final shares = held * fraction;
      if (_byAmount) {
        final valMinor =
            (shares * widget.controller.livePriceInBaseMinor(quote)).round();
        _inputController.text = (valMinor / 100.0).toStringAsFixed(0);
      } else {
        _inputController.text = shares.toStringAsFixed(2);
      }
    }
    setState(() {});
  }

  Future<void> _execute(OrderPreview preview) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    await widget.controller.executeTrade(
      symbol: widget.symbol,
      side: _side,
      shares: preview.shares,
    );
    if (!mounted) return;
    navigator.pop();
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${l10n.tradeExecuted}: ${widget.symbol} (${preview.shares} ${l10n.sharesUnit})',
        ),
        action: SnackBarAction(
          label: l10n.undoAction,
          onPressed: () {
            widget.controller.undoLastTrade();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final b = theme.brightness;
        final quote = widget.controller.quotes[widget.symbol];
        final assessment = widget.controller.assessments[widget.symbol];
        if (quote == null || assessment == null) {
          return const SizedBox.shrink();
        }

        final portfolio = widget.controller.portfolio;
        final holding = portfolio.positions[quote.symbol];
        final isUp = quote.changeMinor >= 0;
        final changeColor =
            isUp ? StokkoColors.positive(b) : StokkoColors.negative(b);
        final shares = _resolvedShares(quote);
        final preview = widget.controller.previewTrade(
          symbol: quote.symbol,
          side: _side,
          shares: shares,
        );

        String? localizedError;
        if (preview.errorCode == 'insufficient_cash') {
          localizedError = l10n.errorInsufficientCash;
        } else if (preview.errorCode == 'insufficient_shares') {
          localizedError = l10n.errorInsufficientShares;
        } else if (preview.errorCode == 'invalid_quantity') {
          localizedError = l10n.errorInvalidQuantity;
        }

        final allCloses = quote.closeSeries;
        final visibleCloses = allCloses.length > _chartRangeDays
            ? allCloses.sublist(allCloses.length - _chartRangeDays)
            : allCloses;
        final scrubbedPriceMinor =
            (_scrubIndex != null && _scrubIndex! < visibleCloses.length)
                ? (visibleCloses[_scrubIndex!] * 100).round()
                : quote.priceMinor;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 28),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TickerAvatar(
                      symbol: quote.symbol,
                      category: quote.category,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quote.symbol,
                            style: theme.textTheme.headlineSmall,
                          ),
                          Text(
                            '${quote.name} · ${quote.exchange}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('detail_watchlist_toggle'),
                      tooltip: l10n.filterWatchlist,
                      icon: Icon(
                        widget.controller.isWatchlisted(quote.symbol)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: widget.controller.isWatchlisted(quote.symbol)
                            ? StokkoColors.warning(b)
                            : scheme.onSurfaceVariant,
                      ),
                      onPressed: () =>
                          widget.controller.toggleWatchlist(quote.symbol),
                    ),
                    SignalScoreGauge(assessment: assessment, size: 54),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      MoneyFormatter.format(scrubbedPriceMinor, quote.currency),
                      style: theme.textTheme.displaySmall,
                    ),
                    ChangePill(changePct: quote.changePct),
                    SignalBadge(assessment: assessment, compact: true),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MarketStatusPill(
                      isOpen: quote.isMarketOpenNow,
                      detailed: true,
                    ),
                    FreshnessChip(
                      providerName: quote.providerName,
                      freshness: quote.freshness,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildDecisionExplanationCard(
                  context: context,
                  assessment: assessment,
                  l10n: l10n,
                  theme: theme,
                  scheme: scheme,
                  b: b,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ChoiceChip(
                              label: const Text('1W'),
                              selected: _chartRangeDays == 7,
                              onSelected: (_) => setState(() {
                                _chartRangeDays = 7;
                                _scrubIndex = null;
                              }),
                            ),
                            ChoiceChip(
                              label: const Text('1M'),
                              selected: _chartRangeDays == 30,
                              onSelected: (_) => setState(() {
                                _chartRangeDays = 30;
                                _scrubIndex = null;
                              }),
                            ),
                            ChoiceChip(
                              label: const Text('3M'),
                              selected: _chartRangeDays == 90,
                              onSelected: (_) => setState(() {
                                _chartRangeDays = 90;
                                _scrubIndex = null;
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        PriceHistoryChart(
                          closes: visibleCloses,
                          lineColor: changeColor,
                          smaColor: scheme.secondary,
                          onScrubIndexChanged: (idx) =>
                              setState(() => _scrubIndex = idx),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              'Low ${MoneyFormatter.format(quote.periodLowMinor, quote.currency)}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              'High ${MoneyFormatter.format(quote.periodHighMinor, quote.currency)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.tradeSheetTitle,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('trade_side_buy'),
                        label: Center(child: Text(l10n.buyTab)),
                        selected: _side == TradeSide.buy,
                        onSelected: (_) =>
                            setState(() => _side = TradeSide.buy),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('trade_side_sell'),
                        label: Center(child: Text(l10n.sellTab)),
                        selected: _side == TradeSide.sell,
                        onSelected: (_) =>
                            setState(() => _side = TradeSide.sell),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (holding != null) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: Text(
                      '${l10n.myHoldings}: ${holding.shares.toStringAsFixed(2)} ${l10n.sharesUnit} · ${l10n.avgCostLabel} ${MoneyFormatter.format(holding.averageCostBaseMinor, portfolio.baseCurrency)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _buildGuardrailsStrip(
                    context: context,
                    holding: holding,
                    quote: quote,
                    l10n: l10n,
                    theme: theme,
                    scheme: scheme,
                    b: b,
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('trade_quantity_field'),
                        controller: _inputController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: _byAmount
                              ? l10n.amountInputLabel
                              : l10n.sharesInputLabel,
                          suffixText: _byAmount
                              ? portfolio.baseCurrency.isoCode
                              : l10n.sharesUnit,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: const Key('trade_mode_toggle'),
                      onPressed: () => setState(() => _byAmount = !_byAmount),
                      child: Text(
                        _byAmount ? l10n.useSharesMode : l10n.useAmountMode,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('10%'),
                      onPressed: () => _applyQuickPct(0.10, quote),
                    ),
                    ActionChip(
                      label: const Text('25%'),
                      onPressed: () => _applyQuickPct(0.25, quote),
                    ),
                    ActionChip(
                      label: const Text('50%'),
                      onPressed: () => _applyQuickPct(0.50, quote),
                    ),
                    ActionChip(
                      label: const Text('Max'),
                      onPressed: () => _applyQuickPct(1.0, quote),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: l10n.estimatedFillPrice,
                          value: MoneyFormatter.format(
                            preview.fillPriceBaseMinor,
                            portfolio.baseCurrency,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: l10n.simulatedFee,
                          value: MoneyFormatter.format(
                            preview.feeBaseMinor,
                            portfolio.baseCurrency,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: l10n.projectedWeight,
                          value: '${preview.projectedWeightPct}%',
                        ),
                        const Divider(height: 18),
                        _SummaryRow(
                          label: l10n.orderTotal,
                          value: MoneyFormatter.format(
                            preview.netBaseMinor,
                            portfolio.baseCurrency,
                          ),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ),
                if (preview.concentrationWarning) ...[
                  const SizedBox(height: 10),
                  AppDisclaimerBanner(
                    message: l10n.concentrationWarning,
                    icon: Icons.warning_amber_rounded,
                  ),
                ],
                if (localizedError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    localizedError,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: StokkoColors.negative(b),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                AppPrimaryButton(
                  key: const Key('trade_confirm_button'),
                  label: _side == TradeSide.buy
                      ? l10n.confirmBuy
                      : l10n.confirmSell,
                  onPressed: preview.canExecute
                      ? () => _execute(preview)
                      : null,
                ),
                const SizedBox(height: 20),
                Text(
                  '${l10n.factorBreakdown} (${StokkoLabels.horizonTitle(l10n, portfolio.horizon)})',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                HorizonSelectorBar(
                  selected: portfolio.horizon,
                  onSelected: widget.controller.setHorizon,
                ),
                const SizedBox(height: 10),
                ...assessment.factors.map((f) {
                  final fColor = f.isBullish
                      ? StokkoColors.positive(b)
                      : StokkoColors.warning(b);
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${StokkoLabels.factorName(l10n, f.id)} (${f.weightPct}%)',
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      Text(
                                        f.metricValue,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${f.score}/100',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: fColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (f.score / 100.0).clamp(0.0, 1.0),
                                minHeight: 6,
                                color: fColor,
                                backgroundColor: scheme.surfaceContainerHighest,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Text(
                  '${l10n.sourcesUsedLabel}: ${assessment.dataSourcesUsed.join(' · ')}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (widget.controller.newsSentiment[quote.symbol]?.headlines
                        .isNotEmpty ??
                    false) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.newsSectionTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (widget.controller.newsSentiment[quote.symbol]!.aiSummary !=
                      null) ...[
                    Container(
                      key: const Key('detail_mediapipe_news_summary'),
                      margin: const EdgeInsetsDirectional.only(bottom: 8),
                      padding: const EdgeInsetsDirectional.all(12),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l10n.newsLlmInsightTitle,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.controller.newsSentiment[quote.symbol]!
                                .aiSummary!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: StokkoColors.ink(b),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  ...widget.controller.newsSentiment[quote.symbol]!.headlines
                      .take(4)
                      .map((h) {
                    final dotColor = h.sentimentScore > 0
                        ? StokkoColors.positive(b)
                        : (h.sentimentScore < 0
                            ? StokkoColors.negative(b)
                            : scheme.outline);
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  top: 6,
                                  end: 10,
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
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      h.title,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      h.publisher,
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
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                AppDisclaimerBanner(message: l10n.disclaimerShort),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDecisionExplanationCard({
    required BuildContext context,
    required StockSignalAssessment assessment,
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme scheme,
    required Brightness b,
  }) {
    final isDa = widget.controller.locale.languageCode == 'da';
    final stanceColor = StokkoLabels.stanceColor(context, assessment.stance);
    final stanceLabel = StokkoLabels.stanceLabel(l10n, assessment.stance);
    final summary = StokkoLabels.decisionExplanation(
      l10n,
      assessment,
      isDanish: isDa,
    );
    final sorted = List<SignalFactor>.from(assessment.factors)
      ..sort((a, c) => c.score.compareTo(a.score));
    final bullish = sorted.where((f) => f.isBullish).take(2).toList();
    final watchout = sorted.isNotEmpty && !sorted.last.isBullish
        ? sorted.last
        : null;

    return Container(
      key: const Key('detail_decision_explanation_card'),
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: stanceColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: stanceColor.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, size: 18, color: stanceColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${l10n.whyDecisionTitle} · $stanceLabel',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: stanceColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: StokkoColors.ink(b),
            ),
          ),
          if (bullish.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${l10n.decisionDriversLabel}: '
              '${bullish.map((f) => '${StokkoLabels.factorName(l10n, f.id)} (${f.metricValue})').join(' · ')}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: StokkoColors.positive(b),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (watchout != null) ...[
            const SizedBox(height: 4),
            Text(
              '${l10n.decisionWatchoutLabel}: '
              '${StokkoLabels.factorName(l10n, watchout.id)} (${watchout.metricValue})',
              style: theme.textTheme.bodySmall?.copyWith(
                color: StokkoColors.warning(b),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGuardrailsStrip({
    required BuildContext context,
    required HoldingPosition holding,
    required StockQuote quote,
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme scheme,
    required Brightness b,
  }) {
    final liveBase = widget.controller.livePriceInBaseMinor(quote);
    final refBase = liveBase > 0 ? liveBase : holding.averageCostBaseMinor;
    final balStop = (refBase * 0.92).round();
    final balTake = (refBase * 1.18).round();
    final wideStop = (refBase * 0.88).round();
    final wideTake = (refBase * 1.25).round();

    final isOff = !holding.hasGuardrails;
    final isBalanced = holding.hasGuardrails &&
        holding.stopLossBaseMinor != null &&
        (holding.stopLossBaseMinor! - balStop).abs() <=
            math.max(50, (refBase * 0.02).round());
    final isWide = holding.hasGuardrails && !isBalanced;
    final currency = widget.controller.portfolio.baseCurrency;

    return Container(
      key: const Key('detail_guardrails_strip'),
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: StokkoColors.cardSurface(b),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StokkoColors.hairline(b)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_outlined,
                size: 16,
                color: holding.hasGuardrails
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.guardrailsTitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: StokkoColors.ink(b),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const Key('guardrail_off'),
                label: Text(l10n.guardrailsOff),
                selected: isOff,
                onSelected: (_) => widget.controller.setPositionGuardrails(
                  symbol: quote.symbol,
                  clear: true,
                ),
              ),
              ChoiceChip(
                key: const Key('guardrail_balanced'),
                label: Text(l10n.guardrailsBalanced),
                selected: isBalanced,
                onSelected: (_) => widget.controller.setPositionGuardrails(
                  symbol: quote.symbol,
                  stopLossBaseMinor: balStop,
                  takeProfitBaseMinor: balTake,
                ),
              ),
              ChoiceChip(
                key: const Key('guardrail_wide'),
                label: Text(l10n.guardrailsWide),
                selected: isWide,
                onSelected: (_) => widget.controller.setPositionGuardrails(
                  symbol: quote.symbol,
                  stopLossBaseMinor: wideStop,
                  takeProfitBaseMinor: wideTake,
                ),
              ),
            ],
          ),
          if (holding.hasGuardrails) ...[
            const SizedBox(height: 6),
            Text(
              '${l10n.guardrailsActiveLabel}: '
              'SL ${MoneyFormatter.format(holding.stopLossBaseMinor ?? 0, currency)} · '
              'TP ${MoneyFormatter.format(holding.takeProfitBaseMinor ?? 0, currency)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}
