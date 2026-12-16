import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/market_intelligence.dart';
import 'live_market_client.dart';
import 'multi_source_news_fetcher.dart';

/// Fetches free, relevant external intelligence feeds for Stokko's evaluation engine:
/// 1. FRED (Federal Reserve Bank of St. Louis) CSV — VIX, 10Y Treasury, 10Y-2Y curve (zero key)
/// 2. SEC EDGAR XBRL CompanyFacts API — audited Revenue growth, Net Margin, EPS (zero key)
/// 3. Multi-Source News & Filings — Seeking Alpha, Yahoo Search JSON & RSS, Google News 14d,
///    Børsen, DR Erhverv, Cision DK, SEC EDGAR 8-K/10-Q/10-K, and optional Finnhub News
/// 4. Optional Finnhub Analyst Consensus — Wall Street Buy/Hold/Sell ratings (free 60 req/min key)
class MarketIntelligenceClient {
  MarketIntelligenceClient({
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 7),
  })  : _http = httpClient ?? http.Client(),
        _timeout = timeout {
    _newsFetcher = MultiSourceNewsFetcher(
      httpClient: _http,
      timeout: _timeout,
    );
  }

  final http.Client _http;
  final Duration _timeout;
  late final MultiSourceNewsFetcher _newsFetcher;

  /// SEC EDGAR requires an honest contact User-Agent header (zero API key).
  static const Map<String, String> _secHeaders = <String, String>{
    'User-Agent': 'StokkoApp/1.0 (support@stokko.app)',
    'Accept': 'application/json',
  };

  static const Map<String, String> _generalHeaders = <String, String>{
    'User-Agent': 'Stokko/1.0 (+https://stokko.app)',
    'Accept': 'application/xml,text/csv,application/json,*/*',
  };

  /// Built-in 10-digit SEC CIK mapping for major US & ADR-listed global stocks (instant zero-lookup).
  static const Map<String, String> knownSecCiks = <String, String>{
    'AAPL': '0000320193',
    'MSFT': '0000789019',
    'NVDA': '0001045810',
    'GOOGL': '0001652044',
    'AMZN': '0001018724',
    'META': '0001326801',
    'TSLA': '0001318605',
    'TSM': '0001046179',
    'TM': '0001094517',
    'SONY': '0000313838',
    'NOVO-B.CO': '0000353278',
    'ASML.AS': '0000937966',
    'SAP.DE': '0001000184',
    'AZN.L': '0000901832',
    'SHEL.L': '0001306965',
    'EQNR.OL': '0001140625',
  };

  Map<String, String>? _dynamicCikCache;

  /// Resolves any US or ADR-mapped ticker to its 10-digit SEC CIK using SEC's free
  /// public company_tickers.json directory (zero API key, cached in memory).
  Future<String?> resolveSecCik(String symbol) async {
    final upper = symbol.trim().toUpperCase();
    if (knownSecCiks.containsKey(upper)) return knownSecCiks[upper];
    if (upper.contains('.')) return null;
    if (_dynamicCikCache == null) {
      final uri = Uri.parse('https://www.sec.gov/files/company_tickers.json');
      try {
        final resp =
            await _http.get(uri, headers: _secHeaders).timeout(_timeout);
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
          final map = <String, String>{};
          for (final entry in decoded.values) {
            if (entry is! Map<String, dynamic>) continue;
            final ticker = (entry['ticker'] as String?)?.toUpperCase();
            final cikNum = (entry['cik_str'] as num?)?.toInt();
            if (ticker != null && cikNum != null) {
              map[ticker] = cikNum.toString().padLeft(10, '0');
            }
          }
          _dynamicCikCache = map;
        }
      } on Exception {
        // Non-fatal: continue without dynamic CIK cache.
      }
    }
    return _dynamicCikCache?[upper];
  }

  /// Fetches live macro indicators (VIX, 10Y yield, 10Y-2Y spread) from FRED CSV,
  /// with instant automatic fallback to live CBOE ^VIX & US 10Y ^TNX via Yahoo Finance.
  Future<MacroContext?> fetchFredMacroContext() async {
    try {
      final results = await Future.wait<double?>(<Future<double?>>[
        _fetchLatestFredSeries('VIXCLS'),
        _fetchLatestFredSeries('DGS10'),
        _fetchLatestFredSeries('T10Y2Y'),
      ]);
      var vix = results[0];
      var dgs10 = results[1];
      final spread = results[2];
      var source = 'FRED (St. Louis Fed)';

      if (vix == null && dgs10 == null) {
        final yahooMacro = await Future.wait<double?>(<Future<double?>>[
          _fetchYahooIndexPrice('^VIX'),
          _fetchYahooIndexPrice('^TNX'),
        ]);
        vix = yahooMacro[0];
        // Yahoo ^TNX is quoted as 10x yield or direct yield depending on feed.
        final rawTnx = yahooMacro[1];
        dgs10 = rawTnx != null ? (rawTnx > 20 ? rawTnx / 10.0 : rawTnx) : null;
        if (vix != null || dgs10 != null) {
          source = 'CBOE / US Treasury (Yahoo)';
        }
      }

      if (vix == null && dgs10 == null && spread == null) return null;
      return MacroContext(
        vixLevel: vix ?? MacroContext.fallback.vixLevel,
        treasury10yPct: dgs10 ?? MacroContext.fallback.treasury10yPct,
        yieldSpread10y2yPct: spread ?? MacroContext.fallback.yieldSpread10y2yPct,
        source: source,
        updatedAtUtc: DateTime.now().toUtc(),
      );
    } on Exception {
      return null;
    }
  }

  Future<double?> _fetchYahooIndexPrice(String symbol) async {
    final uri = Uri.parse(
      'https://query1.finance.yahoo.com/v8/finance/chart/${Uri.encodeComponent(symbol)}?interval=1d&range=5d',
    );
    try {
      final resp = await _http.get(
        uri,
        headers: const <String, String>{
          'User-Agent': 'Mozilla/5.0 (compatible; Stokko/1.0)',
          'Accept': 'application/json',
        },
      ).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final root = jsonDecode(resp.body) as Map<String, dynamic>;
      final chart = root['chart'] as Map<String, dynamic>?;
      final results = chart?['result'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;
      final meta = (results.first as Map<String, dynamic>)['meta']
          as Map<String, dynamic>?;
      return (meta?['regularMarketPrice'] as num?)?.toDouble();
    } on Exception {
      return null;
    }
  }

  Future<double?> _fetchLatestFredSeries(String seriesId) async {
    final uri = Uri.parse(
      'https://fred.stlouisfed.org/graph/fredgraph.csv?id=$seriesId',
    );
    try {
      final resp =
          await _http.get(uri, headers: _generalHeaders).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final lines = resp.body.trim().split('\n');
      for (var i = lines.length - 1; i >= 1; i--) {
        final parts = lines[i].split(',');
        if (parts.length < 2) continue;
        final rawVal = parts[1].trim();
        if (rawVal.isEmpty || rawVal == '.') continue;
        final parsed = double.tryParse(rawVal);
        if (parsed != null) return parsed;
      }
      return null;
    } on Exception {
      return null;
    }
  }

  /// Fetches audited financial fundamentals from SEC EDGAR XBRL CompanyFacts
  /// (zero API key) and optionally overlays Finnhub analyst Buy consensus.
  Future<CompanyFundamentals?> fetchFundamentals(
    String symbol, {
    MarketApiConfig config = const MarketApiConfig(),
  }) async {
    final upper = symbol.trim().toUpperCase();
    double? revGrowth;
    double? netMargin;
    double? netMarginChangeYoy;
    double? fcfMargin;
    double? roicProxy;
    double? eps;
    double? analystBuyPct;
    final sources = <String>[];

    final cik = await resolveSecCik(upper);
    if (cik != null) {
      final sec = await _fetchSecEdgarFacts(upper, cik);
      if (sec != null) {
        revGrowth = sec.revenueGrowthYoyPct;
        netMargin = sec.netMarginPct;
        netMarginChangeYoy = sec.netMarginChangeYoyPct;
        fcfMargin = sec.fcfMarginPct;
        roicProxy = sec.roicProxyPct;
        eps = sec.epsTrailing;
        sources.add('SEC EDGAR XBRL');
      }
    }

    if (config.hasFinnhub && !upper.contains('.')) {
      final buyPct = await _fetchFinnhubAnalystBuyPct(
        upper,
        config.finnhubApiKey.trim(),
      );
      if (buyPct != null) {
        analystBuyPct = buyPct;
        sources.add('Finnhub Consensus');
      }
    }

    if (sources.isEmpty) return null;
    return CompanyFundamentals(
      symbol: upper,
      revenueGrowthYoyPct: revGrowth,
      netMarginPct: netMargin,
      netMarginChangeYoyPct: netMarginChangeYoy,
      fcfMarginPct: fcfMargin,
      roicProxyPct: roicProxy,
      epsTrailing: eps,
      analystBuyPct: analystBuyPct,
      source: sources.join(' + '),
      updatedAtUtc: DateTime.now().toUtc(),
    );
  }

  Future<CompanyFundamentals?> _fetchSecEdgarFacts(
    String symbol,
    String cik10,
  ) async {
    final uri = Uri.parse(
      'https://data.sec.gov/api/xbrl/companyfacts/CIK$cik10.json',
    );
    try {
      final resp = await _http.get(uri, headers: _secHeaders).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final root = jsonDecode(resp.body) as Map<String, dynamic>;
      final facts = root['facts'] as Map<String, dynamic>?;
      final usGaap = facts?['us-gaap'] as Map<String, dynamic>?;
      if (usGaap == null) return null;

      final revenues = _extractAnnualSeries(
        usGaap,
        const <String>[
          'RevenueFromContractWithCustomerExcludingAssessedTax',
          'Revenues',
          'SalesRevenueNet',
        ],
        'USD',
      );
      final netIncomes = _extractAnnualSeries(
        usGaap,
        const <String>['NetIncomeLoss'],
        'USD',
      );
      final epsSeries = _extractAnnualSeries(
        usGaap,
        const <String>['EarningsPerShareDiluted'],
        'USD/shares',
      );
      final ocfSeries = _extractAnnualSeries(
        usGaap,
        const <String>['NetCashProvidedByUsedInOperatingActivities'],
        'USD',
      );
      final capexSeries = _extractAnnualSeries(
        usGaap,
        const <String>[
          'PaymentsToAcquirePropertyPlantAndEquipment',
          'PaymentsToAcquireProductiveAssets',
        ],
        'USD',
      );
      final ebitSeries = _extractAnnualSeries(
        usGaap,
        const <String>['OperatingIncomeLoss'],
        'USD',
      );
      final equitySeries = _extractAnnualSeries(
        usGaap,
        const <String>[
          'StockholdersEquity',
          'StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest',
        ],
        'USD',
      );
      final debtSeries = _extractAnnualSeries(
        usGaap,
        const <String>[
          'LongTermDebtNoncurrent',
          'LongTermDebt',
        ],
        'USD',
      );

      double? revGrowth;
      if (revenues.length >= 2) {
        final prev = revenues[revenues.length - 2];
        final curr = revenues.last;
        if (prev > 0) {
          revGrowth = ((curr - prev) / prev) * 100.0;
        }
      }

      double? netMargin;
      double? netMarginChangeYoy;
      if (revenues.isNotEmpty && netIncomes.isNotEmpty && revenues.last > 0) {
        netMargin = (netIncomes.last / revenues.last) * 100.0;
        if (revenues.length >= 2 &&
            netIncomes.length >= 2 &&
            revenues[revenues.length - 2] > 0) {
          final prevMargin =
              (netIncomes[netIncomes.length - 2] / revenues[revenues.length - 2]) *
                  100.0;
          netMarginChangeYoy = netMargin - prevMargin;
        }
      }

      double? fcfMargin;
      if (revenues.isNotEmpty &&
          revenues.last > 0 &&
          ocfSeries.isNotEmpty &&
          capexSeries.isNotEmpty) {
        final fcf = ocfSeries.last - capexSeries.last.abs();
        fcfMargin = ((fcf / revenues.last) * 100.0).clamp(-100.0, 100.0);
      }

      double? roicProxy;
      final profitNum = ebitSeries.isNotEmpty
          ? ebitSeries.last
          : (netIncomes.isNotEmpty ? netIncomes.last : null);
      if (profitNum != null && equitySeries.isNotEmpty) {
        final debt = debtSeries.isNotEmpty ? debtSeries.last.abs() : 0.0;
        final investedCapital = equitySeries.last + debt;
        if (investedCapital > 0) {
          roicProxy =
              ((profitNum / investedCapital) * 100.0).clamp(-100.0, 150.0);
        }
      }

      final latestEps = epsSeries.isNotEmpty ? epsSeries.last : null;
      if (revGrowth == null && netMargin == null && latestEps == null) {
        return null;
      }

      return CompanyFundamentals(
        symbol: symbol,
        revenueGrowthYoyPct: revGrowth != null
            ? double.parse(revGrowth.toStringAsFixed(1))
            : null,
        netMarginPct: netMargin != null
            ? double.parse(netMargin.toStringAsFixed(1))
            : null,
        netMarginChangeYoyPct: netMarginChangeYoy != null
            ? double.parse(netMarginChangeYoy.toStringAsFixed(1))
            : null,
        fcfMarginPct: fcfMargin != null
            ? double.parse(fcfMargin.toStringAsFixed(1))
            : null,
        roicProxyPct: roicProxy != null
            ? double.parse(roicProxy.toStringAsFixed(1))
            : null,
        epsTrailing: latestEps != null
            ? double.parse(latestEps.toStringAsFixed(2))
            : null,
        analystBuyPct: null,
        source: 'SEC EDGAR XBRL',
        updatedAtUtc: DateTime.now().toUtc(),
      );
    } on Exception {
      return null;
    }
  }

  List<double> _extractAnnualSeries(
    Map<String, dynamic> usGaap,
    List<String> tagCandidates,
    String unitKey,
  ) {
    for (final tag in tagCandidates) {
      final concept = usGaap[tag] as Map<String, dynamic>?;
      final units = concept?['units'] as Map<String, dynamic>?;
      final rawList = units?[unitKey] as List<dynamic>?;
      if (rawList == null || rawList.isEmpty) continue;

      final byYear = <int, double>{};
      for (final item in rawList) {
        if (item is! Map<String, dynamic>) continue;
        final form = item['form'] as String? ?? '';
        final fp = item['fp'] as String? ?? '';
        if (form != '10-K' && fp != 'FY') continue;
        final fy = (item['fy'] as num?)?.toInt();
        final val = (item['val'] as num?)?.toDouble();
        if (fy != null && val != null) {
          byYear[fy] = val;
        }
      }
      if (byYear.isNotEmpty) {
        final years = byYear.keys.toList()..sort();
        return years.map((y) => byYear[y]!).toList(growable: false);
      }
    }
    return const <double>[];
  }

  Future<double?> _fetchFinnhubAnalystBuyPct(
    String symbol,
    String apiKey,
  ) async {
    final uri = Uri.parse(
      'https://finnhub.io/api/v1/stock/recommendation?symbol=${Uri.encodeComponent(symbol)}&token=${Uri.encodeComponent(apiKey)}',
    );
    try {
      final resp =
          await _http.get(uri, headers: _generalHeaders).timeout(_timeout);
      if (resp.statusCode != 200) return null;
      final list = jsonDecode(resp.body) as List<dynamic>;
      if (list.isEmpty) return null;
      final latest = list.first as Map<String, dynamic>;
      final strongBuy = (latest['strongBuy'] as num?)?.toInt() ?? 0;
      final buy = (latest['buy'] as num?)?.toInt() ?? 0;
      final hold = (latest['hold'] as num?)?.toInt() ?? 0;
      final sell = (latest['sell'] as num?)?.toInt() ?? 0;
      final strongSell = (latest['strongSell'] as num?)?.toInt() ?? 0;
      final total = strongBuy + buy + hold + sell + strongSell;
      if (total <= 0) return null;
      return double.parse((((strongBuy + buy) / total) * 100.0).toStringAsFixed(1));
    } on Exception {
      return null;
    }
  }

  /// Fetches live financial news & regulatory headlines across multiple external
  /// sources in parallel (Seeking Alpha, Yahoo Search JSON & RSS, Google News 14d,
  /// Børsen, DR Erhverv, Cision DK, SEC EDGAR 8-K/10-Q/10-K, and optional Finnhub),
  /// filters out competitor/SEO noise, deduplicates syndicated stories, and scores deterministically.
  Future<NewsSentimentSummary?> fetchNewsSentiment(
    String symbol, {
    required String companyName,
    MarketApiConfig config = const MarketApiConfig(),
    DateTime? nowUtc,
  }) async {
    final upper = symbol.trim().toUpperCase();
    final secCik = knownSecCiks[upper] ?? _dynamicCikCache?[upper];
    return _newsFetcher.fetchAggregatedNews(
      upper,
      companyName: companyName,
      config: config,
      secCik10: secCik,
      nowUtc: nowUtc,
    );
  }

  /// Pure-Dart lightweight RSS `<item>` extractor (delegates to [MultiSourceNewsFetcher]).
  static List<NewsHeadline> parseRssXmlHeadlines(
    String xml, {
    required String defaultPublisher,
    int limit = 6,
  }) {
    return MultiSourceNewsFetcher.parseRssXmlHeadlines(
      xml,
      defaultPublisher: defaultPublisher,
      limit: limit,
    );
  }
}
