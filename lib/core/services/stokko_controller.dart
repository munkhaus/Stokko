import 'dart:async';

import 'package:flutter/material.dart';

import '../data/local_portfolio_store.dart';
import '../data/seed_market_catalog.dart';
import '../domain/ai_learning_loop.dart';
import '../domain/currency.dart';
import '../domain/investment_profile.dart';
import '../domain/market_intelligence.dart';
import '../domain/news_llm_interpreter.dart';
import '../domain/paper_portfolio.dart';
import '../domain/signal_engine.dart';
import '../domain/stock_quote.dart';
import 'ai_reasoning_entry.dart';
import 'android_widget_bridge.dart';
import 'finnhub_websocket_client.dart';
import 'live_market_client.dart';
import 'market_intelligence_client.dart';
import 'mediapipe_news_llm_service.dart';

export 'ai_reasoning_entry.dart';

/// Central reactive controller for Stokko's live market feed, free intelligence
/// feeds (FRED, SEC EDGAR, RSS News), on-device Local AI Engine, investment profiles,
/// horizon-aware quantitative signal engine, wealth optimizer, and paper trading simulator.
class StokkoController extends ChangeNotifier {
  StokkoController({
    LocalPortfolioStore? store,
    LiveMarketClient? marketClient,
    MarketIntelligenceClient? intelligenceClient,
    MediaPipeNewsLlmService? newsLlm,
    PaperPortfolioState? initialPortfolio,
    Locale initialLocale = const Locale('da'),
    ThemeMode initialThemeMode = ThemeMode.light,
  })  : _store = store ?? FileLocalPortfolioStore(),
        _marketClient = marketClient ?? LiveMarketClient(),
        _intelligenceClient =
            intelligenceClient ?? MarketIntelligenceClient(),
        _newsLlm = newsLlm ?? const MediaPipeNewsLlmService(),
        _portfolio = initialPortfolio ?? PaperPortfolioState.initial(),
        _locale = initialLocale,
        _themeMode = initialThemeMode {
    _quotes = SeedMarketCatalog.buildDefaultQuotes();
    _recomputeSignals();
  }

  final LocalPortfolioStore _store;
  final LiveMarketClient _marketClient;
  final MarketIntelligenceClient _intelligenceClient;
  final MediaPipeNewsLlmService _newsLlm;

  PaperPortfolioState _portfolio;
  PaperPortfolioState? _undoSnapshot;
  FxRates _fxRates = FxRates.fallback;
  MacroContext _macroContext = MacroContext.fallback;
  MarketApiConfig _apiConfig = const MarketApiConfig();
  NewsLlmStatus _newsLlmStatus = const NewsLlmStatus();
  late Map<String, StockQuote> _quotes;
  final Map<String, CompanyFundamentals> _fundamentals =
      <String, CompanyFundamentals>{};
  final Map<String, NewsSentimentSummary> _newsSentiment =
      <String, NewsSentimentSummary>{};
  Map<String, StockSignalAssessment> _assessments =
      const <String, StockSignalAssessment>{};
  List<WealthActionSuggestion> _wealthPlan = const <WealthActionSuggestion>[];
  final List<AiReasoningEntry> _reasoningLog = <AiReasoningEntry>[];
  DateTime _lastEvaluationUtc = DateTime.now().toUtc();
  late LocalAiDecision _localAiDecision;
  Timer? _autoRefreshTimer;
  Timer? _focusPollTimer;
  Timer? _newsLlmPollTimer;
  FinnhubWebSocketClient? _wsClient;
  bool _realtimeStreamActive = false;
  int _realtimeTickCount = 0;
  final Map<String, DateTime> _lastAutoTradeBySymbol = <String, DateTime>{};

  Locale _locale;
  ThemeMode _themeMode;
  bool _isRefreshing = false;
  bool _isLookingUpTicker = false;
  int _liveRefreshCount = 0;
  String _currentActivityDa = 'Klar · Overvåger markedet live';
  String _currentActivityEn = 'Ready · Monitoring market live';

  PaperPortfolioState get portfolio => _portfolio;
  FxRates get fxRates => _fxRates;
  MacroContext get macroContext => _macroContext;
  NewsLlmStatus get newsLlmStatus => _newsLlmStatus;
  LocalAiDecision get localAiDecision => _localAiDecision;
  List<AiReasoningEntry> get reasoningLog =>
      List<AiReasoningEntry>.unmodifiable(_reasoningLog);
  DateTime get lastEvaluationUtc => _lastEvaluationUtc;
  bool get isAiAutoTradeEnabled => _portfolio.aiAutoTradeEnabled;
  bool get isRealtimeStreamActive => _realtimeStreamActive;
  int get realtimeTickCount => _realtimeTickCount;
  bool get isEngineBusy =>
      _isRefreshing || _isAnalyzingNews || _isLookingUpTicker;
  String get currentActivityText =>
      _locale.languageCode == 'da' ? _currentActivityDa : _currentActivityEn;
  InvestmentProfileConfig get baseProfileConfig =>
      _portfolio.profileType == InvestmentProfileType.localAiDynamic
          ? _localAiDecision.effectiveConfig
          : InvestmentProfileConfig.forStatic(_portfolio.profileType);
  InvestmentProfileConfig get activeProfileConfig =>
      _portfolio.tuning.applyTo(baseProfileConfig);
  AiAssistantStatusSnapshot get aiAssistantStatus =>
      AiAssistantDiagnostics.evaluate(
        state: _portfolio,
        quotes: _quotes,
        assessments: _assessments,
        wealthPlan: _wealthPlan,
        effectiveConfig: activeProfileConfig,
        fx: _fxRates,
        isBusy: isEngineBusy,
      );
  AgentCockpitMetrics get cockpitMetrics => AgentCockpitCalculator.compute(
        state: _portfolio,
        quotes: _quotes,
        assessments: _assessments,
        wealthPlan: _wealthPlan,
        effectiveConfig: activeProfileConfig,
        localAiDecision: _localAiDecision,
        macro: _macroContext,
        fx: _fxRates,
        isBusy: isEngineBusy,
      );
  MarketApiConfig get apiConfig => _apiConfig;
  Map<String, StockQuote> get quotes => _quotes;
  Map<String, CompanyFundamentals> get fundamentals => _fundamentals;
  Map<String, NewsSentimentSummary> get newsSentiment => _newsSentiment;
  Map<String, StockSignalAssessment> get assessments => _assessments;
  List<WealthActionSuggestion> get wealthPlan => _wealthPlan;
  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get isRefreshing => _isRefreshing;
  bool get isLookingUpTicker => _isLookingUpTicker;
  bool get canUndoLastTrade => _undoSnapshot != null;
  int get liveRefreshCount => _liveRefreshCount;
  int get totalWealthMinor => _portfolio.totalWealthMinor(_quotes, _fxRates);
  int get holdingsValueMinor => _portfolio.holdingsMarketValueMinor(_quotes, _fxRates);
  int get totalReturnMinor => _portfolio.totalReturnMinor(_quotes, _fxRates);
  double get totalReturnPct => _portfolio.totalReturnPct(_quotes, _fxRates);
  int get todayChangeMinor => _portfolio.todayChangeMinor(_quotes, _fxRates);
  double get todayChangePct => _portfolio.todayChangePct(_quotes, _fxRates);
  List<double> get portfolioTrendSeriesMajor => _portfolio.portfolioTrendSeriesMajor(_quotes, _fxRates);
  double get alphaVsSpyPct => _portfolio.alphaVsSpyPct(_quotes, _fxRates);
  double get cashAllocationPct => _portfolio.cashAllocationPct(_quotes, _fxRates);

  bool isWatchlisted(String symbol) => _portfolio.watchlist.contains(symbol);

  /// Dominant data freshness across loaded quotes for transparent header badge.
  DataFreshness get dominantFreshness {
    if (_quotes.values.any((q) => q.freshness == DataFreshness.live)) {
      return DataFreshness.live;
    }
    if (_quotes.values.any((q) => q.freshness == DataFreshness.delayed15m)) {
      return DataFreshness.delayed15m;
    }
    if (_quotes.values.any((q) => q.freshness == DataFreshness.endOfDay)) {
      return DataFreshness.endOfDay;
    }
    return DataFreshness.offlineSnapshot;
  }

  String get dominantProviderName {
    for (final q in _quotes.values) {
      if (q.freshness != DataFreshness.offlineSnapshot) {
        return q.providerName;
      }
    }
    return 'Stokko Offline Snapshot';
  }

  List<StockQuote> get quotesSortedByScore {
    final list = _quotes.values.toList();
    list.sort((a, b) {
      final sa = _assessments[a.symbol]?.score ?? 0;
      final sb = _assessments[b.symbol]?.score ?? 0;
      return sb.compareTo(sa);
    });
    return list;
  }

  /// Loads persisted local state on app boot.
  Future<void> hydrate() async {
    final saved = await _store.load();
    if (saved != null) {
      _portfolio = saved.portfolio;
      _fxRates = saved.fxRates;
      _apiConfig = saved.apiConfig;
      _locale = Locale(saved.localeCode);
      _themeMode = saved.darkMode ? ThemeMode.dark : ThemeMode.light;
      _recomputeSignals();
      notifyListeners();
    }
    unawaited(refreshNewsLlmStatus());
  }

  /// Completes onboarding with user's custom fictional wealth, currency, horizon, and profile.
  Future<void> completeOnboarding({
    required int startingCapitalMinor,
    required PortfolioCurrency currency,
    required InvestmentHorizon horizon,
    InvestmentProfileType profileType = InvestmentProfileType.localAiDynamic,
  }) async {
    final clamped = startingCapitalMinor.clamp(100000, 10000000000);
    _portfolio = PaperPortfolioState.initial(
      currency: currency,
      startingCapitalMinor: clamped,
      horizon: horizon,
      profileType: profileType,
      benchmarkStartPriceMinor: _quotes['SPY']?.priceMinor,
      onboardingCompleted: true,
    );
    _undoSnapshot = null;
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Toggles a ticker in the user's personal watchlist.
  Future<void> toggleWatchlist(String symbol) async {
    final next = Set<String>.from(_portfolio.watchlist);
    if (!next.add(symbol)) {
      next.remove(symbol);
      _aiFavoritePicks.remove(symbol);
    }
    _portfolio = _portfolio.copyWith(watchlist: next);
    notifyListeners();
    await _persist();
  }

  final Set<String> _aiFavoritePicks = <String>{};
  bool isAiFavoritePick(String symbol) => _aiFavoritePicks.contains(symbol);

  /// Lets the on-device Local AI engine automatically star the top-scoring
  /// Buy/Strong Buy stocks for the active horizon & profile into the Watchlist.
  Future<List<String>> applyAiFavoritePicks({int count = 5}) async {
    final cfg = activeProfileConfig;
    final picked = quotesSortedByScore
        .where((q) {
          final a = _assessments[q.symbol];
          return a != null &&
              a.score >= cfg.minBuyScoreThreshold &&
              (a.stance == SignalStance.strongBuy || a.stance == SignalStance.buy);
        })
        .take(count)
        .map((q) => q.symbol)
        .toList(growable: false);
    if (picked.isEmpty) return const <String>[];
    _aiFavoritePicks..clear()..addAll(picked);
    _portfolio = _portfolio.copyWith(watchlist: <String>{..._portfolio.watchlist, ...picked});
    _appendReasoning(
      category: 'analysis',
      messageDa: 'AI markerede ${picked.length} top-favoritter: ${picked.join(', ')}.',
      messageEn: 'AI starred ${picked.length} top picks: ${picked.join(', ')}.',
    );
    notifyListeners();
    await _persist();
    return picked;
  }

  /// Sets or clears automatic simulated Stop-Loss / Take-Profit guardrails on an open holding.
  Future<void> setPositionGuardrails({required String symbol, int? stopLossBaseMinor, int? takeProfitBaseMinor, bool clear = false}) async {
    final existing = _portfolio.positions[symbol];
    if (existing == null) return;
    final updatedPositions = Map<String, HoldingPosition>.from(_portfolio.positions)
      ..[symbol] = existing.copyWith(stopLossBaseMinor: stopLossBaseMinor, takeProfitBaseMinor: takeProfitBaseMinor, clearGuardrails: clear);
    _portfolio = _portfolio.copyWith(positions: updatedPositions);
    notifyListeners();
    await _persist();
  }

  /// Switches investment profile (Conservative, Balanced, Growth, Swing, Day Trading, or Local AI Autopilot).
  Future<void> setProfile(InvestmentProfileType profileType) async {
    if (_portfolio.profileType == profileType) return;
    _portfolio = _portfolio.copyWith(
      profileType: profileType,
      horizon: profileType == InvestmentProfileType.dayTrading
          ? InvestmentHorizon.shortTerm
          : _portfolio.horizon,
    );
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Updates consumer AI dials (risk appetite, tempo, cash buffer, max stock, safety net) and recalculates immediately.
  Future<void> updateAiTuning(
    AiAssistantTuning tuning, {
    InvestmentHorizon? horizon,
    bool? autoTradeEnabled,
  }) async {
    final resolvedAuto = autoTradeEnabled ?? _portfolio.aiAutoTradeEnabled;
    final syncedTuning = autoTradeEnabled != null
        ? tuning.copyWith(
            autonomyMode: autoTradeEnabled
                ? AiAutonomyMode.autopilot
                : (tuning.autonomyMode == AiAutonomyMode.autopilot
                    ? AiAutonomyMode.copilot
                    : tuning.autonomyMode),
          )
        : tuning;
    _portfolio = _portfolio.copyWith(
      tuning: syncedTuning,
      horizon: horizon ?? _portfolio.horizon,
      aiAutoTradeEnabled: resolvedAuto,
    );
    _recomputeSignals();
    final cfg = activeProfileConfig;
    _appendReasoning(
      category: 'analysis',
      messageDa:
          'Indstillinger opdateret: Risiko ${syncedTuning.riskLevel}/5 · Buffer ${cfg.minCashReservePct.toStringAsFixed(0)}% → ${_wealthPlan.length} forslag klar.',
      messageEn:
          'Settings updated: Risk ${syncedTuning.riskLevel}/5 · Buffer ${cfg.minCashReservePct.toStringAsFixed(0)}% → ${_wealthPlan.length} ideas ready.',
    );
    notifyListeners();
    await _persist();
  }

  /// Applies an EV-style Drive Mode preset in one tap.
  Future<void> applyDriveMode(AiDriveMode mode) async {
    final nextTuning = AiAssistantTuning.forDriveMode(
      mode,
      current: _portfolio.tuning,
    );
    final labelDa = switch (mode) {
      AiDriveMode.safeSavings => 'Tryg Opsparing',
      AiDriveMode.allround => 'Allround',
      AiDriveMode.growth => 'Fart på',
      AiDriveMode.shield => 'Stormskjold',
    };
    final labelEn = switch (mode) {
      AiDriveMode.safeSavings => 'Safe Savings',
      AiDriveMode.allround => 'Allround',
      AiDriveMode.growth => 'Growth',
      AiDriveMode.shield => 'Storm Shield',
    };
    _portfolio = _portfolio.copyWith(tuning: nextTuning);
    _recomputeSignals();
    _appendReasoning(
      category: 'analysis',
      messageDa:
          'Køreprogram skiftet til $labelDa (arbejdsbudget ${nextTuning.agentBudgetPct.round()}%).',
      messageEn:
          'Drive mode switched to $labelEn (working budget ${nextTuning.agentBudgetPct.round()}%).',
    );
    notifyListeners();
    await _persist();
  }

  /// Switches cruise-control autonomy tier (Observer / Co-pilot / Autopilot).
  Future<void> setAutonomyMode(AiAutonomyMode mode) async {
    final nextAuto = mode == AiAutonomyMode.autopilot;
    final nextTuning = _portfolio.tuning.copyWith(autonomyMode: mode);
    _portfolio = _portfolio.copyWith(
      tuning: nextTuning,
      aiAutoTradeEnabled: nextAuto,
    );
    _recomputeSignals();
    final labelDa = switch (mode) {
      AiAutonomyMode.observer => 'Kig med (kun forslag)',
      AiAutonomyMode.copilot => 'Spørg mig først (Co-pilot)',
      AiAutonomyMode.autopilot => 'Fuld Autopilot',
    };
    final labelEn = switch (mode) {
      AiAutonomyMode.observer => 'Observer (ideas only)',
      AiAutonomyMode.copilot => 'Ask me first (Co-pilot)',
      AiAutonomyMode.autopilot => 'Full Autopilot',
    };
    _appendReasoning(
      category: nextAuto ? 'analysis' : 'pause',
      messageDa: 'Autonomi ændret til: $labelDa.',
      messageEn: 'Autonomy switched to: $labelEn.',
    );
    notifyListeners();
    await _persist();
  }

  /// Toggles a Roborock-style No-Go market category zone.
  Future<void> toggleCategoryZone(MarketCategory category) async {
    final next = Set<MarketCategory>.from(_portfolio.tuning.blockedCategories);
    final blocked = next.add(category);
    if (!blocked) {
      next.remove(category);
    }
    await updateAiTuning(_portfolio.tuning.copyWith(blockedCategories: next));
  }

  /// Toggles a lock on an owned holding so the agent will never sell or trim it.
  Future<void> toggleLockSymbol(String symbol) async {
    final next = Set<String>.from(_portfolio.tuning.lockedSymbols);
    final locked = next.add(symbol);
    if (!locked) {
      next.remove(symbol);
    }
    await updateAiTuning(_portfolio.tuning.copyWith(lockedSymbols: next));
  }

  /// Toggles a No-Go block on a stock so the agent will never buy it.
  Future<void> toggleBlockSymbol(String symbol) async {
    final next = Set<String>.from(_portfolio.tuning.blockedSymbols);
    final blocked = next.add(symbol);
    if (!blocked) {
      next.remove(symbol);
    }
    await updateAiTuning(_portfolio.tuning.copyWith(blockedSymbols: next));
  }

  /// Executes a single approved WealthActionSuggestion (Co-pilot 1-tap approval / Boost).
  Future<bool> executeSingleSuggestion(WealthActionSuggestion action) async {
    final quote = _quotes[action.symbol];
    final assessment = _assessments[action.symbol];
    if (quote == null || assessment == null) return false;
    final preview = PaperTradingEngine.previewOrder(
      state: _portfolio,
      quote: quote,
      side: action.side,
      shares: action.suggestedShares,
      fx: _fxRates,
      allQuotes: _quotes,
    );
    if (!preview.canExecute) return false;
    _undoSnapshot = _portfolio;
    _portfolio = PaperTradingEngine.executeOrder(
      state: _portfolio,
      quote: quote,
      side: action.side,
      shares: action.suggestedShares,
      fx: _fxRates,
      allQuotes: _quotes,
      assessment: assessment,
      nowUtc: DateTime.now().toUtc(),
    );
    _appendReasoning(
      category: 'trade',
      messageDa:
          'Godkendte ${action.side == TradeSide.buy ? 'køb' : 'salg'} af ${action.suggestedShares.toStringAsFixed(1)} stk. ${quote.name} (${action.symbol}).',
      messageEn:
          'Approved ${action.side == TradeSide.buy ? 'buy' : 'sell'} of ${action.suggestedShares.toStringAsFixed(1)} sh ${quote.name} (${action.symbol}).',
    );
    _recomputeSignals();
    notifyListeners();
    await _persist();
    return true;
  }

  /// Switches investment time horizon and immediately recalculates all signals & wealth plan.
  Future<void> setHorizon(InvestmentHorizon horizon) async {
    if (_portfolio.horizon == horizon) return;
    _portfolio = _portfolio.copyWith(horizon: horizon);
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Updates simulated brokerage fee toggle.
  Future<void> setFeeEnabled(bool enabled) async {
    _portfolio = _portfolio.copyWith(feeEnabled: enabled);
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Resets the paper portfolio with a new custom fictional starting amount.
  Future<void> resetPortfolio({
    required int newStartingCapitalMinor,
    PortfolioCurrency? currency,
  }) async {
    final clamped = newStartingCapitalMinor.clamp(100000, 10000000000);
    _portfolio = PaperPortfolioState.initial(
      currency: currency ?? _portfolio.baseCurrency,
      startingCapitalMinor: clamped,
      horizon: _portfolio.horizon,
      profileType: _portfolio.profileType,
      aiAutoTradeEnabled: _portfolio.aiAutoTradeEnabled,
      tuning: _portfolio.tuning,
      watchlist: _portfolio.watchlist,
      benchmarkStartPriceMinor: _quotes['SPY']?.priceMinor,
      onboardingCompleted: true,
    ).copyWith(feeEnabled: _portfolio.feeEnabled);
    _undoSnapshot = null;
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Tops up virtual cash (adds fictional capital to starting wealth & cash).
  Future<void> depositVirtualCash(int addMinor) async {
    if (addMinor <= 0) return;
    _portfolio = _portfolio.copyWith(
      startingCapitalMinor: _portfolio.startingCapitalMinor + addMinor,
      cashMinor: _portfolio.cashMinor + addMinor,
    );
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    notifyListeners();
    await _persist();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> updateApiConfig(MarketApiConfig config) async {
    _apiConfig = config;
    notifyListeners();
    await _persist();
    unawaited(_syncRealtimeStream());
  }

  OrderPreview previewTrade({
    required String symbol,
    required TradeSide side,
    required double shares,
  }) {
    final quote = _quotes[symbol]!;
    return PaperTradingEngine.previewOrder(
      state: _portfolio,
      quote: quote,
      side: side,
      shares: shares,
      fx: _fxRates,
      allQuotes: _quotes,
    );
  }

  /// Executes a simulated Buy or Sell trade and saves an Undo snapshot.
  Future<TradeRecord> executeTrade({
    required String symbol,
    required TradeSide side,
    required double shares,
  }) async {
    final quote = _quotes[symbol]!;
    final assessment = _assessments[symbol] ??
        QuantitativeSignalEngine.evaluate(quote, _portfolio.horizon);
    _undoSnapshot = _portfolio;
    _portfolio = PaperTradingEngine.executeOrder(
      state: _portfolio,
      quote: quote,
      side: side,
      shares: shares,
      fx: _fxRates,
      allQuotes: _quotes,
      assessment: assessment,
      nowUtc: DateTime.now().toUtc(),
    );
    _recomputeSignals();
    notifyListeners();
    await _persist();
    return _portfolio.trades.first;
  }

  /// Deterministic horizon-projected portfolio wealth based on current positions & cash.
  int get projectedHorizonWealthMinor {
    var projectedHoldings = 0;
    for (final pos in _portfolio.positions.values) {
      final q = _quotes[pos.symbol];
      final a = _assessments[pos.symbol];
      if (q == null) {
        projectedHoldings += pos.totalCostBaseMinor;
      } else {
        final liveBase = livePriceInBaseMinor(q);
        final currentVal = pos.marketValueBaseMinor(liveBase);
        final expectedPct = a?.expectedHorizonReturnPct ?? 0.0;
        projectedHoldings += (currentVal * (1.0 + (expectedPct / 100.0))).round();
      }
    }
    return _portfolio.cashMinor + projectedHoldings;
  }

  /// Executes all valid actions in the current Wealth Optimizer plan in one tap.
  /// Saves a full Undo snapshot so the entire batch can be reverted cleanly.
  Future<int> executeWealthPlan() async {
    if (_wealthPlan.isEmpty) return 0;
    final snapshotBefore = _portfolio;
    var state = _portfolio;
    var executed = 0;
    final now = DateTime.now().toUtc();

    for (final action in _wealthPlan) {
      final quote = _quotes[action.symbol];
      final assessment = _assessments[action.symbol];
      if (quote == null || assessment == null) continue;
      final preview = PaperTradingEngine.previewOrder(
        state: state,
        quote: quote,
        side: action.side,
        shares: action.suggestedShares,
        fx: _fxRates,
        allQuotes: _quotes,
      );
      if (!preview.canExecute) continue;
      state = PaperTradingEngine.executeOrder(
        state: state,
        quote: quote,
        side: action.side,
        shares: action.suggestedShares,
        fx: _fxRates,
        allQuotes: _quotes,
        assessment: assessment,
        nowUtc: now.add(Duration(milliseconds: executed)),
        executedByAi: true,
      );
      final latestTrade = state.trades.first;
      final verbDa = action.side == TradeSide.buy ? 'Købte' : 'Solgte';
      final verbEn = action.side == TradeSide.buy ? 'Bought' : 'Sold';
      _appendReasoning(
        category: 'trade',
        messageDa:
            'AI $verbDa ${action.symbol} (${action.suggestedShares.toStringAsFixed(1)} stk.) · ${latestTrade.decisionRationale}',
        messageEn:
            'AI $verbEn ${action.symbol} (${action.suggestedShares.toStringAsFixed(1)} sh.) · ${latestTrade.decisionRationale}',
      );
      executed++;
    }

    if (executed > 0) {
      _undoSnapshot = snapshotBefore;
      _portfolio = state;
      _recomputeSignals();
      notifyListeners();
      await _persist();
    }
    return executed;
  }

  /// Instantly reverts the most recent simulated trade or batch wealth plan.
  Future<void> undoLastTrade() async {
    if (_undoSnapshot == null) return;
    _portfolio = _undoSnapshot!;
    _undoSnapshot = null;
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  /// Starts polite background live auto-refresh every [interval] (default 60s),
  /// plus Finnhub 1-second WebSocket streaming (when a free key is configured)
  /// and a 10-second Day Trading focus-loop for open holdings & top open stocks.
  void startLiveAutoRefresh({
    Duration interval = const Duration(seconds: 60),
  }) {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(interval, (_) {
      unawaited(refreshLiveQuotes());
    });
    _focusPollTimer?.cancel();
    _focusPollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_portfolio.profileType != InvestmentProfileType.dayTrading ||
          _realtimeStreamActive ||
          _isRefreshing) {
        return;
      }
      final focus = <String>{
        ..._portfolio.positions.keys,
        ...quotesSortedByScore
            .where((q) => q.isMarketOpenNow)
            .take(3)
            .map((q) => q.symbol),
      }.take(5).toList(growable: false);
      if (focus.isNotEmpty) unawaited(refreshLiveQuotes(symbols: focus));
    });
    unawaited(_syncRealtimeStream());
  }

  Future<void> _syncRealtimeStream() async {
    final key = _apiConfig.finnhubApiKey.trim();
    if (key.isEmpty) {
      await _wsClient?.disconnect();
      return;
    }
    _wsClient ??= FinnhubWebSocketClient(
      onTicks: (ticks) => unawaited(handleRealtimeTicks(ticks)),
      onConnectionChanged: (connected) {
        _realtimeStreamActive = connected;
        if (connected) {
          _setEngineActivity(
            da: '⚡ Finnhub live-stream forbundet (sekund-for-sekund)',
            en: '⚡ Finnhub live stream connected (second-by-second)',
            log: true,
            category: 'fetch',
          );
        } else {
          notifyListeners();
        }
      },
    );
    await _wsClient!.connect(apiKey: key, symbols: _quotes.keys.toList());
  }

  /// Evaluates incoming 1-second live trade ticks immediately (< 2 ms).
  Future<void> handleRealtimeTicks(
    List<FinnhubTradeTick> ticks, {
    DateTime? nowUtc,
  }) async {
    if (ticks.isEmpty) return;
    final evalUtc = nowUtc ?? DateTime.now().toUtc();
    final res = applyFinnhubTicksToQuotes(
      currentQuotes: _quotes,
      ticks: ticks,
      evalUtc: evalUtc,
    );
    final latestTick = res.latest;
    if (latestTick == null) return;

    _realtimeTickCount += res.applied;
    _quotes = res.quotes;
    _recomputeSignals();

    var stateChanged = false;
    final guardResult = PaperTradingEngine.evaluateGuardrails(
      state: _portfolio,
      quotes: _quotes,
      assessments: _assessments,
      fx: _fxRates,
      nowUtc: evalUtc,
    );
    if (guardResult.triggeredSymbols.isNotEmpty) {
      _portfolio = guardResult.state;
      _appendReasoning(
        category: 'guardrail',
        messageDa:
            '⚡ Live Stop-Loss / Take-Profit udløst på: ${guardResult.triggeredSymbols.join(', ')}.',
        messageEn:
            '⚡ Live Stop-Loss / Take-Profit triggered for: ${guardResult.triggeredSymbols.join(', ')}.',
      );
      _recomputeSignals();
      stateChanged = true;
    }

    if (_portfolio.aiAutoTradeEnabled && _wealthPlan.isNotEmpty) {
      final eligible = filterCooldownEligibleSymbols(
        symbols: _wealthPlan.map((a) => a.symbol),
        lastTradeBySymbol: _lastAutoTradeBySymbol,
        evalUtc: evalUtc,
      );
      if (eligible.isNotEmpty) {
        for (final sym in eligible) {
          _lastAutoTradeBySymbol[sym] = evalUtc;
        }
        if (await executeWealthPlan() > 0) stateChanged = true;
      }
    }

    final score = _assessments[latestTick.symbol]?.score ?? 50;
    final line =
        '⚡ Live ${latestTick.symbol} ${latestTick.price.toStringAsFixed(2)} · Score $score/100';
    _currentActivityDa = line;
    _currentActivityEn = line;
    notifyListeners();
    if (stateChanged) await _persist();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _focusPollTimer?.cancel();
    _newsLlmPollTimer?.cancel();
    unawaited(_wsClient?.dispose());
    super.dispose();
  }

  void _setEngineActivity({
    required String da,
    required String en,
    bool log = false,
    String category = 'analysis',
  }) {
    _currentActivityDa = da;
    _currentActivityEn = en;
    if (log) _appendReasoning(category: category, messageDa: da, messageEn: en);
    notifyListeners();
  }

  /// Refreshes live FX rates, FRED/CBOE macro context, and stock quotes in
  /// polite batches of 6 concurrent requests to avoid free-tier burst limits.
  Future<int> refreshLiveQuotes({List<String>? symbols}) async {
    if (_isRefreshing) return 0;
    _isRefreshing = true;
    _setEngineActivity(
      da: 'Henter valutakurser (ECB) & makrodata (VIX)...',
      en: 'Fetching FX rates (ECB) & macro data (VIX)...',
      log: true,
      category: 'fetch',
    );

    var updated = 0;
    try {
      final fx = await _marketClient.fetchFxRates();
      final macro = await _intelligenceClient.fetchFredMacroContext();
      if (fx != null) _fxRates = fx;
      if (macro != null) _macroContext = macro;

      final targetSymbols = symbols ??
          <String>{
            ..._portfolio.positions.keys,
            ..._portfolio.watchlist,
            ..._quotes.values.where((q) => q.isMarketOpenNow).map((q) => q.symbol),
            ..._quotes.keys,
          }.toList(growable: false);
      final nextQuotes = Map<String, StockQuote>.from(_quotes);
      const batchSize = 3;
      for (var i = 0; i < targetSymbols.length; i += batchSize) {
        final end = (i + batchSize < targetSymbols.length)
            ? i + batchSize
            : targetSymbols.length;
        _setEngineActivity(
          da: 'Henter live-kurser ($end/${targetSymbols.length} aktier)...',
          en: 'Fetching live quotes ($end/${targetSymbols.length} stocks)...',
        );
        final chunk = targetSymbols.sublist(i, end);
        final results = await Future.wait(chunk.map((sym) => _marketClient
            .fetchQuote(sym, existing: _quotes[sym], config: _apiConfig)));
        var batchChanged = false;
        for (final q in results) {
          if (q != null) {
            nextQuotes[q.symbol] = q;
            updated++;
            batchChanged = true;
          }
        }
        if (batchChanged) {
          _quotes = Map<String, StockQuote>.from(nextQuotes);
          _recomputeSignals();
          notifyListeners();
        }
      }
      if (updated > 0) _liveRefreshCount++;
      _setEngineActivity(
        da: 'Analyserer signaler & tjekker Stop-Loss / Take-Profit...',
        en: 'Analyzing signals & checking Stop-Loss / Take-Profit...',
        log: true,
        category: 'analysis',
      );
      _recomputeSignals();
      final guardResult = PaperTradingEngine.evaluateGuardrails(
        state: _portfolio,
        quotes: _quotes,
        assessments: _assessments,
        fx: _fxRates,
        nowUtc: DateTime.now().toUtc(),
      );
      if (guardResult.triggeredSymbols.isNotEmpty) {
        _portfolio = guardResult.state;
        _appendReasoning(
          category: 'guardrail',
          messageDa:
              'Auto Stop-Loss / Take-Profit udløst på: ${guardResult.triggeredSymbols.join(', ')}.',
          messageEn:
              'Auto Stop-Loss / Take-Profit triggered for: ${guardResult.triggeredSymbols.join(', ')}.',
        );
        _recomputeSignals();
      }
      if (_portfolio.aiAutoTradeEnabled && _wealthPlan.isNotEmpty) {
        final count = await executeWealthPlan();
        if (count > 0) {
          _appendReasoning(
            category: 'trade',
            messageDa:
                'Auto-pilot gennemførte $count planlagte handler efter live-opdatering.',
            messageEn:
                'Auto-pilot executed $count planned trades after live refresh.',
          );
        }
      } else if (!_portfolio.aiAutoTradeEnabled && _wealthPlan.isNotEmpty) {
        _appendReasoning(
          category: 'pause',
          messageDa:
              'På pause: ${_wealthPlan.length} forslag klar, men venter på din godkendelse.',
          messageEn:
              'Paused: ${_wealthPlan.length} suggestions ready, waiting for your approval.',
        );
      }
      final topSymbols =
          _wealthPlan.take(2).map((a) => a.symbol).join(', ');
      _currentActivityDa = _wealthPlan.isNotEmpty
          ? 'Klar · Overvejer ${_wealthPlan.length} forslag ($topSymbols)'
          : 'Klar · Alle positioner er gennemgået ($updated kurser)';
      _currentActivityEn = _wealthPlan.isNotEmpty
          ? 'Ready · Considering ${_wealthPlan.length} ideas ($topSymbols)'
          : 'Ready · All positions reviewed ($updated quotes)';
    } finally {
      _isRefreshing = false;
      notifyListeners();
      await _persist();
    }
    return updated;
  }

  /// Toggles automatic execution on live refresh cycles (Running vs. Paused).
  Future<void> setAiAutoTradeEnabled(bool enabled) async {
    if (_portfolio.aiAutoTradeEnabled == enabled) return;
    final syncedMode = enabled
        ? AiAutonomyMode.autopilot
        : (_portfolio.tuning.autonomyMode == AiAutonomyMode.autopilot
            ? AiAutonomyMode.copilot
            : _portfolio.tuning.autonomyMode);
    _portfolio = _portfolio.copyWith(
      aiAutoTradeEnabled: enabled,
      tuning: _portfolio.tuning.copyWith(autonomyMode: syncedMode),
    );
    _appendReasoning(
      category: enabled ? 'analysis' : 'pause',
      messageDa: enabled
          ? 'Auto-pilot startet: Udfører automatisk godkendte regler ved hver 60s live-opdatering.'
          : 'Auto-pilot sat på pause: Analyserer fortsat live, men handler kun ved manuelt tryk.',
      messageEn: enabled
          ? 'Auto-pilot started: Automatically executes rules on every 60s live refresh.'
          : 'Auto-pilot paused: Continues live analysis, but trades only on manual tap.',
    );
    notifyListeners();
    await _persist();
  }

  /// Queries Android MediaPipe LLM download/installation status.
  Future<void> refreshNewsLlmStatus() async {
    _newsLlmStatus = await _newsLlm.getStatus();
    if (!_newsLlmStatus.downloading) {
      _newsLlmPollTimer?.cancel();
      _newsLlmPollTimer = null;
    }
    notifyListeners();
  }

  /// Starts downloading the public Qwen2.5-0.5B MediaPipe .task bundle on Android.
  Future<void> downloadNewsLlmModel() async {
    final started = await _newsLlm.startDownload();
    if (!started) return;
    await refreshNewsLlmStatus();
    _newsLlmPollTimer?.cancel();
    _newsLlmPollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(refreshNewsLlmStatus()),
    );
  }

  /// Removes the downloaded on-device MediaPipe model to reclaim storage.
  Future<void> deleteNewsLlmModel() async {
    _newsLlmPollTimer?.cancel();
    _newsLlmPollTimer = null;
    await _newsLlm.deleteModel();
    await refreshNewsLlmStatus();
  }

  bool _isAnalyzingNews = false;
  bool get isAnalyzingNews => _isAnalyzingNews;

  /// Fetches and systematically analyzes news for up to [limit] priority stocks
  /// (open holdings first, then watchlist, then top-ranked symbols).
  Future<int> analyzeTopStocksNews({int limit = 4}) async {
    if (_isAnalyzingNews) return 0;
    _isAnalyzingNews = true;
    notifyListeners();
    var analyzed = 0;
    try {
      final targets = <String>{
        ..._portfolio.positions.keys,
        ..._portfolio.watchlist,
        ...quotesSortedByScore.map((q) => q.symbol),
      }.take(limit).toList(growable: false);
      for (final sym in targets) {
        await refreshStockIntelligence(sym);
        if (_newsSentiment[sym] != null) analyzed++;
      }
    } finally {
      _isAnalyzingNews = false;
      _currentActivityDa = 'Klar · Analyserede nyheder for $analyzed aktier';
      _currentActivityEn = 'Ready · Analyzed news for $analyzed stocks';
      notifyListeners();
    }
    return analyzed;
  }

  /// Fetches live SEC EDGAR XBRL fundamentals, Yahoo/Google News RSS sentiment,
  /// optional Finnhub analyst consensus, and (when downloaded) runs the on-device
  /// MediaPipe LLM to interpret financial news nuance.
  Future<void> refreshStockIntelligence(String symbol) async {
    final quote = _quotes[symbol];
    if (quote == null) return;
    await Future<void>.microtask(() {});
    _setEngineActivity(
      da: 'Henter nyheder & regnskabstal for $symbol...',
      en: 'Fetching news & fundamentals for $symbol...',
      log: true,
      category: 'fetch',
    );
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _intelligenceClient.fetchFundamentals(symbol, config: _apiConfig),
      _intelligenceClient.fetchNewsSentiment(symbol, companyName: quote.name),
    ]);
    final fund = results[0] as CompanyFundamentals?;
    final news = results[1] as NewsSentimentSummary?;
    var changed = false;
    if (fund != null) {
      _fundamentals[symbol] = fund;
      changed = true;
    }
    if (news != null) {
      _newsSentiment[symbol] = news.copyWith(
        structuredAnalysis: NewsLlmInterpreter.buildDeterministicAnalysis(
          news,
          isDanish: _locale.languageCode == 'da',
        ),
      );
      changed = true;
    }
    if (changed) {
      _recomputeSignals();
      notifyListeners();
    }

    // If on-device MediaPipe LLM is installed, enrich news with nuanced interpretation.
    if (news != null && _newsLlmStatus.isReady) {
      _setEngineActivity(
        da: 'Qwen2.5-0.5B (MediaPipe) tolker nyheder for $symbol...',
        en: 'Qwen2.5-0.5B (MediaPipe) interpreting news for $symbol...',
        log: true,
        category: 'analysis',
      );
      final enriched = await _newsLlm.interpretNews(
        symbol: symbol,
        companyName: quote.name,
        baseSummary: news,
        languageCode: _locale.languageCode,
      );
      if (enriched != null) {
        _newsSentiment[symbol] = enriched;
        _appendReasoning(
          category: 'analysis',
          messageDa: 'Qwen2.5-0.5B tolkede nyheder for $symbol (score ${enriched.score}/100): ${enriched.aiSummary}',
          messageEn: 'Qwen2.5-0.5B interpreted $symbol news (score ${enriched.score}/100): ${enriched.aiSummary}',
        );
        _recomputeSignals();
        notifyListeners();
      }
    }
  }

  /// Looks up any custom global ticker OR company name (e.g. 'PLTR', 'Spotify', 'BMW') live.
  Future<StockQuote?> lookupCustomTicker(String rawQuery) async {
    final sym = rawQuery.trim().toUpperCase();
    if (sym.isEmpty) return null;
    if (_quotes.containsKey(sym)) return _quotes[sym];
    _isLookingUpTicker = true;
    notifyListeners();
    try {
      var fetched = await _marketClient.fetchQuote(sym, config: _apiConfig);
      if (fetched == null) {
        final resolved = await _marketClient.searchGlobalSymbol(rawQuery);
        if (resolved != null && resolved.isNotEmpty) {
          fetched = await _marketClient.fetchQuote(resolved, config: _apiConfig);
        }
      }
      if (fetched != null) {
        _quotes = Map<String, StockQuote>.from(_quotes)..[fetched.symbol] = fetched;
        _recomputeSignals();
        notifyListeners();
      }
      return fetched;
    } finally {
      _isLookingUpTicker = false;
      notifyListeners();
    }
  }

  String exportLedgerCsv() => PaperTradingEngine.exportLedgerCsv(_portfolio.trades);
  int livePriceInBaseMinor(StockQuote quote) =>
      _fxRates.convertMinor(quote.priceMinor, quote.currency, _portfolio.baseCurrency);

  void _appendReasoning({required String category, required String messageDa, required String messageEn}) {
    _reasoningLog.insert(
      0,
      AiReasoningEntry(timestampUtc: DateTime.now().toUtc(), category: category, messageDa: messageDa, messageEn: messageEn),
    );
    if (_reasoningLog.length > 25) _reasoningLog.removeRange(25, _reasoningLog.length);
  }

  /// Resets the on-device AI learning loop back to neutral baseline weights.
  Future<void> resetAiLearning() async {
    _portfolio = _portfolio.copyWith(learningState: const AiLearningState());
    _appendReasoning(
      category: 'analysis',
      messageDa: 'AI lærings-loop nulstillet til standardvægte.',
      messageEn: 'AI learning loop reset to baseline weights.',
    );
    _recomputeSignals();
    notifyListeners();
    await _persist();
  }

  void _recomputeSignals() {
    _lastEvaluationUtc = DateTime.now().toUtc();
    _localAiDecision = LocalAiEngine.analyze(quotes: _quotes, macro: _macroContext, userHorizon: _portfolio.horizon);
    final profileCfg = activeProfileConfig;
    _assessments = <String, StockSignalAssessment>{
      for (final q in _quotes.values)
        q.symbol: QuantitativeSignalEngine.evaluate(
          q,
          _portfolio.horizon,
          macro: _macroContext,
          fundamentals: _fundamentals[q.symbol],
          newsSentiment: _newsSentiment[q.symbol],
          profileConfig: profileCfg,
          learningState: _portfolio.learningState,
        ),
    };
    _wealthPlan = PaperTradingEngine.buildWealthPlan(
      state: _portfolio,
      quotes: _quotes,
      assessments: _assessments,
      fx: _fxRates,
      profileConfig: profileCfg,
    );
    if (_reasoningLog.isEmpty) {
      _appendReasoning(
        category: 'analysis',
        messageDa: 'Analyserede ${_quotes.length} aktier · Bredde ${_localAiDecision.marketBreadthPct}% · VIX ${_macroContext.vixLevel.toStringAsFixed(1)} → ${_wealthPlan.length} planlagte handler.',
        messageEn: 'Analyzed ${_quotes.length} stocks · Breadth ${_localAiDecision.marketBreadthPct}% · VIX ${_macroContext.vixLevel.toStringAsFixed(1)} → ${_wealthPlan.length} planned trades.',
      );
    }
  }

  Future<void> _persist() async {
    await _store.save(PersistedStokkoData(
      portfolio: _portfolio,
      fxRates: _fxRates,
      apiConfig: _apiConfig,
      localeCode: _locale.languageCode,
      darkMode: _themeMode == ThemeMode.dark,
    ));
    unawaited(AndroidWidgetBridge.syncSnapshot(
      portfolio: _portfolio,
      quotes: _quotes,
      assessments: _assessments,
      fx: _fxRates,
      isDanish: _locale.languageCode == 'da',
    ));
  }
}
