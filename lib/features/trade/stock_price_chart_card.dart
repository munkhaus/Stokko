import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../shared/widgets/sparkline_chart.dart';

/// Resolved chart points and period stats for a selected timeframe (`1D`, `1W`, `1M`, `3M`).
class ResolvedStockChartData {
  const ResolvedStockChartData({
    required this.isIntraday,
    required this.candles,
    required this.closes,
    required this.rangeLowMinor,
    required this.rangeHighMinor,
    required this.rangeChangePct,
  });

  final bool isIntraday;
  final List<PriceCandle> candles;
  final List<double> closes;
  final int rangeLowMinor;
  final int rangeHighMinor;
  final double rangeChangePct;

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

    return ResolvedStockChartData(
      isIntraday: isIntraday,
      candles: visibleCandles,
      closes: visibleCloses,
      rangeLowMinor: rangeLowMinor,
      rangeHighMinor: rangeHighMinor,
      rangeChangePct: rangeChangePct,
    );
  }
}

/// Interactive stock price chart card with `1D` (intraday), `1W`, `1M`, `3M` selector.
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
  });

  final StockQuote quote;
  final ResolvedStockChartData chartData;
  final int selectedRangeDays;
  final bool isLoadingIntraday;
  final bool isDa;
  final ValueChanged<int> onRangeSelected;
  final ValueChanged<int?> onScrubIndexChanged;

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
                  onSelected: (_) => onRangeSelected(1),
                ),
                ChoiceChip(
                  key: const Key('chart_range_1w'),
                  label: const Text('1W'),
                  selected: selectedRangeDays == 7,
                  onSelected: (_) => onRangeSelected(7),
                ),
                ChoiceChip(
                  key: const Key('chart_range_1m'),
                  label: const Text('1M'),
                  selected: selectedRangeDays == 30,
                  onSelected: (_) => onRangeSelected(30),
                ),
                ChoiceChip(
                  key: const Key('chart_range_3m'),
                  label: const Text('3M'),
                  selected: selectedRangeDays == 90,
                  onSelected: (_) => onRangeSelected(90),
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
              showSma: !isIntraday,
              onScrubIndexChanged: onScrubIndexChanged,
            ),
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
