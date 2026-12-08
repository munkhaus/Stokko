import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/stock_quote.dart';

/// Single real-time trade tick pushed over Finnhub's free US WebSocket stream.
class FinnhubTradeTick {
  const FinnhubTradeTick({
    required this.symbol,
    required this.price,
    required this.timestampMs,
    required this.volume,
  });

  final String symbol;
  final double price;
  final int timestampMs;
  final double volume;
}

/// Applies a batch of live ticks to an existing quote map in integer minor units.
({Map<String, StockQuote> quotes, FinnhubTradeTick? latest, int applied})
    applyFinnhubTicksToQuotes({
  required Map<String, StockQuote> currentQuotes,
  required List<FinnhubTradeTick> ticks,
  required DateTime evalUtc,
}) {
  final next = Map<String, StockQuote>.from(currentQuotes);
  FinnhubTradeTick? latest;
  var applied = 0;
  for (final tick in ticks) {
    final existing = next[tick.symbol];
    if (existing == null) continue;
    final newPriceMinor = (tick.price * 100.0).round();
    if (newPriceMinor <= 0) continue;
    next[tick.symbol] = existing.copyWith(
      priceMinor: newPriceMinor,
      providerName: 'Finnhub Live WS',
      freshness: DataFreshness.live,
      fetchedAtUtc: evalUtc,
    );
    latest = tick;
    applied++;
  }
  return (quotes: next, latest: latest, applied: applied);
}

/// Filters candidate symbols that have cleared the per-symbol anti-overtrading cooldown.
List<String> filterCooldownEligibleSymbols({
  required Iterable<String> symbols,
  required Map<String, DateTime> lastTradeBySymbol,
  required DateTime evalUtc,
  int cooldownSeconds = 120,
}) {
  return symbols.where((sym) {
    final last = lastTradeBySymbol[sym];
    return last == null || evalUtc.difference(last).inSeconds >= cooldownSeconds;
  }).toList(growable: false);
}

/// Zero-dependency real-time WebSocket client for Finnhub (`wss://ws.finnhub.io`).
/// Streams live tick-by-tick US stock trades (up to 50 symbols free) with
/// per-symbol 1-second coalescing and automatic reconnect.
class FinnhubWebSocketClient {
  FinnhubWebSocketClient({
    this.onTicks,
    this.onConnectionChanged,
  });

  final void Function(List<FinnhubTradeTick> ticks)? onTicks;
  final void Function(bool connected)? onConnectionChanged;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _flushTimer;

  String _apiKey = '';
  List<String> _symbols = const <String>[];
  bool _connected = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  final Map<String, FinnhubTradeTick> _pendingBySymbol =
      <String, FinnhubTradeTick>{};

  bool get isConnected => _connected;

  /// Pure parser for Finnhub WebSocket trade frames (`{"type":"trade","data":[...]}`).
  static List<FinnhubTradeTick> parseTradeMessage(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return const <FinnhubTradeTick>[];
      if (decoded['type'] != 'trade') return const <FinnhubTradeTick>[];
      final data = decoded['data'];
      if (data is! List) return const <FinnhubTradeTick>[];

      final latestBySym = <String, FinnhubTradeTick>{};
      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;
        final sym = (item['s'] as String?)?.trim().toUpperCase();
        final price = (item['p'] as num?)?.toDouble();
        final ts = (item['t'] as num?)?.toInt() ?? 0;
        final vol = (item['v'] as num?)?.toDouble() ?? 0.0;
        if (sym == null || sym.isEmpty || price == null || price <= 0) {
          continue;
        }
        latestBySym[sym] = FinnhubTradeTick(
          symbol: sym,
          price: price,
          timestampMs: ts,
          volume: vol,
        );
      }
      return latestBySym.values.toList(growable: false);
    } catch (_) {
      return const <FinnhubTradeTick>[];
    }
  }

  /// Connects (or reconnects) to Finnhub WebSocket for the given US symbols.
  Future<void> connect({
    required String apiKey,
    required List<String> symbols,
  }) async {
    final trimmedKey = apiKey.trim();
    final usSymbols = symbols
        .where((s) => !s.contains('.') && s.trim().isNotEmpty)
        .take(30)
        .toList(growable: false);

    if (trimmedKey.isEmpty || usSymbols.isEmpty) {
      await disconnect();
      return;
    }

    if (_connected &&
        _apiKey == trimmedKey &&
        _sameSymbols(_symbols, usSymbols)) {
      return;
    }

    await disconnect();
    _apiKey = trimmedKey;
    _symbols = usSymbols;
    _disposed = false;
    await _openSocket();
  }

  Future<void> _openSocket() async {
    if (_disposed || _apiKey.isEmpty || _symbols.isEmpty) return;
    try {
      final ws = await WebSocket.connect(
        'wss://ws.finnhub.io?token=$_apiKey',
      ).timeout(const Duration(seconds: 10));
      if (_disposed) {
        await ws.close();
        return;
      }
      _socket = ws;
      _connected = true;
      _reconnectAttempt = 0;
      onConnectionChanged?.call(true);

      for (final sym in _symbols) {
        ws.add(jsonEncode(<String, String>{'type': 'subscribe', 'symbol': sym}));
      }

      _flushTimer?.cancel();
      _flushTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_pendingBySymbol.isEmpty) return;
        final batch = _pendingBySymbol.values.toList(growable: false);
        _pendingBySymbol.clear();
        onTicks?.call(batch);
      });

      _subscription = ws.listen(
        (dynamic message) {
          if (message is! String) return;
          final ticks = parseTradeMessage(message);
          for (final t in ticks) {
            _pendingBySymbol[t.symbol] = t;
          }
        },
        onError: (_) => _handleDrop(),
        onDone: _handleDrop,
        cancelOnError: true,
      );
    } catch (_) {
      _handleDrop();
    }
  }

  void _handleDrop() {
    if (_connected) {
      _connected = false;
      onConnectionChanged?.call(false);
    }
    _subscription?.cancel();
    _subscription = null;
    _socket = null;
    _flushTimer?.cancel();
    _flushTimer = null;

    if (_disposed || _apiKey.isEmpty) return;
    _reconnectAttempt = (_reconnectAttempt + 1).clamp(1, 5);
    final delaySec = 3 * _reconnectAttempt;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      unawaited(_openSocket());
    });
  }

  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _flushTimer?.cancel();
    _flushTimer = null;
    _pendingBySymbol.clear();
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _socket?.close();
    } catch (_) {
      _socket = null;
    }
    _socket = null;
    if (_connected) {
      _connected = false;
      onConnectionChanged?.call(false);
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
  }

  static bool _sameSymbols(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
