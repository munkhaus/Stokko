import 'currency.dart';
import 'signal_engine.dart';

enum TradeSide { buy, sell }

/// Immutable executed simulated trade stored in integer minor units.
class TradeRecord {
  const TradeRecord({
    required this.id,
    required this.timestampUtc,
    required this.symbol,
    required this.side,
    required this.shares,
    required this.executionPriceNativeMinor,
    required this.nativeCurrency,
    required this.baseCurrency,
    required this.grossBaseMinor,
    required this.feeBaseMinor,
    required this.netBaseMinor,
    required this.realizedPnlBaseMinor,
    required this.horizonAtTrade,
    required this.signalScoreAtTrade,
    this.executedByAi = false,
    this.decisionRationale = '',
  });

  final String id;
  final DateTime timestampUtc;
  final String symbol;
  final TradeSide side;
  final double shares;
  final int executionPriceNativeMinor;
  final PortfolioCurrency nativeCurrency;
  final PortfolioCurrency baseCurrency;
  final int grossBaseMinor;
  final int feeBaseMinor;
  final int netBaseMinor;
  final int realizedPnlBaseMinor;
  final InvestmentHorizon horizonAtTrade;
  final int signalScoreAtTrade;
  final bool executedByAi;
  final String decisionRationale;

  String toCsvRow() {
    String fmt(int minor) => (minor / 100.0).toStringAsFixed(2);
    return [
      id,
      timestampUtc.toIso8601String(),
      symbol,
      side.name.toUpperCase(),
      shares.toStringAsFixed(4),
      fmt(executionPriceNativeMinor),
      nativeCurrency.isoCode,
      baseCurrency.isoCode,
      fmt(grossBaseMinor),
      fmt(feeBaseMinor),
      fmt(netBaseMinor),
      fmt(realizedPnlBaseMinor),
      horizonAtTrade.name,
      signalScoreAtTrade.toString(),
    ].join(',');
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'timestampUtc': timestampUtc.toIso8601String(),
        'symbol': symbol,
        'side': side.name,
        'shares': shares,
        'executionPriceNativeMinor': executionPriceNativeMinor,
        'nativeCurrency': nativeCurrency.isoCode,
        'baseCurrency': baseCurrency.isoCode,
        'grossBaseMinor': grossBaseMinor,
        'feeBaseMinor': feeBaseMinor,
        'netBaseMinor': netBaseMinor,
        'realizedPnlBaseMinor': realizedPnlBaseMinor,
        'horizonAtTrade': horizonAtTrade.name,
        'signalScoreAtTrade': signalScoreAtTrade,
        'executedByAi': executedByAi,
        if (decisionRationale.isNotEmpty) 'decisionRationale': decisionRationale,
      };

  factory TradeRecord.fromJson(Map<String, dynamic> json) {
    return TradeRecord(
      id: json['id'] as String? ?? '',
      timestampUtc: DateTime.tryParse(json['timestampUtc'] as String? ?? '') ??
          DateTime.utc(2026, 1, 1),
      symbol: json['symbol'] as String? ?? '',
      side: json['side'] == 'sell' ? TradeSide.sell : TradeSide.buy,
      shares: (json['shares'] as num?)?.toDouble() ?? 0.0,
      executionPriceNativeMinor:
          (json['executionPriceNativeMinor'] as num?)?.toInt() ?? 0,
      nativeCurrency:
          PortfolioCurrency.fromIso(json['nativeCurrency'] as String? ?? 'USD'),
      baseCurrency:
          PortfolioCurrency.fromIso(json['baseCurrency'] as String? ?? 'DKK'),
      grossBaseMinor: (json['grossBaseMinor'] as num?)?.toInt() ?? 0,
      feeBaseMinor: (json['feeBaseMinor'] as num?)?.toInt() ?? 0,
      netBaseMinor: (json['netBaseMinor'] as num?)?.toInt() ?? 0,
      realizedPnlBaseMinor:
          (json['realizedPnlBaseMinor'] as num?)?.toInt() ?? 0,
      horizonAtTrade: InvestmentHorizon.values.firstWhere(
        (h) => h.name == json['horizonAtTrade'],
        orElse: () => InvestmentHorizon.mediumTerm,
      ),
      signalScoreAtTrade: (json['signalScoreAtTrade'] as num?)?.toInt() ?? 50,
      executedByAi: json['executedByAi'] as bool? ?? false,
      decisionRationale: json['decisionRationale'] as String? ?? '',
    );
  }
}
