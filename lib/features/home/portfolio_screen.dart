import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../../shared/widgets/stokko_formatters.dart';
import '../trade/stock_detail_sheet.dart';

/// Tab 1: Total Fictional Wealth hero card, Wealth Optimizer banner, and Holdings.
class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({
    super.key,
    required this.controller,
    required this.onExploreMarket,
  });

  final StokkoController controller;
  final VoidCallback onExploreMarket;

  Future<void> _refresh(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final updated = await controller.refreshLiveQuotes();
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          updated > 0 ? l10n.liveDataUpdated : l10n.offlineFallbackNotice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final portfolio = controller.portfolio;
    final currency = portfolio.baseCurrency;

    final totalWealth = controller.totalWealthMinor;
    final totalReturn = controller.totalReturnMinor;
    final totalReturnPct = controller.totalReturnPct;
    final isGain = totalReturn >= 0;
    final returnColor =
        isGain ? StokkoColors.positive(b) : StokkoColors.negative(b);
    final investedPct = (100.0 - controller.cashAllocationPct).clamp(0.0, 100.0);

    final topSuggestion =
        controller.wealthPlan.isNotEmpty ? controller.wealthPlan.first : null;
    final holdings = portfolio.positions.values.toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            key: const Key('portfolio_refresh_button'),
            tooltip: l10n.refreshQuotes,
            icon: controller.isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed:
                controller.isRefreshing ? null : () => _refresh(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.totalWealth,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      MoneyFormatter.format(totalWealth, currency),
                      key: const Key('portfolio_total_wealth'),
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${MoneyFormatter.format(totalReturn, currency, showSign: true)} (${MoneyFormatter.formatPct(totalReturnPct)})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: returnColor,
                          ),
                        ),
                        Text(
                          '· ${l10n.totalReturn}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: investedPct / 100.0,
                        minHeight: 8,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniMetric(
                            label: l10n.availableCash,
                            value: MoneyFormatter.format(
                              portfolio.cashMinor,
                              currency,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MiniMetric(
                            label: l10n.investedValue,
                            value: MoneyFormatter.format(
                              controller.holdingsValueMinor,
                              currency,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _MiniMetric(
                      label:
                          '${l10n.projectedHorizonWealth} (${StokkoLabels.horizonTitle(l10n, portfolio.horizon)})',
                      value: MoneyFormatter.format(
                        controller.projectedHorizonWealthMinor,
                        currency,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FreshnessChip(
                      providerName: controller.dominantProviderName,
                      freshness: controller.dominantFreshness,
                      isRefreshing: controller.isRefreshing,
                      onRefresh: () => _refresh(context),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            HorizonSelectorBar(
              selected: portfolio.horizon,
              onSelected: controller.setHorizon,
            ),
            if (topSuggestion != null) ...[
              AppSectionHeader(title: l10n.wealthOptimizerTitle),
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            topSuggestion.side == TradeSide.buy
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: StokkoLabels.stanceColor(
                              context,
                              topSuggestion.stance,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${topSuggestion.symbol} · ${StokkoLabels.stanceLabel(l10n, topSuggestion.stance)} (${topSuggestion.signalScore}/100)',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${StokkoLabels.horizonTitle(l10n, portfolio.horizon)} · ${l10n.targetWeightLabel} ${topSuggestion.targetWeightPct}% (${l10n.currentWeightLabel} ${topSuggestion.currentWeightPct}%)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AppPrimaryButton(
                        key: Key('optimizer_cta_${topSuggestion.symbol}'),
                        label: topSuggestion.side == TradeSide.buy
                            ? '${l10n.simulateBuy} ${topSuggestion.symbol} (${MoneyFormatter.format(topSuggestion.suggestedAmountBaseMinor, currency)})'
                            : '${l10n.simulateSell} ${topSuggestion.symbol}',
                        onPressed: () => showStockDetailSheet(
                          context,
                          controller: controller,
                          symbol: topSuggestion.symbol,
                          initialSide: topSuggestion.side,
                          initialShares: topSuggestion.suggestedShares,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            AppSectionHeader(title: l10n.myHoldings),
            if (holdings.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.noHoldingsTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.noHoldingsBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        key: const Key('empty_explore_market_button'),
                        onPressed: onExploreMarket,
                        icon: const Icon(Icons.explore_outlined),
                        label: Text(l10n.exploreMarketCta),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...holdings.map((pos) {
                final quote = controller.quotes[pos.symbol];
                final assessment = controller.assessments[pos.symbol];
                if (quote == null || assessment == null) {
                  return const SizedBox.shrink();
                }
                final liveBase = controller.livePriceInBaseMinor(quote);
                final marketVal = pos.marketValueBaseMinor(liveBase);
                final pnl = pos.unrealizedPnlBaseMinor(liveBase);
                final pnlPct = pos.unrealizedPnlPct(liveBase);
                final pnlColor = pnl >= 0
                    ? StokkoColors.positive(b)
                    : StokkoColors.negative(b);

                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      key: Key('holding_tile_${pos.symbol}'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => showStockDetailSheet(
                        context,
                        controller: controller,
                        symbol: pos.symbol,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(14),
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
                                        pos.symbol,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      Text(
                                        '${pos.shares.toStringAsFixed(2)} ${l10n.sharesUnit} · ${l10n.avgCostLabel} ${MoneyFormatter.format(pos.averageCostBaseMinor, currency)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SparklineChart(
                                  values: quote.closeSeries,
                                  color: pnlColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        MoneyFormatter.format(
                                          marketVal,
                                          currency,
                                        ),
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      Text(
                                        '${MoneyFormatter.format(pnl, currency, showSign: true)} (${MoneyFormatter.formatPct(pnlPct)})',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: pnlColor),
                                      ),
                                    ],
                                  ),
                                ),
                                SignalBadge(
                                  assessment: assessment,
                                  compact: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}
