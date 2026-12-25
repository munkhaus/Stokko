import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/currency.dart';
import '../domain/stock_quote.dart';

/// User-optional free API keys stored locally on device (zero hardcoded keys).
class MarketApiConfig {
  const MarketApiConfig({
    this.finnhubApiKey = '',
    this.twelveDataApiKey = '',
  });

  final String finnhubApiKey;
  final String twelveDataApiKey;

  bool get hasFinnhub => finnhubApiKey.trim().isNotEmpty;
  bool get hasTwelveData => twelveDataApiKey.trim().isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'finnhubApiKey': finnhubApiKey,
        'twelveDataApiKey': twelveDataApiKey,
      };

  factory MarketApiConfig.fromJson(Map<String, dynamic> json) {
    return MarketApiConfig(
      finnhubApiKey: json['finnhubApiKey'] as String? ?? '',
      twelveDataApiKey: json['twelveDataApiKey'] as String? ?? '',
    );
  }
}

/// Multi-provider free live stock & FX market client.
///
/// Provider chain (all 100% free tiers):
/// 1. Optional Finnhub.io (60 calls/min real-time US quotes, free user key)
/// 2. Optional Twelve Data (800 calls/day global time series, free user key)
/// 3. Yahoo Finance Chart API (zero API key, global US + Nordic .CO + ETFs + 6m OHLCV)
/// 4. Stooq.com CSV EOD API (zero API key fallback)
/// 5. Frankfurter / ECB FX API (zero API key live USD/DKK/EUR rates)
class LiveMarketClient {
  LiveMarketClient({
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 7),
  })  : _http = httpClient ?? http.Client(),
        _timeout = timeout;

  final http.Client _http;
  final Duration _timeout;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent': 'Mozilla/5.0 (compatible; Stokko/1.0; +https://stokko.app)',
    'Accept': 'application/json,text/csv,*/*',
  };

  /// Fetches live ECB reference FX rates (DKK, EUR, GBP, SEK, NOK) from Frankfurter (zero key).
  Future<FxRates?> fetchFxRates() async {
    const urls = <String>[
      'https://api.frankfurter.dev/v1/latest?base=USD&symbols=DKK,EUR,GBP,SEK,NOK',
      'https://api.frankfurter.app/latest?from=USD&to=DKK,EUR,GBP,SEK,NOK',
    ];
    try {
      http.Response? resp;
      for (final raw in urls) {
        final candidate =
            await _http.get(Uri.parse(raw), headers: _headers).timeout(_timeout);
        if (candidate.statusCode == 200) {
          resp = candidate;
          break;
        }
      }
      if (resp == null || resp.statusCode != 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final rates = body['rates'] as Map<String, dynamic>?;
      if (rates == null) return null;
      final dkk = (rates['DKK'] as num?)?.toDouble();
      final eur = (rates['EUR'] as num?)?.toDouble();
      if (dkk == null || eur == null || dkk <= 0 || eur <= 0) return null;
      return FxRates(
        usdToDkk: dkk,
        usdToEur: eur,
        usdToGbp: (rates['GBP'] as num?)?.toDouble() ?? FxRates.fallback.usdToGbp,
        usdToSek: (rates['SEK'] as num?)?.toDouble() ?? FxRates.fallback.usdToSek,
        usdToNok: (rates['NOK'] as num?)?.toDouble() ?? FxRates.fallback.usdToNok,
        updatedAtUtc: DateTime.now().toUtc(),
        source: 'ECB / Frankfurter',
      );
    } on Exception {
      return null;
    }
  }

  static MarketCategory inferCategory(String symbol) {
    final upper = symbol.toUpperCase();
    if (upper.endsWith('.CO')) return MarketCategory.danishC25;
    if (upper.endsWith('.ST') || upper.endsWith('.OL') || upper.endsWith('.HE')) {
      return MarketCategory.nordic;
    }
    if (upper.endsWith('.DE') ||
        upper.endsWith('.AS') ||
        upper.endsWith('.PA') ||
        upper.endsWith('.L') ||
        upper.endsWith('.SW')) {
      return MarketCategory.europe;
    }
    if (upper.endsWith('.T') || upper.endsWith('.HK') || upper.endsWith('.KS')) {
      return MarketCategory.asiaGlobal;
    }
    return MarketCategory.usTech;
  }

  /// Resolves a company name or partial ticker (e.g. 'Spotify', 'BMW', 'Nintendo')
  /// to a live Yahoo Finance ticker symbol using Yahoo's free zero-key Search API.
  Future<String?> searchGlobalSymbol(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.parse(
      'https://query1.finance.yahoo.com/v1/finance/search?q=${Uri.encodeComponent(trimmed)}&quotesCount=5&newsCount=0',
    );
    try {
      final resp = await _http.get(uri, headers: _headers).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final quotes = body['quotes'] as List<dynamic>?;
      if (quotes == null || quotes.isEmpty) return null;
      for (final item in quotes) {
        if (item is! Map<String, dynamic>) continue;
        final sym = item['symbol'] as String?;
        final quoteType = (item['quoteType'] as String? ?? '').toUpperCase();
        if (sym != null &&
            sym.isNotEmpty &&
            (quoteType == 'EQUITY' || quoteType == 'ETF' || quoteType.isEmpty)) {
          return sym.toUpperCase();
        }
      }
      final firstSym = (quotes.first as Map<String, dynamic>)['symbol'] as String?;
      return firstSym?.toUpperCase();
    } on Exception {
      return null;
    }
  }

  /// Fetches live quote + daily OHLCV candles for [symbol] using the free
  /// multi-provider chain, falling back cleanly if a provider is unavailable.
  Future<StockQuote?> fetchQuote(
    String symbol, {
    StockQuote? existing,
    MarketApiConfig config = const MarketApiConfig(),
  }) async {
    final normalized = symbol.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    // 1. Primary zero-key OHLCV + quote via Yahoo Finance Chart API,
    //    running in parallel with Finnhub real-time overlay when key is configured.
    StockQuote? result;
    if (config.hasFinnhub && !normalized.contains('.')) {
      final parallel = await Future.wait<StockQuote?>(<Future<StockQuote?>>[
        _fetchFromYahoo(normalized, existing: existing),
        _fetchFinnhubOverlay(
          normalized,
          apiKey: config.finnhubApiKey.trim(),
          base: existing,
        ),
      ]);
      final yahoo = parallel[0];
      final fh = parallel[1];
      if (yahoo != null && fh != null) {
        result = yahoo.copyWith(
          priceMinor: fh.priceMinor,
          previousCloseMinor: fh.previousCloseMinor,
          providerName: 'Finnhub Live',
          freshness: DataFreshness.live,
          fetchedAtUtc: fh.fetchedAtUtc,
        );
      } else {
        result = fh ?? yahoo;
      }
    } else {
      result = await _fetchFromYahoo(normalized, existing: existing);
    }

    // 2. If Yahoo failed and user configured a free Twelve Data key, query it.
    if (result == null && config.hasTwelveData) {
      result = await _fetchFromTwelveData(
        normalized,
        apiKey: config.twelveDataApiKey.trim(),
        existing: existing,
      );
    }

    // 3. Final zero-key fallback: Stooq daily CSV (capped at 3s timeout).
    result ??= await _fetchFromStooq(normalized, existing: existing);

    return result;
  }

  /// Fetches today's intraday 5-minute OHLCV candles from Yahoo Finance (`range=1d&interval=5m`)
  /// so the `1D` chart shows real intraday price action throughout the trading session.
  Future<List<PriceCandle>> fetchIntradayCandles(String symbol) async {
    final normalized = symbol.trim().toUpperCase();
    if (normalized.isEmpty) return const <PriceCandle>[];
    final encoded = Uri.encodeComponent(normalized);
    const hosts = <String>[
      'query1.finance.yahoo.com',
      'query2.finance.yahoo.com',
    ];
    try {
      http.Response? resp;
      for (final host in hosts) {
        final uri = Uri.parse(
          'https://$host/v8/finance/chart/$encoded?interval=5m&range=1d',
        );
        final candidate =
            await _http.get(uri, headers: _headers).timeout(_timeout);
        if (candidate.statusCode == 200) {
          resp = candidate;
          break;
        }
      }
      if (resp == null || resp.statusCode != 200) return const <PriceCandle>[];
      final root = jsonDecode(resp.body) as Map<String, dynamic>;
      final chart = root['chart'] as Map<String, dynamic>?;
      final results = chart?['result'] as List<dynamic>?;
      if (results == null || results.isEmpty) return const <PriceCandle>[];
      final first = results.first as Map<String, dynamic>;
      final meta = first['meta'] as Map<String, dynamic>? ?? const {};
      final timestamps =
          (first['timestamp'] as List<dynamic>? ?? const []).cast<num>();
      final indicators =
          first['indicators'] as Map<String, dynamic>? ?? const {};
      final quotesList = indicators['quote'] as List<dynamic>? ?? const [];
      final qObj = quotesList.isNotEmpty
          ? quotesList.first as Map<String, dynamic>
          : const <String, dynamic>{};

      final rawCurrency = meta['currency'] as String? ?? 'USD';
      final isPence =
          rawCurrency == 'GBp' || rawCurrency.toUpperCase() == 'GBX';
      final scale = isPence ? 0.01 : 1.0;

      final opens = (qObj['open'] as List<dynamic>? ?? const []);
      final highs = (qObj['high'] as List<dynamic>? ?? const []);
      final lows = (qObj['low'] as List<dynamic>? ?? const []);
      final closes = (qObj['close'] as List<dynamic>? ?? const []);
      final volumes = (qObj['volume'] as List<dynamic>? ?? const []);

      final candles = <PriceCandle>[];
      for (var i = 0; i < timestamps.length; i++) {
        final closeVal =
            i < closes.length ? (closes[i] as num?)?.toDouble() : null;
        if (closeVal == null || closeVal <= 0) continue;
        final openVal =
            (i < opens.length ? (opens[i] as num?)?.toDouble() : null) ??
                closeVal;
        final highVal =
            (i < highs.length ? (highs[i] as num?)?.toDouble() : null) ??
                closeVal;
        final lowVal =
            (i < lows.length ? (lows[i] as num?)?.toDouble() : null) ??
                closeVal;
        final volVal =
            (i < volumes.length ? (volumes[i] as num?)?.toInt() : null) ?? 0;
        candles.add(
          PriceCandle(
            dateUtc: DateTime.fromMillisecondsSinceEpoch(
              timestamps[i].toInt() * 1000,
              isUtc: true,
            ),
            openMinor: (openVal * scale * 100).round(),
            highMinor: (highVal * scale * 100).round(),
            lowMinor: (lowVal * scale * 100).round(),
            closeMinor: (closeVal * scale * 100).round(),
            volume: volVal,
          ),
        );
      }
      return candles;
    } on Exception {
      return const <PriceCandle>[];
    }
  }

  Future<StockQuote?> _fetchFromYahoo(
    String symbol, {
    StockQuote? existing,
  }) async {
    final encoded = Uri.encodeComponent(symbol);
    const hosts = <String>[
      'query1.finance.yahoo.com',
      'query2.finance.yahoo.com',
    ];
    try {
      http.Response? resp;
      for (final host in hosts) {
        final uri = Uri.parse(
          'https://$host/v8/finance/chart/$encoded?interval=1d&range=6mo',
        );
        final candidate =
            await _http.get(uri, headers: _headers).timeout(_timeout);
        if (candidate.statusCode == 200) {
          resp = candidate;
          break;
        }
      }
      if (resp == null || resp.statusCode != 200) return null;
      final root = jsonDecode(resp.body) as Map<String, dynamic>;
      final chart = root['chart'] as Map<String, dynamic>?;
      final results = chart?['result'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;
      final first = results.first as Map<String, dynamic>;
      final meta = first['meta'] as Map<String, dynamic>? ?? const {};
      final timestamps =
          (first['timestamp'] as List<dynamic>? ?? const []).cast<num>();
      final indicators = first['indicators'] as Map<String, dynamic>? ?? const {};
      final quotesList = indicators['quote'] as List<dynamic>? ?? const [];
      final qObj = quotesList.isNotEmpty
          ? quotesList.first as Map<String, dynamic>
          : const <String, dynamic>{};

      // London Stock Exchange quotes arrive in GBp/GBX (pence = 0.01 GBP).
      final rawCurrency = meta['currency'] as String? ?? 'USD';
      final isPence = rawCurrency == 'GBp' || rawCurrency.toUpperCase() == 'GBX';
      final scale = isPence ? 0.01 : 1.0;

      final opens = (qObj['open'] as List<dynamic>? ?? const []);
      final highs = (qObj['high'] as List<dynamic>? ?? const []);
      final lows = (qObj['low'] as List<dynamic>? ?? const []);
      final closes = (qObj['close'] as List<dynamic>? ?? const []);
      final volumes = (qObj['volume'] as List<dynamic>? ?? const []);

      final candles = <PriceCandle>[];
      for (var i = 0; i < timestamps.length; i++) {
        final closeVal = i < closes.length ? (closes[i] as num?)?.toDouble() : null;
        if (closeVal == null || closeVal <= 0) continue;
        final openVal =
            (i < opens.length ? (opens[i] as num?)?.toDouble() : null) ??
                closeVal;
        final highVal =
            (i < highs.length ? (highs[i] as num?)?.toDouble() : null) ??
                closeVal;
        final lowVal =
            (i < lows.length ? (lows[i] as num?)?.toDouble() : null) ?? closeVal;
        final volVal =
            (i < volumes.length ? (volumes[i] as num?)?.toInt() : null) ?? 0;
        candles.add(
          PriceCandle(
            dateUtc: DateTime.fromMillisecondsSinceEpoch(
              timestamps[i].toInt() * 1000,
              isUtc: true,
            ),
            openMinor: (openVal * scale * 100).round(),
            highMinor: (highVal * scale * 100).round(),
            lowMinor: (lowVal * scale * 100).round(),
            closeMinor: (closeVal * scale * 100).round(),
            volume: volVal,
          ),
        );
      }

      final rawMarketPrice = (meta['regularMarketPrice'] as num?)?.toDouble();
      final marketPrice = rawMarketPrice != null
          ? rawMarketPrice * scale
          : (candles.isNotEmpty ? candles.last.closeMajor : null);
      if (marketPrice == null || marketPrice <= 0) return null;

      // IMPORTANT: On `range=6mo` queries, Yahoo's `meta['chartPreviousClose']`
      // is the close BEFORE the 6-month window, NOT yesterday's close.
      // Prefer `meta['previousClose']` when present; otherwise use the prior
      // trading session's candle (`candles[candles.length - 2]`).
      final rawMetaPrevClose = (meta['previousClose'] as num?)?.toDouble();
      final rawChartPrevClose = (meta['chartPreviousClose'] as num?)?.toDouble();
      final prevClose = (rawMetaPrevClose != null && rawMetaPrevClose > 0)
          ? rawMetaPrevClose * scale
          : (candles.length >= 2
              ? candles[candles.length - 2].closeMajor
              : (rawChartPrevClose != null && rawChartPrevClose > 0
                  ? rawChartPrevClose * scale
                  : marketPrice));
      final raw52wHigh = (meta['fiftyTwoWeekHigh'] as num?)?.toDouble();
      final raw52wLow = (meta['fiftyTwoWeekLow'] as num?)?.toDouble();
      final regularPeriod =
          (meta['currentTradingPeriod'] as Map<String, dynamic>?)?['regular']
              as Map<String, dynamic>?;
      final regularStartSec = (regularPeriod?['start'] as num?)?.toInt();
      final regularEndSec = (regularPeriod?['end'] as num?)?.toInt();
      final regularSessionStartUtc =
          regularStartSec != null && regularStartSec > 0
              ? DateTime.fromMillisecondsSinceEpoch(
                  regularStartSec * 1000,
                  isUtc: true,
                )
              : null;
      final regularSessionEndUtc = regularEndSec != null && regularEndSec > 0
          ? DateTime.fromMillisecondsSinceEpoch(
              regularEndSec * 1000,
              isUtc: true,
            )
          : null;
      final currency = PortfolioCurrency.fromIso(rawCurrency);
      final exchange =
          meta['exchangeName'] as String? ?? existing?.exchange ?? 'MARKET';
      final longName =
          meta['longName'] as String? ?? meta['shortName'] as String? ?? existing?.name ?? symbol;

      final now = DateTime.now().toUtc();
      return StockQuote(
        symbol: symbol,
        name: longName,
        exchange: exchange,
        currency: currency,
        category: existing?.category ?? inferCategory(symbol),
        priceMinor: (marketPrice * 100).round(),
        previousCloseMinor: (prevClose * 100).round(),
        peRatio: existing?.peRatio ?? 22.0,
        dividendYieldPct: existing?.dividendYieldPct ?? 1.0,
        revenueGrowthPct: existing?.revenueGrowthPct ?? 10.0,
        history: candles.isNotEmpty ? candles : (existing?.history ?? const []),
        providerName: 'Yahoo Finance',
        freshness: DataFreshness.delayed15m,
        fetchedAtUtc: now,
        high52wMinor: raw52wHigh != null && raw52wHigh > 0
            ? (raw52wHigh * scale * 100).round()
            : existing?.high52wMinor,
        low52wMinor: raw52wLow != null && raw52wLow > 0
            ? (raw52wLow * scale * 100).round()
            : existing?.low52wMinor,
        regularSessionStartUtc: regularSessionStartUtc,
        regularSessionEndUtc: regularSessionEndUtc,
      );
    } on Exception {
      return null;
    }
  }

  Future<StockQuote?> _fetchFinnhubOverlay(
    String symbol, {
    required String apiKey,
    StockQuote? base,
  }) async {
    final uri = Uri.parse(
      'https://finnhub.io/api/v1/quote?symbol=${Uri.encodeComponent(symbol)}&token=${Uri.encodeComponent(apiKey)}',
    );
    try {
      final resp = await _http.get(uri, headers: _headers).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final current = (body['c'] as num?)?.toDouble();
      final prevClose = (body['pc'] as num?)?.toDouble();
      if (current == null || current <= 0) return null;
      final now = DateTime.now().toUtc();
      if (base != null) {
        return base.copyWith(
          priceMinor: (current * 100).round(),
          previousCloseMinor: prevClose != null && prevClose > 0
              ? (prevClose * 100).round()
              : base.previousCloseMinor,
          providerName: 'Finnhub Live',
          freshness: DataFreshness.live,
          fetchedAtUtc: now,
        );
      }
      return StockQuote(
        symbol: symbol,
        name: symbol,
        exchange: 'US',
        currency: PortfolioCurrency.usd,
        category: inferCategory(symbol),
        priceMinor: (current * 100).round(),
        previousCloseMinor:
            ((prevClose != null && prevClose > 0 ? prevClose : current) * 100)
                .round(),
        peRatio: 22.0,
        dividendYieldPct: 1.0,
        revenueGrowthPct: 10.0,
        history: const <PriceCandle>[],
        providerName: 'Finnhub Live',
        freshness: DataFreshness.live,
        fetchedAtUtc: now,
      );
    } on Exception {
      return null;
    }
  }

  Future<StockQuote?> _fetchFromTwelveData(
    String symbol, {
    required String apiKey,
    StockQuote? existing,
  }) async {
    final uri = Uri.parse(
      'https://api.twelvedata.com/time_series?symbol=${Uri.encodeComponent(symbol)}&interval=1day&outputsize=90&apikey=${Uri.encodeComponent(apiKey)}',
    );
    try {
      final resp = await _http.get(uri, headers: _headers).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      final values = body['values'] as List<dynamic>?;
      if (values == null || values.isEmpty) return null;
      final candles = <PriceCandle>[];
      for (final raw in values.reversed) {
        final row = raw as Map<String, dynamic>;
        final close = double.tryParse(row['close'] as String? ?? '');
        if (close == null || close <= 0) continue;
        final open = double.tryParse(row['open'] as String? ?? '') ?? close;
        final high = double.tryParse(row['high'] as String? ?? '') ?? close;
        final low = double.tryParse(row['low'] as String? ?? '') ?? close;
        final vol = int.tryParse(row['volume'] as String? ?? '') ?? 0;
        final dt = DateTime.tryParse(row['datetime'] as String? ?? '') ??
            DateTime.now().toUtc();
        candles.add(
          PriceCandle(
            dateUtc: dt,
            openMinor: (open * 100).round(),
            highMinor: (high * 100).round(),
            lowMinor: (low * 100).round(),
            closeMinor: (close * 100).round(),
            volume: vol,
          ),
        );
      }
      if (candles.isEmpty) return null;
      final meta = body['meta'] as Map<String, dynamic>? ?? const {};
      final currency =
          PortfolioCurrency.fromIso(meta['currency'] as String? ?? 'USD');
      final latest = candles.last;
      final prev =
          candles.length >= 2 ? candles[candles.length - 2] : candles.last;
      return StockQuote(
        symbol: symbol,
        name: existing?.name ?? symbol,
        exchange: meta['exchange'] as String? ?? existing?.exchange ?? 'GLOBAL',
        currency: currency,
        category: existing?.category ?? inferCategory(symbol),
        priceMinor: latest.closeMinor,
        previousCloseMinor: prev.closeMinor,
        peRatio: existing?.peRatio ?? 22.0,
        dividendYieldPct: existing?.dividendYieldPct ?? 1.0,
        revenueGrowthPct: existing?.revenueGrowthPct ?? 10.0,
        history: candles,
        providerName: 'Twelve Data',
        freshness: DataFreshness.delayed15m,
        fetchedAtUtc: DateTime.now().toUtc(),
      );
    } on Exception {
      return null;
    }
  }

  Future<StockQuote?> _fetchFromStooq(
    String symbol, {
    StockQuote? existing,
  }) async {
    final stooqSym = symbol.contains('.')
        ? symbol.toLowerCase()
        : '${symbol.toLowerCase()}.us';
    final uri = Uri.parse('https://stooq.com/q/d/l/?s=$stooqSym&i=d');
    try {
      final resp = await _http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode != 200) return null;
      final lines = resp.body.trim().split('\n');
      if (lines.length < 3) return null;
      final candles = <PriceCandle>[];
      final startIdx = lines.length > 91 ? lines.length - 90 : 1;
      for (var i = startIdx; i < lines.length; i++) {
        final parts = lines[i].split(',');
        if (parts.length < 5) continue;
        final close = double.tryParse(parts[4]);
        if (close == null || close <= 0) continue;
        final open = double.tryParse(parts[1]) ?? close;
        final high = double.tryParse(parts[2]) ?? close;
        final low = double.tryParse(parts[3]) ?? close;
        final vol = parts.length > 5 ? (int.tryParse(parts[5]) ?? 0) : 0;
        final dt = DateTime.tryParse(parts[0]) ?? DateTime.now().toUtc();
        candles.add(
          PriceCandle(
            dateUtc: dt,
            openMinor: (open * 100).round(),
            highMinor: (high * 100).round(),
            lowMinor: (low * 100).round(),
            closeMinor: (close * 100).round(),
            volume: vol,
          ),
        );
      }
      if (candles.isEmpty) return null;
      final latest = candles.last;
      final prev =
          candles.length >= 2 ? candles[candles.length - 2] : candles.last;
      return StockQuote(
        symbol: symbol,
        name: existing?.name ?? symbol,
        exchange: existing?.exchange ?? 'STOOQ',
        currency: existing?.currency ?? PortfolioCurrency.usd,
        category: existing?.category ?? inferCategory(symbol),
        priceMinor: latest.closeMinor,
        previousCloseMinor: prev.closeMinor,
        peRatio: existing?.peRatio ?? 22.0,
        dividendYieldPct: existing?.dividendYieldPct ?? 1.0,
        revenueGrowthPct: existing?.revenueGrowthPct ?? 10.0,
        history: candles,
        providerName: 'Stooq EOD',
        freshness: DataFreshness.endOfDay,
        fetchedAtUtc: DateTime.now().toUtc(),
      );
    } on Exception {
      return null;
    }
  }
}
