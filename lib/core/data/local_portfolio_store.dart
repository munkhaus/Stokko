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

  Future<PersistedStokkoData?> loadBackupFile() async => null;
  Future<String?> saveBackupFile(PersistedStokkoData data) async => null;
}

class FileLocalPortfolioStore implements LocalPortfolioStore {
  static const String _fileName = 'stokko_state_v1.json';
  static const String _backupFileName = 'stokko_backup.json';
  static const String _restoredBackupFileName = 'stokko_backup_restored.json';

  Future<File> _resolveFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<Directory?> _resolveBackupDirectory() async {
    try {
      if (Platform.isAndroid) {
        final ext = await getExternalStorageDirectory();
        if (ext != null) return ext;
      }
      return await getApplicationDocumentsDirectory();
    } on Exception {
      return null;
    }
  }

  Future<File?> _resolveBackupFile() async {
    final dir = await _resolveBackupDirectory();
    if (dir == null) return null;
    return File('${dir.path}/$_backupFileName');
  }

  @override
  Future<PersistedStokkoData?> load() async {
    try {
      final file = await _resolveFile();
      PersistedStokkoData? existing;
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        existing = PersistedStokkoData.fromJson(decoded);
      }
      final isFreshUnonboarded = existing == null ||
          (!existing.portfolio.onboardingCompleted &&
              existing.portfolio.positions.isEmpty &&
              existing.portfolio.trades.isEmpty);
      if (isFreshUnonboarded) {
        // On a fresh/un-onboarded install, automatically recover from an
        // external `stokko_backup.json` if present, then rename it so it
        // runs only once.
        final backupFile = await _resolveBackupFile();
        if (backupFile != null && await backupFile.exists()) {
          final raw = await backupFile.readAsString();
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> &&
              decoded['portfolio'] is Map<String, dynamic>) {
            final restored = PersistedStokkoData.fromJson(decoded);
            await save(restored);
            try {
              await backupFile.rename(
                '${backupFile.parent.path}/$_restoredBackupFileName',
              );
            } on Exception {
              // Non-fatal if rename fails; internal state is already saved.
            }
            return restored;
          }
        }
      }
      return existing;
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

  @override
  Future<PersistedStokkoData?> loadBackupFile() async {
    try {
      final backupFile = await _resolveBackupFile();
      if (backupFile == null || !await backupFile.exists()) return null;
      final raw = await backupFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> ||
          decoded['portfolio'] is! Map<String, dynamic>) {
        return null;
      }
      return PersistedStokkoData.fromJson(decoded);
    } on Exception {
      return null;
    }
  }

  @override
  Future<String?> saveBackupFile(PersistedStokkoData data) async {
    try {
      final backupFile = await _resolveBackupFile();
      if (backupFile == null) return null;
      await backupFile.parent.create(recursive: true);
      await backupFile.writeAsString(jsonEncode(data.toJson()));
      return backupFile.path;
    } on Exception {
      return null;
    }
  }
}

class InMemoryPortfolioStore implements LocalPortfolioStore {
  PersistedStokkoData? _stored;
  PersistedStokkoData? _backup;

  @override
  Future<PersistedStokkoData?> load() async => _stored;

  @override
  Future<void> save(PersistedStokkoData data) async {
    _stored = data;
  }

  @override
  Future<PersistedStokkoData?> loadBackupFile() async => _backup;

  @override
  Future<String?> saveBackupFile(PersistedStokkoData data) async {
    _backup = data;
    return 'memory://stokko_backup.json';
  }
}
