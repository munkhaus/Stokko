import 'dart:math' as math;

import 'package:kit_core_domain/kit_core_domain.dart';

import 'ai_assistant_tuning.dart';
import 'ai_learning_loop.dart';
import 'broker_fee_model.dart';
import 'currency.dart';
import 'investment_profile.dart';
import 'signal_engine.dart';
import 'stock_quote.dart';
import 'trade_record.dart';
import 'wealth_plan_builder.dart';

export 'ai_assistant_tuning.dart';
export 'trade_record.dart';
export 'wealth_plan_builder.dart';

/// Simulated open holding tracked with exact minor-unit GAK cost basis
/// and optional automatic Stop-Loss / Take-Profit guardrails.
class HoldingPosition {
  const HoldingPosition({
    required this.symbol,
    required this.shares,
    required this.totalCostBaseMinor,
    this.stopLossBaseMinor,
    this.takeProfitBaseMinor,
    this.entryFactorScores = const <String, int>{},
  });

  final String symbol;
  final double shares;

  /// Exact cumulative cost basis (including buy fees) in base currency minor units.
  final int totalCostBaseMinor;

  /// Optional auto-sell Stop-Loss trigger price per share (base currency minor units).
  final int? stopLossBaseMinor;

  /// Optional auto-sell Take-Profit trigger price per share (base currency minor units).
  final int? takeProfitBaseMinor;

  /// Snapshot of factor scores at entry so the AI learning loop can attribute wins/losses.
  final Map<String, int> entryFactorScores;

  bool get hasGuardrails =>
      stopLossBaseMinor != null || takeProfitBaseMinor != null;

  int get averageCostBaseMinor =>
      shares > 0 ? (totalCostBaseMinor / shares).round() : 0;

  int marketValueBaseMinor(int liveSharePriceBaseMinor) =>
      (shares * liveSharePriceBaseMinor).round();

  int unrealizedPnlBaseMinor(int liveSharePriceBaseMinor) =>
      marketValueBaseMinor(liveSharePriceBaseMinor) - totalCostBaseMinor;

  double unrealizedPnlPct(int liveSharePriceBaseMinor) {
    if (totalCostBaseMinor <= 0) return 0.0;
    return (unrealizedPnlBaseMinor(liveSharePriceBaseMinor) /
            totalCostBaseMinor) *
        100.0;
  }

  HoldingPosition copyWith({
    double? shares,
    int? totalCostBaseMinor,
    int? stopLossBaseMinor,
    int? takeProfitBaseMinor,
    Map<String, int>? entryFactorScores,
    bool clearGuardrails = false,
  }) {
    return HoldingPosition(
      symbol: symbol,
      shares: shares ?? this.shares,
      totalCostBaseMinor: totalCostBaseMinor ?? this.totalCostBaseMinor,
      stopLossBaseMinor:
          clearGuardrails ? null : (stopLossBaseMinor ?? this.stopLossBaseMinor),
      takeProfitBaseMinor: clearGuardrails
          ? null
          : (takeProfitBaseMinor ?? this.takeProfitBaseMinor),
      entryFactorScores: entryFactorScores ?? this.entryFactorScores,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'symbol': symbol,
        'shares': shares,
        'totalCostBaseMinor': totalCostBaseMinor,
        if (stopLossBaseMinor != null) 'stopLossBaseMinor': stopLossBaseMinor,
        if (takeProfitBaseMinor != null)
          'takeProfitBaseMinor': takeProfitBaseMinor,
        if (entryFactorScores.isNotEmpty)
          'entryFactorScores': entryFactorScores,
      };

  factory HoldingPosition.fromJson(Map<String, dynamic> json) {
    final rawScores =
        json['entryFactorScores'] as Map<String, dynamic>? ?? const {};
    final scores = <String, int>{};
    for (final e in rawScores.entries) {
      final v = (e.value as num?)?.toInt();
      if (v != null) scores[e.key] = v;
    }
    return HoldingPosition(
      symbol: json['symbol'] as String? ?? '',
      shares: (json['shares'] as num?)?.toDouble() ?? 0.0,
      totalCostBaseMinor: (json['totalCostBaseMinor'] as num?)?.toInt() ?? 0,
      stopLossBaseMinor: (json['stopLossBaseMinor'] as num?)?.toInt(),
      takeProfitBaseMinor: (json['takeProfitBaseMinor'] as num?)?.toInt(),
      entryFactorScores: scores,
    );
  }
}

/// Pre-trade validation and exact cost preview.
class OrderPreview {
  const OrderPreview({
    required this.symbol,
    required this.side,
    required this.shares,
    required this.fillPriceNativeMinor,
    required this.fillPriceBaseMinor,
    required this.grossBaseMinor,
    required this.feeBaseMinor,
    required this.netBaseMinor,
    required this.projectedWeightPct,
    required this.concentrationWarning,
    required this.canExecute,
    this.errorCode,
  });

  final String symbol;
  final TradeSide side;
  final double shares;
  final int fillPriceNativeMinor;
  final int fillPriceBaseMinor;
  final int grossBaseMinor;
  final int feeBaseMinor;
  final int netBaseMinor;
  final double projectedWeightPct;
  final bool concentrationWarning;
  final bool canExecute;

  /// Null when valid; otherwise 'invalid_quantity', 'insufficient_cash', 'insufficient_shares'.
  final String? errorCode;
}

/// Ranked simulated trade action produced by the Wealth Optimizer.
class WealthActionSuggestion {
  const WealthActionSuggestion({
    required this.symbol,
    required this.side,
    required this.suggestedAmountBaseMinor,
    required this.suggestedShares,
    required this.signalScore,
    required this.stance,
    required this.currentWeightPct,
    required this.targetWeightPct,
    this.isRebalanceTrim = false,
  });

  final String symbol;
  final TradeSide side;
  final int suggestedAmountBaseMinor;
  final double suggestedShares;
  final int signalScore;
  final SignalStance stance;
  final double currentWeightPct;
  final double targetWeightPct;

  /// True when this sell is a technical over-concentration rebalance rather than
  /// a bearish signal exit or rotation — excluded from AI learning loop penalties.
  final bool isRebalanceTrim;
}

/// Complete immutable paper-trading portfolio state.
class PaperPortfolioState {
  const PaperPortfolioState({
    required this.baseCurrency,
    required this.startingCapitalMinor,
    required this.cashMinor,
    required this.horizon,
    required this.feeEnabled,
    required this.positions,
    required this.trades,
    this.profileType = InvestmentProfileType.localAiDynamic,
    this.aiAutoTradeEnabled = false,
    this.tuning = AiAssistantTuning.defaults,
    this.learningState = const AiLearningState(),
    this.watchlist = const <String>{'NOVO-B.CO', 'NVDA', 'ASML.AS'},
    this.benchmarkStartPriceMinor,
    this.onboardingCompleted = false,
  });

  factory PaperPortfolioState.initial({
    PortfolioCurrency currency = PortfolioCurrency.dkk,
    int startingCapitalMinor = 10000000, // 100,000.00 kr.
    InvestmentHorizon horizon = InvestmentHorizon.mediumTerm,
    InvestmentProfileType profileType = InvestmentProfileType.localAiDynamic,
    bool aiAutoTradeEnabled = false,
    AiAssistantTuning tuning = AiAssistantTuning.defaults,
    AiLearningState learningState = const AiLearningState(),
    Set<String> watchlist = const <String>{'NOVO-B.CO', 'NVDA', 'ASML.AS'},
    int? benchmarkStartPriceMinor,
    bool onboardingCompleted = false,
  }) {
    return PaperPortfolioState(
      baseCurrency: currency,
      startingCapitalMinor: startingCapitalMinor,
      cashMinor: startingCapitalMinor,
      horizon: horizon,
      feeEnabled: true,
      positions: const <String, HoldingPosition>{},
      trades: const <TradeRecord>[],
      profileType: profileType,
      aiAutoTradeEnabled: aiAutoTradeEnabled,
      tuning: tuning,
      learningState: learningState,
      watchlist: watchlist,
      benchmarkStartPriceMinor: benchmarkStartPriceMinor,
      onboardingCompleted: onboardingCompleted,
    );
  }

  final PortfolioCurrency baseCurrency;
  final int startingCapitalMinor;
  final int cashMinor;
  final InvestmentHorizon horizon;
  final bool feeEnabled;
  final Map<String, HoldingPosition> positions;
  final List<TradeRecord> trades;
  final InvestmentProfileType profileType;

  /// When true, Stokko's on-device strategy engine automatically executes planned
  /// paper trades on every live quote refresh cycle; when false, it pauses and waits for user approval.
  final bool aiAutoTradeEnabled;
  final AiAssistantTuning tuning;
  final AiLearningState learningState;
  final Set<String> watchlist;

  /// SPY price in minor USD when portfolio was initialized, for alpha vs S&P 500.
  final int? benchmarkStartPriceMinor;
  final bool onboardingCompleted;

  MinorUnitMoney get cashMoney =>
      MinorUnitMoney(cashMinor, baseCurrency.isoCode);

  int get realizedPnlMinor {
    var sum = 0;
    for (final t in trades) {
      sum += t.realizedPnlBaseMinor;
    }
    return sum;
  }

  /// Total cumulative simulated fees (brokerage, FX, stamp duty) paid across all trades.
  int get totalFeesPaidMinor {
    var sum = 0;
    for (final t in trades) {
      sum += t.feeBaseMinor;
    }
    return sum;
  }

  /// Total unrealized P&L across all currently open holdings.
  int totalUnrealizedPnlMinor(Map<String, StockQuote> quotes, FxRates fx) {
    var sum = 0;
    for (final pos in positions.values) {
      final q = quotes[pos.symbol];
      if (q == null) continue;
      final liveBase = fx.convertMinor(q.priceMinor, q.currency, baseCurrency);
      sum += pos.unrealizedPnlBaseMinor(liveBase);
    }
    return sum;
  }

  int holdingsMarketValueMinor(Map<String, StockQuote> quotes, FxRates fx) {
    var sum = 0;
    for (final pos in positions.values) {
      final q = quotes[pos.symbol];
      if (q == null) {
        sum += pos.totalCostBaseMinor;
      } else {
        final liveBase = fx.convertMinor(q.priceMinor, q.currency, baseCurrency);
        sum += pos.marketValueBaseMinor(liveBase);
      }
    }
    return sum;
  }

  int totalWealthMinor(Map<String, StockQuote> quotes, FxRates fx) {
    final cash = MinorUnitMoney(cashMinor, baseCurrency.isoCode);
    final invested = MinorUnitMoney(
      holdingsMarketValueMinor(quotes, fx),
      baseCurrency.isoCode,
    );
    return (cash + invested).minorUnits;
  }

  int totalReturnMinor(Map<String, StockQuote> quotes, FxRates fx) =>
      totalWealthMinor(quotes, fx) - startingCapitalMinor;

  double totalReturnPct(Map<String, StockQuote> quotes, FxRates fx) {
    if (startingCapitalMinor <= 0) return 0.0;
    return (totalReturnMinor(quotes, fx) / startingCapitalMinor) * 100.0;
  }

  /// Excess return (Alpha %) of the user's simulated portfolio vs. S&P 500 (SPY).
  double alphaVsSpyPct(Map<String, StockQuote> quotes, FxRates fx) {
    final spy = quotes['SPY'];
    if (spy == null) return totalReturnPct(quotes, fx);
    final baseSpy = benchmarkStartPriceMinor ?? spy.previousCloseMinor;
    final spyReturnPct = baseSpy > 0
        ? ((spy.priceMinor - baseSpy) / baseSpy) * 100.0
        : 0.0;
    return totalReturnPct(quotes, fx) - spyReturnPct;
  }

  /// Today's portfolio P&L in base-currency minor units across all open holdings.
  int todayChangeMinor(Map<String, StockQuote> quotes, FxRates fx) {
    var delta = 0;
    for (final pos in positions.values) {
      final q = quotes[pos.symbol];
      if (q == null) continue;
      final liveBase = fx.convertMinor(q.priceMinor, q.currency, baseCurrency);
      final prevBase =
          fx.convertMinor(q.previousCloseMinor, q.currency, baseCurrency);
      delta += ((liveBase - prevBase) * pos.shares).round();
    }
    return delta;
  }

  /// Today's percentage change relative to yesterday's total portfolio wealth.
  double todayChangePct(Map<String, StockQuote> quotes, FxRates fx) {
    final todayDelta = todayChangeMinor(quotes, fx);
    final yesterdayWealth = totalWealthMinor(quotes, fx) - todayDelta;
    if (yesterdayWealth <= 0) return 0.0;
    return (todayDelta / yesterdayWealth) * 100.0;
  }

  /// Deterministic N-day wealth trajectory in major base-currency units using
  /// real historical closes of current holdings, ending at live total wealth.
  List<double> portfolioTrendSeriesMajor(
    Map<String, StockQuote> quotes,
    FxRates fx, {
    int points = 24,
  }) {
    final liveTotal = totalWealthMinor(quotes, fx) / 100.0;
    final startMajor = startingCapitalMinor / 100.0;
    if (positions.isEmpty) {
      return List<double>.filled(points, liveTotal, growable: false);
    }

    final cashMajor = cashMinor / 100.0;
    final series = <double>[];
    for (var step = 0; step < points; step++) {
      if (step == points - 1) {
        series.add(liveTotal);
        continue;
      }
      var holdingsSum = 0.0;
      for (final pos in positions.values) {
        final q = quotes[pos.symbol];
        if (q == null) {
          holdingsSum += pos.totalCostBaseMinor / 100.0;
          continue;
        }
        final closes = q.closeSeries;
        double nativeMajor;
        if (closes.length >= 2) {
          final offsetFromEnd = (points - 1) - step;
          final idx = math.max(0, closes.length - 1 - offsetFromEnd);
          nativeMajor = closes[idx];
        } else {
          nativeMajor = q.priceMinor / 100.0;
        }
        final baseMinor = fx.convertMinor(
          (nativeMajor * 100).round(),
          q.currency,
          baseCurrency,
        );
        holdingsSum += (baseMinor * pos.shares) / 100.0;
      }
      final val = cashMajor + holdingsSum;
      series.add(val > 0 ? val : startMajor);
    }
    return series;
  }

  double cashAllocationPct(Map<String, StockQuote> quotes, FxRates fx) {
    final total = totalWealthMinor(quotes, fx);
    if (total <= 0) return 100.0;
    return (cashMinor / total) * 100.0;
  }

  PaperPortfolioState copyWith({
    PortfolioCurrency? baseCurrency,
    int? startingCapitalMinor,
    int? cashMinor,
    InvestmentHorizon? horizon,
    bool? feeEnabled,
    Map<String, HoldingPosition>? positions,
    List<TradeRecord>? trades,
    InvestmentProfileType? profileType,
    bool? aiAutoTradeEnabled,
    AiAssistantTuning? tuning,
    AiLearningState? learningState,
    Set<String>? watchlist,
    int? benchmarkStartPriceMinor,
    bool? onboardingCompleted,
  }) {
    return PaperPortfolioState(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      startingCapitalMinor: startingCapitalMinor ?? this.startingCapitalMinor,
      cashMinor: cashMinor ?? this.cashMinor,
      horizon: horizon ?? this.horizon,
      feeEnabled: feeEnabled ?? this.feeEnabled,
      positions: positions ?? this.positions,
      trades: trades ?? this.trades,
      profileType: profileType ?? this.profileType,
      aiAutoTradeEnabled: aiAutoTradeEnabled ?? this.aiAutoTradeEnabled,
      tuning: tuning ?? this.tuning,
      learningState: learningState ?? this.learningState,
      watchlist: watchlist ?? this.watchlist,
      benchmarkStartPriceMinor:
          benchmarkStartPriceMinor ?? this.benchmarkStartPriceMinor,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'baseCurrency': baseCurrency.isoCode,
        'startingCapitalMinor': startingCapitalMinor,
        'cashMinor': cashMinor,
        'horizon': horizon.name,
        'feeEnabled': feeEnabled,
        'profileType': profileType.name,
        'aiAutoTradeEnabled': aiAutoTradeEnabled,
        'tuning': tuning.toJson(),
        'learningState': learningState.toJson(),
        'watchlist': watchlist.toList(growable: false),
        if (benchmarkStartPriceMinor != null)
          'benchmarkStartPriceMinor': benchmarkStartPriceMinor,
        'onboardingCompleted': onboardingCompleted,
        'positions': positions.map((k, v) => MapEntry(k, v.toJson())),
        'trades': trades.map((t) => t.toJson()).toList(growable: false),
      };

  factory PaperPortfolioState.fromJson(Map<String, dynamic> json) {
    final rawPositions =
        json['positions'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final posMap = <String, HoldingPosition>{};
    for (final entry in rawPositions.entries) {
      if (entry.value is Map<String, dynamic>) {
        posMap[entry.key] =
            HoldingPosition.fromJson(entry.value as Map<String, dynamic>);
      }
    }
    final rawTrades = json['trades'] as List<dynamic>? ?? const <dynamic>[];
    final trades = rawTrades
        .whereType<Map<String, dynamic>>()
        .map(TradeRecord.fromJson)
        .toList(growable: false);
    final rawWatchlist =
        (json['watchlist'] as List<dynamic>?)?.whereType<String>().toSet() ??
            const <String>{'NOVO-B.CO', 'NVDA', 'ASML.AS'};
    return PaperPortfolioState(
      baseCurrency:
          PortfolioCurrency.fromIso(json['baseCurrency'] as String? ?? 'DKK'),
      startingCapitalMinor:
          (json['startingCapitalMinor'] as num?)?.toInt() ?? 10000000,
      cashMinor: (json['cashMinor'] as num?)?.toInt() ?? 10000000,
      horizon: InvestmentHorizon.values.firstWhere(
        (h) => h.name == json['horizon'],
        orElse: () => InvestmentHorizon.mediumTerm,
      ),
      feeEnabled: json['feeEnabled'] as bool? ?? true,
      profileType: InvestmentProfileType.values.firstWhere(
        (p) => p.name == json['profileType'],
        orElse: () => InvestmentProfileType.localAiDynamic,
      ),
      aiAutoTradeEnabled: json['aiAutoTradeEnabled'] as bool? ?? false,
      tuning: AiAssistantTuning.fromJson(
        json['tuning'] as Map<String, dynamic>?,
      ),
      learningState: AiLearningState.fromJson(
        json['learningState'] as Map<String, dynamic>?,
      ),
      watchlist: rawWatchlist,
      benchmarkStartPriceMinor:
          (json['benchmarkStartPriceMinor'] as num?)?.toInt(),
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      positions: posMap,
      trades: trades,
    );
  }
}

/// Deterministic paper-trading execution engine & wealth optimizer.
abstract final class PaperTradingEngine {
  static const int defaultSlippageBps = BrokerFeeModel.defaultSlippageBps;

  static int minFeeMinorFor(PortfolioCurrency currency) =>
      BrokerFeeModel.minFeeMinorFor(currency);

  static int calculateTradeFeeMinor({
    required int grossBaseMinor,
    required StockQuote quote,
    required PortfolioCurrency baseCurrency,
    required TradeSide side,
    required bool feeEnabled,
  }) =>
      BrokerFeeModel.calculateTradeFeeMinor(
        grossBaseMinor: grossBaseMinor,
        quote: quote,
        baseCurrency: baseCurrency,
        isBuy: side == TradeSide.buy,
        feeEnabled: feeEnabled,
      );

  static double roundTripFeeDragPct({
    required int tradeValueBaseMinor,
    required StockQuote quote,
    required PortfolioCurrency baseCurrency,
    required bool feeEnabled,
  }) =>
      BrokerFeeModel.roundTripFeeDragPct(
        tradeValueBaseMinor: tradeValueBaseMinor,
        quote: quote,
        baseCurrency: baseCurrency,
        feeEnabled: feeEnabled,
      );

  static OrderPreview previewOrder({
    required PaperPortfolioState state,
    required StockQuote quote,
    required TradeSide side,
    required double shares,
    required FxRates fx,
    required Map<String, StockQuote> allQuotes,
  }) {
    final cleanShares = double.parse(shares.toStringAsFixed(4));
    final slippageFactor = side == TradeSide.buy
        ? (1.0 + (defaultSlippageBps / 10000.0))
        : (1.0 - (defaultSlippageBps / 10000.0));
    final fillNativeMinor = (quote.priceMinor * slippageFactor).round();
    final fillBaseMinor =
        fx.convertMinor(fillNativeMinor, quote.currency, state.baseCurrency);

    if (cleanShares <= 0 || fillBaseMinor <= 0) {
      return OrderPreview(
        symbol: quote.symbol,
        side: side,
        shares: cleanShares,
        fillPriceNativeMinor: fillNativeMinor,
        fillPriceBaseMinor: fillBaseMinor,
        grossBaseMinor: 0,
        feeBaseMinor: 0,
        netBaseMinor: 0,
        projectedWeightPct: 0,
        concentrationWarning: false,
        canExecute: false,
        errorCode: 'invalid_quantity',
      );
    }

    final grossBaseMinor = (cleanShares * fillBaseMinor).round();
    final feeBaseMinor = calculateTradeFeeMinor(
      grossBaseMinor: grossBaseMinor,
      quote: quote,
      baseCurrency: state.baseCurrency,
      side: side,
      feeEnabled: state.feeEnabled,
    );
    final netBaseMinor = side == TradeSide.buy
        ? grossBaseMinor + feeBaseMinor
        : math.max(0, grossBaseMinor - feeBaseMinor);

    final existing = state.positions[quote.symbol];
    final currentTotalWealth = state.totalWealthMinor(allQuotes, fx);
    final existingVal = existing == null
        ? 0
        : existing.marketValueBaseMinor(fillBaseMinor);
    final projectedPosVal = side == TradeSide.buy
        ? existingVal + grossBaseMinor
        : math.max(0, existingVal - grossBaseMinor);
    final projectedWeightPct = currentTotalWealth > 0
        ? (projectedPosVal / currentTotalWealth) * 100.0
        : 0.0;

    String? errorCode;
    if (side == TradeSide.buy && netBaseMinor > state.cashMinor) {
      errorCode = 'insufficient_cash';
    } else if (side == TradeSide.sell &&
        (existing == null || cleanShares > existing.shares + 1e-6)) {
      errorCode = 'insufficient_shares';
    }

    return OrderPreview(
      symbol: quote.symbol,
      side: side,
      shares: cleanShares,
      fillPriceNativeMinor: fillNativeMinor,
      fillPriceBaseMinor: fillBaseMinor,
      grossBaseMinor: grossBaseMinor,
      feeBaseMinor: feeBaseMinor,
      netBaseMinor: netBaseMinor,
      projectedWeightPct: double.parse(projectedWeightPct.toStringAsFixed(1)),
      concentrationWarning: side == TradeSide.buy &&
          projectedWeightPct >
              QuantitativeSignalEngine.maxSinglePositionWeightPct,
      canExecute: errorCode == null,
      errorCode: errorCode,
    );
  }

  /// Executes a validated Buy or Sell order deterministically in minor units.
  static PaperPortfolioState executeOrder({
    required PaperPortfolioState state,
    required StockQuote quote,
    required TradeSide side,
    required double shares,
    required FxRates fx,
    required Map<String, StockQuote> allQuotes,
    required StockSignalAssessment assessment,
    required DateTime nowUtc,
    bool executedByAi = false,
    String? decisionRationale,
    bool countForLearning = true,
  }) {
    final preview = previewOrder(
      state: state,
      quote: quote,
      side: side,
      shares: shares,
      fx: fx,
      allQuotes: allQuotes,
    );
    if (!preview.canExecute) {
      throw StateError('Order cannot be executed: ${preview.errorCode}');
    }

    final nextPositions = Map<String, HoldingPosition>.from(state.positions);
    var nextCashMinor = state.cashMinor;
    var realizedPnlMinor = 0;
    var nextLearning = state.learningState;
    final currentFactorSnapshot = <String, int>{
      for (final f in assessment.factors) f.id: f.score,
    };

    if (side == TradeSide.buy) {
      nextCashMinor -= preview.netBaseMinor;
      final existing = nextPositions[quote.symbol];
      final guardPcts = state.tuning.resolvedGuardrailPcts(state.profileType);
      // Scale non-day-trading guardrails to the asset's 2-week volatility (σ) so
      // high-volatility equities are not whipsawed out on routine noise while
      // preserving exact mechanical -2%/+4% stops in Day Trading.
      final double? effSlPct;
      final double? effTpPct;
      if (guardPcts == null) {
        effSlPct = null;
        effTpPct = null;
      } else if (state.profileType == InvestmentProfileType.dayTrading) {
        effSlPct = guardPcts.stopLossPct;
        effTpPct = guardPcts.takeProfitPct;
      } else {
        final twoWeekSigmaPct =
            assessment.annualizedVolatilityPct / math.sqrt(26.0);
        final volFloorSl =
            (twoWeekSigmaPct * 2.1).clamp(guardPcts.stopLossPct, 14.0);
        effSlPct = math.max(guardPcts.stopLossPct, volFloorSl);
        effTpPct = math.max(
          guardPcts.takeProfitPct,
          (effSlPct * 2.15).clamp(guardPcts.takeProfitPct, 30.0),
        );
      }
      final autoSl = effSlPct != null
          ? (preview.fillPriceBaseMinor * (1.0 - effSlPct / 100.0)).round()
          : null;
      final autoTp = effTpPct != null
          ? (preview.fillPriceBaseMinor * (1.0 + effTpPct / 100.0)).round()
          : null;
      if (existing == null) {
        nextPositions[quote.symbol] = HoldingPosition(
          symbol: quote.symbol,
          shares: preview.shares,
          totalCostBaseMinor: preview.netBaseMinor,
          stopLossBaseMinor: autoSl,
          takeProfitBaseMinor: autoTp,
          entryFactorScores: currentFactorSnapshot,
        );
      } else {
        // Cost-weighted average of entry factor scores so add-on buys preserve
        // historical attribution rather than overwriting the original entry context.
        final mergedEntryScores = _mergeEntryFactorScores(
          existingScores: existing.entryFactorScores,
          existingCostMinor: existing.totalCostBaseMinor,
          newScores: currentFactorSnapshot,
          newCostMinor: preview.netBaseMinor,
        );
        nextPositions[quote.symbol] = existing.copyWith(
          shares: double.parse(
            (existing.shares + preview.shares).toStringAsFixed(4),
          ),
          totalCostBaseMinor: existing.totalCostBaseMinor + preview.netBaseMinor,
          stopLossBaseMinor: autoSl ?? existing.stopLossBaseMinor,
          takeProfitBaseMinor: autoTp ?? existing.takeProfitBaseMinor,
          entryFactorScores: mergedEntryScores,
        );
      }
    } else {
      final existing = nextPositions[quote.symbol]!;
      final sellRatio = (preview.shares / existing.shares).clamp(0.0, 1.0);
      final soldCostBasis = (existing.totalCostBaseMinor * sellRatio).round();
      realizedPnlMinor = preview.netBaseMinor - soldCostBasis;
      nextCashMinor += preview.netBaseMinor;

      if (countForLearning) {
        final attributionScores = existing.entryFactorScores.isNotEmpty
            ? existing.entryFactorScores
            : currentFactorSnapshot;
        nextLearning = AiLearningLoop.learnFromClosedTrade(
          state: state.learningState,
          symbol: quote.symbol,
          realizedPnlBaseMinor: realizedPnlMinor,
          soldCostBasisBaseMinor: soldCostBasis,
          entryFactorScores: attributionScores,
        );
      }

      final remainingShares =
          double.parse((existing.shares - preview.shares).toStringAsFixed(4));
      if (remainingShares <= 0.0001) {
        nextPositions.remove(quote.symbol);
      } else {
        nextPositions[quote.symbol] = existing.copyWith(
          shares: remainingShares,
          totalCostBaseMinor:
              math.max(0, existing.totalCostBaseMinor - soldCostBasis),
        );
      }
    }

    final resolvedRationale = (decisionRationale != null &&
            decisionRationale.trim().isNotEmpty)
        ? decisionRationale.trim()
        : _buildDefaultRationale(assessment, side);

    final record = TradeRecord(
      id: 'TRD-${nowUtc.millisecondsSinceEpoch}-${quote.symbol}',
      timestampUtc: nowUtc,
      symbol: quote.symbol,
      side: side,
      shares: preview.shares,
      executionPriceNativeMinor: preview.fillPriceNativeMinor,
      nativeCurrency: quote.currency,
      baseCurrency: state.baseCurrency,
      grossBaseMinor: preview.grossBaseMinor,
      feeBaseMinor: preview.feeBaseMinor,
      netBaseMinor: preview.netBaseMinor,
      realizedPnlBaseMinor: realizedPnlMinor,
      horizonAtTrade: assessment.horizon,
      signalScoreAtTrade: assessment.score,
      executedByAi: executedByAi,
      decisionRationale: resolvedRationale,
    );

    return state.copyWith(
      cashMinor: nextCashMinor,
      positions: nextPositions,
      trades: <TradeRecord>[record, ...state.trades],
      learningState: nextLearning,
    );
  }

  static Map<String, int> _mergeEntryFactorScores({
    required Map<String, int> existingScores,
    required int existingCostMinor,
    required Map<String, int> newScores,
    required int newCostMinor,
  }) {
    if (existingScores.isEmpty) return newScores;
    if (newScores.isEmpty) return existingScores;
    final totalCost = math.max(1, existingCostMinor + newCostMinor);
    final keys = <String>{...existingScores.keys, ...newScores.keys};
    final out = <String, int>{};
    for (final k in keys) {
      final a = existingScores[k];
      final b = newScores[k];
      if (a != null && b != null) {
        out[k] = ((a * existingCostMinor + b * newCostMinor) / totalCost)
            .round()
            .clamp(0, 100);
      } else {
        out[k] = a ?? b!;
      }
    }
    return out;
  }

  static String _buildDefaultRationale(
    StockSignalAssessment assessment,
    TradeSide side,
  ) {
    final sorted = List<SignalFactor>.from(assessment.factors)
      ..sort(
        (a, b) => side == TradeSide.buy
            ? b.score.compareTo(a.score)
            : a.score.compareTo(b.score),
      );
    final topMetrics =
        sorted.take(2).map((f) => f.metricValue).join(' · ');
    return 'Score ${assessment.score}/100 · $topMetrics';
  }

  /// Generates ranked simulated Buy/Sell suggestions to maximize expected wealth
  /// over [state.horizon] while respecting concentration caps, cash floors,
  /// mandatory risk-flag guards, and active opportunity rotation.
  static List<WealthActionSuggestion> buildWealthPlan({
    required PaperPortfolioState state,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required FxRates fx,
    InvestmentProfileConfig? profileConfig,
    int maxActions = 5,
    DateTime? nowUtc,
  }) =>
      WealthPlanBuilder.build(
        state: state,
        quotes: quotes,
        assessments: assessments,
        fx: fx,
        profileConfig: profileConfig,
        maxActions: maxActions,
        nowUtc: nowUtc,
      );

  /// Evaluates open holdings with active Stop-Loss or Take-Profit guardrails
  /// against live quotes:
  /// - Ratchets trailing Stop-Loss upward on winning positions (>= +11% above GAK)
  /// - In broad bull trends under Autopilot, extends Take-Profit headroom while
  ///   tightening the trailing Stop-Loss so big winners compound instead of
  ///   getting clipped prematurely
  /// - Automatically executes simulated sells when Stop-Loss or Take-Profit hits.
  static ({PaperPortfolioState state, List<String> triggeredSymbols})
      evaluateGuardrails({
    required PaperPortfolioState state,
    required Map<String, StockQuote> quotes,
    required Map<String, StockSignalAssessment> assessments,
    required FxRates fx,
    required DateTime nowUtc,
    bool skipOfflineQuotes = false,
  }) {
    var nextState = state;
    final triggered = <String>[];
    final isDayTrading = state.profileType == InvestmentProfileType.dayTrading;

    // Cross-market breadth check for bull-trend Take-Profit extension.
    var aboveSma20 = 0;
    var validBreadth = 0;
    for (final q in quotes.values) {
      final closes = q.closeSeries;
      if (closes.length < 15) continue;
      validBreadth++;
      if (closes.last >= QuantitativeSignalEngine.computeSma(closes, 20)) {
        aboveSma20++;
      }
    }
    final isBroadBull =
        validBreadth >= 8 && ((aboveSma20 / validBreadth) * 100.0) >= 60.0;

    for (final pos in state.positions.values) {
      if (!pos.hasGuardrails || pos.shares <= 0) continue;
      final quote = quotes[pos.symbol];
      if (quote == null) continue;
      if (skipOfflineQuotes && quote.freshness == DataFreshness.offlineSnapshot) {
        continue;
      }
      final liveBase = fx.convertMinor(
        quote.priceMinor,
        quote.currency,
        nextState.baseCurrency,
      );

      // Trailing profit lock (upward-only ratchet) for non-day-trading holdings:
      // activates at >= +11% above GAK (avoiding premature break-even exits in
      // choppy +-10% sideways markets) and trails 8.5%..13% behind new highs.
      var effectivePos = nextState.positions[pos.symbol] ?? pos;
      if (!isDayTrading &&
          effectivePos.stopLossBaseMinor != null &&
          effectivePos.averageCostBaseMinor > 0 &&
          liveBase > effectivePos.averageCostBaseMinor) {
        final gainPct = ((liveBase - effectivePos.averageCostBaseMinor) /
                effectivePos.averageCostBaseMinor) *
            100.0;
        if (gainPct >= 11.0) {
          final volPct = assessments[pos.symbol]?.annualizedVolatilityPct ?? 24.0;
          final twoWeekSigma = volPct / math.sqrt(26.0);
          final trailDistPct = (twoWeekSigma * 2.0).clamp(8.5, 13.0);
          final minProfitSl =
              (effectivePos.averageCostBaseMinor * 1.015).round();
          final trailingSl =
              (liveBase * (1.0 - trailDistPct / 100.0)).round();
          final candidateSl = math.max(minProfitSl, trailingSl);
          if (candidateSl > effectivePos.stopLossBaseMinor! &&
              candidateSl < liveBase) {
            final updatedPositions =
                Map<String, HoldingPosition>.from(nextState.positions);
            effectivePos =
                effectivePos.copyWith(stopLossBaseMinor: candidateSl);
            updatedPositions[pos.symbol] = effectivePos;
            nextState = nextState.copyWith(positions: updatedPositions);
          }
        }
      }

      // Bull-trend Take-Profit extension (Autopilot only, non-day-trading):
      // when a healthy leader approaches or crosses TP during a broad bull run,
      // lift TP ceiling +22% and lock trailing Stop-Loss at -9.5% behind price
      // so winners run +40-60% instead of being clipped early.
      final assess = assessments[pos.symbol];
      if (!isDayTrading &&
          nextState.aiAutoTradeEnabled &&
          isBroadBull &&
          effectivePos.takeProfitBaseMinor != null &&
          assess != null &&
          assess.score >= 56 &&
          assess.stance != SignalStance.trim &&
          assess.stance != SignalStance.sell &&
          liveBase >= (effectivePos.takeProfitBaseMinor! * 0.96).round()) {
        final extendedTp = (liveBase * 1.22).round();
        final tightenedSl = (liveBase * 0.905).round();
        final nextSl = effectivePos.stopLossBaseMinor != null
            ? math.max(effectivePos.stopLossBaseMinor!, tightenedSl)
            : tightenedSl;
        if (extendedTp > effectivePos.takeProfitBaseMinor!) {
          final updatedPositions =
              Map<String, HoldingPosition>.from(nextState.positions);
          effectivePos = effectivePos.copyWith(
            stopLossBaseMinor: nextSl < liveBase ? nextSl : effectivePos.stopLossBaseMinor,
            takeProfitBaseMinor: extendedTp,
          );
          updatedPositions[pos.symbol] = effectivePos;
          nextState = nextState.copyWith(positions: updatedPositions);
        }
      }

      final hitStop = effectivePos.stopLossBaseMinor != null &&
          liveBase <= effectivePos.stopLossBaseMinor!;
      final hitTake = effectivePos.takeProfitBaseMinor != null &&
          liveBase >= effectivePos.takeProfitBaseMinor!;
      if (!hitStop && !hitTake) continue;

      final assessment = assess ??
          QuantitativeSignalEngine.evaluate(quote, nextState.horizon);
      nextState = executeOrder(
        state: nextState,
        quote: quote,
        side: TradeSide.sell,
        shares: effectivePos.shares,
        fx: fx,
        allQuotes: quotes,
        assessment: assessment,
        nowUtc: nowUtc.add(Duration(milliseconds: triggered.length)),
        executedByAi: true,
        decisionRationale: hitStop
            ? (effectivePos.stopLossBaseMinor! >=
                    effectivePos.averageCostBaseMinor
                ? 'Auto Trailing-Stop · Score ${assessment.score}/100'
                : 'Auto Stop-Loss · Score ${assessment.score}/100')
            : 'Auto Take-Profit · Score ${assessment.score}/100',
      );
      triggered.add(pos.symbol);
    }

    return (state: nextState, triggeredSymbols: triggered);
  }

  /// Exports full paper-trading ledger as RFC-4180 CSV for tax/audit reconciliation.
  static String exportLedgerCsv(List<TradeRecord> trades) {
    const header =
        'id,timestamp_utc,symbol,side,shares,price_native,native_currency,base_currency,gross_base,fee_base,net_base,realized_pnl_base,horizon,signal_score';
    if (trades.isEmpty) return '$header\n';
    final rows = trades.map((t) => t.toCsvRow()).join('\n');
    return '$header\n$rows\n';
  }
}
