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

/// Single news headline fetched from Google News RSS or Yahoo Finance RSS.
class NewsHeadline {
  const NewsHeadline({
    required this.title,
    required this.publisher,
    required this.publishedAtUtc,
    required this.sentimentScore,
  });

  final String title;
  final String publisher;
  final DateTime publishedAtUtc;

  /// Deterministic polarity in [-2, +2].
  final int sentimentScore;
}

/// Aggregated financial news sentiment (deterministic lexicon + optional on-device MediaPipe LLM).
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

  NewsSentimentSummary copyWith({
    int? score,
    String? source,
    String? aiSummary,
    bool? analyzedByLlm,
    NewsLlmAnalysis? structuredAnalysis,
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
    );
  }
}

/// 100% deterministic financial headline sentiment analyzer (zero LLM hallucination).
abstract final class NewsSentimentAnalyzer {
  static const List<String> _bullishTerms = <String>[
    'beat',
    'beats',
    'surge',
    'surges',
    'rally',
    'upgrade',
    'upgraded',
    'outperform',
    'record',
    'growth',
    'raises guidance',
    'raise guidance',
    'buyback',
    'dividend hike',
    'approval',
    'approved',
    'breakthrough',
    'strong demand',
    'bullish',
    'soars',
    'jumps',
    'profit rises',
    'opjusterer',
    'rekord',
    'rekordresultat',
    'vækst',
    'købsanbefaling',
    'løfter kursmål',
    'overskud',
    'udbytte',
    'stiger',
  ];

  static const List<String> _bearishTerms = <String>[
    'miss',
    'misses',
    'plunge',
    'plunges',
    'downgrade',
    'downgraded',
    'underperform',
    'lawsuit',
    'probe',
    'investigation',
    'recall',
    'cuts guidance',
    'cut guidance',
    'warning',
    'layoffs',
    'slump',
    'falls',
    'drops',
    'decline',
    'bearish',
    'fine',
    'antitrust',
    'margin compression',
    'capex surge',
    'market share loss',
    'disruption',
    'slowing growth',
    'headwind',
    'headwinds',
    'pricing pressure',
    'nedjusterer',
    'fald',
    'falder',
    'tab',
    'underskud',
    'salgsanbefaling',
    'sænker kursmål',
    'advarsel',
    'marginpres',
    'modvind',
  ];

  static int scoreHeadlineText(String title) {
    final lower = title.toLowerCase();
    var polarity = 0;
    for (final term in _bullishTerms) {
      if (lower.contains(term)) polarity += 1;
    }
    for (final term in _bearishTerms) {
      if (lower.contains(term)) polarity -= 1;
    }
    return polarity.clamp(-2, 2);
  }

  static NewsSentimentSummary summarize({
    required String symbol,
    required List<NewsHeadline> headlines,
    required String source,
    required DateTime updatedAtUtc,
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
      );
    }
    var sumPolarity = 0;
    var bullish = 0;
    var bearish = 0;
    for (final h in headlines) {
      sumPolarity += h.sentimentScore;
      if (h.sentimentScore > 0) bullish++;
      if (h.sentimentScore < 0) bearish++;
    }
    final avgPolarity = sumPolarity / headlines.length; // [-2.0 .. +2.0]
    final score = (52.0 + (avgPolarity * 22.0)).round().clamp(12, 92);
    return NewsSentimentSummary(
      symbol: symbol,
      score: score,
      bullishCount: bullish,
      bearishCount: bearish,
      headlines: headlines,
      source: source,
      updatedAtUtc: updatedAtUtc,
    );
  }
}
