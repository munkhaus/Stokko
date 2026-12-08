import 'currency.dart';

/// Freshness state of a market quote, required for source attribution.
enum DataFreshness {
  live,
  delayed15m,
  endOfDay,
  offlineSnapshot,
}

/// Curated global market categories for filtering.
enum MarketCategory {
  danishC25,
  nordic,
  europe,
  usTech,
  asiaGlobal,
  etf,
}

/// Single daily OHLCV price bar stored in integer minor units.
class PriceCandle {
  const PriceCandle({
    required this.dateUtc,
    required this.openMinor,
    required this.highMinor,
    required this.lowMinor,
    required this.closeMinor,
    required this.volume,
  });

  final DateTime dateUtc;
  final int openMinor;
  final int highMinor;
  final int lowMinor;
  final int closeMinor;
  final int volume;

  double get closeMajor => closeMinor / 100.0;
}

/// Immutable stock or ETF quote with historical candles & fundamental metrics.
class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.name,
    required this.exchange,
    required this.currency,
    required this.category,
    required this.priceMinor,
    required this.previousCloseMinor,
    required this.peRatio,
    required this.dividendYieldPct,
    required this.revenueGrowthPct,
    required this.history,
    required this.providerName,
    required this.freshness,
    required this.fetchedAtUtc,
    this.high52wMinor,
    this.low52wMinor,
  });

  final String symbol;
  final String name;
  final String exchange;
  final PortfolioCurrency currency;
  final MarketCategory category;
  final int priceMinor;
  final int previousCloseMinor;
  final double peRatio;
  final double dividendYieldPct;
  final double revenueGrowthPct;
  final List<PriceCandle> history;
  final String providerName;
  final DataFreshness freshness;
  final DateTime fetchedAtUtc;
  final int? high52wMinor;
  final int? low52wMinor;

  int get changeMinor => priceMinor - previousCloseMinor;

  double get changePct {
    if (previousCloseMinor <= 0) return 0.0;
    return ((priceMinor - previousCloseMinor) / previousCloseMinor) * 100.0;
  }

  List<double> get closeSeries =>
      history.map((c) => c.closeMajor).toList(growable: false);

  int get periodHighMinor {
    if (high52wMinor != null && high52wMinor! > 0) return high52wMinor!;
    if (history.isEmpty) return priceMinor;
    var maxVal = priceMinor;
    for (final c in history) {
      if (c.highMinor > maxVal) maxVal = c.highMinor;
    }
    return maxVal;
  }

  int get periodLowMinor {
    if (low52wMinor != null && low52wMinor! > 0) return low52wMinor!;
    if (history.isEmpty) return priceMinor;
    var minVal = priceMinor;
    for (final c in history) {
      if (c.lowMinor > 0 && c.lowMinor < minVal) minVal = c.lowMinor;
    }
    return minVal;
  }

  StockQuote copyWith({
    int? priceMinor,
    int? previousCloseMinor,
    List<PriceCandle>? history,
    String? providerName,
    DataFreshness? freshness,
    DateTime? fetchedAtUtc,
    String? name,
    String? exchange,
    PortfolioCurrency? currency,
  }) {
    return StockQuote(
      symbol: symbol,
      name: name ?? this.name,
      exchange: exchange ?? this.exchange,
      currency: currency ?? this.currency,
      category: category,
      priceMinor: priceMinor ?? this.priceMinor,
      previousCloseMinor: previousCloseMinor ?? this.previousCloseMinor,
      peRatio: peRatio,
      dividendYieldPct: dividendYieldPct,
      revenueGrowthPct: revenueGrowthPct,
      history: history ?? this.history,
      providerName: providerName ?? this.providerName,
      freshness: freshness ?? this.freshness,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
    );
  }

  /// True when this asset's primary stock exchange is currently in regular
  /// trading hours at [nowUtc] (weekdays only, DST-aware across global zones).
  bool isMarketOpenAt(DateTime nowUtc) =>
      MarketHoursEvaluator.isExchangeOpen(
        symbol: symbol,
        exchange: exchange,
        nowUtc: nowUtc,
      );

  bool get isMarketOpenNow => isMarketOpenAt(DateTime.now().toUtc());
}

/// Pure-Dart global stock exchange hours evaluator (zero external tzdata deps).
abstract final class MarketHoursEvaluator {
  /// Evaluates regular trading hours for Nordic, European, UK, US, and Asian exchanges.
  static bool isExchangeOpen({
    required String symbol,
    required String exchange,
    required DateTime nowUtc,
  }) {
    final utc = nowUtc.toUtc();
    // All major equity exchanges are closed Saturday & Sunday.
    if (utc.weekday == DateTime.saturday || utc.weekday == DateTime.sunday) {
      return false;
    }

    final upperSym = symbol.toUpperCase();
    final upperEx = exchange.toUpperCase();
    final minsUtc = utc.hour * 60 + utc.minute;
    final euDst = _isEuDst(utc);
    final usDst = _isUsDst(utc);

    // Tokyo Stock Exchange (.T / TYO): 09:00–15:30 JST = 00:00–06:30 UTC (no DST)
    if (upperSym.endsWith('.T') || upperEx.contains('TYO') || upperEx.contains('TOKYO')) {
      return minsUtc >= 0 && minsUtc < (6 * 60 + 30);
    }

    // Hong Kong Stock Exchange (.HK / HKG): 09:30–16:00 HKT = 01:30–08:00 UTC (no DST)
    if (upperSym.endsWith('.HK') || upperEx.contains('HKG')) {
      return minsUtc >= (1 * 60 + 30) && minsUtc < (8 * 60);
    }

    // Copenhagen / Stockholm (.CO, .ST): 09:00–17:00 CET/CEST
    if (upperSym.endsWith('.CO') || upperSym.endsWith('.ST') || upperEx.contains('OMXC') || upperEx.contains('OMXS')) {
      final openUtc = euDst ? (7 * 60) : (8 * 60);
      final closeUtc = euDst ? (15 * 60) : (16 * 60);
      return minsUtc >= openUtc && minsUtc < closeUtc;
    }

    // Oslo (.OL / OSE): 09:00–16:25 CET/CEST
    if (upperSym.endsWith('.OL') || upperEx.contains('OSE')) {
      final openUtc = euDst ? (7 * 60) : (8 * 60);
      final closeUtc = euDst ? (14 * 60 + 25) : (15 * 60 + 25);
      return minsUtc >= openUtc && minsUtc < closeUtc;
    }

    // Continental Europe (XETRA .DE, Amsterdam .AS, Paris .PA): 09:00–17:30 CET/CEST
    if (upperSym.endsWith('.DE') ||
        upperSym.endsWith('.AS') ||
        upperSym.endsWith('.PA') ||
        upperEx.contains('XETRA') ||
        upperEx.contains('AMS') ||
        upperEx.contains('EPA')) {
      final openUtc = euDst ? (7 * 60) : (8 * 60);
      final closeUtc = euDst ? (15 * 60 + 30) : (16 * 60 + 30);
      return minsUtc >= openUtc && minsUtc < closeUtc;
    }

    // London Stock Exchange (.L / LSE): 08:00–16:30 GMT/BST
    if (upperSym.endsWith('.L') || upperEx.contains('LSE')) {
      final openUtc = euDst ? (7 * 60) : (8 * 60);
      final closeUtc = euDst ? (15 * 60 + 30) : (16 * 60 + 30);
      return minsUtc >= openUtc && minsUtc < closeUtc;
    }

    // Default US Exchanges (NYSE, NASDAQ, NYSE Arca): 09:30–16:00 EST/EDT
    final openUtc = usDst ? (13 * 60 + 30) : (14 * 60 + 30);
    final closeUtc = usDst ? (20 * 60) : (21 * 60);
    return minsUtc >= openUtc && minsUtc < closeUtc;
  }

  /// EU / UK Daylight Saving Time: last Sunday of March through last Sunday of October.
  static bool _isEuDst(DateTime utc) {
    if (utc.month > 3 && utc.month < 10) return true;
    if (utc.month < 3 || utc.month > 10) return false;
    final lastSun = _lastSundayOfMonth(utc.year, utc.month);
    if (utc.month == 3) {
      return utc.day > lastSun || (utc.day == lastSun && utc.hour >= 1);
    }
    return utc.day < lastSun || (utc.day == lastSun && utc.hour < 1);
  }

  /// US Daylight Saving Time: 2nd Sunday of March through 1st Sunday of November.
  static bool _isUsDst(DateTime utc) {
    if (utc.month > 3 && utc.month < 11) return true;
    if (utc.month < 3 || utc.month > 11) return false;
    if (utc.month == 3) {
      final secondSun = _nthSundayOfMonth(utc.year, 3, 2);
      return utc.day > secondSun || (utc.day == secondSun && utc.hour >= 7);
    }
    final firstSun = _nthSundayOfMonth(utc.year, 11, 1);
    return utc.day < firstSun || (utc.day == firstSun && utc.hour < 6);
  }

  static int _lastSundayOfMonth(int year, int month) {
    final lastDay = DateTime.utc(year, month + 1, 0);
    final diff = lastDay.weekday % 7; // Sunday = 7 => 0
    return lastDay.day - diff;
  }

  static int _nthSundayOfMonth(int year, int month, int n) {
    final first = DateTime.utc(year, month, 1);
    final offset = (DateTime.sunday - first.weekday) % 7;
    return 1 + offset + ((n - 1) * 7);
  }
}
