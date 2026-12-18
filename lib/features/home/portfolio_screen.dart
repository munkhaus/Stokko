import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/ai_assistant_tuner_sheet.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../ai/ai_investor_screen.dart';
import '../trade/stock_detail_sheet.dart';
import 'widgets/consumer_ai_home_widgets.dart';
import 'widgets/consumer_visual_cards.dart';

enum _IdeaBucket { buy, hold, sell }

/// Tab 1 (Consumer Start Screen): Airbnb-inspired warm, jargon-free home screen
/// putting the user's AI assistant, plain-language "why nothing is happening"
/// diagnosis, 1-tap risk dial, and recent actions right above the fold.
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
  _IdeaBucket _selectedBucket = _IdeaBucket.buy;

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

  Future<void> _runAiIdeas(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await HapticFeedback.lightImpact();
    final executed = await widget.controller.executeWealthPlan();
    if (!context.mounted || executed == 0) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${l10n.planExecutedNotice} ($executed)'),
        action: SnackBarAction(
          label: l10n.undoAction,
          onPressed: widget.controller.undoLastTrade,
        ),
      ),
    );
  }

  bool _matchesBucket(SignalStance stance, _IdeaBucket bucket) =>
      switch (bucket) {
        _IdeaBucket.buy =>
          stance == SignalStance.strongBuy || stance == SignalStance.buy,
        _IdeaBucket.hold => stance == SignalStance.hold,
        _IdeaBucket.sell =>
          stance == SignalStance.trim || stance == SignalStance.sell,
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDa = controller.locale.languageCode == 'da';
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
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
            _IdeaBucket.buy,
          ),
        )
        .toList(growable: false);
    final holdList = sortedQuotes
        .where(
          (q) => _matchesBucket(
            controller.assessments[q.symbol]!.stance,
            _IdeaBucket.hold,
          ),
        )
        .toList(growable: false);
    final sellList = sortedQuotes
        .where(
          (q) => _matchesBucket(
            controller.assessments[q.symbol]!.stance,
            _IdeaBucket.sell,
          ),
        )
        .toList(growable: true)
      ..sort(
        (a, c) => (controller.assessments[a.symbol]?.score ?? 50)
            .compareTo(controller.assessments[c.symbol]?.score ?? 50),
      );

    final activeIdeaList = switch (_selectedBucket) {
      _IdeaBucket.buy => buyList,
      _IdeaBucket.hold => holdList,
      _IdeaBucket.sell => sellList,
    };

    final holdings = portfolio.positions.values.toList(growable: false);
    final plan = controller.wealthPlan;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: StokkoColors.ink(b),
                borderRadius: BorderRadius.circular(10),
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
            Flexible(
              child: Text(
                l10n.appTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (textScale < 1.55)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: TextButton.icon(
                key: const Key('home_tune_ai_button'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                  ),
                ),
                onPressed: () => showAiAssistantTunerSheet(
                  context,
                  controller: controller,
                ),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(l10n.homeTuneAiCta),
              ),
            )
          else
            IconButton(
              key: const Key('home_tune_ai_button'),
              tooltip: l10n.homeTuneAiCta,
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => showAiAssistantTunerSheet(
                context,
                controller: controller,
              ),
            ),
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
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 32),
          children: [
            // 1. WARM CONSUMER WEALTH CARD (Clean, airy, zero Wall Street jargon)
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
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 14),
                  decoration: stokkoAirbnbCardDecoration(b),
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
                            l10n.homeWealthTitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            key: const Key('portfolio_direction_badge'),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: trendColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(trendIcon, size: 15, color: trendColor),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    trendLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: trendColor,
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
                        child: AnimatedRollingMoney(
                          amountMinor: totalWealth,
                          currency: currency,
                          textKey: const Key('portfolio_total_wealth'),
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
                            MoneyFormatter.format(
                              totalReturn,
                              currency,
                              showSign: true,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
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
                        ],
                      ),
                      const SizedBox(height: 10),
                      PortfolioTrendChart(
                        key: const Key('portfolio_trend_chart'),
                        values: controller.portfolioTrendSeriesMajor,
                        baseline: portfolio.startingCapitalMinor / 100.0,
                        height: 60,
                        lineColor: isUp || isDown ? trendColor : scheme.primary,
                        baselineColor: StokkoColors.hairline(b),
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: StokkoColors.hairline(b)),
                      const SizedBox(height: 10),
                      if (textScale >= 1.55)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _WealthSplitItem(
                              label: l10n.homeFreeCashLabel,
                              value: MoneyFormatter.format(
                                portfolio.cashMinor,
                                currency,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _WealthSplitItem(
                              label:
                                  '${l10n.homeInStocksLabel} (${investedPct.toStringAsFixed(0)}%)',
                              value: MoneyFormatter.format(
                                controller.holdingsValueMinor,
                                currency,
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: _WealthSplitItem(
                                label: l10n.homeFreeCashLabel,
                                value: MoneyFormatter.format(
                                  portfolio.cashMinor,
                                  currency,
                                ),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              margin: const EdgeInsetsDirectional.symmetric(
                                horizontal: 12,
                              ),
                              color: StokkoColors.hairline(b),
                            ),
                            Expanded(
                              child: _WealthSplitItem(
                                label:
                                    '${l10n.homeInStocksLabel} (${investedPct.toStringAsFixed(0)}%)',
                                value: MoneyFormatter.format(
                                  controller.holdingsValueMinor,
                                  currency,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 2. HERO AI ASSISTANT CARD (Right above the fold)
            ConsumerAiAssistantCard(
              controller: controller,
              onRunIdeas: () => _runAiIdeas(context),
            ),

            // 2B. FLIGHTY SMART BRIEF & OURA PULSE RINGS (when holdings exist)
            if (holdings.isNotEmpty) ...[
              const SizedBox(height: 12),
              SmartMarketBriefCard(
                controller: controller,
                isDa: controller.locale.languageCode == 'da',
                onOpenSymbol: (symbol) => showStockDetailSheet(
                  context,
                  controller: controller,
                  symbol: symbol,
                ),
              ),
              const SizedBox(height: 12),
              PortfolioPulseRingsCard(
                controller: controller,
                isDa: controller.locale.languageCode == 'da',
              ),
            ],

            // 3. CONCRETE AI PROPOSALS RIGHT NOW (when waiting for manual approval)
            if (plan.isNotEmpty && !controller.isAiAutoTradeEnabled) ...[
              const SizedBox(height: 20),
              Text(
                '${l10n.homeProposalsTitle} (${plan.length})',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Container(
                key: const Key('home_ai_proposals_card'),
                decoration: stokkoAirbnbCardDecoration(b),
                child: Column(
                  children: [
                    for (var i = 0; i < plan.take(3).length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: StokkoColors.hairline(b),
                        ),
                      ConsumerProposalRow(
                        action: plan[i],
                        controller: controller,
                        isDanish: isDa,
                      ),
                    ],
                  ],
                ),
              ),
            ],

            // 4. RECENT ACTIONS & AI ACTIVITY TIMELINE
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  l10n.homeRecentActivityTitle,
                  style: theme.textTheme.titleLarge,
                ),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (controller.canUndoLastTrade)
                      TextButton(
                        key: const Key('home_undo_recent_trade_button'),
                        onPressed: controller.undoLastTrade,
                        child: Text(l10n.undoAction),
                      ),
                    TextButton(
                      key: const Key('home_open_ai_log_button'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AiInvestorScreen(controller: controller),
                          ),
                        );
                      },
                      child: Text(l10n.homeSeeFullBrainCta),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            RecentActionsAndActivityCard(
              controller: controller,
              decoration: stokkoAirbnbCardDecoration(b),
            ),

            // 5. MY STOCKS (Clean consumer cards — company name first)
            const SizedBox(height: 20),
            Text(
              l10n.myHoldings,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (holdings.isEmpty)
              Container(
                padding: const EdgeInsetsDirectional.all(18),
                decoration: stokkoAirbnbCardDecoration(b),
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
                decoration: stokkoAirbnbCardDecoration(b),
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
                      _HoldingConsumerRow(
                        position: holdings[i],
                        controller: controller,
                      ),
                    ],
                  ],
                ),
              ),

            // 6. EXPLORE MARKET IDEAS
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  l10n.homePopularIdeasTitle,
                  style: theme.textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: widget.onExploreMarket,
                  child: Text(l10n.navMarket),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ideaBucketPill(
                  bucket: _IdeaBucket.buy,
                  label: '${l10n.adviceCountBuy} (${buyList.length})',
                  accent: StokkoColors.positive(b),
                ),
                _ideaBucketPill(
                  bucket: _IdeaBucket.hold,
                  label: '${l10n.adviceCountHold} (${holdList.length})',
                  accent: scheme.primary,
                ),
                _ideaBucketPill(
                  bucket: _IdeaBucket.sell,
                  label: '${l10n.adviceCountSell} (${sellList.length})',
                  accent: StokkoColors.negative(b),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              key: const Key('home_advice_radar_list'),
              decoration: stokkoAirbnbCardDecoration(b),
              child: activeIdeaList.isEmpty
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
                            i < activeIdeaList.take(3).length;
                            i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: StokkoColors.hairline(b),
                            ),
                          _ConsumerIdeaRow(
                            quote: activeIdeaList[i],
                            controller: controller,
                            bucket: _selectedBucket,
                            isDanish: isDa,
                          ),
                        ],
                      ],
                    ),
            ),

            const SizedBox(height: 12),
            FreshnessChip(
              providerName: controller.dominantProviderName,
              freshness: controller.dominantFreshness,
              isRefreshing: controller.isRefreshing,
              onRefresh: () => _refresh(context),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.disclaimerShort,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ideaBucketPill({
    required _IdeaBucket bucket,
    required String label,
    required Color accent,
  }) {
    final b = Theme.of(context).brightness;
    final active = _selectedBucket == bucket;

    return InkWell(
      key: Key('advice_bucket_${bucket.name}'),
      borderRadius: BorderRadius.circular(999),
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
          borderRadius: BorderRadius.circular(999),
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

class _WealthSplitItem extends StatelessWidget {
  const _WealthSplitItem({
    required this.label,
    required this.value,
  });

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

class _HoldingConsumerRow extends StatelessWidget {
  const _HoldingConsumerRow({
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
      borderRadius: BorderRadius.circular(22),
      onTap: () => showStockDetailSheet(
        context,
        controller: controller,
        symbol: position.symbol,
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
                        '${position.shares.toStringAsFixed(1)} ${l10n.sharesUnit} · ${l10n.homeAvgBuyPriceLabel} ${MoneyFormatter.format(position.averageCostBaseMinor, currency)}',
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
                Text(
                  MoneyFormatter.format(pnl, currency, showSign: true),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: pnlColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (position.hasGuardrails)
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '🛡 ${l10n.guardrailsActiveLabel}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            PositionGuardrailBar(
              position: position,
              liveBaseMinor: liveBase,
              isDa: controller.locale.languageCode == 'da',
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsumerIdeaRow extends StatelessWidget {
  const _ConsumerIdeaRow({
    required this.quote,
    required this.controller,
    required this.bucket,
    required this.isDanish,
  });

  final StockQuote quote;
  final StokkoController controller;
  final _IdeaBucket bucket;
  final bool isDanish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final assessment = controller.assessments[quote.symbol]!;
    final actionColor = switch (bucket) {
      _IdeaBucket.buy => StokkoColors.positive(b),
      _IdeaBucket.hold => scheme.primary,
      _IdeaBucket.sell => StokkoColors.negative(b),
    };
    final actionLabel = switch (bucket) {
      _IdeaBucket.buy => l10n.adviceCountBuy,
      _IdeaBucket.hold => l10n.adviceCountHold,
      _IdeaBucket.sell => l10n.adviceCountSell,
    };
    final defaultSide =
        bucket == _IdeaBucket.sell ? TradeSide.sell : TradeSide.buy;

    return InkWell(
      key: Key('advice_row_${quote.symbol}'),
      borderRadius: BorderRadius.circular(22),
      onTap: () => showStockDetailSheet(
        context,
        controller: controller,
        symbol: quote.symbol,
        initialSide: defaultSide,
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
                  size: 38,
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
                        '${quote.symbol} · ${MoneyFormatter.format(quote.priceMinor, quote.currency)}',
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
                    color: actionColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$actionLabel · ${assessment.score}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: actionColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              AiAssistantDiagnostics.consumerReason(
                assessment,
                isDanish: isDanish,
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
