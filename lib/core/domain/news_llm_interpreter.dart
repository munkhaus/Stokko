import 'market_intelligence.dart';

/// Systematic overall direction extracted from financial news headlines.
enum NewsStance {
  bullish,
  neutral,
  bearish,
}

/// Systematic financial news theme categories used for grouping headlines.
enum NewsCategory {
  earnings,
  analyst,
  product,
  macro,
  risk,
  general,
}

/// Single headline categorized into a theme and sentiment stance.
class NewsHeadlineInterpretation {
  const NewsHeadlineInterpretation({
    required this.headlineIndex,
    required this.title,
    required this.publisher,
    required this.category,
    required this.stance,
    this.publishedAtUtc,
    this.feedProvider,
  });

  final int headlineIndex;
  final String title;
  final String publisher;
  final NewsCategory category;
  final NewsStance stance;
  final DateTime? publishedAtUtc;
  final String? feedProvider;
}

/// Complete, systematic news interpretation produced by Qwen2.5-0.5B (MediaPipe)
/// or the deterministic multi-source analysis engine.
class NewsLlmAnalysis {
  const NewsLlmAnalysis({
    required this.score,
    required this.stance,
    required this.primaryCategory,
    required this.summary,
    required this.keyDrivers,
    required this.groupedItems,
    required this.modelName,
    required this.usedOnDeviceLlm,
    this.bearCase,
  });

  /// Clamped 5-95 sentiment score.
  final int score;
  final NewsStance stance;
  final NewsCategory primaryCategory;

  /// Short plain-language conclusion (<= 220 chars).
  final String summary;

  /// Up to 3 concrete catalysts / drivers extracted from the headlines.
  final List<String> keyDrivers;

  /// Every analyzed headline mapped to its financial theme & stance.
  final List<NewsHeadlineInterpretation> groupedItems;
  final String modelName;
  final bool usedOnDeviceLlm;

  /// Optional concise forward-looking bear case / market counterpoint.
  final String? bearCase;

  /// Groups interpreted headlines cleanly by [NewsCategory] for UI display.
  Map<NewsCategory, List<NewsHeadlineInterpretation>> get byCategory {
    final map = <NewsCategory, List<NewsHeadlineInterpretation>>{};
    for (final item in groupedItems) {
      map.putIfAbsent(item.category, () => <NewsHeadlineInterpretation>[]).add(
            item,
          );
    }
    return map;
  }
}

/// Pure-Dart prompt builder, strict response parser, deterministic theme grouper,
/// catalyst extractor, and hybrid sentiment blender for multi-source financial news.
abstract final class NewsLlmInterpreter {
  static const String defaultModelName = 'Qwen2.5-0.5B (MediaPipe)';

  /// Builds a tight, line-structured prompt optimized for 0.5B instruction models.
  static String buildPrompt({
    required String symbol,
    required String companyName,
    required List<NewsHeadline> headlines,
    required String languageCode,
  }) {
    final isDa = languageCode.toLowerCase() == 'da';
    final top = headlines.take(6).toList(growable: false);
    final bulletLines = StringBuffer();
    for (var i = 0; i < top.length; i++) {
      bulletLines.writeln('${i + 1}. [${top[i].publisher}] ${top[i].title}');
    }
    final langInstruction = isDa
        ? 'Write DRIVERS, RISK, and SUMMARY in clear, simple Danish.'
        : 'Write DRIVERS, RISK, and SUMMARY in clear, simple English.';

    return 'You are a systematic financial news analyst. '
        'Analyze these multi-source headlines for $companyName ($symbol):\n'
        '$bulletLines'
        'Allowed themes: EARNINGS, ANALYST, PRODUCT, MACRO, RISK, GENERAL.\n'
        '$langInstruction\n'
        'Reply in EXACTLY these lines:\n'
        'SCORE: <integer 0-100>\n'
        'STANCE: <BULLISH|NEUTRAL|BEARISH>\n'
        'THEME: <primary theme from allowed list>\n'
        'DRIVERS: <short driver 1> | <short driver 2>\n'
        'GROUPS: 1:<THEME>:<+/-/=>, 2:<THEME>:<+/-/=>\n'
        'RISK: <one short forward-looking bear-case risk max 18 words>\n'
        'SUMMARY: <one short sentence max 25 words>';
  }

  /// Strictly parses small-LLM output and fills in any missing per-headline
  /// grouping deterministically so the systematic breakdown is always complete.
  static NewsLlmAnalysis? parseResponse(
    String? rawOutput, {
    required int fallbackScore,
    List<NewsHeadline> headlines = const <NewsHeadline>[],
    String modelName = defaultModelName,
  }) {
    if (rawOutput == null) return null;
    final trimmed = rawOutput.trim();
    if (trimmed.isEmpty) return null;

    final scoreMatch = RegExp(
      r'SCORE\s*[:=]\s*(\d{1,3})',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final parsedScore =
        scoreMatch != null ? int.tryParse(scoreMatch.group(1)!) : null;
    final clampedScore = (parsedScore ?? fallbackScore).clamp(5, 95);

    final stanceMatch = RegExp(
      r'STANCE\s*[:=]\s*(BULLISH|NEUTRAL|BEARISH)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final stance = stanceMatch != null
        ? _parseStance(stanceMatch.group(1)!)
        : _stanceFromScore(clampedScore);

    final themeMatch = RegExp(
      r'THEME\s*[:=]\s*([A-Z]+)',
      caseSensitive: false,
    ).firstMatch(trimmed);

    final driversMatch = RegExp(
      r'DRIVERS\s*[:=]\s*(.+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final drivers = <String>[];
    if (driversMatch != null) {
      for (final part in driversMatch.group(1)!.split(RegExp(r'[|;]'))) {
        final clean = _sanitizeText(part, maxLen: 76);
        if (clean.length >= 4 && drivers.length < 3) {
          drivers.add(clean);
        }
      }
    }

    // Parse per-headline GROUPS: 1:EARNINGS:+, 2:ANALYST:+
    final parsedGroups = <int, ({NewsCategory cat, NewsStance st})>{};
    final groupsMatch = RegExp(
      r'GROUPS\s*[:=]\s*(.+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (groupsMatch != null) {
      final tokenMatches = RegExp(
        r'(\d+)\s*:\s*([A-Za-z]+)\s*:\s*([+\-=])',
      ).allMatches(groupsMatch.group(1)!);
      for (final m in tokenMatches) {
        final idx = int.tryParse(m.group(1)!);
        if (idx == null || idx < 1) continue;
        final cat = _parseCategory(m.group(2)!);
        final st = switch (m.group(3)!) {
          '+' => NewsStance.bullish,
          '-' => NewsStance.bearish,
          _ => NewsStance.neutral,
        };
        parsedGroups[idx] = (cat: cat, st: st);
      }
    }

    final riskMatch = RegExp(
      r'^\s*RISK\s*[:=]\s*(.+)',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(trimmed);
    final parsedBearCase = riskMatch != null
        ? _sanitizeText(riskMatch.group(1)!, maxLen: 140)
        : null;

    String? summary;
    final summaryMatch = RegExp(
      r'SUMMARY\s*[:=]\s*(.+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (summaryMatch != null) {
      summary = _sanitizeText(summaryMatch.group(1)!, maxLen: 220);
    } else {
      final lines = trimmed
          .split('\n')
          .map((l) => l.trim())
          .where(
            (l) =>
                l.isNotEmpty &&
                !RegExp(
                  r'^(SCORE|STANCE|THEME|DRIVERS|GROUPS|RISK)\s*[:=]',
                  caseSensitive: false,
                ).hasMatch(l),
          )
          .toList(growable: false);
      if (lines.isNotEmpty) {
        summary = _sanitizeText(lines.first, maxLen: 220);
      }
    }

    if (summary == null || summary.length < 8) {
      return null;
    }

    final topHeadlines = headlines.take(6).toList(growable: false);
    final groupedItems = <NewsHeadlineInterpretation>[];
    for (var i = 0; i < topHeadlines.length; i++) {
      final h = topHeadlines[i];
      final llmGroup = parsedGroups[i + 1];
      groupedItems.add(
        NewsHeadlineInterpretation(
          headlineIndex: i + 1,
          title: h.title,
          publisher: h.publisher,
          category: llmGroup?.cat ?? classifyCategory(h.title),
          stance: llmGroup?.st ?? _stanceFromPolarity(h.sentimentScore),
          publishedAtUtc: h.publishedAtUtc,
          feedProvider: h.feedProvider,
        ),
      );
    }

    final primaryCategory = themeMatch != null
        ? _parseCategory(themeMatch.group(1)!)
        : _dominantCategory(groupedItems);

    return NewsLlmAnalysis(
      score: clampedScore,
      stance: stance,
      primaryCategory: primaryCategory,
      summary: summary,
      keyDrivers: drivers.isNotEmpty
          ? drivers
          : extractKeyDrivers(topHeadlines, isDanish: false),
      groupedItems: groupedItems,
      modelName: modelName,
      usedOnDeviceLlm: true,
      bearCase: (parsedBearCase != null && parsedBearCase.length >= 6)
          ? parsedBearCase
          : null,
    );
  }

  /// Builds a rich deterministic multi-source analysis when MediaPipe is not
  /// installed, extracting concrete catalysts (`keyDrivers`), multi-source
  /// corroboration counts, theme synthesis, and bear-case counterpoints.
  static NewsLlmAnalysis buildDeterministicAnalysis(
    NewsSentimentSummary base, {
    required bool isDanish,
  }) {
    final top = base.headlines.take(8).toList(growable: false);
    final grouped = <NewsHeadlineInterpretation>[
      for (var i = 0; i < top.length; i++)
        NewsHeadlineInterpretation(
          headlineIndex: i + 1,
          title: top[i].title,
          publisher: top[i].publisher,
          category: classifyCategory(top[i].title),
          stance: _stanceFromPolarity(top[i].sentimentScore),
          publishedAtUtc: top[i].publishedAtUtc,
          feedProvider: top[i].feedProvider,
        ),
    ];
    final stance = _stanceFromScore(base.score);
    final primary = _dominantCategory(grouped);
    final drivers = extractKeyDrivers(top, isDanish: isDanish);
    final summary = _buildMultiSourceSummary(
      base: base,
      stance: stance,
      primaryCategory: primary,
      isDanish: isDanish,
    );

    final bearishCandidates = top
        .where(
          (h) =>
              h.sentimentScore < 0 ||
              classifyCategory(h.title) == NewsCategory.risk,
        )
        .toList()
      ..sort((a, b) => a.sentimentScore.compareTo(b.sentimentScore));
    final bearCase = bearishCandidates.isNotEmpty
        ? _sanitizeText(
            '${bearishCandidates.first.title} (${bearishCandidates.first.publisher})',
            maxLen: 130,
          )
        : null;

    return NewsLlmAnalysis(
      score: base.score,
      stance: stance,
      primaryCategory: primary,
      summary: summary,
      keyDrivers: drivers,
      groupedItems: grouped,
      modelName: isDanish ? 'Multi-kilde analyse' : 'Multi-source analysis',
      usedOnDeviceLlm: false,
      bearCase: bearCase,
    );
  }

  /// Deterministically extracts up to 3 high-signal catalysts from the top headlines,
  /// prioritizing non-neutral material categories (Earnings, Product, Risk, Analyst).
  static List<String> extractKeyDrivers(
    List<NewsHeadline> headlines, {
    required bool isDanish,
  }) {
    if (headlines.isEmpty) return const <String>[];
    final scored = <({NewsHeadline item, NewsCategory cat, int priority})>[];
    for (final h in headlines) {
      final cat = classifyCategory(h.title);
      final catBonus = switch (cat) {
        NewsCategory.earnings => 5,
        NewsCategory.product => 4,
        NewsCategory.risk => 4,
        NewsCategory.analyst => 3,
        NewsCategory.macro => 2,
        NewsCategory.general => 0,
      };
      final polarityBonus = h.sentimentScore.abs() * 6;
      scored.add((item: h, cat: cat, priority: polarityBonus + catBonus));
    }
    scored.sort((a, b) => b.priority.compareTo(a.priority));

    final drivers = <String>[];
    final usedCategories = <NewsCategory>{};
    for (final entry in scored) {
      if (drivers.length >= 3) break;
      if (entry.priority <= 0 && drivers.isNotEmpty) continue;
      // Prefer diverse categories first when multiple themes are active.
      if (usedCategories.contains(entry.cat) &&
          scored.any((e) => !usedCategories.contains(e.cat) && e.priority > 0) &&
          drivers.length < 2) {
        continue;
      }
      usedCategories.add(entry.cat);
      final prefix = _shortCategoryPrefix(entry.cat, isDanish: isDanish);
      final conciseTitle = _sanitizeText(entry.item.title, maxLen: 64);
      drivers.add('$prefix: $conciseTitle');
    }
    return drivers;
  }

  static String _buildMultiSourceSummary({
    required NewsSentimentSummary base,
    required NewsStance stance,
    required NewsCategory primaryCategory,
    required bool isDanish,
  }) {
    final sourceCount = base.effectiveSourceCount;
    final themeName = _categorySummaryName(primaryCategory, isDanish: isDanish);
    final samplePublishers = base.headlines
        .map((h) => h.publisher.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .take(2)
        .join(', ');
    final sourceClauseDa = sourceCount > 1
        ? 'på tværs af $sourceCount kilder${samplePublishers.isNotEmpty ? ' (bl.a. $samplePublishers)' : ''}'
        : (samplePublishers.isNotEmpty ? 'fra $samplePublishers' : '');
    final sourceClauseEn = sourceCount > 1
        ? 'across $sourceCount sources${samplePublishers.isNotEmpty ? ' (incl. $samplePublishers)' : ''}'
        : (samplePublishers.isNotEmpty ? 'from $samplePublishers' : '');

    if (isDanish) {
      final lead = switch (stance) {
        NewsStance.bullish => 'Overvejende positiv nyhedsstrøm',
        NewsStance.bearish => 'Overvejende negativ nyhedsstrøm',
        NewsStance.neutral => 'Balanceret nyhedsbillede',
      };
      return _sanitizeText(
        '$lead $sourceClauseDa med fokus på $themeName — '
        '${base.bullishCount} positive og ${base.bearishCount} negative nyheder (score ${base.score}/100).',
        maxLen: 220,
      );
    } else {
      final lead = switch (stance) {
        NewsStance.bullish => 'Constructive news flow',
        NewsStance.bearish => 'Cautious/negative news flow',
        NewsStance.neutral => 'Balanced news picture',
      };
      return _sanitizeText(
        '$lead $sourceClauseEn centered on $themeName — '
        '${base.bullishCount} positive vs. ${base.bearishCount} negative headlines (score ${base.score}/100).',
        maxLen: 220,
      );
    }
  }

  static String _shortCategoryPrefix(
    NewsCategory category, {
    required bool isDanish,
  }) {
    if (isDanish) {
      return switch (category) {
        NewsCategory.earnings => 'Regnskab',
        NewsCategory.analyst => 'Analytikere',
        NewsCategory.product => 'Produkt',
        NewsCategory.macro => 'Makro',
        NewsCategory.risk => 'Risiko',
        NewsCategory.general => 'Marked',
      };
    }
    return switch (category) {
      NewsCategory.earnings => 'Earnings',
      NewsCategory.analyst => 'Analysts',
      NewsCategory.product => 'Product',
      NewsCategory.macro => 'Macro',
      NewsCategory.risk => 'Risk',
      NewsCategory.general => 'Market',
    };
  }

  static String _categorySummaryName(
    NewsCategory category, {
    required bool isDanish,
  }) {
    if (isDanish) {
      return switch (category) {
        NewsCategory.earnings => 'Regnskab & Guidance',
        NewsCategory.analyst => 'Analytikere & Kursmål',
        NewsCategory.product => 'Produkt & Kontrakter',
        NewsCategory.macro => 'Makro & Renter',
        NewsCategory.risk => 'Risiko & Regulering',
        NewsCategory.general => 'generelle markedsnyheder',
      };
    }
    return switch (category) {
      NewsCategory.earnings => 'Earnings & Guidance',
      NewsCategory.analyst => 'Analysts & Price Targets',
      NewsCategory.product => 'Product & Deals',
      NewsCategory.macro => 'Macro & Rates',
      NewsCategory.risk => 'Risk & Regulation',
      NewsCategory.general => 'general market coverage',
    };
  }

  /// Blends on-device LLM score (60%) with deterministic lexicon score (40%)
  /// and preserves the full systematic breakdown.
  static NewsSentimentSummary blendWithSummary(
    NewsSentimentSummary base,
    NewsLlmAnalysis analysis,
  ) {
    final blendedScore =
        ((analysis.score * 0.60) + (base.score * 0.40)).round().clamp(5, 95);
    final updatedAnalysis = NewsLlmAnalysis(
      score: blendedScore,
      stance: analysis.stance,
      primaryCategory: analysis.primaryCategory,
      summary: analysis.summary,
      keyDrivers: analysis.keyDrivers,
      groupedItems: analysis.groupedItems,
      modelName: analysis.modelName,
      usedOnDeviceLlm: analysis.usedOnDeviceLlm,
      bearCase: analysis.bearCase,
    );
    return base.copyWith(
      score: blendedScore,
      source: '${base.source} + MediaPipe LLM',
      aiSummary: analysis.summary,
      analyzedByLlm: true,
      structuredAnalysis: updatedAnalysis,
    );
  }

  /// Deterministic financial topic classifier for grouping headlines.
  static NewsCategory classifyCategory(String title) {
    final lower = title.toLowerCase();
    if (_matchesAny(lower, const [
      'earnings',
      'revenue',
      'profit',
      'guidance',
      'quarter',
      'q1',
      'q2',
      'q3',
      'q4',
      '10-q',
      '10-k',
      '20-f',
      'results of operations',
      'eps',
      'margin',
      'cash flow',
      'regnskab',
      'årsrapport',
      'kvartalsregnskab',
      'omsætning',
      'overskud',
      'årsforventning',
      'opjuster',
      'nedjuster',
      'dividend',
      'udbytte',
      'buyback',
      'aktietilbagekøb',
    ])) {
      return NewsCategory.earnings;
    }
    if (_matchesAny(lower, const [
      'upgrade',
      'downgrade',
      'price target',
      'buy rating',
      'slash their targets',
      'analyst',
      'rating',
      'outperform',
      'underperform',
      'bargain',
      'kursmål',
      'anbefaling',
      'købsanbefaling',
      'salgsanbefaling',
      'analytiker',
    ])) {
      return NewsCategory.analyst;
    }
    if (_matchesAny(lower, const [
      'fda',
      'eu approval',
      'approval',
      'launch',
      'contract',
      'material definitive agreement',
      'acquisition',
      'deal',
      'partner',
      'chip',
      'blackwell',
      'ai ',
      'drug',
      'trial',
      'wegovy',
      'ozempic',
      'semaglutid',
      'order',
      'godkendelse',
      'godkendt',
      'udvider adgang',
      'væksthåb',
      'kontrakt',
      'aftale',
      'lancering',
    ])) {
      return NewsCategory.product;
    }
    if (_matchesAny(lower, const [
      'lawsuit',
      'fined',
      'probe',
      'investigation',
      'recall',
      'antitrust',
      'pricing review',
      'restructuring',
      'impairment',
      'non-reliance',
      'restatement',
      'termination of material',
      'blade failure',
      'knækket vinge',
      'tariff',
      ' ban ',
      'banned',
      'layoff',
      'strike',
      'vingeknæk',
      'modsvar til',
      'retssag',
      'undersøgelse',
      'bøde',
      'told',
      'fyring',
      'advarsel',
      'risiko',
    ])) {
      return NewsCategory.risk;
    }
    if (_matchesAny(lower, const [
      'fed',
      'ecb',
      'inflation',
      'rate',
      'treasury',
      'vix',
      'gdp',
      'yield',
      'semiconductor sector',
      'rente',
      'centralbank',
      'nationalbank',
      'økonomi',
      'makro',
      'recession',
    ])) {
      return NewsCategory.macro;
    }
    return NewsCategory.general;
  }

  static bool _matchesAny(String text, List<String> needles) {
    for (final n in needles) {
      if (text.contains(n)) return true;
    }
    return false;
  }

  static NewsCategory _dominantCategory(
    List<NewsHeadlineInterpretation> items,
  ) {
    if (items.isEmpty) return NewsCategory.general;
    final counts = <NewsCategory, int>{};
    for (final item in items) {
      counts[item.category] = (counts[item.category] ?? 0) + 1;
    }
    var best = items.first.category;
    var bestCount = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestCount) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  static NewsStance _parseStance(String raw) => switch (raw.toUpperCase()) {
        'BULLISH' => NewsStance.bullish,
        'BEARISH' => NewsStance.bearish,
        _ => NewsStance.neutral,
      };

  static NewsStance _stanceFromScore(int score) {
    if (score >= 58) return NewsStance.bullish;
    if (score <= 42) return NewsStance.bearish;
    return NewsStance.neutral;
  }

  static NewsStance _stanceFromPolarity(int polarity) {
    if (polarity > 0) return NewsStance.bullish;
    if (polarity < 0) return NewsStance.bearish;
    return NewsStance.neutral;
  }

  static NewsCategory _parseCategory(String raw) => switch (raw.toUpperCase()) {
        'EARNINGS' => NewsCategory.earnings,
        'ANALYST' => NewsCategory.analyst,
        'PRODUCT' => NewsCategory.product,
        'MACRO' => NewsCategory.macro,
        'RISK' => NewsCategory.risk,
        _ => NewsCategory.general,
      };

  static String _sanitizeText(String raw, {required int maxLen}) {
    var clean = raw
        .replaceAll(RegExp(r'[\r\n]+'), ' ')
        .replaceAll(RegExp(r'[*_`#]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.startsWith('"') && clean.endsWith('"') && clean.length > 2) {
      clean = clean.substring(1, clean.length - 1).trim();
    }
    if (clean.length > maxLen) {
      clean = '${clean.substring(0, maxLen - 3).trim()}...';
    }
    return clean;
  }
}
