import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/currency.dart';
import '../domain/paper_portfolio.dart';
import '../services/live_market_client.dart';

/// Persisted local app snapshot (100% on-device, zero cloud lock-in).
class PersistedStokkoData {
  const PersistedStokkoData({
    required this.portfolio,
    required this.fxRates,
    required this.apiConfig,
    required this.localeCode,
    required this.darkMode,
  });

  final PaperPortfolioState portfolio;
  final FxRates fxRates;
  final MarketApiConfig apiConfig;
  final String localeCode;
  final bool darkMode;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'portfolio': portfolio.toJson(),
        'fxRates': fxRates.toJson(),
        'apiConfig': apiConfig.toJson(),
        'localeCode': localeCode,
        'darkMode': darkMode,
      };

  factory PersistedStokkoData.fromJson(Map<String, dynamic> json) {
    return PersistedStokkoData(
      portfolio: PaperPortfolioState.fromJson(
        json['portfolio'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      fxRates: FxRates.fromJson(
        json['fxRates'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      apiConfig: MarketApiConfig.fromJson(
        json['apiConfig'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      localeCode: json['localeCode'] as String? ?? 'da',
      darkMode: json['darkMode'] as bool? ?? false,
    );
  }
}

/// Abstract local persistence contract (file-backed in app, in-memory in tests).
abstract class LocalPortfolioStore {
  Future<PersistedStokkoData?> load();
  Future<void> save(PersistedStokkoData data);
}

class FileLocalPortfolioStore implements LocalPortfolioStore {
  static const String _fileName = 'stokko_state_v1.json';

  Future<File> _resolveFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  @override
  Future<PersistedStokkoData?> load() async {
    try {
      final file = await _resolveFile();
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PersistedStokkoData.fromJson(decoded);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> save(PersistedStokkoData data) async {
    try {
      final file = await _resolveFile();
      await file.writeAsString(jsonEncode(data.toJson()));
    } on Exception {
      // Non-fatal persistence failure; state remains live in memory.
    }
  }
}

class InMemoryPortfolioStore implements LocalPortfolioStore {
  PersistedStokkoData? _stored;

  @override
  Future<PersistedStokkoData?> load() async => _stored;

  @override
  Future<void> save(PersistedStokkoData data) async {
    _stored = data;
  }
}
