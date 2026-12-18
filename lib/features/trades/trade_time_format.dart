import '../../core/domain/trade_record.dart';

/// Quick consumer time-window filter buckets for the Handler trade feed.
enum TradeTimeWindow {
  all,
  lastHour,
  today,
  yesterday,
  oneWeek,
}

/// Visual recency tier used to color-code trade freshness (Revolut / Trade Republic style).
enum TradeRecencyTier {
  justNow, // < 15 minutes
  lastHour, // 15..59 minutes
  today, // same local day, >= 1 hour
  yesterday, // previous local day
  thisWeek, // 2..6 local days ago
  older, // >= 7 local days ago
}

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

/// Pure helpers for grouping, filtering, and color-tiering trade timestamps on the Handler tab.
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

  static const List<String> _weekdaysDa = <String>[
    'Man',
    'Tir',
    'Ons',
    'Tor',
    'Fre',
    'Lør',
    'Søn',
  ];

  static const List<String> _weekdaysEn = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static String dayKey(DateTime local) {
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int _calendarDayDiff(DateTime earlierLocal, DateTime nowLocal) {
    final a = DateTime(earlierLocal.year, earlierLocal.month, earlierLocal.day);
    final b = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    return b.difference(a).inDays;
  }

  static String _shortDate(
    DateTime local, {
    required DateTime nowLocal,
    required bool isDa,
  }) {
    final month = (isDa ? _monthsDa : _monthsEn)[local.month - 1];
    final yearSuffix = local.year == nowLocal.year ? '' : ' ${local.year}';
    return isDa
        ? '${local.day}. $month$yearSuffix'
        : '${local.day} $month$yearSuffix';
  }

  static String formatExactClock(DateTime local, {required bool isDa}) {
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return isDa ? 'kl. $hh:$mm' : '$hh:$mm';
  }

  /// Classifies a local trade timestamp into a visual recency tier.
  static TradeRecencyTier recencyTierOf(
    DateTime local, {
    required DateTime nowLocal,
  }) {
    final diff = nowLocal.difference(local);
    if (!diff.isNegative) {
      if (diff.inMinutes < 15) return TradeRecencyTier.justNow;
      if (diff.inMinutes < 60) return TradeRecencyTier.lastHour;
    }
    final dayDiff = _calendarDayDiff(local, nowLocal);
    if (dayDiff <= 0) return TradeRecencyTier.today;
    if (dayDiff == 1) return TradeRecencyTier.yesterday;
    if (dayDiff <= 6) return TradeRecencyTier.thisWeek;
    return TradeRecencyTier.older;
  }

  /// Evaluates whether a trade falls inside a selected [TradeTimeWindow].
  static bool matchesWindow(
    DateTime local,
    TradeTimeWindow window, {
    required DateTime nowLocal,
  }) {
    final diff = nowLocal.difference(local);
    final dayDiff = _calendarDayDiff(local, nowLocal);
    return switch (window) {
      TradeTimeWindow.all => true,
      TradeTimeWindow.lastHour => !diff.isNegative && diff.inMinutes < 60,
      TradeTimeWindow.today => dayDiff == 0,
      TradeTimeWindow.yesterday => dayDiff == 1,
      TradeTimeWindow.oneWeek => dayDiff >= 0 && dayDiff <= 6,
    };
  }

  /// Short label for the horizontal time-window filter pills (`1T`, `I dag`, `I går`, `1U`, `Alle`).
  static String windowLabel(TradeTimeWindow window, {required bool isDa}) {
    return switch (window) {
      TradeTimeWindow.all => isDa ? 'Alle' : 'All',
      TradeTimeWindow.lastHour => isDa ? '1T' : '1H',
      TradeTimeWindow.today => isDa ? 'I dag' : 'Today',
      TradeTimeWindow.yesterday => isDa ? 'I går' : 'Yesterday',
      TradeTimeWindow.oneWeek => isDa ? '1U' : '1W',
    };
  }

  /// Consumer-friendly relative recency badge text (`Lige nu`, `12 min siden`, `1 time siden`, `I går`, `For 3d siden`).
  static String formatRelativeBadge(
    DateTime local, {
    required DateTime nowLocal,
    required bool isDa,
  }) {
    final diff = nowLocal.difference(local);
    if (!diff.isNegative) {
      if (diff.inMinutes < 2) {
        return isDa ? 'Lige nu' : 'Just now';
      }
      if (diff.inMinutes < 60) {
        return isDa ? '${diff.inMinutes} min siden' : '${diff.inMinutes}m ago';
      }
      if (_isSameDay(local, nowLocal)) {
        final hours = diff.inHours;
        if (hours == 1) {
          return isDa ? '1 time siden' : '1h ago';
        }
        return isDa ? '$hours timer siden' : '${hours}h ago';
      }
    }
    final dayDiff = _calendarDayDiff(local, nowLocal);
    if (dayDiff == 1) {
      return isDa ? 'I går' : 'Yesterday';
    }
    if (dayDiff >= 2 && dayDiff <= 6) {
      return isDa ? 'For ${dayDiff}d siden' : '${dayDiff}d ago';
    }
    if (dayDiff >= 7 && dayDiff <= 13) {
      return isDa ? '1 uge siden' : '1w ago';
    }
    return _shortDate(local, nowLocal: nowLocal, isDa: isDa);
  }

  /// Formats a section header such as `I dag · 18. dec`, `I går · 17. dec`, or `Ons · 16. dec`.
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
    final dayDiff = _calendarDayDiff(dayLocal, nowLocal);
    if (dayDiff >= 2 && dayDiff <= 6) {
      final wd = (isDa ? _weekdaysDa : _weekdaysEn)[dayLocal.weekday - 1];
      return '$wd · $shortDate';
    }
    return shortDate;
  }

  /// Formats an individual trade's execution time with relative age when recent.
  static String formatTradeTimestamp(
    DateTime local, {
    required DateTime nowLocal,
    required bool isDa,
  }) {
    final clock = formatExactClock(local, isDa: isDa);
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
