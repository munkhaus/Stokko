/// Pure-Dart quantitative Day Trading evaluator:
/// - Session VWAP (Volume-Weighted Average Price) from 5-minute OHLCV candles
/// - Intraday ATR % (Average True Range) for volatility-aware stop sizing
/// - Hard risk controls: 1:2 Risk-Reward (-2% SL / +4% TP), -3% daily loss limit,
///   and open-exchange-only session gating.
class IntradayBar {
  const IntradayBar({
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final double high;
  final double low;
  final double close;
  final double volume;
}

class IntradayVwapSnapshot {
  const IntradayVwapSnapshot({
    required this.symbol,
    required this.vwap,
    required this.lastPrice,
    required this.vwapDeviationPct,
    required this.intradayAtrPct,
    required this.barCount,
  });

  final String symbol;
  final double vwap;
  final double lastPrice;
  final double vwapDeviationPct;
  final double intradayAtrPct;
  final int barCount;

  /// True when price holds cleanly above session VWAP without being overextended (> +3.5%).
  bool get isHealthyAboveVwap =>
      vwapDeviationPct >= 0.05 && vwapDeviationPct <= 3.5;
}

abstract final class DayTradingEngine {
  static const double stopLossPct = 2.0; // -2.0% mechanical intraday stop
  static const double takeProfitPct = 4.0; // +4.0% target (exact 1:2 R:R)
  static const double dailyLossLimitPct = -3.0; // Halt new buys at -3% daily P&L

  /// Computes session VWAP and intraday ATR % from 5-minute OHLCV bars.
  static IntradayVwapSnapshot? evaluateIntradayBars(
    String symbol,
    List<IntradayBar> bars,
  ) {
    if (bars.isEmpty) return null;
    var pvSum = 0.0;
    var volSum = 0.0;
    var trSum = 0.0;
    double? prevClose;

    for (final b in bars) {
      if (b.close <= 0) continue;
      final typical = (b.high + b.low + b.close) / 3.0;
      final vol = b.volume > 0 ? b.volume : 1.0;
      pvSum += typical * vol;
      volSum += vol;

      final range = (b.high - b.low).abs();
      final highPrev = prevClose != null ? (b.high - prevClose).abs() : 0.0;
      final lowPrev = prevClose != null ? (b.low - prevClose).abs() : 0.0;
      final tr = [range, highPrev, lowPrev].reduce((a, c) => a > c ? a : c);
      trSum += tr;
      prevClose = b.close;
    }

    if (volSum <= 0 || prevClose == null || prevClose <= 0) return null;
    final vwap = pvSum / volSum;
    final last = prevClose;
    final devPct = vwap > 0 ? ((last - vwap) / vwap) * 100.0 : 0.0;
    final atrPct = ((trSum / bars.length) / last) * 100.0;

    return IntradayVwapSnapshot(
      symbol: symbol,
      vwap: double.parse(vwap.toStringAsFixed(2)),
      lastPrice: double.parse(last.toStringAsFixed(2)),
      vwapDeviationPct: double.parse(devPct.toStringAsFixed(2)),
      intradayAtrPct: double.parse(atrPct.toStringAsFixed(2)),
      barCount: bars.length,
    );
  }
}
