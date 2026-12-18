import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/domain/trade_record.dart';
import '../../core/theme/stokko_theme.dart';
import '../../shared/widgets/sparkline_chart.dart';

/// Resolved chart points, execution markers, and period stats for a selected timeframe (`1D`, `1W`, `1M`, `3M`).
class ResolvedStockChartData {
  const ResolvedStockChartData({
    required this.isIntraday,
    required this.candles,
    required this.closes,
    required this.rangeLowMinor,
    required this.rangeHighMinor,
    required this.rangeChangePct,
    this.tradeMarkers = const <ChartTradeMarker>[],
    this.buyMarkerCount = 0,
    this.sellMarkerCount = 0,
  });

  final bool isIntraday;
  final List<PriceCandle> candles;
  final List<double> closes;
  final int rangeLowMinor;
  final int rangeHighMinor;
  final double rangeChangePct;
  final List<ChartTradeMarker> tradeMarkers;
  final int buyMarkerCount;
  final int sellMarkerCount;

  int scrubbedPriceMinor(int? scrubIndex, StockQuote quote) {
    if (scrubIndex != null && scrubIndex >= 0 && scrubIndex < closes.length) {
      return (closes[scrubIndex] * 100).round();
    }
    return quote.priceMinor;
  }

  String? scrubbedTimeLabel(int? scrubIndex, {required bool isDa}) {
    if (scrubIndex == null || scrubIndex < 0 || scrubIndex >= candles.length) {
      return null;
    }
    final ts = candles[scrubIndex].dateUtc.toLocal();
    final hh = ts.hour.toString().padLeft(2, '0');
    final mm = ts.minute.toString().padLeft(2, '0');
    final dd = ts.day.toString().padLeft(2, '0');
    final mo = ts.month.toString().padLeft(2, '0');
    return isIntraday
        ? (isDa ? 'I dag kl. $hh:$mm' : 'Today $hh:$mm')
        : '$dd/$mo';
  }

  static ResolvedStockChartData resolve({
    required StockQuote quote,
    required List<PriceCandle> intradayBars,
    required int rangeDays,
    List<TradeRecord> symbolTrades = const <TradeRecord>[],
  }) {
    final isIntraday = rangeDays == 1;
    final priceMajor = quote.priceMinor / 100.0;
    final prevCloseMajor = quote.previousCloseMinor / 100.0;
    final List<PriceCandle> visibleCandles;
    final List<double> visibleCloses;

    if (isIntraday) {
      visibleCandles = intradayBars;
      if (intradayBars.length >= 2) {
        visibleCloses =
            intradayBars.map((c) => c.closeMajor).toList(growable: true);
        if ((visibleCloses.last - priceMajor).abs() > 0.001) {
          visibleCloses.add(priceMajor);
        }
      } else if (intradayBars.length == 1) {
        visibleCloses = <double>[
          prevCloseMajor,
          intradayBars.first.closeMajor,
          if ((intradayBars.first.closeMajor - priceMajor).abs() > 0.001)
            priceMajor,
        ];
      } else {
        visibleCloses = <double>[
          prevCloseMajor,
          priceMajor,
        ];
      }
    } else {
      final dailyHistory = quote.history;
      visibleCandles = dailyHistory.length > rangeDays
          ? dailyHistory.sublist(dailyHistory.length - rangeDays)
          : dailyHistory;
      final allCloses = quote.closeSeries;
      visibleCloses = allCloses.length > rangeDays
          ? allCloses.sublist(allCloses.length - rangeDays)
          : allCloses;
    }

    final rangeLowMinor = visibleCandles.isNotEmpty
        ? visibleCandles.map((c) => c.lowMinor).reduce(math.min)
        : (visibleCloses.isNotEmpty
            ? (visibleCloses.reduce(math.min) * 100).round()
            : quote.periodLowMinor);
    final rangeHighMinor = visibleCandles.isNotEmpty
        ? visibleCandles.map((c) => c.highMinor).reduce(math.max)
        : (visibleCloses.isNotEmpty
            ? (visibleCloses.reduce(math.max) * 100).round()
            : quote.periodHighMinor);

    final startPrice = isIntraday
        ? prevCloseMajor
        : (visibleCloses.isNotEmpty ? visibleCloses.first : prevCloseMajor);
    final endPrice = visibleCloses.isNotEmpty ? visibleCloses.last : priceMajor;
    final rangeChangePct = startPrice > 0
        ? ((endPrice - startPrice) / startPrice) * 100.0
        : quote.changePct;

    // Map executed Buy/Sell trades onto visible chart indices (clustered per index+side).
    final markers = <ChartTradeMarker>[];
    var buyMarkerCount = 0;
    var sellMarkerCount = 0;
    if (symbolTrades.isNotEmpty && visibleCloses.length >= 2) {
      final clustered = <(int, bool), (double, int)>{};
      final nowLocal = DateTime.now();
      for (final t in symbolTrades) {
        final tLocal = t.timestampUtc.toLocal();
        int? matchedIdx;
        if (visibleCandles.isNotEmpty) {
          final firstUtc = visibleCandles.first.dateUtc;
          final lastUtc = visibleCandles.last.dateUtc;
          final windowPad = isIntraday
              ? const Duration(hours: 2)
              : const Duration(days: 2);
          if (t.timestampUtc.isBefore(firstUtc.subtract(windowPad)) ||
              t.timestampUtc.isAfter(lastUtc.add(const Duration(days: 1)))) {
            continue;
          }
          var bestIdx = 0;
          var bestDiff = (visibleCandles.first.dateUtc
                  .difference(t.timestampUtc)
                  .inSeconds)
              .abs();
          for (var i = 1; i < visibleCandles.length; i++) {
            final diff = (visibleCandles[i].dateUtc
                    .difference(t.timestampUtc)
                    .inSeconds)
                .abs();
            if (diff < bestDiff) {
              bestDiff = diff;
              bestIdx = i;
            }
          }
          matchedIdx = bestIdx.clamp(0, visibleCloses.length - 1);
        } else if (isIntraday &&
            tLocal.year == nowLocal.year &&
            tLocal.month == nowLocal.month &&
            tLocal.day == nowLocal.day) {
          matchedIdx = visibleCloses.length - 1;
        }
        if (matchedIdx == null) continue;
        final isBuy = t.side == TradeSide.buy;
        if (isBuy) {
          buyMarkerCount++;
        } else {
          sellMarkerCount++;
        }
        final key = (matchedIdx, isBuy);
        final prev = clustered[key];
        clustered[key] = (
          t.executionPriceNativeMinor / 100.0,
          (prev?.$2 ?? 0) + 1,
        );
      }
      for (final entry in clustered.entries) {
        markers.add(
          ChartTradeMarker(
            index: entry.key.$1,
            isBuy: entry.key.$2,
            priceMajor: entry.value.$1,
            count: entry.value.$2,
          ),
        );
      }
    }

    return ResolvedStockChartData(
      isIntraday: isIntraday,
      candles: visibleCandles,
      closes: visibleCloses,
      rangeLowMinor: rangeLowMinor,
      rangeHighMinor: rangeHighMinor,
      rangeChangePct: rangeChangePct,
      tradeMarkers: markers,
      buyMarkerCount: buyMarkerCount,
      sellMarkerCount: sellMarkerCount,
    );
  }
}

/// Interactive stock price chart card with `1D` (intraday), `1W`, `1M`, `3M` selector,
/// Buy ▲ / Sell ▼ execution markers, and optional average-cost line.
class StockPriceChartCard extends StatelessWidget {
  const StockPriceChartCard({
    super.key,
    required this.quote,
    required this.chartData,
    required this.selectedRangeDays,
    required this.isLoadingIntraday,
    required this.isDa,
    required this.onRangeSelected,
    required this.onScrubIndexChanged,
    this.avgCostNativeMinor,
  });

  final StockQuote quote;
  final ResolvedStockChartData chartData;
  final int selectedRangeDays;
  final bool isLoadingIntraday;
  final bool isDa;
  final ValueChanged<int> onRangeSelected;
  final ValueChanged<int?> onScrubIndexChanged;
  final int? avgCostNativeMinor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isIntraday = chartData.isIntraday;
    final chartColor = chartData.rangeChangePct >= 0
        ? StokkoColors.positive(b)
        : StokkoColors.negative(b);

    return Card(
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
                  key: const Key('chart_range_1d'),
                  label: Text(isDa ? '1D (I dag)' : '1D'),
                  selected: selectedRangeDays == 1,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onRangeSelected(1);
                  },
                ),
                ChoiceChip(
                  key: const Key('chart_range_1w'),
                  label: const Text('1W'),
                  selected: selectedRangeDays == 7,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onRangeSelected(7);
                  },
                ),
                ChoiceChip(
                  key: const Key('chart_range_1m'),
                  label: const Text('1M'),
                  selected: selectedRangeDays == 30,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onRangeSelected(30);
                  },
                ),
                ChoiceChip(
                  key: const Key('chart_range_3m'),
                  label: const Text('3M'),
                  selected: selectedRangeDays == 90,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onRangeSelected(90);
                  },
                ),
                if (isIntraday && isLoadingIntraday)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            PriceHistoryChart(
              closes: chartData.closes,
              lineColor: chartColor,
              smaColor: scheme.secondary,
              baseline: isIntraday ? quote.previousCloseMinor / 100.0 : null,
              avgCostLine: avgCostNativeMinor != null && avgCostNativeMinor! > 0
                  ? avgCostNativeMinor! / 100.0
                  : null,
              avgCostColor: avgCostNativeMinor != null &&
                      quote.priceMinor >= avgCostNativeMinor!
                  ? StokkoColors.positive(b)
                  : StokkoColors.negative(b),
              tradeMarkers: chartData.tradeMarkers,
              buyMarkerColor: StokkoColors.positive(b),
              sellMarkerColor: StokkoColors.negative(b),
              showSma: !isIntraday,
              onScrubIndexChanged: onScrubIndexChanged,
            ),
            if (chartData.buyMarkerCount > 0 ||
                chartData.sellMarkerCount > 0 ||
                (avgCostNativeMinor != null && avgCostNativeMinor! > 0)) ...[
              const SizedBox(height: 8),
              Wrap(
                key: const Key('chart_trade_markers_legend'),
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (chartData.buyMarkerCount > 0)
                    _ChartLegendPill(
                      text: isDa
                          ? '▲ ${chartData.buyMarkerCount} køb'
                          : '▲ ${chartData.buyMarkerCount} ${chartData.buyMarkerCount == 1 ? 'buy' : 'buys'}',
                      color: StokkoColors.positive(b),
                    ),
                  if (chartData.sellMarkerCount > 0)
                    _ChartLegendPill(
                      text: isDa
                          ? '▼ ${chartData.sellMarkerCount} salg'
                          : '▼ ${chartData.sellMarkerCount} ${chartData.sellMarkerCount == 1 ? 'sell' : 'sells'}',
                      color: StokkoColors.negative(b),
                    ),
                  if (avgCostNativeMinor != null && avgCostNativeMinor! > 0)
                    _ChartLegendPill(
                      text:
                          '${isDa ? 'Gns. køb' : 'Avg cost'} ${MoneyFormatter.format(avgCostNativeMinor!, quote.currency)}',
                      color: quote.priceMinor >= avgCostNativeMinor!
                          ? StokkoColors.positive(b)
                          : StokkoColors.negative(b),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  '${isIntraday ? (isDa ? 'Dagens lav' : 'Day low') : (isDa ? 'Lav' : 'Low')} ${MoneyFormatter.format(chartData.rangeLowMinor, quote.currency)}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  '${isIntraday ? (isDa ? 'Dagens høj' : 'Day high') : (isDa ? 'Høj' : 'High')} ${MoneyFormatter.format(chartData.rangeHighMinor, quote.currency)}',
                  style: theme.textTheme.bodySmall,
                ),
                if (isIntraday)
                  Text(
                    '${isDa ? 'Luk i går' : 'Prev close'} ${MoneyFormatter.format(quote.previousCloseMinor, quote.currency)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartLegendPill extends StatelessWidget {
  const _ChartLegendPill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}
