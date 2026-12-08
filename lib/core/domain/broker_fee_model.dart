import 'dart:math' as math;

import 'currency.dart';
import 'stock_quote.dart';

/// Pure-Dart realistic retail brokerage fee model based on 2026 Danish/EU
/// standard schedules (Nordnet Standard, Saxo Bank Classic, Danske Bank):
/// - Nordic stocks (.CO, .ST, .OL): 0.10% commission, min. 29 kr. DKK
/// - Foreign stocks (US/EU/Asia): 0.15% commission, min. 29 kr. DKK / $2 / €3
/// - Automatic FX conversion spread: 0.25% when asset currency != base currency
/// - Local financial transaction tax on buys: UK 0.50% (.L), France 0.40% (.PA)
abstract final class BrokerFeeModel {
  static const int domesticFeeBps = 10; // 0.10% (Nordnet / DK standard)
  static const int foreignFeeBps = 15; // 0.15% (Nordnet US / EU standard)
  static const int fxConversionBps = 25; // 0.25% (Nordnet & Saxo automatic FX)
  static const int ukStampDutyBps = 50; // 0.50% UK Stamp Duty on buys
  static const int frFttBps = 40; // 0.40% French FTT on buys
  static const int defaultSlippageBps = 5; // 0.05% half-spread

  static int minFeeMinorFor(PortfolioCurrency currency) => switch (currency) {
        PortfolioCurrency.dkk => 2900, // 29.00 kr.
        PortfolioCurrency.usd => 200, // $2.00
        PortfolioCurrency.eur => 300, // €3.00
        PortfolioCurrency.gbp => 200, // £2.00
        PortfolioCurrency.sek => 3900, // 39.00 kr
        PortfolioCurrency.nok => 3900, // 39.00 kr
      };

  static bool isNordicSymbol(String symbol) {
    final s = symbol.toUpperCase();
    return s.endsWith('.CO') || s.endsWith('.ST') || s.endsWith('.OL');
  }

  /// Calculates realistic total trade fee in integer base-currency minor units.
  static int calculateTradeFeeMinor({
    required int grossBaseMinor,
    required StockQuote quote,
    required PortfolioCurrency baseCurrency,
    required bool isBuy,
    required bool feeEnabled,
  }) {
    if (!feeEnabled || grossBaseMinor <= 0) return 0;

    final commBps = isNordicSymbol(quote.symbol) ? domesticFeeBps : foreignFeeBps;
    final commissionMinor = math.max(
      minFeeMinorFor(baseCurrency),
      (grossBaseMinor * commBps / 10000.0).round(),
    );

    final fxMinor = quote.currency != baseCurrency
        ? (grossBaseMinor * fxConversionBps / 10000.0).round()
        : 0;

    var taxMinor = 0;
    if (isBuy) {
      final upper = quote.symbol.toUpperCase();
      if (upper.endsWith('.L')) {
        taxMinor = (grossBaseMinor * ukStampDutyBps / 10000.0).round();
      } else if (upper.endsWith('.PA')) {
        taxMinor = (grossBaseMinor * frFttBps / 10000.0).round();
      }
    }

    return commissionMinor + fxMinor + taxMinor;
  }

  /// Total round-trip cost (buy + sell fees + 2x spread) as a % of trade value.
  static double roundTripFeeDragPct({
    required int tradeValueBaseMinor,
    required StockQuote quote,
    required PortfolioCurrency baseCurrency,
    required bool feeEnabled,
  }) {
    if (!feeEnabled || tradeValueBaseMinor <= 0) return 0.0;
    final buyFee = calculateTradeFeeMinor(
      grossBaseMinor: tradeValueBaseMinor,
      quote: quote,
      baseCurrency: baseCurrency,
      isBuy: true,
      feeEnabled: true,
    );
    final sellFee = calculateTradeFeeMinor(
      grossBaseMinor: tradeValueBaseMinor,
      quote: quote,
      baseCurrency: baseCurrency,
      isBuy: false,
      feeEnabled: true,
    );
    final feePct = ((buyFee + sellFee) / tradeValueBaseMinor) * 100.0;
    const spreadPct = (defaultSlippageBps * 2) / 100.0;
    return feePct + spreadPct;
  }
}
