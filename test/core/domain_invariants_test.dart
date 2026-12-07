import 'package:flutter_test/flutter_test.dart';
import 'package:stokko/core/data/seed_market_catalog.dart';
import 'package:stokko/core/domain/currency.dart';
import 'package:stokko/core/domain/paper_portfolio.dart';
import 'package:stokko/core/domain/signal_engine.dart';

void main() {
  group('Currency & FxRates minor-unit invariants', () {
    test('identity conversion preserves exact integer minor units', () {
      final fx = FxRates.fallback;
      expect(
        fx.convertMinor(123456, PortfolioCurrency.dkk, PortfolioCurrency.dkk),
        123456,
      );
      expect(
        fx.convertMinor(50000, PortfolioCurrency.usd, PortfolioCurrency.usd),
        50000,
      );
    });

    test('USD to DKK conversion is deterministic and positive', () {
      final fx = FxRates.fallback;
      final dkk = fx.convertMinor(
        10000, // $100.00
        PortfolioCurrency.usd,
        PortfolioCurrency.dkk,
      );
      expect(dkk, 69200);
    });

    test('MoneyFormatter formats DKK and USD accurately', () {
      expect(
        MoneyFormatter.format(10000000, PortfolioCurrency.dkk),
        '100.000,00 kr.',
      );
      expect(
        MoneyFormatter.format(-25050, PortfolioCurrency.usd),
        '-\$250.50',
      );
      expect(
        MoneyFormatter.format(5000, PortfolioCurrency.eur, showSign: true),
        '+€50,00',
      );
    });
  });

  group('QuantitativeSignalEngine invariants', () {
    test('all seed stocks produce bounded scores [0..100] and valid weights', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      for (final horizon in InvestmentHorizon.values) {
        for (final quote in quotes.values) {
          final res = QuantitativeSignalEngine.evaluate(quote, horizon);
          expect(res.score, inInclusiveRange(0, 100));
          expect(res.confidencePct, inInclusiveRange(35, 95));
          expect(
            res.targetAllocationPct,
            inInclusiveRange(0.0, QuantitativeSignalEngine.maxSinglePositionWeightPct),
          );
          final totalWeight =
              res.factors.fold<int>(0, (sum, f) => sum + f.weightPct);
          expect(totalWeight, 100);
        }
      }
    });

    test('horizon switching meaningfully alters signal weights and rankings', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final tsla = quotes['TSLA']!;
      final shortEval = QuantitativeSignalEngine.evaluate(
        tsla,
        InvestmentHorizon.shortTerm,
      );
      final longEval = QuantitativeSignalEngine.evaluate(
        tsla,
        InvestmentHorizon.longTerm,
      );
      expect(
        shortEval.factors.map((f) => f.id).toList(),
        isNot(equals(longEval.factors.map((f) => f.id).toList())),
      );
      expect(shortEval.score, isNot(equals(longEval.score)));
    });

    test('RSI stays within [0, 100] on monotonic uptrend and downtrend', () {
      final up = List<double>.generate(30, (i) => 100.0 + i * 2.0);
      final down = List<double>.generate(30, (i) => 200.0 - i * 2.0);
      expect(QuantitativeSignalEngine.computeRsi14(up), closeTo(100.0, 0.01));
      expect(QuantitativeSignalEngine.computeRsi14(down), closeTo(0.0, 0.01));
    });
  });

  group('PaperTradingEngine minor-unit accounting invariants', () {
    test('buy deducts exact gross+fee, updates GAK, and sell realizes exact P&L', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final novo = quotes['NOVO-B.CO']!;
      final eval = QuantitativeSignalEngine.evaluate(
        novo,
        InvestmentHorizon.mediumTerm,
      );
      final initial = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 10000000, // 100,000.00 kr.
      );

      final previewBuy = PaperTradingEngine.previewOrder(
        state: initial,
        quote: novo,
        side: TradeSide.buy,
        shares: 20,
        fx: fx,
        allQuotes: quotes,
      );
      expect(previewBuy.canExecute, isTrue);
      expect(previewBuy.feeBaseMinor, greaterThanOrEqualTo(2900));

      final afterBuy = PaperTradingEngine.executeOrder(
        state: initial,
        quote: novo,
        side: TradeSide.buy,
        shares: 20,
        fx: fx,
        allQuotes: quotes,
        assessment: eval,
        nowUtc: DateTime.utc(2026, 12, 7, 15, 0),
      );

      expect(afterBuy.cashMinor, initial.cashMinor - previewBuy.netBaseMinor);
      expect(afterBuy.positions['NOVO-B.CO']!.shares, 20.0);
      expect(
        afterBuy.positions['NOVO-B.CO']!.totalCostBaseMinor,
        previewBuy.netBaseMinor,
      );
      expect(afterBuy.trades.length, 1);

      // Simulate +10% price rise and sell half (10 shares).
      final risenNovo = novo.copyWith(
        priceMinor: (novo.priceMinor * 1.10).round(),
      );
      final nextQuotes = Map.of(quotes)..['NOVO-B.CO'] = risenNovo;

      final afterSell = PaperTradingEngine.executeOrder(
        state: afterBuy,
        quote: risenNovo,
        side: TradeSide.sell,
        shares: 10,
        fx: fx,
        allQuotes: nextQuotes,
        assessment: eval,
        nowUtc: DateTime.utc(2026, 12, 7, 16, 0),
      );

      expect(afterSell.positions['NOVO-B.CO']!.shares, 10.0);
      expect(afterSell.realizedPnlMinor, greaterThan(0));
      expect(afterSell.trades.length, 2);

      // CSV export preserves exact header + 2 rows.
      final csv = PaperTradingEngine.exportLedgerCsv(afterSell.trades);
      final lines = csv.trim().split('\n');
      expect(lines.length, 3);
      expect(lines.first, contains('realized_pnl_base'));
      expect(lines[1], contains('SELL'));
      expect(lines[2], contains('BUY'));
    });

    test('blocks buy exceeding cash and sell exceeding held shares', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final maersk = quotes['MAERSK-B.CO']!;
      final initial = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 500000, // 5,000 kr. (less than 1 Maersk share)
      );

      final tooExpensive = PaperTradingEngine.previewOrder(
        state: initial,
        quote: maersk,
        side: TradeSide.buy,
        shares: 1,
        fx: fx,
        allQuotes: quotes,
      );
      expect(tooExpensive.canExecute, isFalse);
      expect(tooExpensive.errorCode, 'insufficient_cash');

      final noShares = PaperTradingEngine.previewOrder(
        state: initial,
        quote: maersk,
        side: TradeSide.sell,
        shares: 1,
        fx: fx,
        allQuotes: quotes,
      );
      expect(noShares.canExecute, isFalse);
      expect(noShares.errorCode, 'insufficient_shares');
    });

    test('WealthOptimizer builds non-empty ranked buy plan for cash-heavy portfolio', () {
      final quotes = SeedMarketCatalog.buildDefaultQuotes();
      final fx = FxRates.fallback;
      final initial = PaperPortfolioState.initial(
        currency: PortfolioCurrency.dkk,
        startingCapitalMinor: 20000000,
      );
      final assessments = {
        for (final q in quotes.values)
          q.symbol: QuantitativeSignalEngine.evaluate(q, initial.horizon),
      };

      final plan = PaperTradingEngine.buildWealthPlan(
        state: initial,
        quotes: quotes,
        assessments: assessments,
        fx: fx,
      );
      expect(plan, isNotEmpty);
      expect(plan.every((a) => a.side == TradeSide.buy), isTrue);
      expect(plan.every((a) => a.targetWeightPct <= 25.0), isTrue);
    });
  });
}
