import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/profile_selector_sheet.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../../shared/widgets/stokko_formatters.dart';
import '../trade/stock_detail_sheet.dart';

/// Tab 1: Scandinavian Editorial Wealth Desk — open paper canvas hero balance,
/// architectural hairline metrics, 1-tap quick actions, and clean holdings ledger.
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
    final investedPct = (100.0 - controller.cashAllocationPct).clamp(0.0, 100.0);

    final topSuggestion =
        controller.wealthPlan.isNotEmpty ? controller.wealthPlan.first : null;
    final topOpportunities =
        controller.quotesSortedByScore.take(5).toList(growable: false);
    final holdings = portfolio.positions.values.toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: StokkoColors.ink(b),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.show_chart_rounded,
                color: b == Brightness.dark
                    ? StokkoColors.inkPrimaryLight
                    : Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Text(l10n.appTitle),
          ],
        ),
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
          padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 20, 32),
          children: [
            // Editorial Open-Canvas Balance Header (no heavy gradient box).
            Text(
              l10n.totalWealth.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              MoneyFormatter.format(totalWealth, currency),
              key: const Key('portfolio_total_wealth'),
              style: theme.textTheme.displaySmall?.copyWith(
                color: StokkoColors.ink(b),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChangePill(changePct: totalReturnPct),
                Text(
                  '${MoneyFormatter.format(totalReturn, currency, showSign: true)} · ${l10n.totalReturn}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Razor-thin two-tone allocation bar.
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: investedPct / 100.0,
                minHeight: 5,
                color: scheme.primary,
                backgroundColor: StokkoColors.subtleTrack(b),
              ),
            ),
            const SizedBox(height: 14),
            // Clean architectural hairline metric grid.
            Container(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: StokkoColors.hairline(b)),
                  bottom: BorderSide(color: StokkoColors.hairline(b)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _EditorialMetric(
                      label: l10n.availableCash,
                      value: MoneyFormatter.format(
                        portfolio.cashMinor,
                        currency,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    margin: const EdgeInsetsDirectional.symmetric(horizontal: 12),
                    color: StokkoColors.hairline(b),
                  ),
                  Expanded(
                    child: _EditorialMetric(
                      label: l10n.investedValue,
                      value: MoneyFormatter.format(
                        controller.holdingsValueMinor,
                        currency,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${l10n.projectedHorizonWealth} (${StokkoLabels.horizonTitle(l10n, portfolio.horizon)})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  MoneyFormatter.format(
                    controller.projectedHorizonWealthMinor,
                    currency,
                  ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Ultra user-friendly 1-tap thumb action strip (reflows cleanly at 2.0x).
            if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.6)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const Key('hero_trade_action'),
                    onPressed: onExploreMarket,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.navMarket),
                  ),
                  if (topSuggestion != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: Key('optimizer_cta_${topSuggestion.symbol}'),
                      onPressed: () => showStockDetailSheet(
                        context,
                        controller: controller,
                        symbol: topSuggestion.symbol,
                        initialSide: topSuggestion.side,
                        initialShares: topSuggestion.suggestedShares,
                      ),
                      icon: Icon(
                        Icons.auto_graph_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      label: Text(
                        topSuggestion.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('hero_trade_action'),
                      onPressed: onExploreMarket,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.navMarket),
                    ),
                  ),
                  if (topSuggestion != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: Key('optimizer_cta_${topSuggestion.symbol}'),
                        onPressed: () => showStockDetailSheet(
                          context,
                          controller: controller,
                          symbol: topSuggestion.symbol,
                          initialSide: topSuggestion.side,
                          initialShares: topSuggestion.suggestedShares,
                        ),
                        icon: Icon(
                          Icons.auto_graph_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        label: Text(
                          topSuggestion.symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            const SizedBox(height: 14),
            HorizonSelectorBar(
              selected: portfolio.horizon,
              onSelected: controller.setHorizon,
            ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActiveProfilePill(controller: controller),
            ),
            if (portfolio.profileType ==
                InvestmentProfileType.localAiDynamic) ...[
              const SizedBox(height: 12),
              LocalAiAutopilotCard(controller: controller),
            ],
            const SizedBox(height: 4),
            FreshnessChip(
              providerName: controller.dominantProviderName,
              freshness: controller.dominantFreshness,
              isRefreshing: controller.isRefreshing,
              onRefresh: () => _refresh(context),
            ),
            // Clean horizontal Top Signals strip.
            AppSectionHeader(title: l10n.signalEngineTitle),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: topOpportunities.map((q) {
                  final a = controller.assessments[q.symbol]!;
                  final up = q.changeMinor >= 0;
                  final lineColor = up
                      ? StokkoColors.positive(b)
                      : StokkoColors.negative(b);
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: SizedBox(
                      width: 184,
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => showStockDetailSheet(
                            context,
                            controller: controller,
                            symbol: q.symbol,
                          ),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    TickerAvatar(
                                      symbol: q.symbol,
                                      category: q.category,
                                      size: 34,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Align(
                                        alignment: AlignmentDirectional.centerEnd,
                                        child: SignalBadge(
                                          assessment: a,
                                          compact: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  q.symbol,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  MoneyFormatter.format(
                                    q.priceMinor,
                                    q.currency,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SparklineChart(
                                  values: q.closeSeries,
                                  color: lineColor,
                                  width: 152,
                                  height: 26,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            // Architectural Hairline Holdings Ledger (zero boxy clutter).
            AppSectionHeader(title: l10n.myHoldings),
            if (holdings.isEmpty)
              Container(
                padding: const EdgeInsetsDirectional.all(18),
                decoration: BoxDecoration(
                  color: StokkoColors.cardSurface(b),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StokkoColors.hairline(b)),
                ),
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
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: StokkoColors.cardSurface(b),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: StokkoColors.hairline(b)),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < holdings.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: StokkoColors.hairline(b),
                        ),
                      _HoldingLedgerRow(
                        position: holdings[i],
                        controller: controller,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HoldingLedgerRow extends StatelessWidget {
  const _HoldingLedgerRow({
    required this.position,
    required this.controller,
  });

  final HoldingPosition position;
  final StokkoController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final currency = controller.portfolio.baseCurrency;
    final quote = controller.quotes[position.symbol];
    final assessment = controller.assessments[position.symbol];
    if (quote == null || assessment == null) return const SizedBox.shrink();

    final liveBase = controller.livePriceInBaseMinor(quote);
    final marketVal = position.marketValueBaseMinor(liveBase);
    final pnl = position.unrealizedPnlBaseMinor(liveBase);
    final pnlPct = position.unrealizedPnlPct(liveBase);
    final pnlColor =
        pnl >= 0 ? StokkoColors.positive(b) : StokkoColors.negative(b);

    return InkWell(
      key: Key('holding_tile_${position.symbol}'),
      onTap: () => showStockDetailSheet(
        context,
        controller: controller,
        symbol: position.symbol,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TickerAvatar(
                  symbol: quote.symbol,
                  category: quote.category,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(position.symbol, style: theme.textTheme.titleMedium),
                      Text(
                        '${position.shares.toStringAsFixed(2)} ${l10n.sharesUnit} · ${l10n.avgCostLabel} ${MoneyFormatter.format(position.averageCostBaseMinor, currency)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SparklineChart(values: quote.closeSeries, color: pnlColor),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  MoneyFormatter.format(marketVal, currency),
                  style: theme.textTheme.titleMedium,
                ),
                ChangePill(changePct: pnlPct),
                SignalBadge(assessment: assessment, compact: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialMetric extends StatelessWidget {
  const _EditorialMetric({required this.label, required this.value});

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
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}
