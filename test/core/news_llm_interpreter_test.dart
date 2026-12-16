import 'package:test/test.dart';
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
      NewsHeadline(
        title: 'EU regulators open pricing review into obesity drugs',
        publisher: 'Financial Times',
        publishedAtUtc: DateTime.utc(2026, 12, 8, 7, 0),
        sentimentScore: -1,
      ),
    ];

    test('buildPrompt requests structured Danish output with themes and groups', () {
      final prompt = NewsLlmInterpreter.buildPrompt(
        symbol: 'NOVO-B.CO',
        companyName: 'Novo Nordisk B',
        headlines: sampleHeadlines,
        languageCode: 'da',
      );
      expect(prompt, contains('Novo Nordisk B (NOVO-B.CO)'));
      expect(prompt, contains('Danish'));
      expect(prompt, contains('SCORE:'));
      expect(prompt, contains('STANCE:'));
      expect(prompt, contains('THEME:'));
      expect(prompt, contains('DRIVERS:'));
      expect(prompt, contains('GROUPS:'));
      expect(prompt, contains('SUMMARY:'));
    });

    test('parseResponse extracts clamped score, stance, theme, drivers, and grouped headlines', () {
      final parsed = NewsLlmInterpreter.parseResponse(
        'SCORE: 108\n'
        'STANCE: BULLISH\n'
        'THEME: EARNINGS\n'
        'DRIVERS: Opjusteret årsforventning | Højere kursmål fra analytikere\n'
        'GROUPS: 1:EARNINGS:+, 2:ANALYST:+, 3:RISK:-\n'
        'SUMMARY: **Stærk opjustering** fra Novo Nordisk opvejer regulatorisk støj.\n',
        fallbackScore: 60,
        headlines: sampleHeadlines,
      );
      expect(parsed, isNotNull);
      expect(parsed!.score, 95); // clamped to [5, 95]
      expect(parsed.stance, NewsStance.bullish);
      expect(parsed.primaryCategory, NewsCategory.earnings);
      expect(parsed.keyDrivers, hasLength(2));
      expect(parsed.groupedItems, hasLength(3));
      expect(parsed.byCategory[NewsCategory.earnings], hasLength(1));
      expect(parsed.byCategory[NewsCategory.analyst], hasLength(1));
      expect(parsed.byCategory[NewsCategory.risk], hasLength(1));
      expect(
        parsed.summary,
        'Stærk opjustering fra Novo Nordisk opvejer regulatorisk støj.',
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

    test('blendWithSummary combines 60% LLM + 40% lexicon score and preserves systematic groups', () {
      final base = NewsSentimentSummary(
        symbol: 'NOVO-B.CO',
        score: 70,
        bullishCount: 2,
        bearishCount: 1,
        headlines: sampleHeadlines,
        source: 'Google News RSS',
        updatedAtUtc: DateTime.utc(2026, 12, 8, 8, 5),
      );
      final llm = NewsLlmInterpreter.parseResponse(
        'SCORE: 85\n'
        'STANCE: BULLISH\n'
        'THEME: EARNINGS\n'
        'DRIVERS: Opjustering | Stærkt Wegovy-salg\n'
        'GROUPS: 1:EARNINGS:+, 2:ANALYST:+, 3:RISK:-\n'
        'SUMMARY: Opjustering og stærkt Wegovy-salg styrker casen på kort sigt.\n',
        fallbackScore: 70,
        headlines: sampleHeadlines,
      )!;

      final blended = NewsLlmInterpreter.blendWithSummary(base, llm);
      // 85 * 0.60 + 70 * 0.40 = 51 + 28 = 79
      expect(blended.score, 79);
      expect(blended.analyzedByLlm, isTrue);
      expect(blended.aiSummary, llm.summary);
      expect(blended.structuredAnalysis, isNotNull);
      expect(blended.structuredAnalysis!.byCategory.keys, contains(NewsCategory.earnings));
      expect(blended.source, contains('MediaPipe LLM'));
    });

    test('buildDeterministicAnalysis groups headlines into themes and extracts catalysts & multi-source summary without LLM', () {
      final base = NewsSentimentSummary(
        symbol: 'NOVO-B.CO',
        score: 65,
        bullishCount: 2,
        bearishCount: 1,
        headlines: sampleHeadlines,
        source: 'Seeking Alpha + Børsen + Google News',
        sourceProviders: const <String>[
          'Seeking Alpha',
          'Børsen',
          'Google News',
        ],
        updatedAtUtc: DateTime.utc(2026, 12, 8, 8, 5),
      );
      final det = NewsLlmInterpreter.buildDeterministicAnalysis(
        base,
        isDanish: true,
      );
      expect(det.usedOnDeviceLlm, isFalse);
      expect(det.modelName, 'Multi-kilde analyse');
      expect(det.groupedItems, hasLength(3));
      expect(det.keyDrivers, isNotEmpty);
      expect(det.keyDrivers.first, contains('Regnskab:'));
      expect(det.summary, contains('3 kilder'));
      expect(det.byCategory[NewsCategory.earnings], hasLength(1));
      expect(det.byCategory[NewsCategory.analyst], hasLength(1));
      expect(det.bearCase, contains('pricing review'));
    });

    test('parseResponse extracts optional forward-looking RISK line as bearCase', () {
      final parsed = NewsLlmInterpreter.parseResponse(
        'SCORE: 74\n'
        'STANCE: BULLISH\n'
        'THEME: EARNINGS\n'
        'DRIVERS: Stærk vækst | Opjustering\n'
        'GROUPS: 1:EARNINGS:+, 2:ANALYST:+, 3:RISK:-\n'
        'RISK: Regulatorisk prispres i EU kan dæmpe marginen på sigt.\n'
        'SUMMARY: Stærk vækst og opjustering driver casen.\n',
        fallbackScore: 65,
        headlines: sampleHeadlines,
      );
      expect(parsed, isNotNull);
      expect(
        parsed!.bearCase,
        'Regulatorisk prispres i EU kan dæmpe marginen på sigt.',
      );
    });
  });
}
