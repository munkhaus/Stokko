part of 'stokko_controller.dart';

/// AI autopilot, on-device MediaPipe news LLM, and live ticker lookup methods
/// split from [StokkoController] to stay under the 1,000-LOC file ratchet.
extension StokkoControllerIntelligence on StokkoController {
  /// Drains ready wealth-plan trades automatically whenever Autopilot is ON.
  /// Set [requireLiveQuotes] to true when triggered by background refreshes so
  /// synthetic offline seed prices can never execute autopilot orders.
  Future<int> autoExecuteIfAutopilotReady({
    bool requireLiveQuotes = false,
  }) async {
    if (_isExecutingAutopilot ||
        !_portfolio.aiAutoTradeEnabled ||
        _wealthPlan.isEmpty) {
      return 0;
    }
    _isExecutingAutopilot = true;
    try {
      return await _executeWealthPlanDrained(
        requireLiveQuotes: requireLiveQuotes,
      );
    } finally {
      _isExecutingAutopilot = false;
    }
  }

  /// Executes up to 3 bounded passes of [_wealthPlan] as a single Undoable batch
  /// so a >5-action portfolio allocation never leaves a residual 6th suggestion behind.
  Future<int> _executeWealthPlanDrained({
    bool requireLiveQuotes = false,
  }) async {
    if (_wealthPlan.isEmpty) return 0;
    final snapshotBefore = _portfolio;
    var state = _portfolio;
    var executed = 0;
    final tradedSymbols = <String>{};
    final now = DateTime.now().toUtc();

    for (var pass = 0; pass < 3; pass++) {
      final actions = pass == 0
          ? List<WealthActionSuggestion>.from(_wealthPlan)
          : PaperTradingEngine.buildWealthPlan(
              state: state,
              quotes: _quotes,
              assessments: _assessments,
              fx: _fxRates,
              profileConfig: activeProfileConfig,
            );
      if (actions.isEmpty) break;
      var passExecuted = 0;
      for (final action in actions) {
        if (tradedSymbols.contains(action.symbol)) continue;
        final quote = _quotes[action.symbol];
        final assessment = _assessments[action.symbol];
        if (quote == null || assessment == null) continue;
        if (requireLiveQuotes &&
            quote.freshness == DataFreshness.offlineSnapshot) {
          continue;
        }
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
          countForLearning: !action.isRebalanceTrim,
          decisionRationale: action.isRebalanceTrim
              ? 'Rebalancering · Score ${assessment.score}/100'
              : null,
        );
        tradedSymbols.add(action.symbol);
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
        passExecuted++;
      }
      if (passExecuted == 0) break;
    }

    if (executed > 0) {
      _undoSnapshot = snapshotBefore;
      _portfolio = state;
      _recomputeSignals();
      _notify();
      await _persist();
    }
    return executed;
  }

  /// Toggles automatic execution on live refresh cycles (Running vs. Paused)
  /// and immediately executes any ready suggestions when enabled.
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
    _recomputeSignals();
    _appendReasoning(
      category: enabled ? 'analysis' : 'pause',
      messageDa: enabled
          ? 'Auto-pilot startet: Udfører klarlagte handler straks og ved hver live-opdatering.'
          : 'Auto-pilot sat på pause: Analyserer fortsat live, men handler kun ved manuelt tryk.',
      messageEn: enabled
          ? 'Auto-pilot started: Executes ready trades immediately and on every live refresh.'
          : 'Auto-pilot paused: Continues live analysis, but trades only on manual tap.',
    );
    if (await autoExecuteIfAutopilotReady() > 0) return;
    _notify();
    await _persist();
  }

  /// Queries Android MediaPipe LLM download/installation status.
  Future<void> refreshNewsLlmStatus() async {
    _newsLlmStatus = await _newsLlm.getStatus();
    if (!_newsLlmStatus.downloading) {
      _newsLlmPollTimer?.cancel();
      _newsLlmPollTimer = null;
    }
    _notify();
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


  /// Fetches and systematically analyzes news for up to [limit] priority stocks
  /// (open holdings first, then watchlist, then top-ranked symbols).
  Future<int> analyzeTopStocksNews({int limit = 4}) async {
    if (_isAnalyzingNews) return 0;
    _isAnalyzingNews = true;
    _notify();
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
      _notify();
    }
    return analyzed;
  }

  /// Refreshes multi-source news & fundamentals in the background for up to
  /// [limit] priority stocks whose news snapshot is missing or older than 15 minutes.
  Future<void> refreshPriorityIntelligenceIfStale({int limit = 3}) async {
    if (_isAnalyzingNews) return;
    final now = DateTime.now().toUtc();
    final staleTargets = <String>{
      ..._portfolio.positions.keys,
      ..._portfolio.watchlist,
      ...quotesSortedByScore.map((q) => q.symbol),
    }.where((sym) {
      final existing = _newsSentiment[sym];
      if (existing == null) return true;
      return now.difference(existing.updatedAtUtc).inMinutes >= 15;
    }).take(limit).toList(growable: false);

    if (staleTargets.isEmpty) return;
    _isAnalyzingNews = true;
    try {
      for (final sym in staleTargets) {
        await refreshStockIntelligence(sym);
      }
    } finally {
      _isAnalyzingNews = false;
      _notify();
    }
  }

  /// Re-builds deterministic news summaries/drivers when the user switches app language.
  void rebuildDeterministicNewsForLocale() {
    if (_newsSentiment.isEmpty) return;
    final isDa = _locale.languageCode == 'da';
    for (final entry in _newsSentiment.entries.toList(growable: false)) {
      if (entry.value.analyzedByLlm) continue;
      _newsSentiment[entry.key] = entry.value.copyWith(
        structuredAnalysis: NewsLlmInterpreter.buildDeterministicAnalysis(
          entry.value,
          isDanish: isDa,
        ),
      );
    }
  }

  /// Fetches live SEC EDGAR XBRL fundamentals, multi-source financial news & filings
  /// (Seeking Alpha, Yahoo Search JSON & RSS, Google News, Børsen, DR Erhverv,
  /// Cision DK, SEC 8-K/10-Q/10-K, optional Finnhub), and (when downloaded) runs
  /// the on-device MediaPipe LLM to interpret financial news nuance.
  Future<void> refreshStockIntelligence(String symbol) async {
    final quote = _quotes[symbol];
    if (quote == null) return;
    await Future<void>.microtask(() {});
    _setEngineActivity(
      da: 'Henter nyheder fra flere kilder & regnskabstal for $symbol...',
      en: 'Fetching multi-source news & fundamentals for $symbol...',
      log: true,
      category: 'fetch',
    );
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _intelligenceClient.fetchFundamentals(symbol, config: _apiConfig),
      _intelligenceClient.fetchNewsSentiment(
        symbol,
        companyName: quote.name,
        config: _apiConfig,
      ),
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
      if (await autoExecuteIfAutopilotReady(requireLiveQuotes: true) == 0) {
        _notify();
      }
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
        if (await autoExecuteIfAutopilotReady(requireLiveQuotes: true) == 0) {
          _notify();
        }
      }
    }
  }

  /// Looks up any custom global ticker OR company name (e.g. 'PLTR', 'Spotify', 'BMW') live.
  Future<StockQuote?> lookupCustomTicker(String rawQuery) async {
    final sym = rawQuery.trim().toUpperCase();
    if (sym.isEmpty) return null;
    if (_quotes.containsKey(sym)) return _quotes[sym];
    _isLookingUpTicker = true;
    _notify();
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
        await autoExecuteIfAutopilotReady();
        _notify();
      }
      return fetched;
    } finally {
      _isLookingUpTicker = false;
      _notify();
    }
  }

  String exportLedgerCsv() => PaperTradingEngine.exportLedgerCsv(_portfolio.trades);

  /// Exports a full portable JSON backup of portfolio, trades, settings, and FX
  /// and writes a local copy to `stokko_backup.json` on device.
  Future<String> exportBackupJson() async {
    final snapshot = PersistedStokkoData(
      portfolio: _portfolio,
      fxRates: _fxRates,
      apiConfig: _apiConfig,
      localeCode: _locale.languageCode,
      darkMode: _themeMode == ThemeMode.dark,
    );
    await _store.saveBackupFile(snapshot);
    return jsonEncode(snapshot.toJson());
  }

  /// Restores a full portable JSON backup previously exported by Stokko.
  /// Returns true on valid JSON restore; leaves current state untouched on invalid input.
  Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map<String, dynamic> ||
          decoded['portfolio'] is! Map<String, dynamic>) {
        return false;
      }
      final restored = PersistedStokkoData.fromJson(decoded);
      await _applyRestoredSnapshot(restored);
      return true;
    } on Exception {
      return false;
    }
  }

  /// Restores from the device's local `stokko_backup.json` file if present.
  Future<bool> restoreFromBackupFile() async {
    final restored = await _store.loadBackupFile();
    if (restored == null) return false;
    await _applyRestoredSnapshot(restored);
    return true;
  }

  Future<void> _applyRestoredSnapshot(PersistedStokkoData restored) async {
    _portfolio = restored.portfolio;
    _fxRates = restored.fxRates;
    _apiConfig = restored.apiConfig;
    _locale = Locale(restored.localeCode);
    _themeMode = restored.darkMode ? ThemeMode.dark : ThemeMode.light;
    _undoSnapshot = null;
    _recomputeSignals();
    _appendReasoning(
      category: 'analysis',
      messageDa:
          'Backup gendannet (${_portfolio.positions.length} positioner · ${_portfolio.trades.length} handler).',
      messageEn:
          'Backup restored (${_portfolio.positions.length} holdings · ${_portfolio.trades.length} trades).',
    );
    _notify();
    await _persist();
  }

  int livePriceInBaseMinor(StockQuote quote) =>
      _fxRates.convertMinor(quote.priceMinor, quote.currency, _portfolio.baseCurrency);

  void _appendReasoning({required String category, required String messageDa, required String messageEn}) {
    _reasoningLog.insert(
      0,
      AiReasoningEntry(timestampUtc: DateTime.now().toUtc(), category: category, messageDa: messageDa, messageEn: messageEn),
    );
    if (_reasoningLog.length > 25) _reasoningLog.removeRange(25, _reasoningLog.length);
  }

  /// Fetches and caches today's 5-minute intraday candles for [symbol] (2-minute TTL).
  Future<List<PriceCandle>> loadIntradayCandles(
    String symbol, {
    bool force = false,
  }) async {
    final key = symbol.trim().toUpperCase();
    if (key.isEmpty) return const <PriceCandle>[];
    final cached = _intradayCandles[key];
    final fetchedAt = _intradayFetchedAt[key];
    if (!force &&
        cached != null &&
        cached.isNotEmpty &&
        fetchedAt != null &&
        DateTime.now().toUtc().difference(fetchedAt) <
            const Duration(minutes: 2)) {
      return cached;
    }
    if (_loadingIntraday.contains(key)) {
      return cached ?? const <PriceCandle>[];
    }
    _loadingIntraday.add(key);
    _notify();
    try {
      final bars = await _marketClient.fetchIntradayCandles(key);
      if (bars.isNotEmpty) {
        _intradayCandles[key] = bars;
        _intradayFetchedAt[key] = DateTime.now().toUtc();
      }
      return _intradayCandles[key] ?? const <PriceCandle>[];
    } finally {
      _loadingIntraday.remove(key);
      _notify();
    }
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
    _notify();
    await _persist();
  }
}
