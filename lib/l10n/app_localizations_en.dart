// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Stokko';

  @override
  String get appTagline =>
      'Live stock quotes, horizon signal engine & risk-free paper trading';

  @override
  String get navPortfolio => 'Wealth';

  @override
  String get navMarket => 'Market';

  @override
  String get navSignals => 'Signals';

  @override
  String get navTrades => 'Trades';

  @override
  String get onboardingTitle => 'Set your fictional wealth';

  @override
  String get onboardingSubtitle =>
      'Practice strategies with live stock quotes and deterministic buy/sell signals tailored to your time horizon — zero real-money risk.';

  @override
  String get onboardingCapitalLabel => 'Fictional starting wealth';

  @override
  String get onboardingCurrencyLabel => 'Portfolio currency';

  @override
  String get onboardingHorizonLabel => 'Choose time horizon';

  @override
  String get onboardingStartCta => 'Start paper trading';

  @override
  String get disclaimerShort =>
      'Educational paper trading only. Signals are deterministic strategy scores — not licensed financial advice.';

  @override
  String get disclaimerFull =>
      'Stokko is a risk-free stock paper-trading simulator and quantitative decision-support tool. All buy and sell signals are computed deterministically from technical indicators and valuation metrics for your chosen time horizon. No real money is traded, past performance does not guarantee future results, and this app does not provide licensed financial advice (MiFID II / SEC).';

  @override
  String get horizonShort => 'Short term';

  @override
  String get horizonShortSub => '1–4 wks · Swing & RSI';

  @override
  String get horizonMedium => 'Medium term';

  @override
  String get horizonMediumSub => '3–12 mos · Trend & Momentum';

  @override
  String get horizonLong => 'Long term';

  @override
  String get horizonLongSub => '1–5+ yrs · Value & Stability';

  @override
  String get stanceStrongBuy => 'Strong buy';

  @override
  String get stanceBuy => 'Buy signal';

  @override
  String get stanceHold => 'Hold / Wait';

  @override
  String get stanceTrim => 'Trim';

  @override
  String get stanceSell => 'Sell signal';

  @override
  String get riskLow => 'Low risk';

  @override
  String get riskMedium => 'Medium risk';

  @override
  String get riskHigh => 'High risk';

  @override
  String get totalWealth => 'Total wealth';

  @override
  String get availableCash => 'Cash';

  @override
  String get investedValue => 'Invested';

  @override
  String get totalReturn => 'Total return';

  @override
  String get realizedPnl => 'Realized';

  @override
  String get refreshQuotes => 'Refresh live quotes';

  @override
  String get refreshing => 'Refreshing…';

  @override
  String get liveDataUpdated => 'Live quotes updated';

  @override
  String get offlineFallbackNotice =>
      'Showing offline snapshot (check network for live quotes)';

  @override
  String get freshnessLive => 'Live';

  @override
  String get freshnessDelayed => '15m delayed';

  @override
  String get freshnessEod => 'End of day';

  @override
  String get freshnessOffline => 'Offline snapshot';

  @override
  String get wealthOptimizerTitle => 'Wealth optimizer';

  @override
  String get wealthOptimizerSubtitle =>
      'Suggested simulated trades to maximize risk-adjusted wealth';

  @override
  String get wealthOptimizerEmpty =>
      'Your portfolio is well-aligned with your selected time horizon.';

  @override
  String get simulateBuy => 'Simulate buy';

  @override
  String get simulateSell => 'Simulate sell';

  @override
  String get myHoldings => 'My holdings';

  @override
  String get noHoldingsTitle => 'No stock positions yet';

  @override
  String get noHoldingsBody =>
      'Browse live quotes or act on a signal engine suggestion to place your first simulated trade.';

  @override
  String get exploreMarketCta => 'Explore market';

  @override
  String get sharesUnit => 'sh.';

  @override
  String get avgCostLabel => 'Avg cost';

  @override
  String get searchHint => 'Search ticker or company (e.g. NOVO-B.CO, NVDA)';

  @override
  String get lookupCustomTicker => 'Fetch live ticker';

  @override
  String get tickerNotFound => 'Could not find a live quote for that ticker';

  @override
  String get filterAll => 'All';

  @override
  String get filterDanish => 'Danish C25';

  @override
  String get filterUsTech => 'US Tech';

  @override
  String get filterEtf => 'ETF';

  @override
  String get filterBuySignals => 'Buy signals';

  @override
  String get signalEngineTitle => 'Signal engine';

  @override
  String get signalEngineSubtitle =>
      'Switch your time horizon to recalculate all buy and sell signals';

  @override
  String get scoreLabel => 'Score';

  @override
  String get confidenceLabel => 'Confidence';

  @override
  String get targetWeightLabel => 'Target wt.';

  @override
  String get expectedReturnLabel => 'Est. return';

  @override
  String get factorBreakdown => 'Factor breakdown';

  @override
  String get factorRsi => 'RSI (14)';

  @override
  String get factorTrend => 'Trend (EMA/SMA)';

  @override
  String get factorMomentum => 'Momentum';

  @override
  String get factorVolatility => 'Stability & Risk';

  @override
  String get factorValuation => 'Valuation';

  @override
  String get factorBollinger => 'Price zone / Band';

  @override
  String get tradeSheetTitle => 'Simulate trade';

  @override
  String get buyTab => 'Buy';

  @override
  String get sellTab => 'Sell';

  @override
  String get sharesInputLabel => 'Number of shares';

  @override
  String get amountInputLabel => 'Amount in portfolio currency';

  @override
  String get useAmountMode => 'Amount';

  @override
  String get useSharesMode => 'Shares';

  @override
  String get estimatedFillPrice => 'Est. fill price';

  @override
  String get simulatedFee => 'Simulated fee';

  @override
  String get orderTotal => 'Order total';

  @override
  String get projectedWeight => 'Projected weight';

  @override
  String get concentrationWarning =>
      'Warning: Single stock exceeds 25% of total wealth.';

  @override
  String get errorInsufficientCash =>
      'Insufficient virtual cash for this order.';

  @override
  String get errorInsufficientShares =>
      'You do not hold enough shares to sell that quantity.';

  @override
  String get errorInvalidQuantity => 'Enter a valid quantity greater than 0.';

  @override
  String get confirmBuy => 'Confirm simulated buy';

  @override
  String get confirmSell => 'Confirm simulated sell';

  @override
  String get tradeExecuted => 'Simulated trade executed';

  @override
  String get undoAction => 'Undo';

  @override
  String get tradeHistoryTitle => 'Trade ledger';

  @override
  String get noTradesYet => 'No simulated trades executed yet.';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get csvCopied => 'Trade ledger copied as CSV';

  @override
  String get settingsTitle => 'Settings & Free APIs';

  @override
  String get adjustWealthTitle => 'Adjust or reset fictional wealth';

  @override
  String get topUpCashCta => 'Add +25,000';

  @override
  String get resetWealthCta => 'Reset wealth';

  @override
  String get feeToggleTitle => 'Realistic brokerage & FX fees';

  @override
  String get feeToggleSubtitle =>
      '0.10–0.15% commission (min. 29 kr. / \$2) + 0.25% FX + UK/FR duty';

  @override
  String get freeApisTitle => 'Free Live Quote APIs';

  @override
  String get freeApisSubtitle =>
      'Yahoo Finance, Stooq, and ECB FX work out of the box with zero key. Optionally add your own free Finnhub or Twelve Data key.';

  @override
  String get finnhubKeyLabel => 'Finnhub free API key (60 calls/min)';

  @override
  String get twelveDataKeyLabel => 'Twelve Data free API key (800 calls/day)';

  @override
  String get saveApiKeys => 'Save API keys locally';

  @override
  String get apiKeysSaved => 'API keys saved locally on device';

  @override
  String get languageLabel => 'Language';

  @override
  String get themeLabel => 'Dark theme';

  @override
  String get priceChartTitle => '90-day price history';

  @override
  String get currentWeightLabel => 'Now';

  @override
  String get applyPlanAction => 'Trade';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get saveAction => 'Save';

  @override
  String get newCapitalPrompt => 'New fictional starting wealth';

  @override
  String get factorMacro => 'Macro regime (FRED)';

  @override
  String get factorNews => 'News sentiment (RSS)';

  @override
  String get macroCardTitle => 'Macro compass (Free FRED data)';

  @override
  String get macroRegimeRiskOn => 'Risk-On (Calm market)';

  @override
  String get macroRegimeNeutral => 'Neutral macro';

  @override
  String get macroRegimeElevatedFear => 'Elevated fear (Defensive sizing)';

  @override
  String get newsSectionTitle => 'Latest news & sentiment';

  @override
  String get sourcesUsedLabel => 'Data sources in score';

  @override
  String get executeFullPlanCta => 'Execute full wealth plan';

  @override
  String get planExecutedNotice => 'Wealth optimization plan executed';

  @override
  String get projectedHorizonWealth => 'Est. wealth over horizon';

  @override
  String get filterNordic => 'Nordic';

  @override
  String get filterEurope => 'Europe';

  @override
  String get filterAsia => 'Asia';

  @override
  String get profileSectionTitle => 'Investment profile';

  @override
  String get profilePickerSubtitle =>
      'Pick your investing approach — or let our on-device Local AI engine adapt strategy and risk automatically.';

  @override
  String get profileLocalAiTitle => 'Local AI Autopilot';

  @override
  String get profileLocalAiDesc =>
      '100% on-device AI engine dynamically adapts risk, cash reserve, and trades to live market conditions.';

  @override
  String get profileConservativeTitle => 'Conservative';

  @override
  String get profileConservativeDesc =>
      'Low volatility, 20% cash buffer, and focus on steady dividend & value names.';

  @override
  String get profileBalancedTitle => 'Balanced';

  @override
  String get profileBalancedDesc =>
      'Steady wealth compounding with a 10% cash reserve and broad diversification.';

  @override
  String get profileGrowthTitle => 'Growth & Momentum';

  @override
  String get profileGrowthDesc =>
      'Higher upside focus tilting toward strong trend and revenue growth leaders.';

  @override
  String get profileSwingTitle => 'Active Swing';

  @override
  String get profileSwingDesc =>
      'Short-term focus on RSI bounces, EMA crossovers, and live news catalysts.';

  @override
  String get localAiCardTitle => 'Local AI Engine (On-device)';

  @override
  String get localAiPostureDefensive => 'Defensive shield mode';

  @override
  String get localAiPostureBalanced => 'Balanced compounder mode';

  @override
  String get localAiPostureGrowth => 'Opportunistic growth mode';

  @override
  String get localAiRunCta => 'Let Local AI optimize my wealth';

  @override
  String get cashBufferLabel => 'Cash buffer';

  @override
  String get maxPositionLabel => 'Max per stock';

  @override
  String get breadthLabel => 'Market breadth';

  @override
  String get adviceRadarTitle => 'Today\'s strategy signals';

  @override
  String get adviceCountBuy => 'Buy';

  @override
  String get adviceCountHold => 'Hold';

  @override
  String get adviceCountSell => 'Sell';

  @override
  String get adviceEmptyFilter => 'No stocks in this category right now.';

  @override
  String get filterWatchlist => 'Watchlist';

  @override
  String get alphaVsMarketLabel => 'vs. S&P 500';

  @override
  String get guardrailsTitle => 'Auto Stop-Loss & Take-Profit';

  @override
  String get guardrailsOff => 'Off';

  @override
  String get guardrailsBalanced => '-8% / +18%';

  @override
  String get guardrailsWide => '-12% / +25%';

  @override
  String get guardrailsActiveLabel => 'Guardrails active';

  @override
  String get portfolioTrendingUp => 'Trending up';

  @override
  String get portfolioTrendingDown => 'Trending down';

  @override
  String get portfolioTrendingFlat => 'Flat';

  @override
  String get todayChangeLabel => 'Today';

  @override
  String get startBaselineLabel => 'Start';

  @override
  String get whyDecisionTitle => 'Why this signal?';

  @override
  String get decisionDriversLabel => 'Key drivers';

  @override
  String get decisionWatchoutLabel => 'Watch out for';

  @override
  String get strategyNextActionsTitle => 'What this mode will do next';

  @override
  String get strategyRecentActionsTitle => 'What has already been done';

  @override
  String get strategyNothingPlanned =>
      'Your portfolio is aligned — no new trades planned right now.';

  @override
  String get strategyNoHistoryYet =>
      'No executed trades yet. Use the button above or tap any stock.';

  @override
  String get strategyRunCta => 'Execute planned trades';

  @override
  String get strategySwitchModeCta => 'Switch mode';

  @override
  String get aiBrainScreenTitle => 'AI Investor & Reasoning';

  @override
  String get aiBrainOpenCta => 'View reasoning & rules';

  @override
  String get aiStatusRunning => 'Auto-pilot RUNNING';

  @override
  String get aiStatusPaused => 'Paused (manual approval)';

  @override
  String get aiToggleAutoTitle => 'Auto paper-trading on live refresh';

  @override
  String get aiToggleAutoOnDesc =>
      'Runs every 60s and automatically executes planned buys/sells using the exact rules below.';

  @override
  String get aiToggleAutoOffDesc =>
      'Analyzes live every 60s, but NEVER trades until you tap the execute button.';

  @override
  String get aiWhatIsEngineTitle => 'What is our local AI engine?';

  @override
  String get aiWhatIsEngineBody =>
      'Stokko runs a 100% on-device, deterministic decision engine on your phone (not a cloud LLM like ChatGPT). It evaluates live market breadth, VIX fear, trend (SMA20/50), RSI, momentum, fundamentals, and news — completely free, private, and transparent.';

  @override
  String get aiRulesTitle => 'Exact rules for buying, selling & pausing';

  @override
  String get aiRuleBuyTitle => 'When it buys';

  @override
  String get aiRuleSellTitle => 'When it sells / trims';

  @override
  String get aiRulePauseTitle => 'When it pauses / holds';

  @override
  String get aiReasoningLogTitle => 'Live reasoning log (recent steps)';

  @override
  String get marketOpenLabel => 'Open';

  @override
  String get marketClosedLabel => 'Closed';

  @override
  String get marketOpenFullLabel => 'Market open · Live quotes';

  @override
  String get marketClosedFullLabel => 'Market closed · Last close';

  @override
  String get filterOpenMarkets => 'Open now';

  @override
  String get aiTradeBadgeLabel => 'AI trade';

  @override
  String get aiPickFavoritesCta => 'Let AI star top picks';

  @override
  String get aiPickedFavoritesNotice => 'AI added top picks to your watchlist';

  @override
  String get aiLearningTitle => 'Self-Learning AI Loop (On-device)';

  @override
  String get aiLearningEmpty =>
      'Waiting for first closed trade (sell). Once a position closes, the engine learns locally from net P&L after fees.';

  @override
  String get aiLearningTradesLabel => 'Trades learned';

  @override
  String get aiLearningWinRateLabel => 'Win rate';

  @override
  String get aiLearningThresholdLabel => 'Buy-bar adjustment';

  @override
  String get aiLearningResetCta => 'Reset learning';

  @override
  String get profileDayTradingTitle => 'Day Trading';

  @override
  String get profileDayTradingDesc =>
      'Open markets only · Auto -2% Stop-Loss / +4% Take-Profit (1:2) · -3% daily loss limit.';

  @override
  String get dayTradingRulesNote =>
      'Day Trading guardrails: Open exchanges only, max 12% per stock, auto -2% SL / +4% TP (1:2 R:R), and auto-halt at -3% daily loss.';

  @override
  String get newsLlmTitle => 'On-Device News AI (MediaPipe)';

  @override
  String get newsLlmDesc =>
      'Optional compact language model (Qwen2.5-0.5B · ~521 MB) running 100% offline on your phone to read and interpret financial news nuance. Works fine without it too.';

  @override
  String get newsLlmStatusReady => 'Ready on device';

  @override
  String get newsLlmStatusOptional => 'Optional download';

  @override
  String get newsLlmStatusUnsupported => 'Android device only';

  @override
  String get newsLlmDownloadCta => 'Download MediaPipe model (~521 MB)';

  @override
  String get newsLlmDeleteCta => 'Delete model';

  @override
  String get newsLlmInsightTitle => 'MediaPipe News Interpretation';

  @override
  String get newsLlmAnalyzeNowCta => 'Analyze news now';

  @override
  String get newsLlmAnalyzingNow => 'Analyzing news...';

  @override
  String get newsLlmResultsTitle => 'Systematic News Interpretation';

  @override
  String get newsLlmResultsEmpty =>
      'No news analyzed yet. Tap \'Analyze news now\' or open any stock to view theme grouping and conclusion.';

  @override
  String get newsLlmDriversLabel => 'Key drivers';

  @override
  String get newsLlmGroupedByThemeLabel => 'Grouped by theme';

  @override
  String get newsStanceBullish => 'Bullish';

  @override
  String get newsStanceNeutral => 'Neutral';

  @override
  String get newsStanceBearish => 'Bearish';

  @override
  String get newsCatEarnings => 'Earnings & Guidance';

  @override
  String get newsCatAnalyst => 'Analysts & Targets';

  @override
  String get newsCatProduct => 'Product & Deals';

  @override
  String get newsCatMacro => 'Macro & Rates';

  @override
  String get newsCatRisk => 'Risk & Regulation';

  @override
  String get newsCatGeneral => 'General News';

  @override
  String get enginePopupOpenLabel => 'Engine';

  @override
  String get enginePopupTitle => 'What the engine is doing now';

  @override
  String get enginePopupNowLabel => 'Live status';

  @override
  String get enginePopupConsideringTitle => 'Considering now';

  @override
  String get enginePopupConsideringEmpty =>
      'No trades needed right now — waiting for stronger signals or available cash buffer.';

  @override
  String get enginePopupTimelineTitle => 'Live engine timeline';

  @override
  String get enginePopupTimelineEmpty =>
      'Tap \'Refresh quotes\' or \'Analyze news now\' to watch the engine step by step.';
}
