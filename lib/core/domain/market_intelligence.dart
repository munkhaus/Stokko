/// Pure-Dart models & deterministic analyzers for free market intelligence
/// sources: FRED macro data, SEC EDGAR audited XBRL fundamentals, and
/// Google/Yahoo financial news RSS sentiment.
library;

import 'news_llm_interpreter.dart';

/// Broad market macro regime derived from official FRED series (VIX, 10Y yield, 10Y-2Y).
enum MacroRegime {
  riskOn,
  neutral,
  elevatedFear,
}

/// Grounded macro-economic snapshot from Federal Reserve Economic Data (FRED).
class MacroContext {
  const MacroContext({
    required this.vixLevel,
    required this.treasury10yPct,
    required this.yieldSpread10y2yPct,
    required this.source,
    required this.updatedAtUtc,
  });

  static final MacroContext fallback = MacroContext(
    vixLevel: 16.4,
    treasury10yPct: 4.18,
    yieldSpread10y2yPct: 0.24,
    source: 'FRED Offline Snapshot',
    updatedAtUtc: DateTime.utc(2026, 12, 7, 14, 0),
  );

  final double vixLevel;
  final double treasury10yPct;
  final double yieldSpread10y2yPct;
  final String source;
  final DateTime updatedAtUtc;

  MacroRegime get regime {
    if (vixLevel >= 25.0 || yieldSpread10y2yPct < -0.25) {
      return MacroRegime.elevatedFear;
    }
    if (vixLevel <= 18.5 && treasury10yPct <= 4.5 && yieldSpread10y2yPct >= 0.0) {
      return MacroRegime.riskOn;
    }
    return MacroRegime.neutral;
  }

  /// Deterministic 0-100 macro tailwind score for equity risk sizing.
  int get macroScore {
    // Low VIX (<16) = calm tailwind; High VIX (>30) = headwind.
    final vixComponent = vixLevel <= 15
        ? 82.0
        : vixLevel <= 20
            ? 70.0
            : vixLevel <= 26
                ? 50.0
                : 26.0;
    // Moderate 10Y rate (<4.2%) supports equity valuations; >5% compresses multiples.
    final rateAdj = (4.2 - treasury10yPct) * 8.0;
    // Positive 10Y-2Y curve is healthy; inverted curve penalizes medium/long risk.
    final curveAdj = yieldSpread10y2yPct >= 0 ? 6.0 : -12.0;
    return (vixComponent + rateAdj + curveAdj).round().clamp(15, 92);
  }

  /// Position-sizing dampener during elevated macro volatility (VIX >= 25).
  double get riskSizingMultiplier => switch (regime) {
        MacroRegime.riskOn => 1.0,
        MacroRegime.neutral => 0.9,
        MacroRegime.elevatedFear => 0.72,
      };
}

/// Audited fundamental snapshot from SEC EDGAR XBRL CompanyFacts or Finnhub.
class CompanyFundamentals {
  const CompanyFundamentals({
    required this.symbol,
    required this.revenueGrowthYoyPct,
    required this.netMarginPct,
    required this.epsTrailing,
    required this.analystBuyPct,
    required this.source,
    required this.updatedAtUtc,
    this.netMarginChangeYoyPct,
    this.fcfMarginPct,
    this.roicProxyPct,
  });

  final String symbol;
  final double? revenueGrowthYoyPct;
  final double? netMarginPct;
  final double? epsTrailing;
  final double? analystBuyPct;
  final String source;
  final DateTime updatedAtUtc;

  /// Year-over-year net margin change in percentage points (negative = margin compression).
  final double? netMarginChangeYoyPct;

  /// Free cash flow margin: (Operating Cash Flow - CapEx) / Revenue * 100.
  final double? fcfMarginPct;

  /// Capital efficiency proxy: Operating Income / (Equity + Long-Term Debt) * 100.
  final double? roicProxyPct;
}

/// Single news headline fetched from external financial news & regulatory feeds.
class NewsHeadline {
  const NewsHeadline({
    required this.title,
    required this.publisher,
    required this.publishedAtUtc,
    required this.sentimentScore,
    this.feedProvider,
    this.summarySnippet,
  });

  final String title;
  final String publisher;
  final DateTime publishedAtUtc;

  /// Deterministic polarity in [-2, +2].
  final int sentimentScore;

  /// Upstream feed channel (e.g. 'Seeking Alpha', 'Børsen', 'DR Erhverv', 'SEC EDGAR', 'Yahoo Finance', 'Google News', 'Finnhub').
  final String? feedProvider;

  /// Optional short lead/excerpt used for relevance matching and catalyst extraction.
  final String? summarySnippet;
}

/// Aggregated financial news sentiment across multiple external sources
/// (deterministic lexicon + relevance/recency engine + optional on-device MediaPipe LLM).
class NewsSentimentSummary {
  const NewsSentimentSummary({
    required this.symbol,
    required this.score,
    required this.bullishCount,
    required this.bearishCount,
    required this.headlines,
    required this.source,
    required this.updatedAtUtc,
    this.aiSummary,
    this.analyzedByLlm = false,
    this.structuredAnalysis,
    this.sourceProviders = const <String>[],
  });

  final String symbol;

  /// 0-100 news sentiment score (50 = neutral).
  final int score;
  final int bullishCount;
  final int bearishCount;
  final List<NewsHeadline> headlines;
  final String source;
  final DateTime updatedAtUtc;

  /// Optional concise plain-language interpretation from on-device MediaPipe LLM.
  final String? aiSummary;
  final bool analyzedByLlm;

  /// Full systematic breakdown (stance, primary theme, key drivers, per-headline groups).
  final NewsLlmAnalysis? structuredAnalysis;

  /// Distinct external feed channels contributing relevant headlines.
  final List<String> sourceProviders;

  /// Count of distinct publishers across the deduplicated headlines.
  int get uniquePublisherCount => headlines
      .map((h) => h.publisher.trim().toLowerCase())
      .where((p) => p.isNotEmpty)
      .toSet()
      .length;

  /// Effective count of corroborating sources/publishers.
  int get effectiveSourceCount {
    final feedCount = sourceProviders.length;
    final pubCount = uniquePublisherCount;
    return feedCount >= pubCount ? feedCount : pubCount;
  }

  NewsSentimentSummary copyWith({
    int? score,
    String? source,
    String? aiSummary,
    bool? analyzedByLlm,
    NewsLlmAnalysis? structuredAnalysis,
    List<String>? sourceProviders,
  }) {
    return NewsSentimentSummary(
      symbol: symbol,
      score: score ?? this.score,
      bullishCount: bullishCount,
      bearishCount: bearishCount,
      headlines: headlines,
      source: source ?? this.source,
      updatedAtUtc: updatedAtUtc,
      aiSummary: aiSummary ?? this.aiSummary,
      analyzedByLlm: analyzedByLlm ?? this.analyzedByLlm,
      structuredAnalysis: structuredAnalysis ?? this.structuredAnalysis,
      sourceProviders: sourceProviders ?? this.sourceProviders,
    );
  }
}

/// 100% deterministic financial headline sentiment analyzer (zero LLM hallucination).
/// Uses phrase weighting, word-boundary matching (preventing substring false positives
/// like 'tab' in 'stable' or 'fine' in 'refined'), negation dampening, and recency decay.
abstract final class NewsSentimentAnalyzer {
  static const List<String> _strongBullishPhrases = <String>[
    'raises guidance',
    'raise guidance',
    'lifts guidance',
    'raises full-year guidance',
    'beats revenue',
    'beats earnings',
    'beats estimates',
    'beats forecast',
    'fda approval',
    'fda nod',
    'eu approval',
    'godkendt i eu',
    'share buyback',
    'dividend hike',
    'record quarter',
    'record revenue',
    'strongest ever',
    'opjusterer',
    'opjustering',
    'rekordresultat',
    'rekordoverskud',
    'aktietilbagekøb',
  ];

  static const List<String> _bullishPhrases = <String>[
    'strong demand',
    'profit rises',
    'positive nods',
    'buy rating',
    'receives a buy',
    'significant improvements',
    'lift price target',
    'lift price targets',
    'lifts price target',
    'raises price target',
    'løfter kursmål',
    'hæver kursmål',
    'købsanbefaling',
    'pæn stigning',
    'brager op',
    'stige endnu mere',
    'udvider adgang',
    'i fremgang',
  ];

  static const List<String> _bullishWords = <String>[
    'beat',
    'beats',
    'surge',
    'surges',
    'rally',
    'rallies',
    'upgrade',
    'upgraded',
    'outperform',
    'record',
    'growth',
    'buyback',
    'approval',
    'approved',
    'breakthrough',
    'bullish',
    'soars',
    'jumps',
    'zooms',
    'climbs',
    'rebounds',
    'bargain',
    'rekord',
    'vækst',
    'væksthåb',
    'fremgang',
    'overskud',
    'udbytte',
    'stiger',
    'stigning',
  ];

  static const List<String> _strongBearishPhrases = <String>[
    'cuts guidance',
    'cut guidance',
    'lowers guidance',
    'slashes guidance',
    'profit warning',
    'antitrust probe',
    'antitrust lawsuit',
    'sec probe',
    'doj probe',
    'accounting restatement',
    'non-reliance',
    'material impairment',
    'margin compression',
    'market share loss',
    'modsvar til',
    'nedjusterer',
    'nedjustering',
  ];

  static const List<String> _bearishPhrases = <String>[
    'capex surge',
    'slowing growth',
    'pricing pressure',
    'pricing review',
    'slash their targets',
    'slashes price target',
    'cuts price target',
    'cut its',
    'dot-com bust',
    'more pain',
    'halves from',
    'blade failure',
    'blade failures',
    'knækket vinge',
    'regulatory fine',
    'antitrust fine',
    'eu fine',
    'godkendelse mangler',
    'mangler godkendelse',
    'sænker kursmål',
    'salgsanbefaling',
  ];

  static const List<String> _bearishWords = <String>[
    'miss',
    'misses',
    'plunge',
    'plunges',
    'sinks',
    'sink',
    'shed',
    'sheds',
    'slide',
    'slides',
    'stumble',
    'stumbles',
    'downgrade',
    'downgraded',
    'underperform',
    'lawsuit',
    'probe',
    'investigation',
    'investigated',
    'recall',
    'warning',
    'warns',
    'layoffs',
    'layoff',
    'slump',
    'falls',
    'fell',
    'drops',
    'dropped',
    'decline',
    'bearish',
    'fined',
    'antitrust',
    'disruption',
    'headwind',
    'headwinds',
    'restructuring',
    'fald',
    'falder',
    'tab',
    'tabte',
    'underskud',
    'advarsel',
    'marginpres',
    'modvind',
    'retssag',
    'bøde',
    'fyring',
    'fyringer',
    'vingeknæk',
  ];

  static const Set<String> _negationTokens = <String>{
    'no',
    'not',
    'without',
    'never',
    'avoids',
    'avoided',
    'dismisses',
    'dismissed',
    'rejects',
    'rejected',
    'clears',
    'cleared',
    'excludes',
    'ikke',
    'ingen',
    'uden',
    'afviser',
    'afvist',
    'udelukker',
    'frifundet',
  };

  static final RegExp _tokenSplitter = RegExp(
    r'[^a-z0-9æøåäöüß\-]+',
    caseSensitive: false,
  );

  static int scoreHeadlineText(String title, {String? snippet}) {
    final primary = _rawPolarity(title);
    if (primary != 0 || snippet == null || snippet.trim().isEmpty) {
      return primary.clamp(-2, 2);
    }
    // Only use snippet fallback when title itself is completely neutral and short.
    if (title.length > 70) return 0;
    final secondary = _rawPolarity(snippet);
    return secondary.clamp(-1, 1);
  }

  static int _rawPolarity(String text) {
    final lower = text.toLowerCase();
    final tokens = lower
        .split(_tokenSplitter)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return 0;

    final hasRefutationVerb = tokens.any(
      (t) =>
          t == 'afviser' ||
          t == 'udelukker' ||
          t == 'dismisses' ||
          t == 'rejects' ||
          t == 'avoids' ||
          t == 'avoided' ||
          t == 'clears' ||
          t == 'cleared',
    );

    var polarity = 0;

    for (final phrase in _strongBullishPhrases) {
      if (lower.contains(phrase)) polarity += 2;
    }
    for (final phrase in _bullishPhrases) {
      if (lower.contains(phrase)) polarity += 1;
    }
    if (!hasRefutationVerb) {
      for (final phrase in _strongBearishPhrases) {
        if (lower.contains(phrase)) polarity -= 2;
      }
      for (final phrase in _bearishPhrases) {
        if (lower.contains(phrase)) polarity -= 1;
      }
    } else if (lower.contains('modsvar til')) {
      polarity -= 2;
    }

    final bullSet = _bullishWords.toSet();
    final bearSet = _bearishWords.toSet();

    for (var i = 0; i < tokens.length; i++) {
      final tok = tokens[i];
      final negated = _isPrecededByNegation(tokens, i);
      if (bullSet.contains(tok)) {
        polarity += negated ? -1 : 1;
      } else if (bearSet.contains(tok)) {
        if (negated || hasRefutationVerb) {
          continue;
        }
        polarity -= 1;
      }
    }

    return polarity;
  }

  static bool _isPrecededByNegation(List<String> tokens, int index) {
    final start = index - 3 >= 0 ? index - 3 : 0;
    for (var j = start; j < index; j++) {
      if (_negationTokens.contains(tokens[j])) return true;
    }
    return false;
  }

  static NewsSentimentSummary summarize({
    required String symbol,
    required List<NewsHeadline> headlines,
    required String source,
    required DateTime updatedAtUtc,
    List<String> sourceProviders = const <String>[],
  }) {
    if (headlines.isEmpty) {
      return NewsSentimentSummary(
        symbol: symbol,
        score: 50,
        bullishCount: 0,
        bearishCount: 0,
        headlines: const <NewsHeadline>[],
        source: source,
        updatedAtUtc: updatedAtUtc,
        sourceProviders: sourceProviders,
      );
    }
    var weightedPolarity = 0.0;
    var totalWeight = 0.0;
    var bullish = 0;
    var bearish = 0;
    for (final h in headlines) {
      final ageHours = updatedAtUtc.difference(h.publishedAtUtc).inHours;
      // Recency decay: breaking (<24h) weighs 1.25x, <72h weighs 1.0x, >7d weighs 0.75x.
      final recencyWeight = ageHours <= 24
          ? 1.25
          : ageHours <= 168
              ? 1.0
              : 0.75;
      weightedPolarity += h.sentimentScore * recencyWeight;
      totalWeight += recencyWeight;
      if (h.sentimentScore > 0) bullish++;
      if (h.sentimentScore < 0) bearish++;
    }
    final avgPolarity =
        totalWeight > 0 ? (weightedPolarity / totalWeight) : 0.0;
    final score = (52.0 + (avgPolarity * 22.0)).round().clamp(12, 92);
    return NewsSentimentSummary(
      symbol: symbol,
      score: score,
      bullishCount: bullish,
      bearishCount: bearish,
      headlines: headlines,
      source: source,
      updatedAtUtc: updatedAtUtc,
      sourceProviders: sourceProviders,
    );
  }
}

/// Pure-Dart relevance gate & cross-source deduplicator ensuring ticker-tagged
/// competitor noise (e.g. "Hims & Hers Sinks 15%..." on NOVO-B.CO), SEO quote
/// pages, paid market-report spam, stale archives, and syndicated duplicates
/// are filtered out cleanly while preserving source diversity.
abstract final class NewsRelevanceFilter {
  static const Map<String, List<String>> _symbolAliases = <String, List<String>>{
    'NOVO-B.CO': <String>[
      'novo',
      'novos',
      'wegovy',
      'ozempic',
      'rybelsus',
      'cagrisema',
      'semaglutide',
      'semaglutid',
      'nvo',
    ],
    'MAERSK-B.CO': <String>['mærsk', 'maersk', 'apmm'],
    'ORSTED.CO': <String>['ørsted', 'orsted', 'havvind'],
    'VWS.CO': <String>['vestas'],
    'CARL-B.CO': <String>['carlsberg'],
    'DSV.CO': <String>['dsv'],
    'VOLV-B.ST': <String>['volvo'],
    'INVE-B.ST': <String>['investor ab'],
    'EQNR.OL': <String>['equinor'],
    'DNB.OL': <String>['dnb'],
    'ASML.AS': <String>['asml', 'euv'],
    'SAP.DE': <String>['sap'],
    'MC.PA': <String>['lvmh', 'louis vuitton'],
    'AZN.L': <String>['astrazeneca', 'azn'],
    'SHEL.L': <String>['shell'],
    'TSM': <String>['tsmc', 'taiwan semiconductor'],
    'TM': <String>['toyota'],
    'SONY': <String>['sony', 'playstation'],
    'NVDA': <String>['nvidia', 'nvda', 'blackwell', 'geforce', 'jensen huang'],
    'AAPL': <String>['apple', 'aapl', 'iphone', 'ipad', 'mac'],
    'MSFT': <String>['microsoft', 'msft', 'azure', 'copilot'],
    'GOOGL': <String>['alphabet', 'google', 'googl', 'youtube', 'waymo'],
    'AMZN': <String>['amazon', 'amzn', 'aws'],
    'META': <String>['meta', 'instagram', 'whatsapp', 'zuckerberg'],
    'TSLA': <String>['tesla', 'tsla', 'elon musk', 'cybertruck'],
    'SPY': <String>['s&p 500', 's&p', 'wall street', 'fed', 'dow', 'market'],
    'QQQ': <String>['nasdaq', 'qqq', 'tech stocks', 'ai-aktier', 'ai stocks'],
    'VWCE.DE': <String>['vanguard', 'all-world', 'global equities', 'global stocks'],
  };

  static const Set<String> _corporateStopTokens = <String>{
    'inc',
    'corp',
    'corporation',
    'company',
    'co',
    'plc',
    'asa',
    'ab',
    'se',
    'as',
    'holding',
    'holdings',
    'group',
    'platforms',
    'systems',
    'trust',
    'etf',
    'spdr',
    'invesco',
    'ftse',
    'nordisk',
    'nordic',
    'danske',
    'wind',
    'motor',
    'bank',
    'taiwan',
    'semiconductor',
    'the',
    'and',
    'for',
    'class',
  };

  static const List<String> _seoNoisePatterns = <String>[
    'stock price, news, quote',
    'stock price, quote and news',
    'quote & summary',
    'stock quote & chart',
    'store norske leksikon',
    'wikipedia',
    'global strategic business report',
    'research and markets',
    'other key players',
    'market forecast to grow from',
  ];

  static final RegExp _wordSplit = RegExp(
    r'[^a-z0-9æøåäöüß&]+',
    caseSensitive: false,
  );

  static const Set<String> _dedupStopWords = <String>{
    'the',
    'a',
    'an',
    'in',
    'on',
    'of',
    'to',
    'for',
    'and',
    'is',
    'are',
    'as',
    'at',
    'by',
    'after',
    'amid',
    'with',
    'stock',
    'shares',
    'aktie',
    'aktier',
    'i',
    'og',
    'på',
    'til',
    'af',
    'med',
  };

  /// Builds lowercase keyword aliases for matching headlines relevant to [symbol].
  static List<String> buildTargetAliases(String symbol, String companyName) {
    final upper = symbol.trim().toUpperCase();
    final out = <String>{};
    final custom = _symbolAliases[upper];
    if (custom != null) out.addAll(custom);

    final noExchange = upper.split('.').first.toLowerCase();
    final noShareClass =
        noExchange.replaceAll(RegExp(r'-[ab]$'), '').trim();
    if (noShareClass.length >= 2) out.add(noShareClass);

    final rawNameWords = companyName
        .toLowerCase()
        .replaceAll('a/s', ' ')
        .split(_wordSplit)
        .where((t) => t.length >= 3)
        .toList(growable: false);
    if (rawNameWords.length >= 2) {
      out.add('${rawNameWords[0]} ${rawNameWords[1]}');
    }
    for (final word in rawNameWords) {
      if (!_corporateStopTokens.contains(word)) {
        out.add(word);
      }
    }
    return out.toList(growable: false);
  }

  /// Returns true if [headline] mentions [symbol], [companyName], or known aliases.
  /// Set [titleOnly] to true for broad newspaper feeds so unrelated articles whose
  /// body snippet happens to mention a company in passing are rejected.
  static bool mentionsCompany(
    NewsHeadline headline, {
    required List<String> aliases,
    bool titleOnly = false,
  }) {
    final haystack = titleOnly
        ? headline.title.toLowerCase()
        : '${headline.title} ${headline.summarySnippet ?? ''}'.toLowerCase();
    final tokens = haystack.split(_wordSplit).where((t) => t.isNotEmpty).toSet();
    for (final alias in aliases) {
      if (alias.contains(' ') || alias.contains('&') || alias.contains('-')) {
        if (haystack.contains(alias)) return true;
      } else if (tokens.contains(alias)) {
        return true;
      }
    }
    return false;
  }

  /// Known homonym ticker collisions (e.g. Canadian Discovery Mining `(DSV)` vs Danish `DSV.CO`).
  static const Map<String, List<String>> _wrongEntityExclusions =
      <String, List<String>>{
    'DSV.CO': <String>[
      'discovery mining',
      'discovery silver',
      'tsx:dsv',
      'dsvsf',
      'cordero silver',
    ],
    'DNB.OL': <String>['dun & bradstreet', 'dun and bradstreet'],
    'MC.PA': <String>['moelis'],
    'INVE-B.ST': <String>['invesco'],
    'SAP.DE': <String>['saputo'],
    'TM': <String>['ticketmaster'],
  };

  /// Returns true when [headline] clearly refers to a different company sharing
  /// the same short ticker (e.g. "Discovery Mining Ltd. (DSV)" on `DSV.CO`).
  static bool isHomonymCollision(
    NewsHeadline headline, {
    required String symbol,
    required List<String> aliases,
  }) {
    final upper = symbol.trim().toUpperCase();
    final haystack =
        '${headline.title} ${headline.summarySnippet ?? ''}'.toLowerCase();
    final exclusions = _wrongEntityExclusions[upper];
    if (exclusions != null && exclusions.any(haystack.contains)) {
      return true;
    }
    // Generic check for non-US short tickers: `Some Other Ltd. (DSV)` where the
    // company name right before `(DSV)` shares zero non-ticker tokens with us.
    if (upper.contains('.')) {
      final baseTicker = upper.split('.').first.replaceAll(RegExp(r'-[AB]$'), '');
      if (baseTicker.length >= 2 && baseTicker.length <= 4) {
        final pattern = RegExp(
          r'([A-Z][A-Za-z0-9&.\- ]{3,40})\(\s*' +
              RegExp.escape(baseTicker) +
              r'\s*\)',
        );
        final match = pattern.firstMatch(headline.title);
        if (match != null) {
          final prefix = match.group(1)!.toLowerCase();
          final prefixTokens =
              prefix.split(_wordSplit).where((t) => t.length >= 3).toSet();
          final nonTickerAliases = aliases
              .where((a) => a != baseTicker.toLowerCase())
              .toList(growable: false);
          final mentionsOurName = prefixTokens.contains(baseTicker.toLowerCase()) ||
              nonTickerAliases.any(prefix.contains);
          if (prefixTokens.isNotEmpty && !mentionsOurName) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Filters out SEO/PR spam, stale >45-day items, and competitor-only noise,
  /// interleaves diverse feeds so one noisy feed cannot drown out others,
  /// and deduplicates syndicated stories across feeds.
  static List<NewsHeadline> filterDeduplicateAndRank(
    List<NewsHeadline> candidates, {
    required String symbol,
    required String companyName,
    required DateTime nowUtc,
    int limit = 8,
    int maxAgeDays = 45,
  }) {
    if (candidates.isEmpty) return const <NewsHeadline>[];
    final aliases = buildTargetAliases(symbol, companyName);
    final isEtf = symbol == 'SPY' || symbol == 'QQQ' || symbol.startsWith('VWCE');

    final prefiltered = <({NewsHeadline item, bool directTitleMatch})>[];
    for (final h in candidates) {
      final lowerTitle = h.title.toLowerCase();
      if (lowerTitle.length < 10) continue;
      if (_seoNoisePatterns.any(lowerTitle.contains)) continue;
      if (isHomonymCollision(h, symbol: symbol, aliases: aliases)) continue;
      final ageDays = nowUtc.difference(h.publishedAtUtc).inDays;
      if (ageDays > maxAgeDays) continue;

      final direct = isEtf ||
          h.feedProvider == 'SEC EDGAR' ||
          mentionsCompany(h, aliases: aliases, titleOnly: true);
      prefiltered.add((item: h, directTitleMatch: direct));
    }

    if (prefiltered.isEmpty) return const <NewsHeadline>[];

    // If we have direct title-mentioning headlines, drop non-mentioning
    // competitor/roundup noise (e.g. "Hims & Hers Sinks 15%..." tagged on NOVO-B.CO).
    final hasDirectMatches = prefiltered.any((e) => e.directTitleMatch);
    final relevant = hasDirectMatches
        ? prefiltered.where((e) => e.directTitleMatch).map((e) => e.item).toList()
        : prefiltered.map((e) => e.item).toList();

    // Group by feedProvider (newest first within each provider) and interleave
    // round-robin so high-signal sources (Seeking Alpha, Børsen, DR, SEC, Google, Yahoo)
    // all contribute to the top [limit] slots rather than one chatty feed dominating.
    relevant.sort((a, b) => b.publishedAtUtc.compareTo(a.publishedAtUtc));
    final interleaved = _interleaveByProvider(relevant);

    final accepted = <NewsHeadline>[];
    final signatures = <Set<String>>[];

    for (final candidate in interleaved) {
      final cleanedTitle = stripTrailingPublisher(
        candidate.title,
        candidate.publisher,
      );
      final sig = _titleSignature(cleanedTitle);
      if (sig.isEmpty) continue;

      var isDuplicate = false;
      for (final existingSig in signatures) {
        if (_jaccardSimilarity(sig, existingSig) >= 0.70) {
          isDuplicate = true;
          break;
        }
      }
      if (isDuplicate) continue;

      signatures.add(sig);
      accepted.add(
        cleanedTitle == candidate.title
            ? candidate
            : NewsHeadline(
                title: cleanedTitle,
                publisher: candidate.publisher,
                publishedAtUtc: candidate.publishedAtUtc,
                sentimentScore: NewsSentimentAnalyzer.scoreHeadlineText(
                  cleanedTitle,
                  snippet: candidate.summarySnippet,
                ),
                feedProvider: candidate.feedProvider,
                summarySnippet: candidate.summarySnippet,
              ),
      );
      if (accepted.length >= limit) break;
    }

    // Present final deduplicated multi-source set ordered newest-first.
    accepted.sort((a, b) => b.publishedAtUtc.compareTo(a.publishedAtUtc));
    return accepted;
  }

  static List<NewsHeadline> _interleaveByProvider(List<NewsHeadline> sortedNewestFirst) {
    final buckets = <String, List<NewsHeadline>>{};
    final providerOrder = <String>[];
    for (final item in sortedNewestFirst) {
      final key = item.feedProvider ?? item.publisher;
      if (!buckets.containsKey(key)) {
        buckets[key] = <NewsHeadline>[];
        providerOrder.add(key);
      }
      buckets[key]!.add(item);
    }
    if (providerOrder.length <= 1) return sortedNewestFirst;

    final out = <NewsHeadline>[];
    var round = 0;
    var addedInRound = true;
    while (addedInRound) {
      addedInRound = false;
      for (final key in providerOrder) {
        final list = buckets[key]!;
        if (round < list.length) {
          out.add(list[round]);
          addedInRound = true;
        }
      }
      round++;
    }
    return out;
  }

  /// Strips redundant trailing " - Publisher" suffix added by Google News / Bing RSS.
  static String stripTrailingPublisher(String title, String publisher) {
    final trimmed = title.trim();
    final pub = publisher.trim();
    if (pub.isEmpty) return trimmed;
    for (final sep in const <String>[' - ', ' – ', ' — ', ' | ']) {
      final suffix = '$sep$pub';
      if (trimmed.toLowerCase().endsWith(suffix.toLowerCase()) &&
          trimmed.length > suffix.length + 12) {
        return trimmed.substring(0, trimmed.length - suffix.length).trim();
      }
    }
    return trimmed;
  }

  static Set<String> _titleSignature(String title) {
    return title
        .toLowerCase()
        .split(_wordSplit)
        .where((t) => t.length >= 2 && !_dedupStopWords.contains(t))
        .toSet();
  }

  static double _jaccardSimilarity(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    var intersection = 0;
    for (final tok in a) {
      if (b.contains(tok)) intersection++;
    }
    if (intersection == 0) return 0.0;
    final minLen = a.length < b.length ? a.length : b.length;
    if (minLen >= 4 && intersection / minLen >= 0.85) {
      return 0.85;
    }
    final union = a.length + b.length - intersection;
    return intersection / union;
  }
}
