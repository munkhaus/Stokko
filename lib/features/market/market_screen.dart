import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/sparkline_chart.dart';
import '../trade/stock_detail_sheet.dart';

enum _MarketFilter {
  all,
  openNow,
  watchlist,
  danish,
  nordic,
  europe,
  usTech,
  asia,
  etf,
  buySignals,
}

enum _MarketSort { score, dailyChange, ticker }

/// Tab 2: Editorial Global Market Ledger — clean hairline stock rows,
/// bespoke ink-pill market switcher, and instant custom live ticker lookup.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.controller});

  final StokkoController controller;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final TextEditingController _searchController = TextEditingController();
  _MarketFilter _filter = _MarketFilter.all;
  _MarketSort _sort = _MarketSort.score;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _lookupCustomTicker() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final quote = await widget.controller.lookupCustomTicker(query);
    if (!mounted) return;
    if (quote == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.tickerNotFound)));
    } else {
      await showStockDetailSheet(
        context,
        controller: widget.controller,
        symbol: quote.symbol,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final query = _searchController.text.trim().toLowerCase();

    final quotes = widget.controller.quotesSortedByScore.where((q) {
      final assessment = widget.controller.assessments[q.symbol];
      final matchesFilter = switch (_filter) {
        _MarketFilter.all => true,
        _MarketFilter.openNow => q.isMarketOpenNow,
        _MarketFilter.watchlist => widget.controller.isWatchlisted(q.symbol),
        _MarketFilter.danish => q.category == MarketCategory.danishC25,
        _MarketFilter.nordic => q.category == MarketCategory.nordic,
        _MarketFilter.europe => q.category == MarketCategory.europe,
        _MarketFilter.usTech => q.category == MarketCategory.usTech,
        _MarketFilter.asia => q.category == MarketCategory.asiaGlobal,
        _MarketFilter.etf => q.category == MarketCategory.etf,
        _MarketFilter.buySignals =>
          assessment != null &&
              (assessment.stance == SignalStance.strongBuy ||
                  assessment.stance == SignalStance.buy),
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return q.symbol.toLowerCase().contains(query) ||
          q.name.toLowerCase().contains(query);
    }).toList();

    switch (_sort) {
      case _MarketSort.score:
        break;
      case _MarketSort.dailyChange:
        quotes.sort((a, z) => z.changePct.compareTo(a.changePct));
      case _MarketSort.ticker:
        quotes.sort((a, z) => a.symbol.compareTo(z.symbol));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMarket),
        actions: [
          IconButton(
            tooltip: l10n.refreshQuotes,
            icon: widget.controller.isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: widget.controller.isRefreshing
                ? null
                : () => widget.controller.refreshLiveQuotes(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 32),
        children: [
          TextField(
            key: const Key('market_search_field'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _lookupCustomTicker(),
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
          if (query.isNotEmpty) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('market_lookup_custom_button'),
              onPressed: widget.controller.isLookingUpTicker
                  ? null
                  : _lookupCustomTicker,
              icon: widget.controller.isLookingUpTicker
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined),
              label: Text('${l10n.lookupCustomTicker}: ${query.toUpperCase()}'),
            ),
          ],
          const SizedBox(height: 12),
          GlobalExchangeStatusStrip(
            activeRegionId: _filter.name,
            onSelectRegion: (regionId) {
              HapticFeedback.selectionClick();
              setState(() {
                _filter = switch (regionId) {
                  'danish' => _filter == _MarketFilter.danish
                      ? _MarketFilter.all
                      : _MarketFilter.danish,
                  'europe' => _filter == _MarketFilter.europe
                      ? _MarketFilter.all
                      : _MarketFilter.europe,
                  'usTech' => _filter == _MarketFilter.usTech
                      ? _MarketFilter.all
                      : _MarketFilter.usTech,
                  'asia' => _filter == _MarketFilter.asia
                      ? _MarketFilter.all
                      : _MarketFilter.asia,
                  _ => _MarketFilter.all,
                };
              });
            },
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _marketPill(_MarketFilter.all, l10n.filterAll),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.openNow, '● ${l10n.filterOpenMarkets}'),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.watchlist, '★ ${l10n.filterWatchlist}'),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.danish, l10n.filterDanish),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.nordic, l10n.filterNordic),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.europe, l10n.filterEurope),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.usTech, l10n.filterUsTech),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.asia, l10n.filterAsia),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.etf, l10n.filterEtf),
                const SizedBox(width: 8),
                _marketPill(_MarketFilter.buySignals, l10n.filterBuySignals),
              ],
            ),
          ),
          if (_filter == _MarketFilter.watchlist) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('market_ai_pick_favorites_button'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final picked = await widget.controller.applyAiFavoritePicks();
                if (!context.mounted || picked.isEmpty) return;
                messenger.clearSnackBars();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      '${l10n.aiPickedFavoritesNotice} (${picked.length})',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(l10n.aiPickFavoritesCta),
            ),
          ],
          const SizedBox(height: 10),
          // Read-only display sort control (keeps quantitative Buy/Hold/Sell signals intact).
          Row(
            children: [
              Icon(
                Icons.sort_rounded,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        (_MarketSort.score, l10n.scoreLabel),
                        (_MarketSort.dailyChange, '${l10n.todayChangeLabel} %'),
                        (_MarketSort.ticker, 'A–Z'),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: TextButton(
                            key: Key('market_sort_${entry.$1.name}'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              foregroundColor: _sort == entry.$1
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _sort = entry.$1);
                            },
                            child: Text(
                              entry.$2,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: _sort == entry.$1
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _sort == entry.$1
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Clean single-surface architectural stock ledger (zero boxy clutter).
          Container(
            decoration: BoxDecoration(
              color: StokkoColors.cardSurface(b),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: StokkoColors.hairline(b)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < quotes.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: StokkoColors.hairline(b),
                    ),
                  _buildStockRow(context, quotes[i], theme, scheme, b),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockRow(
    BuildContext context,
    StockQuote quote,
    ThemeData theme,
    ColorScheme scheme,
    Brightness b,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final assessment = widget.controller.assessments[quote.symbol]!;
    final isUp = quote.changeMinor >= 0;
    final color = isUp ? StokkoColors.positive(b) : StokkoColors.negative(b);
    final isFav = widget.controller.isWatchlisted(quote.symbol);
    final isOpen = quote.isMarketOpenNow;
    final liveColor = StokkoColors.positive(b);

    return InkWell(
      key: Key('market_tile_${quote.symbol}'),
      onTap: () => showStockDetailSheet(
        context,
        controller: widget.controller,
        symbol: quote.symbol,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(
              width: 3.5,
              color: isOpen ? liveColor : Colors.transparent,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      TickerAvatar(
                        symbol: quote.symbol,
                        category: quote.category,
                        size: 38,
                      ),
                      PositionedDirectional(
                        end: -2,
                        bottom: -2,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: isOpen
                                ? liveColor
                                : scheme.outlineVariant,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: StokkoColors.cardSurface(b),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ],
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
                SparklineChart(values: quote.closeSeries, color: color),
                IconButton(
                  key: Key('market_star_${quote.symbol}'),
                  tooltip: l10n.filterWatchlist,
                  icon: Icon(
                    isFav ? Icons.star_rounded : Icons.star_border_rounded,
                    color: isFav
                        ? StokkoColors.warning(b)
                        : scheme.onSurfaceVariant,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    widget.controller.toggleWatchlist(quote.symbol);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  MoneyFormatter.format(quote.priceMinor, quote.currency),
                  style: theme.textTheme.titleMedium,
                ),
                ChangePill(changePct: quote.changePct),
                SignalBadge(assessment: assessment, compact: true),
                MarketStatusPill(isOpen: isOpen),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _marketPill(_MarketFilter value, String label) {
    final b = Theme.of(context).brightness;
    final isDark = b == Brightness.dark;
    final active = _filter == value;

    return InkWell(
      key: Key('market_filter_${value.name}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _filter = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: active ? StokkoColors.ink(b) : StokkoColors.subtleTrack(b),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: active
                    ? (isDark ? StokkoColors.inkPrimaryLight : Colors.white)
                    : StokkoColors.ink(b),
              ),
        ),
      ),
    );
  }
}
