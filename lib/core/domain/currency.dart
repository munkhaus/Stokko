import 'package:kit_core_domain/kit_core_domain.dart';

/// Supported base and quote currencies for Stokko.
enum PortfolioCurrency {
  dkk('DKK', 'kr.', true),
  usd('USD', '\$', false),
  eur('EUR', '€', false);

  const PortfolioCurrency(this.isoCode, this.symbol, this.symbolAfter);

  final String isoCode;
  final String symbol;
  final bool symbolAfter;

  static PortfolioCurrency fromIso(String code) {
    final upper = code.trim().toUpperCase();
    for (final c in PortfolioCurrency.values) {
      if (c.isoCode == upper) return c;
    }
    return PortfolioCurrency.usd;
  }
}

/// Deterministic FX table relative to 1 USD, used for minor-unit conversions.
class FxRates {
  const FxRates({
    required this.usdToDkk,
    required this.usdToEur,
    required this.updatedAtUtc,
    this.source = 'ECB / Frankfurter',
  });

  /// Default fallback rates when offline.
  static final FxRates fallback = FxRates(
    usdToDkk: 6.92,
    usdToEur: 0.927,
    updatedAtUtc: DateTime.utc(2026, 12, 7, 12, 0),
    source: 'Offline Snapshot',
  );

  final double usdToDkk;
  final double usdToEur;
  final DateTime updatedAtUtc;
  final String source;

  /// Exchange rate from [from] to [to] (major unit multiplier).
  double rate(PortfolioCurrency from, PortfolioCurrency to) {
    if (from == to) return 1.0;
    final fromPerUsd = switch (from) {
      PortfolioCurrency.usd => 1.0,
      PortfolioCurrency.dkk => usdToDkk,
      PortfolioCurrency.eur => usdToEur,
    };
    final toPerUsd = switch (to) {
      PortfolioCurrency.usd => 1.0,
      PortfolioCurrency.dkk => usdToDkk,
      PortfolioCurrency.eur => usdToEur,
    };
    return toPerUsd / fromPerUsd;
  }

  /// Convert [amount] in [from] minor units to [to] minor units deterministically.
  int convertMinor(
    int minorUnits,
    PortfolioCurrency from,
    PortfolioCurrency to,
  ) {
    if (from == to) return minorUnits;
    return (minorUnits * rate(from, to)).round();
  }

  MinorUnitMoney convertMoney(MinorUnitMoney money, PortfolioCurrency to) {
    final from = PortfolioCurrency.fromIso(money.currencyCode);
    final converted = convertMinor(money.minorUnits, from, to);
    return MinorUnitMoney(converted, to.isoCode);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'usdToDkk': usdToDkk,
        'usdToEur': usdToEur,
        'updatedAtUtc': updatedAtUtc.toIso8601String(),
        'source': source,
      };

  factory FxRates.fromJson(Map<String, dynamic> json) {
    return FxRates(
      usdToDkk: (json['usdToDkk'] as num?)?.toDouble() ?? fallback.usdToDkk,
      usdToEur: (json['usdToEur'] as num?)?.toDouble() ?? fallback.usdToEur,
      updatedAtUtc: DateTime.tryParse(json['updatedAtUtc'] as String? ?? '') ??
          fallback.updatedAtUtc,
      source: json['source'] as String? ?? fallback.source,
    );
  }
}

/// Formats integer minor units without floating-point accumulation drift.
abstract final class MoneyFormatter {
  static String format(
    int minorUnits,
    PortfolioCurrency currency, {
    bool showSign = false,
    bool compact = false,
  }) {
    final isNeg = minorUnits < 0;
    final absMinor = minorUnits.abs();
    final sign = isNeg
        ? '-'
        : (showSign && absMinor > 0)
            ? '+'
            : '';

    if (compact && absMinor >= 100000000) {
      final millions = (absMinor / 100000000.0).toStringAsFixed(2);
      return currency.symbolAfter
          ? '$sign$millions M ${currency.symbol}'
          : '$sign${currency.symbol}${millions}M';
    }

    final whole = absMinor ~/ 100;
    final frac = (absMinor % 100).toString().padLeft(2, '0');
    final thousandSep = currency == PortfolioCurrency.usd ? ',' : '.';
    final decimalSep = currency == PortfolioCurrency.usd ? '.' : ',';
    final wholeStr = _groupThousands(whole, thousandSep);
    final number = '$wholeStr$decimalSep$frac';
    if (currency.symbolAfter) {
      return '$sign$number ${currency.symbol}';
    }
    return '$sign${currency.symbol}$number';
  }

  static String formatPct(double pct, {bool showSign = true}) {
    final sign = showSign && pct > 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(2)}%';
  }

  static String _groupThousands(int value, String sep) {
    final s = value.toString();
    final buf = StringBuffer();
    final rem = s.length % 3;
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (i - rem) % 3 == 0) {
        buf.write(sep);
      }
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
