import 'package:flutter/material.dart';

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
  danish,
  nordic,
  europe,
  usTech,
  asia,
  etf,
  buySignals,
}

/// Tab 2: Live Market Quotes, global market filtering, and custom live ticker lookup.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.controller});

  final StokkoController controller;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final TextEditingController _searchController = TextEditingController();
  _MarketFilter _filter = _MarketFilter.all;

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
    }).toList(growable: false);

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
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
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
            const SizedBox(height: 8),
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(_MarketFilter.all, l10n.filterAll),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.danish, l10n.filterDanish),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.nordic, l10n.filterNordic),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.europe, l10n.filterEurope),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.usTech, l10n.filterUsTech),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.asia, l10n.filterAsia),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.etf, l10n.filterEtf),
                const SizedBox(width: 8),
                _filterChip(_MarketFilter.buySignals, l10n.filterBuySignals),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...quotes.map((quote) {
            final assessment = widget.controller.assessments[quote.symbol]!;
            final isUp = quote.changeMinor >= 0;
            final color =
                isUp ? StokkoColors.positive(b) : StokkoColors.negative(b);

            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Card(
                child: InkWell(
                  key: Key('market_tile_${quote.symbol}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => showStockDetailSheet(
                    context,
                    controller: widget.controller,
                    symbol: quote.symbol,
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
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    quote.symbol,
                                    style: theme.textTheme.titleMedium,
                                  ),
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
                            SparklineChart(
                              values: quote.closeSeries,
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    MoneyFormatter.format(
                                      quote.priceMinor,
                                      quote.currency,
                                    ),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  ChangePill(changePct: quote.changePct),
                                ],
                              ),
                            ),
                            SignalBadge(assessment: assessment, compact: true),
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
    );
  }

  Widget _filterChip(_MarketFilter value, String label) {
    return ChoiceChip(
      key: Key('market_filter_${value.name}'),
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
