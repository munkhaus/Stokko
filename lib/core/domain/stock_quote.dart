import 'currency.dart';
import 'market_hours_evaluator.dart';

export 'market_hours_evaluator.dart';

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
    this.regularSessionStartUtc,
    this.regularSessionEndUtc,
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
  final DateTime? regularSessionStartUtc;
  final DateTime? regularSessionEndUtc;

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
    DateTime? regularSessionStartUtc,
    DateTime? regularSessionEndUtc,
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
      high52wMinor: high52wMinor,
      low52wMinor: low52wMinor,
      regularSessionStartUtc:
          regularSessionStartUtc ?? this.regularSessionStartUtc,
      regularSessionEndUtc: regularSessionEndUtc ?? this.regularSessionEndUtc,
    );
  }

  /// True when this asset's primary stock exchange is currently in regular
  /// trading hours at [nowUtc] (holiday-aware, DST-aware, and Yahoo-session-verified).
  bool isMarketOpenAt(DateTime nowUtc) => MarketHoursEvaluator.isExchangeOpen(
        symbol: symbol,
        exchange: exchange,
        nowUtc: nowUtc,
        sessionStartUtc: regularSessionStartUtc,
        sessionEndUtc: regularSessionEndUtc,
        sessionFetchedAtUtc: fetchedAtUtc,
      );

  bool get isMarketOpenNow => isMarketOpenAt(DateTime.now().toUtc());
}
