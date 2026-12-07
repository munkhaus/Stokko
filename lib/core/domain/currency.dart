import 'package:kit_core_domain/kit_core_domain.dart';

/// Supported portfolio and global stock quote currencies (backed by live ECB FX).
enum PortfolioCurrency {
  dkk('DKK', 'kr.', true),
  usd('USD', '\$', false),
  eur('EUR', '€', false),
  gbp('GBP', '£', false),
  sek('SEK', 'kr', true),
  nok('NOK', 'kr', true);

  const PortfolioCurrency(this.isoCode, this.symbol, this.symbolAfter);

  final String isoCode;
  final String symbol;
  final bool symbolAfter;

  /// Primary currencies offered as base portfolio currencies in Onboarding.
  static const List<PortfolioCurrency> baseOptions = <PortfolioCurrency>[
    PortfolioCurrency.dkk,
    PortfolioCurrency.usd,
    PortfolioCurrency.eur,
  ];

  static PortfolioCurrency fromIso(String code) {
    final upper = code.trim().toUpperCase();
    if (upper == 'GBX' || upper == 'GBP') return PortfolioCurrency.gbp;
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
    this.usdToGbp = 0.77,
    this.usdToSek = 10.35,
    this.usdToNok = 9.89,
    required this.updatedAtUtc,
    this.source = 'ECB / Frankfurter',
  });

  /// Default fallback rates when offline.
  static final FxRates fallback = FxRates(
    usdToDkk: 6.88,
    usdToEur: 0.92,
    usdToGbp: 0.77,
    usdToSek: 10.35,
    usdToNok: 9.89,
    updatedAtUtc: DateTime.utc(2026, 12, 7, 12, 0),
    source: 'Offline Snapshot',
  );

  final double usdToDkk;
  final double usdToEur;
  final double usdToGbp;
  final double usdToSek;
  final double usdToNok;
  final DateTime updatedAtUtc;
  final String source;

  /// Exchange rate from [from] to [to] (major unit multiplier).
  double rate(PortfolioCurrency from, PortfolioCurrency to) {
    if (from == to) return 1.0;
    final fromPerUsd = _perUsd(from);
    final toPerUsd = _perUsd(to);
    return toPerUsd / fromPerUsd;
  }

  double _perUsd(PortfolioCurrency c) => switch (c) {
        PortfolioCurrency.usd => 1.0,
        PortfolioCurrency.dkk => usdToDkk,
        PortfolioCurrency.eur => usdToEur,
        PortfolioCurrency.gbp => usdToGbp,
        PortfolioCurrency.sek => usdToSek,
        PortfolioCurrency.nok => usdToNok,
      };

  /// Convert [minorUnits] in [from] currency to [to] minor units deterministically.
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
        'usdToGbp': usdToGbp,
        'usdToSek': usdToSek,
        'usdToNok': usdToNok,
        'updatedAtUtc': updatedAtUtc.toIso8601String(),
        'source': source,
      };

  factory FxRates.fromJson(Map<String, dynamic> json) {
    return FxRates(
      usdToDkk: (json['usdToDkk'] as num?)?.toDouble() ?? fallback.usdToDkk,
      usdToEur: (json['usdToEur'] as num?)?.toDouble() ?? fallback.usdToEur,
      usdToGbp: (json['usdToGbp'] as num?)?.toDouble() ?? fallback.usdToGbp,
      usdToSek: (json['usdToSek'] as num?)?.toDouble() ?? fallback.usdToSek,
      usdToNok: (json['usdToNok'] as num?)?.toDouble() ?? fallback.usdToNok,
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
    final isAnglo =
        currency == PortfolioCurrency.usd || currency == PortfolioCurrency.gbp;
    final thousandSep = isAnglo ? ',' : '.';
    final decimalSep = isAnglo ? '.' : ',';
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
