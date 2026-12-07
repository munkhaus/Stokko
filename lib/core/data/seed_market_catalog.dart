import 'dart:math' as math;

import '../domain/currency.dart';
import '../domain/stock_quote.dart';

/// Curated catalog of Danish C25, US Tech, and Global ETFs with deterministic
/// 90-day OHLCV candles for instant offline/startup rendering and headless tests.
abstract final class SeedMarketCatalog {
  static final DateTime _anchorUtc = DateTime.utc(2026, 12, 7, 14, 30);

  static Map<String, StockQuote> buildDefaultQuotes() {
    final list = <StockQuote>[
      _make(
        symbol: 'NOVO-B.CO',
        name: 'Novo Nordisk B',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 740.0,
        driftPerDay: -0.0004,
        vol: 0.014,
        recentPullback: -0.09,
        pe: 24.5,
        divYield: 1.5,
        revGrowth: 21.0,
        seed: 101,
      ),
      _make(
        symbol: 'DSV.CO',
        name: 'DSV A/S',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 1280.0,
        driftPerDay: 0.0022,
        vol: 0.012,
        recentPullback: 0.02,
        pe: 22.8,
        divYield: 0.6,
        revGrowth: 14.0,
        seed: 102,
      ),
      _make(
        symbol: 'MAERSK-B.CO',
        name: 'A.P. Møller - Mærsk B',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 11200.0,
        driftPerDay: 0.0005,
        vol: 0.018,
        recentPullback: -0.05,
        pe: 11.4,
        divYield: 4.8,
        revGrowth: 4.0,
        seed: 103,
      ),
      _make(
        symbol: 'ORSTED.CO',
        name: 'Ørsted A/S',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 415.0,
        driftPerDay: -0.0020,
        vol: 0.022,
        recentPullback: -0.11,
        pe: 28.0,
        divYield: 0.0,
        revGrowth: -2.0,
        seed: 104,
      ),
      _make(
        symbol: 'CARL-B.CO',
        name: 'Carlsberg B',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 825.0,
        driftPerDay: 0.0008,
        vol: 0.010,
        recentPullback: -0.02,
        pe: 15.6,
        divYield: 3.3,
        revGrowth: 6.5,
        seed: 105,
      ),
      _make(
        symbol: 'VWS.CO',
        name: 'Vestas Wind Systems',
        exchange: 'CPH',
        currency: PortfolioCurrency.dkk,
        category: MarketCategory.danishC25,
        startPrice: 148.0,
        driftPerDay: -0.0014,
        vol: 0.025,
        recentPullback: 0.09,
        pe: 34.2,
        divYield: 0.0,
        revGrowth: 8.0,
        seed: 106,
      ),
      _make(
        symbol: 'NVDA',
        name: 'NVIDIA Corp.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 122.0,
        driftPerDay: 0.0034,
        vol: 0.023,
        recentPullback: 0.08,
        pe: 38.5,
        divYield: 0.03,
        revGrowth: 48.0,
        seed: 201,
      ),
      _make(
        symbol: 'AAPL',
        name: 'Apple Inc.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 214.0,
        driftPerDay: 0.0014,
        vol: 0.011,
        recentPullback: -0.01,
        pe: 29.2,
        divYield: 0.45,
        revGrowth: 7.5,
        seed: 202,
      ),
      _make(
        symbol: 'MSFT',
        name: 'Microsoft Corp.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 418.0,
        driftPerDay: 0.0016,
        vol: 0.011,
        recentPullback: -0.03,
        pe: 31.4,
        divYield: 0.72,
        revGrowth: 15.2,
        seed: 203,
      ),
      _make(
        symbol: 'GOOGL',
        name: 'Alphabet Inc.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 168.0,
        driftPerDay: 0.0019,
        vol: 0.014,
        recentPullback: -0.04,
        pe: 21.8,
        divYield: 0.48,
        revGrowth: 14.0,
        seed: 204,
      ),
      _make(
        symbol: 'AMZN',
        name: 'Amazon.com Inc.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 186.0,
        driftPerDay: 0.0021,
        vol: 0.015,
        recentPullback: 0.01,
        pe: 35.0,
        divYield: 0.0,
        revGrowth: 12.5,
        seed: 205,
      ),
      _make(
        symbol: 'META',
        name: 'Meta Platforms',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 535.0,
        driftPerDay: 0.0025,
        vol: 0.018,
        recentPullback: 0.06,
        pe: 25.4,
        divYield: 0.35,
        revGrowth: 19.0,
        seed: 206,
      ),
      _make(
        symbol: 'TSLA',
        name: 'Tesla Inc.',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.usTech,
        startPrice: 245.0,
        driftPerDay: 0.0028,
        vol: 0.034,
        recentPullback: 0.16,
        pe: 68.0,
        divYield: 0.0,
        revGrowth: 5.0,
        seed: 207,
      ),
      _make(
        symbol: 'SPY',
        name: 'SPDR S&P 500 ETF',
        exchange: 'NYSE ARCA',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.etf,
        startPrice: 565.0,
        driftPerDay: 0.0011,
        vol: 0.007,
        recentPullback: -0.005,
        pe: 22.5,
        divYield: 1.25,
        revGrowth: 9.0,
        seed: 301,
      ),
      _make(
        symbol: 'QQQ',
        name: 'Invesco QQQ Trust',
        exchange: 'NASDAQ',
        currency: PortfolioCurrency.usd,
        category: MarketCategory.etf,
        startPrice: 482.0,
        driftPerDay: 0.0015,
        vol: 0.010,
        recentPullback: 0.01,
        pe: 28.0,
        divYield: 0.60,
        revGrowth: 14.0,
        seed: 302,
      ),
      _make(
        symbol: 'VWCE.DE',
        name: 'Vanguard FTSE All-World',
        exchange: 'XETRA',
        currency: PortfolioCurrency.eur,
        category: MarketCategory.etf,
        startPrice: 126.0,
        driftPerDay: 0.0010,
        vol: 0.0065,
        recentPullback: -0.01,
        pe: 19.5,
        divYield: 1.85,
        revGrowth: 8.5,
        seed: 303,
      ),
    ];

    return <String, StockQuote>{
      for (final q in list) q.symbol: q,
    };
  }

  static StockQuote _make({
    required String symbol,
    required String name,
    required String exchange,
    required PortfolioCurrency currency,
    required MarketCategory category,
    required double startPrice,
    required double driftPerDay,
    required double vol,
    required double recentPullback,
    required double pe,
    required double divYield,
    required double revGrowth,
    required int seed,
  }) {
    final rng = math.Random(seed);
    final candles = <PriceCandle>[];
    var price = startPrice;
    const totalDays = 90;

    for (var i = 0; i < totalDays; i++) {
      final dayDate = _anchorUtc.subtract(Duration(days: totalDays - i));
      final wave = math.sin((i + seed) * 0.22) * vol * 0.6;
      final noise = (rng.nextDouble() - 0.5) * vol * 1.4;
      final latePush = i > totalDays - 14 ? (recentPullback / 14.0) : 0.0;
      final open = price;
      final nextClose =
          math.max(1.0, open * (1.0 + driftPerDay + wave + noise + latePush));
      final high = math.max(open, nextClose) * (1.0 + vol * 0.45);
      final low = math.min(open, nextClose) * (1.0 - vol * 0.45);
      candles.add(
        PriceCandle(
          dateUtc: dayDate,
          openMinor: (open * 100).round(),
          highMinor: (high * 100).round(),
          lowMinor: (low * 100).round(),
          closeMinor: (nextClose * 100).round(),
          volume: 850000 + rng.nextInt(4200000),
        ),
      );
      price = nextClose;
    }

    final latest = candles.last;
    final prev = candles[candles.length - 2];

    return StockQuote(
      symbol: symbol,
      name: name,
      exchange: exchange,
      currency: currency,
      category: category,
      priceMinor: latest.closeMinor,
      previousCloseMinor: prev.closeMinor,
      peRatio: pe,
      dividendYieldPct: divYield,
      revenueGrowthPct: revGrowth,
      history: candles,
      providerName: 'Stokko Offline Snapshot',
      freshness: DataFreshness.offlineSnapshot,
      fetchedAtUtc: _anchorUtc,
    );
  }
}
