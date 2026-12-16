// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class AppLocalizationsDa extends AppLocalizations {
  AppLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get appTitle => 'Stokko';

  @override
  String get appTagline =>
      'Live aktiekurser, vurderingsmotor og risikofri papirhandel';

  @override
  String get navPortfolio => 'Formue';

  @override
  String get navMarket => 'Marked';

  @override
  String get navSignals => 'Signaler';

  @override
  String get navTrades => 'Handler';

  @override
  String get onboardingTitle => 'Sæt din fiktive formue';

  @override
  String get onboardingSubtitle =>
      'Træn strategier med live kurser og få kvantitative købs- og salgssignaler ud fra dit tidsperspektiv — helt uden risiko.';

  @override
  String get onboardingCapitalLabel => 'Fiktiv startformue';

  @override
  String get onboardingCurrencyLabel => 'Porteføljevaluta';

  @override
  String get onboardingHorizonLabel => 'Vælg tidsperspektiv';

  @override
  String get onboardingStartCta => 'Start papirhandel';

  @override
  String get disclaimerShort =>
      'Kun uddannelse og papirhandel. Signaler er matematiske strategiskorer — ikke licenseret investeringsrådgivning.';

  @override
  String get disclaimerFull =>
      'Stokko er en risikofri aktiesimulator og kvantitativ beslutningsstøtte. Alle købs- og salgssignaler beregnes deterministisk ud fra tekniske indikatorer og nøgletal for dit valgte tidsperspektiv. Ingen rigtige penge handles, historisk afkast er ingen garanti for fremtidigt afkast, og appen udgør ikke licenseret finansiel rådgivning (MiFID II / SEC).';

  @override
  String get horizonShort => 'Kort sigt';

  @override
  String get horizonShortSub => '1–4 uger · Swing & RSI';

  @override
  String get horizonMedium => 'Mellem sigt';

  @override
  String get horizonMediumSub => '3–12 mdr · Trend & Momentum';

  @override
  String get horizonLong => 'Lang sigt';

  @override
  String get horizonLongSub => '1–5+ år · Værdi & Stabilitet';

  @override
  String get stanceStrongBuy => 'Stærkt køb';

  @override
  String get stanceBuy => 'Købssignal';

  @override
  String get stanceHold => 'Hold / Afvent';

  @override
  String get stanceTrim => 'Reducer';

  @override
  String get stanceSell => 'Salgssignal';

  @override
  String get riskLow => 'Lav risiko';

  @override
  String get riskMedium => 'Middel risiko';

  @override
  String get riskHigh => 'Høj risiko';

  @override
  String get totalWealth => 'Samlet formue';

  @override
  String get availableCash => 'Kontanter';

  @override
  String get investedValue => 'Investeret';

  @override
  String get totalReturn => 'Samlet afkast';

  @override
  String get realizedPnl => 'Realiseret';

  @override
  String get refreshQuotes => 'Opdater live kurser';

  @override
  String get refreshing => 'Opdaterer…';

  @override
  String get liveDataUpdated => 'Live kurser opdateret';

  @override
  String get offlineFallbackNotice =>
      'Viser offline snapshot (tjek netværk for live kurser)';

  @override
  String get freshnessLive => 'Live';

  @override
  String get freshnessDelayed => '15m forsinket';

  @override
  String get freshnessEod => 'Dagskurs';

  @override
  String get freshnessOffline => 'Offline snapshot';

  @override
  String get wealthOptimizerTitle => 'Formue-optimering';

  @override
  String get wealthOptimizerSubtitle =>
      'Foreslåede simulerede handler for at maksimere risikojusteret formue';

  @override
  String get wealthOptimizerEmpty =>
      'Din portefølje er i balance med dit nuværende tidsperspektiv.';

  @override
  String get simulateBuy => 'Simuler køb';

  @override
  String get simulateSell => 'Simuler salg';

  @override
  String get myHoldings => 'Mine positioner';

  @override
  String get noHoldingsTitle => 'Ingen aktier i porteføljen endnu';

  @override
  String get noHoldingsBody =>
      'Udforsk live kurser eller følg et forslag fra vurderingsmotoren for at lave din første simulerede handel.';

  @override
  String get exploreMarketCta => 'Udforsk markedet';

  @override
  String get sharesUnit => 'stk.';

  @override
  String get avgCostLabel => 'GAK';

  @override
  String get searchHint => 'Søg ticker eller selskab (fx NOVO-B.CO, NVDA)';

  @override
  String get lookupCustomTicker => 'Hent live ticker';

  @override
  String get tickerNotFound => 'Kunne ikke finde kurs for tickeren';

  @override
  String get filterAll => 'Alle';

  @override
  String get filterDanish => 'Danske C25';

  @override
  String get filterUsTech => 'US Tech';

  @override
  String get filterEtf => 'ETF';

  @override
  String get filterBuySignals => 'Købssignaler';

  @override
  String get signalEngineTitle => 'Vurderingsmotor';

  @override
  String get signalEngineSubtitle =>
      'Skift tidsperspektiv for at genberegne alle købs- og salgssignaler';

  @override
  String get scoreLabel => 'Score';

  @override
  String get confidenceLabel => 'Tillid';

  @override
  String get targetWeightLabel => 'Målvægt';

  @override
  String get expectedReturnLabel => 'Est. afkast';

  @override
  String get factorBreakdown => 'Faktor-nedbrydning';

  @override
  String get factorRsi => 'RSI (14)';

  @override
  String get factorTrend => 'Trend (EMA/SMA)';

  @override
  String get factorMomentum => 'Momentum';

  @override
  String get factorVolatility => 'Stabilitet & Risiko';

  @override
  String get factorValuation => 'Værdiansættelse';

  @override
  String get factorBollinger => 'Priszone / Band';

  @override
  String get tradeSheetTitle => 'Simuler handel';

  @override
  String get buyTab => 'Køb';

  @override
  String get sellTab => 'Sælg';

  @override
  String get sharesInputLabel => 'Antal aktier (stk.)';

  @override
  String get amountInputLabel => 'Beløb i porteføljevaluta';

  @override
  String get useAmountMode => 'Beløb';

  @override
  String get useSharesMode => 'Antal';

  @override
  String get estimatedFillPrice => 'Est. handelskurs';

  @override
  String get simulatedFee => 'Simuleret kurtage';

  @override
  String get orderTotal => 'Samlet beløb';

  @override
  String get projectedWeight => 'Ny porteføljevægt';

  @override
  String get concentrationWarning =>
      'Advarsel: Enkeltaktie overstiger 25% af formuen.';

  @override
  String get errorInsufficientCash => 'Ikke nok kontanter til denne handel.';

  @override
  String get errorInsufficientShares =>
      'Du ejer ikke nok aktier til at sælge dette antal.';

  @override
  String get errorInvalidQuantity => 'Indtast et gyldigt antal over 0.';

  @override
  String get confirmBuy => 'Bekræft simuleret køb';

  @override
  String get confirmSell => 'Bekræft simuleret salg';

  @override
  String get tradeExecuted => 'Simuleret handel gennemført';

  @override
  String get undoAction => 'Fortryd';

  @override
  String get tradeHistoryTitle => 'Handelslog';

  @override
  String get noTradesYet => 'Ingen gennemførte handler endnu.';

  @override
  String get exportCsv => 'Eksportér CSV';

  @override
  String get csvCopied => 'Handelslog kopieret som CSV';

  @override
  String get settingsTitle => 'Indstillinger & Gratis API\'er';

  @override
  String get adjustWealthTitle => 'Juster eller nulstil fiktiv formue';

  @override
  String get topUpCashCta => 'Tilføj +25.000';

  @override
  String get resetWealthCta => 'Nulstil formue';

  @override
  String get feeToggleTitle => 'Realistisk kurtage & valutagebyr';

  @override
  String get feeToggleSubtitle =>
      '0,10–0,15% kurtage (min. 29 kr.) + 0,25% valuta + UK/FR børsskat';

  @override
  String get freeApisTitle => 'Gratis Live Kurs-API\'er';

  @override
  String get freeApisSubtitle =>
      'Yahoo Finance, Stooq og ECB-valuta virker automatisk uden nøgle. Tilføj evt. din egen gratis Finnhub- eller Twelve Data-nøgle.';

  @override
  String get finnhubKeyLabel => 'Finnhub gratis API-nøgle (60 kald/min)';

  @override
  String get twelveDataKeyLabel =>
      'Twelve Data gratis API-nøgle (800 kald/dag)';

  @override
  String get saveApiKeys => 'Gem API-nøgler lokalt';

  @override
  String get apiKeysSaved => 'API-nøgler gemt lokalt på enheden';

  @override
  String get languageLabel => 'Sprog';

  @override
  String get themeLabel => 'Mørkt tema';

  @override
  String get priceChartTitle => '90-dages kursudvikling';

  @override
  String get currentWeightLabel => 'Nu';

  @override
  String get applyPlanAction => 'Handl';

  @override
  String get cancelAction => 'Annuller';

  @override
  String get saveAction => 'Gem';

  @override
  String get newCapitalPrompt => 'Ny fiktiv startformue';

  @override
  String get factorMacro => 'Makroregime (FRED)';

  @override
  String get factorNews => 'Nyhedssentiment (Multi-kilde)';

  @override
  String get macroCardTitle => 'Makro-kompas (Gratis FRED-data)';

  @override
  String get macroRegimeRiskOn => 'Risk-On (Roligt marked)';

  @override
  String get macroRegimeNeutral => 'Neutral makro';

  @override
  String get macroRegimeElevatedFear => 'Høj uro (Forsigtig vægtning)';

  @override
  String get newsSectionTitle => 'Multi-kilde nyheder & analyse';

  @override
  String get sourcesUsedLabel => 'Datakilder i vurderingen';

  @override
  String get executeFullPlanCta => 'Udfør hele optimeringsplanen';

  @override
  String get planExecutedNotice => 'Optimeringsplan gennemført';

  @override
  String get projectedHorizonWealth => 'Est. formue på valgt sigt';

  @override
  String get filterNordic => 'Norden';

  @override
  String get filterEurope => 'Europa';

  @override
  String get filterAsia => 'Asien';

  @override
  String get profileSectionTitle => 'Investeringsprofil';

  @override
  String get profilePickerSubtitle =>
      'Vælg din investeringstilgang — eller lad vores lokale AI-motor tilpasse strategien automatisk på din enhed.';

  @override
  String get profileLocalAiTitle => 'Lokal AI Autopilot';

  @override
  String get profileLocalAiDesc =>
      '100% lokal AI-motor tilpasser risiko, kontantbuffer og handler automatisk efter markedet.';

  @override
  String get profileConservativeTitle => 'Forsigtig';

  @override
  String get profileConservativeDesc =>
      'Lav risiko, 20% kontantbuffer og fokus på stabile selskaber og udbytte.';

  @override
  String get profileBalancedTitle => 'Balanceret';

  @override
  String get profileBalancedDesc =>
      'Stabil formueopbygning med 10% kontantbuffer og bred spredning.';

  @override
  String get profileGrowthTitle => 'Vækst & Momentum';

  @override
  String get profileGrowthDesc =>
      'Højere afkastpotentiale med fokus på stærk trend og omsætningsvækst.';

  @override
  String get profileSwingTitle => 'Aktiv Swing';

  @override
  String get profileSwingDesc =>
      'Kort sigt med fokus på RSI-udsving, EMA-kryds og nyhedskatalysatorer.';

  @override
  String get localAiCardTitle => 'Lokal AI-motor (On-device)';

  @override
  String get localAiPostureDefensive => 'Defensiv skjold-tilstand';

  @override
  String get localAiPostureBalanced => 'Balanceret vækst-tilstand';

  @override
  String get localAiPostureGrowth => 'Offensiv muligheds-tilstand';

  @override
  String get localAiRunCta => 'Lad Lokal AI optimere min formue';

  @override
  String get cashBufferLabel => 'Kontantbuffer';

  @override
  String get maxPositionLabel => 'Maks. pr. aktie';

  @override
  String get breadthLabel => 'Markedsbredde';

  @override
  String get adviceRadarTitle => 'Dagens strategiråd';

  @override
  String get adviceCountBuy => 'Køb';

  @override
  String get adviceCountHold => 'Hold';

  @override
  String get adviceCountSell => 'Sælg';

  @override
  String get adviceEmptyFilter => 'Ingen aktier i denne kategori lige nu.';

  @override
  String get filterWatchlist => 'Favoritter';

  @override
  String get alphaVsMarketLabel => 'vs. S&P 500';

  @override
  String get guardrailsTitle => 'Auto Stop-Loss & Take-Profit';

  @override
  String get guardrailsOff => 'Fra';

  @override
  String get guardrailsBalanced => '-8% / +18%';

  @override
  String get guardrailsWide => '-12% / +25%';

  @override
  String get guardrailsActiveLabel => 'Beskyttelse aktiv';

  @override
  String get portfolioTrendingUp => 'På vej op';

  @override
  String get portfolioTrendingDown => 'På vej ned';

  @override
  String get portfolioTrendingFlat => 'Stabil';

  @override
  String get todayChangeLabel => 'I dag';

  @override
  String get startBaselineLabel => 'Start';

  @override
  String get whyDecisionTitle => 'Hvorfor denne vurdering?';

  @override
  String get decisionDriversLabel => 'Det trækker op';

  @override
  String get decisionWatchoutLabel => 'Vær opmærksom på';

  @override
  String get strategyNextActionsTitle => 'Hvad strategien vil gøre næste gang';

  @override
  String get strategyRecentActionsTitle => 'Hvad der allerede er udført';

  @override
  String get strategyNothingPlanned =>
      'Porteføljen er i balance — ingen nye handler planlagt lige nu.';

  @override
  String get strategyNoHistoryYet =>
      'Ingen udførte handler endnu. Brug knappen ovenfor eller tryk på en aktie.';

  @override
  String get strategyRunCta => 'Udfør planlagte handler';

  @override
  String get strategySwitchModeCta => 'Skift profil';

  @override
  String get aiBrainScreenTitle => 'AI Investor & Ræsonnement';

  @override
  String get aiBrainOpenCta => 'Se ræsonnement & regler';

  @override
  String get aiStatusRunning => 'Auto-pilot KØRER';

  @override
  String get aiStatusPaused => 'På pause (manuel godkendelse)';

  @override
  String get aiToggleAutoTitle => 'Automatisk papirhandel ved live-opdatering';

  @override
  String get aiToggleAutoOnDesc =>
      'Kører hvert 60. sek. og udfører planlagte køb/salg automatisk efter reglerne nedenfor.';

  @override
  String get aiToggleAutoOffDesc =>
      'Analyserer live hvert 60. sek., men handler IKKE før du selv trykker på knappen.';

  @override
  String get aiWhatIsEngineTitle => 'Hvad er vores lokale AI-motor?';

  @override
  String get aiWhatIsEngineBody =>
      'Stokko bruger en 100 % lokal, deterministisk beslutningsmotor på din telefon (ikke en sky-LLM som ChatGPT). Den måler live markedsbredde, VIX-uro, trend (SMA20/50), RSI, momentum, nøgletal og nyheder — helt gratis, privat og uden gætterier.';

  @override
  String get aiRulesTitle => 'Eksakte regler for køb, salg & pause';

  @override
  String get aiRuleBuyTitle => 'Hvornår den køber';

  @override
  String get aiRuleSellTitle => 'Hvornår den sælger / reducerer';

  @override
  String get aiRulePauseTitle => 'Hvornår den holder pause';

  @override
  String get aiReasoningLogTitle => 'Live tænkelog (seneste skridt)';

  @override
  String get marketOpenLabel => 'Åben';

  @override
  String get marketClosedLabel => 'Lukket';

  @override
  String get marketOpenFullLabel => 'Børs åben · Live kurser';

  @override
  String get marketClosedFullLabel => 'Børs lukket · Seneste lukkekurs';

  @override
  String get filterOpenMarkets => 'Åbne nu';

  @override
  String get aiTradeBadgeLabel => 'AI-handel';

  @override
  String get aiPickFavoritesCta => 'Lad AI markere top-favoritter';

  @override
  String get aiPickedFavoritesNotice =>
      'AI tilføjede top-favoritter til din liste';

  @override
  String get aiLearningTitle => 'Selvlærende AI-loop (On-device)';

  @override
  String get aiLearningEmpty =>
      'Afventer første lukkede handel (salg). Når en handel afsluttes, lærer motoren lokalt af nettoafkastet efter gebyrer.';

  @override
  String get aiLearningTradesLabel => 'Lærte handler';

  @override
  String get aiLearningWinRateLabel => 'Træfsikkerhed';

  @override
  String get aiLearningThresholdLabel => 'Købskrav-korrektion';

  @override
  String get aiLearningResetCta => 'Nulstil læring';

  @override
  String get profileDayTradingTitle => 'Day Trading';

  @override
  String get profileDayTradingDesc =>
      'Kun åbne børser · Auto -2% Stop-Loss / +4% Take-Profit (1:2) · Dagligt tabsstop på -3%.';

  @override
  String get dayTradingRulesNote =>
      'Day Trading-beskyttelse: Kun åbne markeder, maks. 12% pr. aktie, auto -2% SL / +4% TP (1:2) og automatisk pause ved -3% dagstab.';

  @override
  String get newsLlmTitle => 'Lokal Nyheds-AI (MediaPipe)';

  @override
  String get newsLlmDesc =>
      'Valgfri lille sprogmodel (Qwen2.5-0.5B · ~521 MB) der kører 100% lokalt på din telefon for at forstå og tolke finansnyheder. Appen virker også helt uden.';

  @override
  String get newsLlmStatusReady => 'Klar på enhed';

  @override
  String get newsLlmStatusOptional => 'Valgfri download';

  @override
  String get newsLlmStatusUnsupported => 'Kun Android-enhed';

  @override
  String get newsLlmDownloadCta => 'Hent MediaPipe-model (~521 MB)';

  @override
  String get newsLlmDeleteCta => 'Slet model';

  @override
  String get newsLlmInsightTitle => 'MediaPipe Nyheds-tolkning';

  @override
  String get newsLlmAnalyzeNowCta => 'Analyser nyheder nu';

  @override
  String get newsLlmAnalyzingNow => 'Analyserer nyheder...';

  @override
  String get newsLlmResultsTitle => 'Systematisk nyhedstolkning';

  @override
  String get newsLlmResultsEmpty =>
      'Ingen nyheder analyseret endnu. Tryk \'Analyser nyheder nu\' eller åbn en aktie for at se gruppering og konklusion.';

  @override
  String get newsLlmDriversLabel => 'Vigtigste drivere';

  @override
  String get newsLlmGroupedByThemeLabel => 'Grupperet efter tema';

  @override
  String get newsStanceBullish => 'Positiv';

  @override
  String get newsStanceNeutral => 'Neutral';

  @override
  String get newsStanceBearish => 'Negativ';

  @override
  String get newsCatEarnings => 'Regnskab & Guidance';

  @override
  String get newsCatAnalyst => 'Analytikere & Kursmål';

  @override
  String get newsCatProduct => 'Produkt & Kontrakter';

  @override
  String get newsCatMacro => 'Makro & Renter';

  @override
  String get newsCatRisk => 'Risiko & Regulering';

  @override
  String get newsCatGeneral => 'Øvrige nyheder';

  @override
  String get enginePopupOpenLabel => 'Motor';

  @override
  String get enginePopupTitle => 'Hvad motoren laver lige nu';

  @override
  String get enginePopupNowLabel => 'Aktiv status';

  @override
  String get enginePopupConsideringTitle => 'Overvejer nu';

  @override
  String get enginePopupConsideringEmpty =>
      'Ingen handler nødvendige lige nu — afventer stærkere signal eller ledig kontantbuffer.';

  @override
  String get enginePopupTimelineTitle => 'Live motor-tidslinje';

  @override
  String get enginePopupTimelineEmpty =>
      'Tryk \'Opdater kurser\' eller \'Analyser nyheder nu\' for at følge motoren trin for trin.';

  @override
  String get homeTuneAiCta => 'Tilpas AI';

  @override
  String get homeWealthTitle => 'Din samlede formue';

  @override
  String get homeFreeCashLabel => 'Fri på kontoen';

  @override
  String get homeInStocksLabel => 'I aktier';

  @override
  String get aiAssistantTitle => 'Din AI-assistent';

  @override
  String get aiAutopilotOnShort => 'Autopilot til';

  @override
  String get aiAutopilotPausedShort => 'Spørg først';

  @override
  String get aiStateWorkingTitle => 'Opdaterer kurser og tjekker markedet nu';

  @override
  String get aiStatePausedIdeasTitle => 'Venter på dig — forslag ligger klar';

  @override
  String get aiStatePausedIdeasBody =>
      'Autopilot er slået fra, så AI\'en handler ikke selv. Gennemfør forslagene med ét tryk, eller tænd Autopilot.';

  @override
  String get aiStateAutopilotIdeasTitle =>
      'Autopilot er aktiv og har fundet muligheder';

  @override
  String get aiStateAutopilotIdeasBody =>
      'Handler automatisk ved næste live-opdatering (hvert 60. sek.) — eller tryk nedenfor for at udføre nu.';

  @override
  String get aiStateDailyLossTitle => 'Sat på sikkerhedspause for i dag';

  @override
  String get aiStateDailyLossBody =>
      'Dagens udsving nåede grænsen på -3%, så AI\'en beskytter din formue resten af dagen.';

  @override
  String get aiStateMarketsClosedTitle => 'Børserne holder lukket lige nu';

  @override
  String get aiStateMarketsClosedBody =>
      'Du har valgt kun at handle på åbne børser. AI\'en står klar, så snart børsen åbner igen.';

  @override
  String get aiStateCashBufferTitle =>
      'Ingen nye køb — kontantbufferen beskytter resten';

  @override
  String get aiStateCashBufferBody =>
      'AI\'en gemmer din valgte kontantreserve på kontoen. Skru ned for kontantbufferen, hvis den skal investere mere.';

  @override
  String get aiStateWaitingSignalTitle => 'Ingen aktier er stærke nok lige nu';

  @override
  String get aiStateWaitingSignalBody =>
      'AI\'en venter tålmodigt på bedre muligheder. Skru op for risiko eller tempo, hvis den skal handle tidligere.';

  @override
  String get aiStateFeeHoldTitle =>
      'Venter — kurtage ville æde for meget af gevinsten';

  @override
  String get aiStateFeeHoldBody =>
      'De mulige handler er for små i forhold til gebyret, så AI\'en undgår unødige småhandler.';

  @override
  String get aiStateBalancedTitle =>
      'Alt er i ro — du ejer allerede top-valgene';

  @override
  String get aiStateBalancedBody =>
      'Din formue passer til din risikoprofil, og AI\'en holder løbende øje med markedet for dig.';

  @override
  String get aiClosedExchangesNote =>
      'Børserne er lukket lige nu (aften/weekend), så kurserne står stille på seneste lukkekurs.';

  @override
  String get aiClosestCandidateHint => 'Tættest på kravet';

  @override
  String get riskDialTitle => 'Risikovillighed';

  @override
  String get riskLevel1Label => 'Meget forsigtig';

  @override
  String get riskLevel2Label => 'Forsigtig';

  @override
  String get riskLevel3Label => 'Balanceret';

  @override
  String get riskLevel4Label => 'Modig';

  @override
  String get riskLevel5Label => 'Offensiv';

  @override
  String get riskLevel1Desc =>
      'Ekstra stor kontantreserve og fokus på rolige, stabile selskaber.';

  @override
  String get riskLevel2Desc =>
      'Mindre udsving og en god sikkerhedsreserve på kontoen.';

  @override
  String get riskLevel3Desc =>
      'Sund balance mellem stabilitet og langsigtet vækst.';

  @override
  String get riskLevel4Desc =>
      'Mere vægt på stærke vækstaktier med højere potentiale.';

  @override
  String get riskLevel5Desc =>
      'Fuld fokus på vækst og trends — tåler større udsving undervejs.';

  @override
  String get tempoDialTitle => 'Handels-tempo';

  @override
  String get tempoDialSubtitle =>
      'Skal AI\'en kun vælge de allerstærkeste aktier eller handle oftere?';

  @override
  String get tempoLevel1Label => 'Kun topscorere';

  @override
  String get tempoLevel2Label => 'Kræsen';

  @override
  String get tempoLevel3Label => 'Normal';

  @override
  String get tempoLevel4Label => 'Aktiv';

  @override
  String get tempoLevel5Label => 'Meget aktiv';

  @override
  String get tunerTitle => 'Tilpas din AI-assistent';

  @override
  String get tunerSubtitle =>
      'Skru op eller ned for risiko og spilleregler — du ser effekten med det samme.';

  @override
  String get tunerResetCta => 'Nulstil';

  @override
  String get tunerAutopilotSection => 'Hvordan skal AI\'en handle?';

  @override
  String get tunerAskFirstTitle => 'Spørg mig først';

  @override
  String get tunerAskFirstDesc => 'Finder forslag, men venter på dit tryk.';

  @override
  String get tunerAutoTitle => 'Autopilot til';

  @override
  String get tunerAutoDesc => 'Udfører automatisk hvert 60. sek.';

  @override
  String get tunerCashBufferTitle => 'Kontant-sikkerhed på kontoen';

  @override
  String get tunerCashBufferSubtitle =>
      'Andel af din formue der altid gemmes som kontant reserve.';

  @override
  String get tunerMaxStockTitle => 'Maks. i én enkelt aktie';

  @override
  String get tunerMaxStockSubtitle =>
      'Spreder risikoen så ét selskab aldrig fylder for meget.';

  @override
  String get tunerSafetyNetTitle => 'Automatisk sikkerhedsnet';

  @override
  String get tunerSafetyNetSubtitle =>
      'Sælg automatisk ved større fald eller når gevinstmålet rammes.';

  @override
  String get safetyNetAutoLabel => 'Auto';

  @override
  String get safetyNetOffLabel => 'Fra';

  @override
  String get safetyNetGentleLabel => 'Blid (-12% / +25%)';

  @override
  String get safetyNetStandardLabel => 'Standard (-8% / +18%)';

  @override
  String get safetyNetTightLabel => 'Stram (-4% / +10%)';

  @override
  String get tunerOpenMarketsTitle => 'Handl kun når børsen er åben';

  @override
  String get tunerOpenMarketsSubtitle =>
      'Springer nye køb over om aftenen og i weekenden.';

  @override
  String get tunerExpertModeTitle => 'Avanceret: Skift grundstrategi';

  @override
  String get tunerApplyWithIdeas => 'Gem indstillinger';

  @override
  String get tunerPreviewReadyLabel => 'forslag klar med disse valg';

  @override
  String get homeMoreControlsCta => 'Flere parametre';

  @override
  String get homeRunIdeasCta => 'Gennemfør AI-forslag nu';

  @override
  String get homeAdjustRulesCta => 'Skru på risiko & tempo';

  @override
  String get homeProposalsTitle => 'AI\'ens forslag lige nu';

  @override
  String get homeRecentActivityTitle => 'Seneste handlinger & aktivitet';

  @override
  String get homeSeeFullBrainCta => 'Se log & detaljer';

  @override
  String get homePopularIdeasTitle => 'Udforsk idéer i markedet';

  @override
  String get homeAvgBuyPriceLabel => 'Købt i snit for';

  @override
  String get aiBottomBarOpenLabel => 'AI-status';

  @override
  String get tradeBuyRequirementLabel => 'Købskrav';

  @override
  String get tradeSellThresholdLabel => 'Salgsgrænse';

  @override
  String get tradeAboveRequirementShort => 'over kravet';

  @override
  String get tradeBelowRequirementShort => 'under kravet';

  @override
  String get tradeMeetsRequirementShort => 'opfylder kravet';

  @override
  String get tradeBelowSellThresholdShort => 'under grænsen';

  @override
  String get tradeSafetyNetTriggeredShort => 'Sikkerhedsnet udløst';

  @override
  String get tradeRebalanceOrProfitShort => 'Gevinst / tilpasning';

  @override
  String get tradeManualOrderShort => 'Manuel handel';

  @override
  String get tradeExplainSheetTitle => 'Hvorfor denne handel?';

  @override
  String get tradeExplainTapHint => 'Tryk for visuel forklaring';

  @override
  String get tradeExplainFactorsTitle => 'Faktor-sliders (0–100)';

  @override
  String get tradeExplainOpenStockCta => 'Åbn aktie & kursgraf';

  @override
  String get tradeHorizonAtExecutionLabel => 'Tidsperspektiv ved handel';

  @override
  String get tradeWaitOpenMarketReason =>
      'Over kravet — afventer åben børs, målvægt eller fri kontantpulje';

  @override
  String get tradeHeldBackByLabel => 'Holdes under kravet af';

  @override
  String get tradeLiftedByLabel => 'Løftes over kravet af';

  @override
  String get profileOffensiveTitle => 'Offensiv Trader';

  @override
  String get profileOffensiveDesc =>
      '95% aktivt budget, købskrav 54 & aktiv rotation · Tvungent -6% Stop-Loss / +14% Take-Profit og maks. 20% pr. aktie.';

  @override
  String get offensiveRulesNote =>
      'Offensiv-beskyttelse: Tvungent -6% SL / +14% TP (>1:2), maks. 20% pr. aktie, blokering ved regnskabs-/nyhedsrisiko og -3,5% dagligt tabsstop.';

  @override
  String get safetyNetActiveGuardLabel => 'Aktiv (-6% / +14%)';

  @override
  String get homeActiveHuntChipLabel => 'Aktiv Jagt (-6% / +14%)';
}
