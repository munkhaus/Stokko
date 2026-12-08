import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/market_intelligence.dart';
import '../domain/news_llm_interpreter.dart';

/// Live installation & download status of the optional on-device MediaPipe LLM.
class NewsLlmStatus {
  const NewsLlmStatus({
    this.supported = false,
    this.downloaded = false,
    this.downloading = false,
    this.progressPct = 0,
    this.sizeBytes = 546660344,
    this.modelName = 'Qwen2.5-0.5B (MediaPipe)',
    this.error,
  });

  final bool supported;
  final bool downloaded;
  final bool downloading;
  final int progressPct;
  final int sizeBytes;
  final String modelName;
  final String? error;

  bool get isReady => supported && downloaded && !downloading;

  int get sizeMb => (sizeBytes / (1024 * 1024)).round();

  factory NewsLlmStatus.fromMap(Map<Object?, Object?> raw) {
    return NewsLlmStatus(
      supported: raw['supported'] as bool? ?? false,
      downloaded: raw['downloaded'] as bool? ?? false,
      downloading: raw['downloading'] as bool? ?? false,
      progressPct: (raw['progressPct'] as num?)?.toInt() ?? 0,
      sizeBytes: (raw['sizeBytes'] as num?)?.toInt() ?? 546660344,
      modelName: raw['modelName'] as String? ?? 'Qwen2.5-0.5B (MediaPipe)',
      error: raw['error'] as String?,
    );
  }
}

/// Platform bridge to Android's native MediaPipe LLM Inference API (`tasks-genai`).
/// Gracefully degrades on non-Android platforms or in pure-Dart/widget tests.
class MediaPipeNewsLlmService {
  const MediaPipeNewsLlmService();

  static const MethodChannel _channel = MethodChannel(
    'com.munkhaus.stokko/news_llm',
  );

  Future<NewsLlmStatus> getStatus() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getStatus',
      );
      if (raw == null) return const NewsLlmStatus();
      return NewsLlmStatus.fromMap(raw);
    } on MissingPluginException {
      return const NewsLlmStatus();
    } on PlatformException {
      return const NewsLlmStatus();
    } on FlutterError {
      return const NewsLlmStatus();
    }
  }

  Future<bool> startDownload() async {
    try {
      return await _channel.invokeMethod<bool>('downloadModel') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on FlutterError {
      return false;
    }
  }

  Future<bool> deleteModel() async {
    try {
      return await _channel.invokeMethod<bool>('deleteModel') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on FlutterError {
      return false;
    }
  }

  /// Runs on-device MediaPipe LLM interpretation on live RSS headlines and blends
  /// the result with the deterministic baseline summary.
  Future<NewsSentimentSummary?> interpretNews({
    required String symbol,
    required String companyName,
    required NewsSentimentSummary baseSummary,
    required String languageCode,
  }) async {
    if (baseSummary.headlines.isEmpty) return null;
    final prompt = NewsLlmInterpreter.buildPrompt(
      symbol: symbol,
      companyName: companyName,
      headlines: baseSummary.headlines,
      languageCode: languageCode,
    );
    try {
      final raw = await _channel.invokeMethod<String>(
        'analyzeHeadlines',
        <String, Object?>{'prompt': prompt},
      );
      final parsed = NewsLlmInterpreter.parseResponse(
        raw,
        fallbackScore: baseSummary.score,
        headlines: baseSummary.headlines,
      );
      if (parsed == null) return null;
      return NewsLlmInterpreter.blendWithSummary(baseSummary, parsed);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on FlutterError {
      return null;
    }
  }
}
