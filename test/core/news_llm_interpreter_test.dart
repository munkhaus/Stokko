import 'package:flutter_test/flutter_test.dart';
import 'package:stokko/core/domain/market_intelligence.dart';
import 'package:stokko/core/domain/news_llm_interpreter.dart';

void main() {
  group('NewsLlmInterpreter (On-Device MediaPipe News AI)', () {
    final sampleHeadlines = <NewsHeadline>[
      NewsHeadline(
        title: 'Novo Nordisk raises full-year guidance after strong Wegovy sales',
        publisher: 'Reuters',
        publishedAtUtc: DateTime.utc(2026, 12, 8, 8, 0),
        sentimentScore: 2,
      ),
      NewsHeadline(
        title: 'Analysts lift price targets on Novo Nordisk',
        publisher: 'Bloomberg',
        publishedAtUtc: DateTime.utc(2026, 12, 8, 7, 30),
        sentimentScore: 1,
      ),
    ];

    test('buildPrompt requests Danish summary when languageCode is da', () {
      final prompt = NewsLlmInterpreter.buildPrompt(
        symbol: 'NOVO-B.CO',
        companyName: 'Novo Nordisk B',
        headlines: sampleHeadlines,
        languageCode: 'da',
      );
      expect(prompt, contains('Novo Nordisk B (NOVO-B.CO)'));
      expect(prompt, contains('Danish'));
      expect(prompt, contains('SCORE:'));
      expect(prompt, contains('SUMMARY:'));
    });

    test('parseResponse extracts clamped score and sanitized summary', () {
      final parsed = NewsLlmInterpreter.parseResponse(
        'SCORE: 108\nSUMMARY: **Stærk opjustering** fra Novo Nordisk løfter forventningerne.\n',
        fallbackScore: 60,
      );
      expect(parsed, isNotNull);
      expect(parsed!.score, 95); // clamped to [5, 95]
      expect(
        parsed.summary,
        'Stærk opjustering fra Novo Nordisk løfter forventningerne.',
      );
    });

    test('parseResponse returns null safely on empty or garbage output', () {
      expect(
        NewsLlmInterpreter.parseResponse('', fallbackScore: 50),
        isNull,
      );
      expect(
        NewsLlmInterpreter.parseResponse('SCORE: 72\n', fallbackScore: 50),
        isNull,
      );
    });

    test('blendWithSummary combines 60% LLM + 40% lexicon score and attaches aiSummary', () {
      final base = NewsSentimentSummary(
        symbol: 'NOVO-B.CO',
        score: 70,
        bullishCount: 2,
        bearishCount: 0,
        headlines: sampleHeadlines,
        source: 'Google News RSS',
        updatedAtUtc: DateTime.utc(2026, 12, 8, 8, 5),
      );
      const llm = NewsLlmAnalysis(
        score: 85,
        summary: 'Opjustering og stærkt Wegovy-salg styrker casen på kort sigt.',
      );

      final blended = NewsLlmInterpreter.blendWithSummary(base, llm);
      // 85 * 0.60 + 70 * 0.40 = 51 + 28 = 79
      expect(blended.score, 79);
      expect(blended.analyzedByLlm, isTrue);
      expect(blended.aiSummary, llm.summary);
      expect(blended.source, contains('MediaPipe LLM'));
    });
  });
}
