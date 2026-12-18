import '../../core/domain/trade_record.dart';

/// A chronological group of trades executed on the same local calendar day.
class TradeDayGroup {
  const TradeDayGroup({
    required this.dayLocal,
    required this.dayKey,
    required this.trades,
    required this.buyCount,
    required this.sellCount,
  });

  final DateTime dayLocal;
  final String dayKey;
  final List<TradeRecord> trades;
  final int buyCount;
  final int sellCount;
}

/// Pure helpers for grouping and formatting trade timestamps on the Handler tab.
abstract final class TradeTimeFormat {
  static const List<String> _monthsDa = <String>[
    'jan',
    'feb',
    'mar',
    'apr',
    'maj',
    'jun',
    'jul',
    'aug',
    'sep',
    'okt',
    'nov',
    'dec',
  ];

  static const List<String> _monthsEn = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String dayKey(DateTime local) {
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _shortDate(DateTime local, {required DateTime nowLocal, required bool isDa}) {
    final month = (isDa ? _monthsDa : _monthsEn)[local.month - 1];
    final yearSuffix = local.year == nowLocal.year ? '' : ' ${local.year}';
    return isDa
        ? '${local.day}. $month$yearSuffix'
        : '${local.day} $month$yearSuffix';
  }

  static String _clock(DateTime local, {required bool isDa}) {
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return isDa ? 'kl. $hh:$mm' : '$hh:$mm';
  }

  /// Formats a section header such as `I dag · 18. dec` or `I går · 17. dec`.
  static String formatDayHeader(
    DateTime dayLocal, {
    required DateTime nowLocal,
    required bool isDa,
  }) {
    final shortDate = _shortDate(dayLocal, nowLocal: nowLocal, isDa: isDa);
    if (_isSameDay(dayLocal, nowLocal)) {
      return isDa ? 'I dag · $shortDate' : 'Today · $shortDate';
    }
    final yesterday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
        .subtract(const Duration(days: 1));
    if (_isSameDay(dayLocal, yesterday)) {
      return isDa ? 'I går · $shortDate' : 'Yesterday · $shortDate';
    }
    return shortDate;
  }

  /// Formats an individual trade's execution time with relative age when recent.
  static String formatTradeTimestamp(
    DateTime local, {
    required DateTime nowLocal,
    required bool isDa,
  }) {
    final clock = _clock(local, isDa: isDa);
    if (_isSameDay(local, nowLocal)) {
      final diff = nowLocal.difference(local);
      if (!diff.isNegative) {
        if (diff.inMinutes < 1) {
          return isDa ? '$clock · lige nu' : '$clock · just now';
        }
        if (diff.inMinutes < 60) {
          return isDa
              ? '$clock · for ${diff.inMinutes} min siden'
              : '$clock · ${diff.inMinutes}m ago';
        }
        if (diff.inHours < 24) {
          return isDa
              ? '$clock · for ${diff.inHours}t siden'
              : '$clock · ${diff.inHours}h ago';
        }
      }
      return isDa ? 'I dag · $clock' : 'Today · $clock';
    }
    final yesterday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day)
        .subtract(const Duration(days: 1));
    if (_isSameDay(local, yesterday)) {
      return isDa ? 'I går · $clock' : 'Yesterday · $clock';
    }
    final shortDate = _shortDate(local, nowLocal: nowLocal, isDa: isDa);
    return '$shortDate · $clock';
  }

  /// Formats a compact daily count breakdown like `2 køb · 1 salg`.
  static String formatDaySummary({
    required int buyCount,
    required int sellCount,
    required bool isDa,
  }) {
    final parts = <String>[];
    if (buyCount > 0) {
      parts.add(
        isDa
            ? '$buyCount køb'
            : '$buyCount ${buyCount == 1 ? 'buy' : 'buys'}',
      );
    }
    if (sellCount > 0) {
      parts.add(
        isDa
            ? '$sellCount salg'
            : '$sellCount ${sellCount == 1 ? 'sell' : 'sells'}',
      );
    }
    return parts.join(' · ');
  }

  /// Groups a chronologically ordered trade list into local calendar-day buckets.
  static List<TradeDayGroup> groupTradesByLocalDay(List<TradeRecord> trades) {
    if (trades.isEmpty) return const <TradeDayGroup>[];
    final groups = <TradeDayGroup>[];
    String? currentKey;
    DateTime? currentDay;
    var bucket = <TradeRecord>[];
    var buys = 0;
    var sells = 0;

    void flush() {
      if (currentKey == null || currentDay == null || bucket.isEmpty) return;
      groups.add(
        TradeDayGroup(
          dayLocal: currentDay,
          dayKey: currentKey,
          trades: List<TradeRecord>.unmodifiable(bucket),
          buyCount: buys,
          sellCount: sells,
        ),
      );
    }

    for (final t in trades) {
      final local = t.timestampUtc.toLocal();
      final key = dayKey(local);
      if (key != currentKey) {
        flush();
        currentKey = key;
        currentDay = DateTime(local.year, local.month, local.day);
        bucket = <TradeRecord>[];
        buys = 0;
        sells = 0;
      }
      bucket.add(t);
      if (t.side == TradeSide.buy) {
        buys++;
      } else {
        sells++;
      }
    }
    flush();
    return groups;
  }
}
