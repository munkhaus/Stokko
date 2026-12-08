import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/profile_selector_sheet.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../../shared/widgets/stokko_formatters.dart';
import '../trade/stock_detail_sheet.dart';

enum _AdviceBucket { buy, hold, sell }

/// Tab 1 (Start Screen): Editorial Wealth Desk + Immediate Buy/Hold/Sell Strategy Radar
/// so users see clear Buy/Sell/Hold recommendations the instant they open Stokko.
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({
    super.key,
    required this.controller,
    required this.onExploreMarket,
  });

  final StokkoController controller;
  final VoidCallback onExploreMarket;

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  _AdviceBucket _selectedBucket = _AdviceBucket.buy;

  Future<void> _refresh(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final updated = await widget.controller.refreshLiveQuotes();
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          updated > 0 ? l10n.liveDataUpdated : l10n.offlineFallbackNotice,
        ),
      ),
    );
  }

  bool _matchesBucket(SignalStance stance, _AdviceBucket bucket) =>
      switch (bucket) {
        _AdviceBucket.buy =>
          stance == SignalStance.strongBuy || stance == SignalStance.buy,
        _AdviceBucket.hold => stance == SignalStance.hold,
        _AdviceBucket.sell =>
          stance == SignalStance.trim || stance == SignalStance.sell,
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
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

    final sortedQuotes = controller.quotesSortedByScore;
    final buyList = sortedQuotes
        .where(
          (q) => _matchesBucket(
            controller.assessments[q.symbol]!.stance,
            _AdviceBucket.buy,
          ),
        )
        .toList(growable: false);
    final holdList = sortedQuotes
        .where(
          (q) => _matchesBucket(
            controller.assessments[q.symbol]!.stance,
            _AdviceBucket.hold,
          ),
        )
        .toList(growable: false);
    final sellList = sortedQuotes
        .where(
          (q) => _matchesBucket(
            controller.assessments[q.symbol]!.stance,
            _AdviceBucket.sell,
          ),
        )
        .toList(growable: false)
      ..sort(
        (a, c) => (controller.assessments[a.symbol]?.score ?? 50)
            .compareTo(controller.assessments[c.symbol]?.score ?? 50),
      );

    final activeAdviceList = switch (_selectedBucket) {
      _AdviceBucket.buy => buyList,
      _AdviceBucket.hold => holdList,
      _AdviceBucket.sell => sellList,
    };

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
            // 1. Open-Canvas Editorial Balance Header + Instant Visual Direction
            Builder(
              builder: (context) {
                final todayDelta = controller.todayChangeMinor;
                final todayPct = controller.todayChangePct;
                final trendSignal =
                    totalReturn != 0 ? totalReturn : todayDelta;
                final isUp = trendSignal > 0;
                final isDown = trendSignal < 0;
                final trendColor = isUp
                    ? StokkoColors.positive(b)
                    : isDown
                        ? StokkoColors.negative(b)
                        : scheme.onSurfaceVariant;
                final trendIcon = isUp
                    ? Icons.trending_up_rounded
                    : isDown
                        ? Icons.trending_down_rounded
                        : Icons.trending_flat_rounded;
                final trendLabel = isUp
                    ? l10n.portfolioTrendingUp
                    : isDown
                        ? l10n.portfolioTrendingDown
                        : l10n.portfolioTrendingFlat;

                return Container(
                  key: const Key('portfolio_direction_hero'),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 12),
                  decoration: BoxDecoration(
                    color: StokkoColors.cardSurface(b),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isUp || isDown
                          ? trendColor.withValues(alpha: 0.35)
                          : StokkoColors.hairline(b),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        trendColor.withValues(alpha: isUp || isDown ? 0.08 : 0.02),
                        StokkoColors.cardSurface(b),
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.totalWealth.toUpperCase(),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Container(
                            key: const Key('portfolio_direction_badge'),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: trendColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(trendIcon, size: 16, color: trendColor),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    trendLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: trendColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          MoneyFormatter.format(totalWealth, currency),
                          key: const Key('portfolio_total_wealth'),
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: StokkoColors.ink(b),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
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
                          if (todayDelta != 0)
                            Text(
                              '${l10n.todayChangeLabel}: ${todayPct >= 0 ? '+' : ''}${todayPct.toStringAsFixed(2)}%',
                              key: const Key('portfolio_today_change'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: todayDelta >= 0
                                    ? StokkoColors.positive(b)
                                    : StokkoColors.negative(b),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Text(
                            '${l10n.alphaVsMarketLabel}: ${controller.alphaVsSpyPct >= 0 ? '+' : ''}${controller.alphaVsSpyPct.toStringAsFixed(2)}%',
                            key: const Key('portfolio_alpha_vs_spy'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: controller.alphaVsSpyPct >= 0
                                  ? StokkoColors.positive(b)
                                  : StokkoColors.negative(b),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PortfolioTrendChart(
                        key: const Key('portfolio_trend_chart'),
                        values: controller.portfolioTrendSeriesMajor,
                        baseline: portfolio.startingCapitalMinor / 100.0,
                        lineColor: isUp || isDown ? trendColor : scheme.primary,
                        baselineColor: StokkoColors.hairline(b),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              '${l10n.startBaselineLabel}: ${MoneyFormatter.format(portfolio.startingCapitalMinor, currency)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${investedPct.toStringAsFixed(0)}% ${l10n.investedValue.toLowerCase()}',
                              style: theme.textTheme.labelMedium?.copyWith(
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
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 10),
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
                    height: 32,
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
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActiveProfilePill(controller: controller),
                Text(
                  '${l10n.projectedHorizonWealth}: ${MoneyFormatter.format(controller.projectedHorizonWealthMinor, currency)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            HorizonSelectorBar(
              selected: portfolio.horizon,
              onSelected: controller.setHorizon,
            ),

            // 2. IMMEDIATE BUY / HOLD / SELL STRATEGY RADAR (Above the Fold!)
            AppSectionHeader(
              title: l10n.adviceRadarTitle,
              trailing: TextButton(
                onPressed: widget.onExploreMarket,
                child: Text(l10n.navMarket),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _adviceBucketPill(
                  bucket: _AdviceBucket.buy,
                  label: '${l10n.adviceCountBuy} (${buyList.length})',
                  accent: StokkoColors.positive(b),
                ),
                _adviceBucketPill(
                  bucket: _AdviceBucket.hold,
                  label: '${l10n.adviceCountHold} (${holdList.length})',
                  accent: scheme.primary,
                ),
                _adviceBucketPill(
                  bucket: _AdviceBucket.sell,
                  label: '${l10n.adviceCountSell} (${sellList.length})',
                  accent: StokkoColors.negative(b),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              key: const Key('home_advice_radar_list'),
              decoration: BoxDecoration(
                color: StokkoColors.cardSurface(b),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: StokkoColors.hairline(b)),
              ),
              child: activeAdviceList.isEmpty
                  ? Padding(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: Text(
                        l10n.adviceEmptyFilter,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0;
                            i < activeAdviceList.take(4).length;
                            i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: StokkoColors.hairline(b),
                            ),
                          _AdviceActionRow(
                            quote: activeAdviceList[i],
                            controller: controller,
                            bucket: _selectedBucket,
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.disclaimerShort,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),

            // 3. On-Device Local AI Autopilot Card (1-Tap Optimization)
            if (portfolio.profileType ==
                InvestmentProfileType.localAiDynamic) ...[
              const SizedBox(height: 14),
              LocalAiAutopilotCard(controller: controller),
            ],
            const SizedBox(height: 4),
            FreshnessChip(
              providerName: controller.dominantProviderName,
              freshness: controller.dominantFreshness,
              isRefreshing: controller.isRefreshing,
              onRefresh: () => _refresh(context),
            ),

            // 4. Clean Hairline Holdings Ledger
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
                      onPressed: widget.onExploreMarket,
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

  Widget _adviceBucketPill({
    required _AdviceBucket bucket,
    required String label,
    required Color accent,
  }) {
    final b = Theme.of(context).brightness;
    final active = _selectedBucket == bucket;

    return InkWell(
      key: Key('advice_bucket_${bucket.name}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedBucket = bucket);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: active ? accent : StokkoColors.subtleTrack(b),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? Colors.white : accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: active ? Colors.white : StokkoColors.ink(b),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdviceActionRow extends StatelessWidget {
  const _AdviceActionRow({
    required this.quote,
    required this.controller,
    required this.bucket,
  });

  final StockQuote quote;
  final StokkoController controller;
  final _AdviceBucket bucket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final assessment = controller.assessments[quote.symbol]!;
    final actionColor = switch (bucket) {
      _AdviceBucket.buy => StokkoColors.positive(b),
      _AdviceBucket.hold => scheme.primary,
      _AdviceBucket.sell => StokkoColors.negative(b),
    };
    final actionVerb = switch (bucket) {
      _AdviceBucket.buy => l10n.adviceCountBuy.toUpperCase(),
      _AdviceBucket.hold => l10n.adviceCountHold.toUpperCase(),
      _AdviceBucket.sell => l10n.adviceCountSell.toUpperCase(),
    };
    final defaultSide =
        bucket == _AdviceBucket.sell ? TradeSide.sell : TradeSide.buy;

    return InkWell(
      key: Key('advice_row_${quote.symbol}'),
      onTap: () => showStockDetailSheet(
        context,
        controller: controller,
        symbol: quote.symbol,
        initialSide: defaultSide,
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
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quote.symbol, style: theme.textTheme.titleMedium),
                      Text(
                        '${quote.name} · ${quote.exchange}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    color: actionColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$actionVerb · ${assessment.score}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: actionColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  MoneyFormatter.format(quote.priceMinor, quote.currency),
                  style: theme.textTheme.labelLarge,
                ),
                ChangePill(changePct: quote.changePct),
                Text(
                  '${l10n.targetWeightLabel} ${assessment.targetAllocationPct}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              StokkoLabels.decisionExplanation(
                l10n,
                assessment,
                isDanish: controller.locale.languageCode == 'da',
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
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
