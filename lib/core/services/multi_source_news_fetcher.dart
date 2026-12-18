import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/market_intelligence.dart';
import 'live_market_client.dart';

/// Multi-source financial news & regulatory filing aggregator (100% free tiers).
///
/// Queries multiple independent channels in parallel, parses real publication
/// timestamps, filters out competitor/SEO noise, and deduplicates syndicated
/// headlines across sources:
/// 1. Seeking Alpha Ticker Combined RSS (US tickers + international ADRs, zero key)
/// 2. Yahoo Finance Search News JSON (multi-publisher WSJ/Reuters/Bloomberg, zero key)
/// 3. Yahoo Finance Ticker RSS (with `<pubDate>` & `<description>`, zero key)
/// 4. Google News Financial Search RSS (`when:14d` fresh multi-publisher, zero key)
/// 5. Danish & Nordic Business RSS (Børsen, DR Erhverv, Cision DK — 5m cached, zero key)
/// 6. SEC EDGAR Submissions API (`8-K` material items, `10-Q`/`10-K`/`6-K`, zero key)
/// 7. Broad Macro Feeds for ETFs (CNBC Top News, MarketWatch — 5m cached, zero key)
/// 8. Optional Finnhub Company News API (when user configures free Finnhub key)
class MultiSourceNewsFetcher {
  MultiSourceNewsFetcher({
    required http.Client httpClient,
    required Duration timeout,
  })  : _http = httpClient,
        _timeout = timeout;

  final http.Client _http;
  final Duration _timeout;

  static const Map<String, String> _generalHeaders = <String, String>{
    'User-Agent': 'Mozilla/5.0 (compatible; Stokko/1.0; +https://stokko.app)',
    'Accept': 'application/rss+xml,application/xml,application/json,*/*',
  };

  static const Map<String, String> _secHeaders = <String, String>{
    'User-Agent': 'StokkoApp/1.0 (support@stokko.app)',
    'Accept': 'application/json',
  };

  /// Maps international tickers to US ADR / Seeking Alpha ticker symbols.
  static const Map<String, String> adrTickerAliases = <String, String>{
    'NOVO-B.CO': 'NVO',
    'GMAB.CO': 'GMAB',
    'EQNR.OL': 'EQNR',
    'ASML.AS': 'ASML',
    'SAP.DE': 'SAP',
    'AZN.L': 'AZN',
    'SHEL.L': 'SHEL',
    'ERIC-B.ST': 'ERIC',
    'NOKIA.HE': 'NOK',
    'BP.L': 'BP',
    'ULVR.L': 'UL',
    'SAN.PA': 'SNY',
  };

  /// SEC 8-K item codes mapped to plain-language regulatory event headlines.
  static const Map<String, String> _sec8kItemLabels = <String, String>{
    '1.01': 'Entry into material definitive agreement',
    '1.02': 'Termination of material agreement',
    '2.01': 'Completion of acquisition or asset disposition',
    '2.02': 'Results of operations & earnings release filed',
    '2.05': 'Restructuring or exit activities warning',
    '2.06': 'Material impairment charge warning',
    '3.01': 'Delisting or exchange listing notice',
    '4.02': 'Accounting non-reliance / restatement warning',
    '5.02': 'Executive officer or board director change',
    '7.01': 'Regulation FD investor disclosure',
    '8.01': 'Material corporate event disclosure',
  };

  final Map<String, ({DateTime fetchedAtUtc, List<NewsHeadline> items})>
      _broadFeedCache =
      <String, ({DateTime fetchedAtUtc, List<NewsHeadline> items})>{};

  static const Duration _broadCacheTtl = Duration(minutes: 5);

  /// Fetches, filters, deduplicates, and scores headlines from all relevant
  /// external news & regulatory sources in parallel.
  Future<NewsSentimentSummary?> fetchAggregatedNews(
    String symbol, {
    required String companyName,
    MarketApiConfig config = const MarketApiConfig(),
    String? secCik10,
    DateTime? nowUtc,
  }) async {
    final upper = symbol.trim().toUpperCase();
    final refNow = nowUtc ?? DateTime.now().toUtc();
    final isDanishOrNordic = upper.endsWith('.CO') ||
        upper.endsWith('.ST') ||
        upper.endsWith('.OL') ||
        upper.endsWith('.HE');
    final isEtf =
        upper == 'SPY' || upper == 'QQQ' || upper.startsWith('VWCE');
    final aliases = NewsRelevanceFilter.buildTargetAliases(upper, companyName);
    final saTicker = _resolveSeekingAlphaTicker(upper);

    final tasks = <Future<({String provider, List<NewsHeadline> items})>>[
      _fetchYahooTickerRss(upper, refNow),
      _fetchYahooSearchNewsJson(upper, companyName, refNow),
      _fetchGoogleFinancialSearchRss(upper, companyName, refNow),
      if (saTicker != null) _fetchSeekingAlphaRss(saTicker, refNow),
      if (isDanishOrNordic) ...<Future<({String provider, List<NewsHeadline> items})>>[
        _fetchFilteredBroadRss(
          url: 'https://borsen.dk/rss',
          provider: 'Børsen',
          aliases: aliases,
          refNow: refNow,
        ),
        _fetchFilteredBroadRss(
          url: 'https://www.dr.dk/nyheder/service/feeds/penge',
          provider: 'DR Erhverv',
          aliases: aliases,
          refNow: refNow,
        ),
        _fetchFilteredBroadRss(
          url: 'https://news.cision.com/dk/ListItems?format=rss',
          provider: 'Cision DK',
          aliases: aliases,
          refNow: refNow,
        ),
      ],
      if (isEtf) ...<Future<({String provider, List<NewsHeadline> items})>>[
        _fetchBroadMacroRss(
          url:
              'https://search.cnbc.com/rs/search/combinedcms/view.xml?partnerId=wrss01&id=10000664',
          provider: 'CNBC Finance',
          refNow: refNow,
        ),
        _fetchBroadMacroRss(
          url: 'https://feeds.content.dowjones.io/public/rss/mw_topstories',
          provider: 'MarketWatch',
          refNow: refNow,
        ),
      ],
      if (secCik10 != null) _fetchSecRecentFilings(upper, secCik10, refNow),
      if (config.hasFinnhub && (!upper.contains('.') || adrTickerAliases.containsKey(upper)))
        _fetchFinnhubCompanyNews(
          adrTickerAliases[upper] ?? upper,
          config.finnhubApiKey.trim(),
          refNow,
        ),
    ];

    final results = await Future.wait(tasks);
    final rawCandidates = <NewsHeadline>[];
    final contributingProviders = <String>[];

    for (final res in results) {
      if (res.items.isEmpty) continue;
      // Check whether at least one item from this feed survives noise filtering.
      final relevantFromFeed = NewsRelevanceFilter.filterDeduplicateAndRank(
        res.items,
        symbol: upper,
        companyName: companyName,
        nowUtc: refNow,
        limit: 6,
      );
      if (relevantFromFeed.isNotEmpty) {
        if (!contributingProviders.contains(res.provider)) {
          contributingProviders.add(res.provider);
        }
        rawCandidates.addAll(relevantFromFeed);
      }
    }

    final merged = NewsRelevanceFilter.filterDeduplicateAndRank(
      rawCandidates,
      symbol: upper,
      companyName: companyName,
      nowUtc: refNow,
      limit: 8,
    );
    if (merged.isEmpty) return null;

    final sourceLabel = _formatSourceLabel(contributingProviders);
    return NewsSentimentAnalyzer.summarize(
      symbol: upper,
      headlines: merged,
      source: sourceLabel,
      updatedAtUtc: refNow,
      sourceProviders: contributingProviders,
    );
  }

  static String? _resolveSeekingAlphaTicker(String upperSymbol) {
    if (adrTickerAliases.containsKey(upperSymbol)) {
      return adrTickerAliases[upperSymbol];
    }
    if (!upperSymbol.contains('.')) return upperSymbol;
    return null;
  }

  static String _formatSourceLabel(List<String> providers) {
    if (providers.isEmpty) return 'Multi-Source RSS';
    if (providers.length <= 3) return providers.join(' + ');
    return '${providers.take(3).join(' + ')} (+${providers.length - 3})';
  }

  Future<({String provider, List<NewsHeadline> items})> _fetchYahooTickerRss(
    String upperSymbol,
    DateTime refNow,
  ) async {
    final uri = Uri.parse(
      'https://feeds.finance.yahoo.com/rss/2.0/headline?s=${Uri.encodeComponent(upperSymbol)}&region=US&lang=en-US',
    );
    final items = await _getRssItems(
      uri,
      defaultPublisher: 'Yahoo Finance',
      feedProvider: 'Yahoo Finance RSS',
      refNow: refNow,
      limit: 10,
    );
    return (provider: 'Yahoo Finance RSS', items: items);
  }

  Future<({String provider, List<NewsHeadline> items})> _fetchSeekingAlphaRss(
    String saTicker,
    DateTime refNow,
  ) async {
    final uri = Uri.parse(
      'https://seekingalpha.com/api/sa/combined/${Uri.encodeComponent(saTicker)}.xml',
    );
    final items = await _getRssItems(
      uri,
      defaultPublisher: 'Seeking Alpha',
      feedProvider: 'Seeking Alpha',
      refNow: refNow,
      limit: 10,
    );
    return (provider: 'Seeking Alpha', items: items);
  }

  Future<({String provider, List<NewsHeadline> items})>
      _fetchGoogleFinancialSearchRss(
    String upperSymbol,
    String companyName,
    DateTime refNow,
  ) async {
    final cleanName = _coreCompanyQueryName(companyName, upperSymbol);
    final rawQuery = upperSymbol.contains('.')
        ? '"$cleanName" (stock OR shares OR earnings OR guidance OR analyst) when:14d'
        : '"$cleanName" OR $upperSymbol (stock OR earnings OR analyst) when:14d';
    final uri = Uri.parse(
      'https://news.google.com/rss/search?q=${Uri.encodeComponent(rawQuery)}&hl=en-US&gl=US&ceid=US:en',
    );
    final items = await _getRssItems(
      uri,
      defaultPublisher: 'Google News',
      feedProvider: 'Google News',
      refNow: refNow,
      limit: 10,
    );
    return (provider: 'Google News', items: items);
  }

  Future<({String provider, List<NewsHeadline> items})>
      _fetchYahooSearchNewsJson(
    String upperSymbol,
    String companyName,
    DateTime refNow,
  ) async {
    final query = upperSymbol.contains('.')
        ? _coreCompanyQueryName(companyName, upperSymbol)
        : upperSymbol;
    final uri = Uri.parse(
      'https://query1.finance.yahoo.com/v1/finance/search?q=${Uri.encodeComponent(query)}&quotesCount=0&newsCount=8',
    );
    try {
      final resp =
          await _http.get(uri, headers: _generalHeaders).timeout(_timeout);
      if (resp.statusCode != 200) {
        return (provider: 'Yahoo News Search', items: const <NewsHeadline>[]);
      }
      final body = utf8.decode(resp.bodyBytes, allowMalformed: true).trimLeft();
      if (!body.startsWith('{')) {
        return (provider: 'Yahoo News Search', items: const <NewsHeadline>[]);
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return (provider: 'Yahoo News Search', items: const <NewsHeadline>[]);
      }
      final newsList = decoded['news'] as List<dynamic>?;
      if (newsList == null || newsList.isEmpty) {
        return (provider: 'Yahoo News Search', items: const <NewsHeadline>[]);
      }
      final targetTickers = <String>{
        upperSymbol,
        if (adrTickerAliases[upperSymbol] != null) adrTickerAliases[upperSymbol]!,
      };
      final out = <NewsHeadline>[];
      for (final entry in newsList) {
        if (entry is! Map<String, dynamic>) continue;
        final rawTitle = (entry['title'] as String?)?.trim();
        if (rawTitle == null || rawTitle.isEmpty) continue;
        final related = (entry['relatedTickers'] as List<dynamic>?)
                ?.whereType<String>()
                .map((s) => s.toUpperCase())
                .toList(growable: false) ??
            const <String>[];
        // If relatedTickers lists multiple symbols and target isn't the primary
        // first ticker, require direct company mention in title (handled downstream,
        // and drop completely unrelated ticker hits right here).
        if (related.isNotEmpty &&
            !related.any(targetTickers.contains)) {
          continue;
        }
        final title = unescapeXmlEntities(rawTitle);
        final publisher = unescapeXmlEntities(
          (entry['publisher'] as String?)?.trim() ?? 'Yahoo Finance',
        );
        final pubEpochSec = (entry['providerPublishTime'] as num?)?.toInt();
        final pubUtc = pubEpochSec != null && pubEpochSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(
                pubEpochSec * 1000,
                isUtc: true,
              )
            : refNow;
        out.add(
          NewsHeadline(
            title: title,
            publisher: publisher.isEmpty ? 'Yahoo Finance' : publisher,
            publishedAtUtc: pubUtc,
            sentimentScore: NewsSentimentAnalyzer.scoreHeadlineText(title),
            feedProvider: 'Yahoo News Search',
          ),
        );
      }
      return (provider: 'Yahoo News Search', items: out);
    } on Exception {
      return (provider: 'Yahoo News Search', items: const <NewsHeadline>[]);
    }
  }

  Future<({String provider, List<NewsHeadline> items})>
      _fetchFilteredBroadRss({
    required String url,
    required String provider,
    required List<String> aliases,
    required DateTime refNow,
  }) async {
    final allItems = await _getCachedBroadRss(
      url: url,
      provider: provider,
      refNow: refNow,
    );
    final matched = allItems
        .where(
          (h) => NewsRelevanceFilter.mentionsCompany(
            h,
            aliases: aliases,
            titleOnly: true,
          ),
        )
        .toList(growable: false);
    return (provider: provider, items: matched);
  }

  Future<({String provider, List<NewsHeadline> items})> _fetchBroadMacroRss({
    required String url,
    required String provider,
    required DateTime refNow,
  }) async {
    final allItems = await _getCachedBroadRss(
      url: url,
      provider: provider,
      refNow: refNow,
    );
    return (provider: provider, items: allItems.take(6).toList(growable: false));
  }

  Future<List<NewsHeadline>> _getCachedBroadRss({
    required String url,
    required String provider,
    required DateTime refNow,
  }) async {
    final cached = _broadFeedCache[url];
    if (cached != null &&
        refNow.difference(cached.fetchedAtUtc) < _broadCacheTtl) {
      return cached.items;
    }
    final items = await _getRssItems(
      Uri.parse(url),
      defaultPublisher: provider,
      feedProvider: provider,
      refNow: refNow,
      limit: 40,
    );
    if (items.isNotEmpty) {
      _broadFeedCache[url] = (fetchedAtUtc: refNow, items: items);
    }
    return items;
  }

  Future<({String provider, List<NewsHeadline> items})> _fetchSecRecentFilings(
    String upperSymbol,
    String cik10,
    DateTime refNow,
  ) async {
    final uri = Uri.parse(
      'https://data.sec.gov/submissions/CIK$cik10.json',
    );
    try {
      final resp = await _http.get(uri, headers: _secHeaders).timeout(_timeout);
      if (resp.statusCode != 200) {
        return (provider: 'SEC EDGAR', items: const <NewsHeadline>[]);
      }
      final body = resp.body.trimLeft();
      if (!body.startsWith('{')) {
        return (provider: 'SEC EDGAR', items: const <NewsHeadline>[]);
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return (provider: 'SEC EDGAR', items: const <NewsHeadline>[]);
      }
      final filings = decoded['filings'] as Map<String, dynamic>?;
      final recent = filings?['recent'] as Map<String, dynamic>?;
      if (recent == null) {
        return (provider: 'SEC EDGAR', items: const <NewsHeadline>[]);
      }
      final forms = (recent['form'] as List<dynamic>?) ?? const <dynamic>[];
      final dates =
          (recent['filingDate'] as List<dynamic>?) ?? const <dynamic>[];
      final itemsList =
          (recent['items'] as List<dynamic>?) ?? const <dynamic>[];

      final out = <NewsHeadline>[];
      final count = forms.length < dates.length ? forms.length : dates.length;
      for (var i = 0; i < count && out.length < 3; i++) {
        final form = (forms[i] as String?)?.trim() ?? '';
        if (form != '8-K' &&
            form != '10-Q' &&
            form != '10-K' &&
            form != '6-K' &&
            form != '20-F') {
          continue;
        }
        final dateStr = (dates[i] as String?)?.trim() ?? '';
        final filedUtc = DateTime.tryParse('${dateStr}T12:00:00Z');
        if (filedUtc == null || refNow.difference(filedUtc).inDays > 35) {
          continue;
        }
        final rawItems = i < itemsList.length ? itemsList[i] : null;
        final itemCodes = rawItems is List
            ? rawItems.map((e) => e.toString().trim()).toList(growable: false)
            : (rawItems?.toString() ?? '')
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false);
        final title = _buildSecFilingHeadline(upperSymbol, form, itemCodes);
        if (title == null) continue;
        out.add(
          NewsHeadline(
            title: title,
            publisher: 'SEC EDGAR',
            publishedAtUtc: filedUtc,
            sentimentScore: NewsSentimentAnalyzer.scoreHeadlineText(title),
            feedProvider: 'SEC EDGAR',
          ),
        );
      }
      return (provider: 'SEC EDGAR', items: out);
    } on Exception {
      return (provider: 'SEC EDGAR', items: const <NewsHeadline>[]);
    }
  }

  static String? _buildSecFilingHeadline(
    String symbol,
    String form,
    List<String> itemCodes,
  ) {
    if (form == '10-K' || form == '20-F') {
      return '$symbol files audited annual report (SEC Form $form)';
    }
    if (form == '10-Q') {
      return '$symbol files quarterly financial report (SEC Form 10-Q)';
    }
    if (form == '6-K') {
      return '$symbol files foreign issuer material report (SEC Form 6-K)';
    }
    if (form == '8-K') {
      final descriptions = <String>[];
      for (final code in itemCodes) {
        if (code == '9.01') continue; // Financial Statements and Exhibits
        final label = _sec8kItemLabels[code];
        if (label != null && !descriptions.contains(label)) {
          descriptions.add(label);
        }
      }
      if (descriptions.isEmpty) return null;
      return '$symbol SEC 8-K: ${descriptions.first}';
    }
    return null;
  }

  Future<({String provider, List<NewsHeadline> items})>
      _fetchFinnhubCompanyNews(
    String ticker,
    String apiKey,
    DateTime refNow,
  ) async {
    final from = refNow.subtract(const Duration(days: 14));
    final fromStr = _yyyyMmDd(from);
    final toStr = _yyyyMmDd(refNow);
    final uri = Uri.parse(
      'https://finnhub.io/api/v1/company-news?symbol=${Uri.encodeComponent(ticker)}&from=$fromStr&to=$toStr&token=${Uri.encodeComponent(apiKey)}',
    );
    try {
      final resp =
          await _http.get(uri, headers: _generalHeaders).timeout(_timeout);
      if (resp.statusCode != 200) {
        return (provider: 'Finnhub News', items: const <NewsHeadline>[]);
      }
      final body = utf8.decode(resp.bodyBytes, allowMalformed: true).trimLeft();
      if (!body.startsWith('[')) {
        return (provider: 'Finnhub News', items: const <NewsHeadline>[]);
      }
      final list = jsonDecode(body);
      if (list is! List<dynamic>) {
        return (provider: 'Finnhub News', items: const <NewsHeadline>[]);
      }
      final out = <NewsHeadline>[];
      for (final item in list.take(8)) {
        if (item is! Map<String, dynamic>) continue;
        final rawHeadline = (item['headline'] as String?)?.trim();
        if (rawHeadline == null || rawHeadline.isEmpty) continue;
        final headline = unescapeXmlEntities(rawHeadline);
        final rawSummary = (item['summary'] as String?)?.trim();
        final snippet = (rawSummary != null && rawSummary.isNotEmpty)
            ? _cleanHtmlSnippet(rawSummary)
            : null;
        final publisher = unescapeXmlEntities(
          (item['source'] as String?)?.trim() ?? 'Finnhub',
        );
        final epochSec = (item['datetime'] as num?)?.toInt();
        final pubUtc = epochSec != null && epochSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(epochSec * 1000, isUtc: true)
            : refNow;
        out.add(
          NewsHeadline(
            title: headline,
            publisher: publisher.isEmpty ? 'Finnhub' : publisher,
            publishedAtUtc: pubUtc,
            sentimentScore: NewsSentimentAnalyzer.scoreHeadlineText(
              headline,
              snippet: snippet,
            ),
            feedProvider: 'Finnhub News',
            summarySnippet: snippet,
          ),
        );
      }
      return (provider: 'Finnhub News', items: out);
    } on Exception {
      return (provider: 'Finnhub News', items: const <NewsHeadline>[]);
    }
  }

  Future<List<NewsHeadline>> _getRssItems(
    Uri uri, {
    required String defaultPublisher,
    required String feedProvider,
    required DateTime refNow,
    int limit = 8,
  }) async {
    try {
      final resp =
          await _http.get(uri, headers: _generalHeaders).timeout(_timeout);
      if (resp.statusCode != 200) return const <NewsHeadline>[];
      final xmlBody = utf8.decode(resp.bodyBytes, allowMalformed: true);
      return parseRssXmlHeadlines(
        xmlBody,
        defaultPublisher: defaultPublisher,
        feedProvider: feedProvider,
        fallbackUtc: refNow,
        limit: limit,
      );
    } on Exception {
      return const <NewsHeadline>[];
    }
  }

  static String _coreCompanyQueryName(String companyName, String symbol) {
    final trimmed = companyName.replaceAll(RegExp(r'\s+'), ' ').trim();
    final cleaned = trimmed
        .replaceAll(
          RegExp(
            r'\b(Inc\.?|Corp\.?|Corporation|A/S|ASA|AB|SE|PLC|Holding|Holdings|Group|Class\s+[AB]|[AB])$',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // Preserve corporate qualifier for short non-US acronyms (e.g. "DSV A/S",
    // "SAP SE", "DNB Bank") so search APIs do not collide with foreign tickers
    // like Canadian Discovery Mining (DSV) or Dun & Bradstreet (DNB).
    if (symbol.contains('.') && cleaned.length <= 4 && trimmed.length > cleaned.length) {
      return trimmed;
    }
    return cleaned.length >= 2 ? cleaned : symbol.split('.').first;
  }

  static String _yyyyMmDd(DateTime utc) =>
      '${utc.year.toString().padLeft(4, '0')}-'
      '${utc.month.toString().padLeft(2, '0')}-'
      '${utc.day.toString().padLeft(2, '0')}';

  /// Pure-Dart RSS/Atom `<item>` extractor supporting `<title>`, `<source>`,
  /// `<News:Source>`, `<pubDate>`, and `<description>` (zero external XML deps).
  static List<NewsHeadline> parseRssXmlHeadlines(
    String xml, {
    required String defaultPublisher,
    String? feedProvider,
    DateTime? fallbackUtc,
    int limit = 8,
  }) {
    final itemRegex = RegExp(r'<item>([\s\S]*?)</item>', caseSensitive: false);
    final titleRegex = RegExp(
      r'<title>(?:<!\[CDATA\[)?([\s\S]*?)(?:\]\]>)?</title>',
      caseSensitive: false,
    );
    final sourceRegex = RegExp(
      r'<(?:source|News:Source)[^>]*>(?:<!\[CDATA\[)?([\s\S]*?)(?:\]\]>)?</(?:source|News:Source)>',
      caseSensitive: false,
    );
    final pubDateRegex = RegExp(
      r'<(?:pubDate|dc:date|published)>([\s\S]*?)</(?:pubDate|dc:date|published)>',
      caseSensitive: false,
    );
    final descRegex = RegExp(
      r'<description>(?:<!\[CDATA\[)?([\s\S]*?)(?:\]\]>)?</description>',
      caseSensitive: false,
    );

    final out = <NewsHeadline>[];
    final now = fallbackUtc ?? DateTime.now().toUtc();
    for (final match in itemRegex.allMatches(xml)) {
      if (out.length >= limit) break;
      final block = match.group(1) ?? '';
      final rawTitle = titleRegex.firstMatch(block)?.group(1)?.trim();
      if (rawTitle == null || rawTitle.isEmpty) continue;
      final rawPub = sourceRegex.firstMatch(block)?.group(1)?.trim();
      final publisher = (rawPub != null && rawPub.isNotEmpty)
          ? unescapeXmlEntities(rawPub)
          : defaultPublisher;
      final cleanTitle = NewsRelevanceFilter.stripTrailingPublisher(
        unescapeXmlEntities(rawTitle),
        publisher,
      );
      final rawDate = pubDateRegex.firstMatch(block)?.group(1)?.trim();
      final publishedUtc = parseRssDateUtc(rawDate, fallbackUtc: now);

      final rawDesc = descRegex.firstMatch(block)?.group(1)?.trim();
      final snippet = (rawDesc != null && rawDesc.isNotEmpty)
          ? _cleanHtmlSnippet(rawDesc)
          : null;

      out.add(
        NewsHeadline(
          title: cleanTitle,
          publisher: publisher,
          publishedAtUtc: publishedUtc,
          sentimentScore: NewsSentimentAnalyzer.scoreHeadlineText(
            cleanTitle,
            snippet: snippet,
          ),
          feedProvider: feedProvider ?? defaultPublisher,
          summarySnippet: snippet,
        ),
      );
    }
    return out;
  }

  static String? _cleanHtmlSnippet(String raw) {
    final stripped = unescapeXmlEntities(
      raw.replaceAll(RegExp(r'<[^>]+>'), ' '),
    );
    if (stripped.length < 12) return null;
    return stripped.length > 220 ? stripped.substring(0, 220).trim() : stripped;
  }

  static const Map<String, int> _rfcMonths = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  static final RegExp _rfc822Regex = RegExp(
    r'(?:[A-Za-z]{3},?\s+)?(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s+([A-Za-z+\-0-9:]+))?',
  );

  /// Parses RFC-822 / RFC-1123 (`Wed, 16 Dec 2026 10:02:55 -0500`) and ISO-8601
  /// dates to UTC without `dart:io` platform restrictions.
  static DateTime parseRssDateUtc(
    String? raw, {
    required DateTime fallbackUtc,
  }) {
    if (raw == null || raw.trim().isEmpty) return fallbackUtc;
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso.toUtc();

    final m = _rfc822Regex.firstMatch(trimmed);
    if (m == null) return fallbackUtc;
    final day = int.tryParse(m.group(1)!) ?? 1;
    final month = _rfcMonths[m.group(2)!.toLowerCase()];
    final year = int.tryParse(m.group(3)!) ?? fallbackUtc.year;
    final hour = int.tryParse(m.group(4)!) ?? 0;
    final minute = int.tryParse(m.group(5)!) ?? 0;
    final second = m.group(6) != null ? (int.tryParse(m.group(6)!) ?? 0) : 0;
    if (month == null) return fallbackUtc;

    var offsetMinutes = 0;
    final tz = (m.group(7) ?? 'GMT').toUpperCase().replaceAll(':', '');
    if (tz == 'EST') {
      offsetMinutes = -300;
    } else if (tz == 'EDT') {
      offsetMinutes = -240;
    } else if (tz == 'CST') {
      offsetMinutes = -360;
    } else if (tz == 'CDT') {
      offsetMinutes = -300;
    } else if (tz == 'PST') {
      offsetMinutes = -480;
    } else if (tz == 'PDT') {
      offsetMinutes = -420;
    } else if (tz == 'CET') {
      offsetMinutes = 60;
    } else if (tz == 'CEST') {
      offsetMinutes = 120;
    } else if (RegExp(r'^[+\-]\d{4}$').hasMatch(tz)) {
      final sign = tz.startsWith('-') ? -1 : 1;
      final hh = int.tryParse(tz.substring(1, 3)) ?? 0;
      final mm = int.tryParse(tz.substring(3, 5)) ?? 0;
      offsetMinutes = sign * (hh * 60 + mm);
    }

    final localAsUtc = DateTime.utc(year, month, day, hour, minute, second);
    return localAsUtc.subtract(Duration(minutes: offsetMinutes));
  }

  static final RegExp _numericDecEntity = RegExp(r'&#(\d+);');
  static final RegExp _numericHexEntity = RegExp(r'&#x([0-9a-fA-F]+);');

  static const Map<String, String> _namedEntities = <String, String>{
    '&nbsp;': ' ',
    '&quot;': '"',
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&lsquo;': '\u2018',
    '&rsquo;': '\u2019',
    '&ldquo;': '\u201C',
    '&rdquo;': '\u201D',
    '&ndash;': '\u2013',
    '&mdash;': '\u2014',
    '&hellip;': '\u2026',
    '&euro;': '\u20AC',
    '&pound;': '\u00A3',
    '&aelig;': 'æ',
    '&oslash;': 'ø',
    '&aring;': 'å',
    '&AElig;': 'Æ',
    '&Oslash;': 'Ø',
    '&Aring;': 'Å',
    '&eacute;': 'é',
    '&uuml;': 'ü',
    '&ouml;': 'ö',
  };

  static String unescapeXmlEntities(String input) {
    var out = input;
    for (var pass = 0; pass < 2; pass++) {
      out = out.replaceAll('&amp;', '&');
    }
    out = out.replaceAllMapped(_numericDecEntity, (m) {
      final code = int.tryParse(m.group(1) ?? '');
      if (code == null || code <= 0 || code > 0x10FFFF) return m.group(0)!;
      return String.fromCharCode(code);
    });
    out = out.replaceAllMapped(_numericHexEntity, (m) {
      final code = int.tryParse(m.group(1) ?? '', radix: 16);
      if (code == null || code <= 0 || code > 0x10FFFF) return m.group(0)!;
      return String.fromCharCode(code);
    });
    _namedEntities.forEach((entity, replacement) {
      out = out.replaceAll(entity, replacement);
    });
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
