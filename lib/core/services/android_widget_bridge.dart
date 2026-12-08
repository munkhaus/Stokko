import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/currency.dart';
import '../domain/paper_portfolio.dart';
import '../domain/signal_engine.dart';
import '../domain/stock_quote.dart';

/// Lightweight Flutter -> Android Home Screen Widget bridge.
/// Silently no-ops on non-Android platforms or headless tests.
abstract final class AndroidWidgetBridge {
  static const MethodChannel _channel =
      MethodChannel('com.munkhaus.stokko/widget');

  static Future<void> syncSnapshot({
    required PaperPortfolioState portfolio,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required FxRates fx,
    required bool isDanish,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final totalWealth = portfolio.totalWealthMinor(quotes, fx);
      final totalReturn = portfolio.totalReturnMinor(quotes, fx);
      final totalReturnPct = portfolio.totalReturnPct(quotes, fx);
      final todayDelta = portfolio.todayChangeMinor(quotes, fx);
      final todayPct = portfolio.todayChangePct(quotes, fx);
      final signal = totalReturn != 0 ? totalReturn : todayDelta;

      final direction = signal > 0 ? 'up' : (signal < 0 ? 'down' : 'flat');
      final directionLabel = switch (direction) {
        'up' => isDanish ? '↗ På vej op · Live' : '↗ Trending up · Live',
        'down' => isDanish ? '↘ På vej ned · Live' : '↘ Trending down · Live',
        _ => isDanish ? '● Stabil · Live' : '● Flat · Live',
      };

      final signTotal = totalReturnPct >= 0 ? '+' : '';
      final signToday = todayPct >= 0 ? '+' : '';
      final returnLine = isDanish
          ? 'Afkast: $signTotal${totalReturnPct.toStringAsFixed(2)}% · I dag: $signToday${todayPct.toStringAsFixed(2)}%'
          : 'Return: $signTotal${totalReturnPct.toStringAsFixed(2)}% · Today: $signToday${todayPct.toStringAsFixed(2)}%';

      final topBuys = assessments.values
          .where(
            (a) =>
                a.stance == SignalStance.strongBuy ||
                a.stance == SignalStance.buy,
          )
          .toList()
        ..sort((a, b) => b.score.compareTo(a.score));

      final topAdvice = topBuys.isNotEmpty
          ? '${isDanish ? 'KØB' : 'BUY'}: ${topBuys.take(2).map((a) => '${a.symbol} (${a.score})').join(' · ')}'
          : (isDanish ? 'Ingen aktive købssignaler' : 'No active buy signals');

      final holdingsPayload = portfolio.positions.values
          .map(
            (p) => <String, dynamic>{
              'symbol': p.symbol,
              'shares': p.shares,
              'totalCostBaseMinor': p.totalCostBaseMinor,
            },
          )
          .toList(growable: false);

      final now = DateTime.now();
      final stamp =
          '${isDanish ? 'Kl. ' : ''}${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      await _channel.invokeMethod<void>('syncWidgetSnapshot', <String, dynamic>{
        'totalWealthFormatted':
            MoneyFormatter.format(totalWealth, portfolio.baseCurrency),
        'returnLine': returnLine,
        'direction': direction,
        'directionLabel': directionLabel,
        'topAdvice': topAdvice,
        'updatedAt': stamp,
        'baseCurrency': portfolio.baseCurrency.isoCode,
        'startingCapitalMinor': portfolio.startingCapitalMinor,
        'cashMinor': portfolio.cashMinor,
        'holdingsJson': jsonEncode(holdingsPayload),
      });
    } on MissingPluginException {
      // Expected on iOS, Linux, and headless unit/widget tests.
    } on PlatformException {
      // Never block app persistence if widget host is unavailable.
    } on FlutterError {
      // Pure-Dart unit tests without ServicesBinding initialized.
    }
  }
}
