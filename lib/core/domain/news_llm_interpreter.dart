import 'market_intelligence.dart';

/// Structured result parsed from the on-device MediaPipe LLM news interpreter.
class NewsLlmAnalysis {
  const NewsLlmAnalysis({
    required this.score,
    required this.summary,
  });

  /// Clamped 5-95 sentiment score produced by the on-device LLM.
  final int score;

  /// Short plain-language takeaway (<= 220 chars).
  final String summary;
}

/// Pure-Dart prompt builder, strict response parser, and hybrid sentiment blender
/// for small on-device MediaPipe LLMs (e.g., Qwen2.5-0.5B-Instruct).
abstract final class NewsLlmInterpreter {
  /// Builds a concise prompt tailored for small 0.5B-1B instruction models.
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
        ? 'Write SUMMARY in clear, simple Danish (1 short sentence, max 25 words).'
        : 'Write SUMMARY in clear, simple English (1 short sentence, max 25 words).';

    return 'You are a concise financial news analyst. '
        'Analyze these headlines for $companyName ($symbol):\n'
        '$bulletLines'
        'Rate overall stock impact from 0 (very negative) to 100 (very positive), where 50 is neutral.\n'
        '$langInstruction\n'
        'Reply in EXACTLY two lines:\n'
        'SCORE: <integer 0-100>\n'
        'SUMMARY: <one short sentence>';
  }

  /// Strictly parses small-LLM output and guards against malformed/hallucinated text.
  static NewsLlmAnalysis? parseResponse(
    String? rawOutput, {
    required int fallbackScore,
  }) {
    if (rawOutput == null) return null;
    final trimmed = rawOutput.trim();
    if (trimmed.isEmpty) return null;

    final scoreMatch = RegExp(
      r'SCORE\s*[:=]\s*(\d{1,3})',
      caseSensitive: false,
    ).firstMatch(trimmed);
    final parsedScore = scoreMatch != null
        ? int.tryParse(scoreMatch.group(1)!)
        : null;
    final clampedScore = (parsedScore ?? fallbackScore).clamp(5, 95);

    String? summary;
    final summaryMatch = RegExp(
      r'SUMMARY\s*[:=]\s*(.+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (summaryMatch != null) {
      summary = _sanitizeSummary(summaryMatch.group(1)!);
    } else {
      // Fallback: pick first non-SCORE line that looks like a real sentence.
      final lines = trimmed
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty && !l.toUpperCase().startsWith('SCORE'))
          .toList(growable: false);
      if (lines.isNotEmpty) {
        summary = _sanitizeSummary(lines.first);
      }
    }

    if (summary == null || summary.length < 8) {
      return null;
    }

    return NewsLlmAnalysis(
      score: clampedScore,
      summary: summary,
    );
  }

  /// Blends on-device LLM score (60%) with deterministic lexicon score (40%)
  /// so a small model adds nuance without destabilizing the signal engine.
  static NewsSentimentSummary blendWithSummary(
    NewsSentimentSummary base,
    NewsLlmAnalysis analysis,
  ) {
    final blendedScore =
        ((analysis.score * 0.60) + (base.score * 0.40)).round().clamp(5, 95);
    return base.copyWith(
      score: blendedScore,
      source: '${base.source} + MediaPipe LLM',
      aiSummary: analysis.summary,
      analyzedByLlm: true,
    );
  }

  static String _sanitizeSummary(String raw) {
    var clean = raw
        .replaceAll(RegExp(r'[\r\n]+'), ' ')
        .replaceAll(RegExp(r'[*_`#]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.startsWith('"') && clean.endsWith('"') && clean.length > 2) {
      clean = clean.substring(1, clean.length - 1).trim();
    }
    if (clean.length > 220) {
      clean = '${clean.substring(0, 217).trim()}...';
    }
    return clean;
  }
}
