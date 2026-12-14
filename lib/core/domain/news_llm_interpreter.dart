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
  });

  final int headlineIndex;
  final String title;
  final String publisher;
  final NewsCategory category;
  final NewsStance stance;
}

/// Complete, systematic news interpretation produced by Qwen2.5-0.5B (MediaPipe)
/// or the deterministic fallback engine.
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
/// and hybrid sentiment blender for small on-device MediaPipe LLMs (Qwen2.5-0.5B).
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
    final top = headlines.take(5).toList(growable: false);
    final bulletLines = StringBuffer();
    for (var i = 0; i < top.length; i++) {
      bulletLines.writeln('${i + 1}. ${top[i].title}');
    }
    final langInstruction = isDa
        ? 'Write DRIVERS, RISK, and SUMMARY in clear, simple Danish.'
        : 'Write DRIVERS, RISK, and SUMMARY in clear, simple English.';

    return 'You are a systematic financial news analyst. '
        'Analyze these headlines for $companyName ($symbol):\n'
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
        final clean = _sanitizeText(part, maxLen: 72);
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

    final topHeadlines = headlines.take(5).toList(growable: false);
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
      keyDrivers: drivers,
      groupedItems: groupedItems,
      modelName: modelName,
      usedOnDeviceLlm: true,
      bearCase: (parsedBearCase != null && parsedBearCase.length >= 6)
          ? parsedBearCase
          : null,
    );
  }

  /// Builds a deterministic systematic grouping when MediaPipe is not yet downloaded,
  /// so the user always sees transparent category grouping and knows which engine ran.
  static NewsLlmAnalysis buildDeterministicAnalysis(
    NewsSentimentSummary base, {
    required bool isDanish,
  }) {
    final top = base.headlines.take(5).toList(growable: false);
    final grouped = <NewsHeadlineInterpretation>[
      for (var i = 0; i < top.length; i++)
        NewsHeadlineInterpretation(
          headlineIndex: i + 1,
          title: top[i].title,
          publisher: top[i].publisher,
          category: classifyCategory(top[i].title),
          stance: _stanceFromPolarity(top[i].sentimentScore),
        ),
    ];
    final stance = _stanceFromScore(base.score);
    final primary = _dominantCategory(grouped);
    final summary = isDanish
        ? '${base.bullishCount} positive og ${base.bearishCount} negative overskrifter (score ${base.score}/100).'
        : '${base.bullishCount} positive and ${base.bearishCount} negative headlines (score ${base.score}/100).';

    final bearishItem = grouped
        .where((g) => g.stance == NewsStance.bearish || g.category == NewsCategory.risk)
        .cast<NewsHeadlineInterpretation?>()
        .firstWhere((_) => true, orElse: () => null);
    final bearCase = bearishItem != null
        ? _sanitizeText(bearishItem.title, maxLen: 120)
        : null;

    return NewsLlmAnalysis(
      score: base.score,
      stance: stance,
      primaryCategory: primary,
      summary: summary,
      keyDrivers: const <String>[],
      groupedItems: grouped,
      modelName: isDanish ? 'Leksikon-baseline' : 'Lexicon baseline',
      usedOnDeviceLlm: false,
      bearCase: bearCase,
    );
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
      'eps',
      'regnskab',
      'omsætning',
      'overskud',
      'opjuster',
      'nedjuster',
      'dividend',
      'udbytte',
      'buyback',
    ])) {
      return NewsCategory.earnings;
    }
    if (_matchesAny(lower, const [
      'upgrade',
      'downgrade',
      'price target',
      'analyst',
      'rating',
      'outperform',
      'underperform',
      'kursmål',
      'anbefaling',
      'analytiker',
    ])) {
      return NewsCategory.analyst;
    }
    if (_matchesAny(lower, const [
      'fda',
      'approval',
      'launch',
      'contract',
      'deal',
      'partner',
      'chip',
      'ai ',
      'drug',
      'trial',
      'order',
      'godkendelse',
      'kontrakt',
      'aftale',
      'lancering',
    ])) {
      return NewsCategory.product;
    }
    if (_matchesAny(lower, const [
      'lawsuit',
      'fine',
      'probe',
      'recall',
      'antitrust',
      'tariff',
      'ban',
      'layoff',
      'strike',
      'retssag',
      'bøde',
      'told',
      'fyring',
      'risiko',
    ])) {
      return NewsCategory.risk;
    }
    if (_matchesAny(lower, const [
      'fed',
      'ecb',
      'inflation',
      'rate',
      'gdp',
      'yield',
      'rente',
      'centralbank',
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
