import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_da.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('da'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In da, this message translates to:
  /// **'Stokko'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In da, this message translates to:
  /// **'Live aktiekurser, vurderingsmotor og risikofri papirhandel'**
  String get appTagline;

  /// No description provided for @navPortfolio.
  ///
  /// In da, this message translates to:
  /// **'Formue'**
  String get navPortfolio;

  /// No description provided for @navMarket.
  ///
  /// In da, this message translates to:
  /// **'Marked'**
  String get navMarket;

  /// No description provided for @navSignals.
  ///
  /// In da, this message translates to:
  /// **'Signaler'**
  String get navSignals;

  /// No description provided for @navTrades.
  ///
  /// In da, this message translates to:
  /// **'Handler'**
  String get navTrades;

  /// No description provided for @onboardingTitle.
  ///
  /// In da, this message translates to:
  /// **'Sæt din fiktive formue'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Træn strategier med live kurser og få kvantitative købs- og salgssignaler ud fra dit tidsperspektiv — helt uden risiko.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingCapitalLabel.
  ///
  /// In da, this message translates to:
  /// **'Fiktiv startformue'**
  String get onboardingCapitalLabel;

  /// No description provided for @onboardingCurrencyLabel.
  ///
  /// In da, this message translates to:
  /// **'Porteføljevaluta'**
  String get onboardingCurrencyLabel;

  /// No description provided for @onboardingHorizonLabel.
  ///
  /// In da, this message translates to:
  /// **'Vælg tidsperspektiv'**
  String get onboardingHorizonLabel;

  /// No description provided for @onboardingStartCta.
  ///
  /// In da, this message translates to:
  /// **'Start papirhandel'**
  String get onboardingStartCta;

  /// No description provided for @disclaimerShort.
  ///
  /// In da, this message translates to:
  /// **'Kun uddannelse og papirhandel. Signaler er matematiske strategiskorer — ikke licenseret investeringsrådgivning.'**
  String get disclaimerShort;

  /// No description provided for @disclaimerFull.
  ///
  /// In da, this message translates to:
  /// **'Stokko er en risikofri aktiesimulator og kvantitativ beslutningsstøtte. Alle købs- og salgssignaler beregnes deterministisk ud fra tekniske indikatorer og nøgletal for dit valgte tidsperspektiv. Ingen rigtige penge handles, historisk afkast er ingen garanti for fremtidigt afkast, og appen udgør ikke licenseret finansiel rådgivning (MiFID II / SEC).'**
  String get disclaimerFull;

  /// No description provided for @horizonShort.
  ///
  /// In da, this message translates to:
  /// **'Kort sigt'**
  String get horizonShort;

  /// No description provided for @horizonShortSub.
  ///
  /// In da, this message translates to:
  /// **'1–4 uger · Swing & RSI'**
  String get horizonShortSub;

  /// No description provided for @horizonMedium.
  ///
  /// In da, this message translates to:
  /// **'Mellem sigt'**
  String get horizonMedium;

  /// No description provided for @horizonMediumSub.
  ///
  /// In da, this message translates to:
  /// **'3–12 mdr · Trend & Momentum'**
  String get horizonMediumSub;

  /// No description provided for @horizonLong.
  ///
  /// In da, this message translates to:
  /// **'Lang sigt'**
  String get horizonLong;

  /// No description provided for @horizonLongSub.
  ///
  /// In da, this message translates to:
  /// **'1–5+ år · Værdi & Stabilitet'**
  String get horizonLongSub;

  /// No description provided for @stanceStrongBuy.
  ///
  /// In da, this message translates to:
  /// **'Stærkt køb'**
  String get stanceStrongBuy;

  /// No description provided for @stanceBuy.
  ///
  /// In da, this message translates to:
  /// **'Købssignal'**
  String get stanceBuy;

  /// No description provided for @stanceHold.
  ///
  /// In da, this message translates to:
  /// **'Hold / Afvent'**
  String get stanceHold;

  /// No description provided for @stanceTrim.
  ///
  /// In da, this message translates to:
  /// **'Reducer'**
  String get stanceTrim;

  /// No description provided for @stanceSell.
  ///
  /// In da, this message translates to:
  /// **'Salgssignal'**
  String get stanceSell;

  /// No description provided for @riskLow.
  ///
  /// In da, this message translates to:
  /// **'Lav risiko'**
  String get riskLow;

  /// No description provided for @riskMedium.
  ///
  /// In da, this message translates to:
  /// **'Middel risiko'**
  String get riskMedium;

  /// No description provided for @riskHigh.
  ///
  /// In da, this message translates to:
  /// **'Høj risiko'**
  String get riskHigh;

  /// No description provided for @totalWealth.
  ///
  /// In da, this message translates to:
  /// **'Samlet formue'**
  String get totalWealth;

  /// No description provided for @availableCash.
  ///
  /// In da, this message translates to:
  /// **'Kontanter'**
  String get availableCash;

  /// No description provided for @investedValue.
  ///
  /// In da, this message translates to:
  /// **'Investeret'**
  String get investedValue;

  /// No description provided for @totalReturn.
  ///
  /// In da, this message translates to:
  /// **'Samlet afkast'**
  String get totalReturn;

  /// No description provided for @realizedPnl.
  ///
  /// In da, this message translates to:
  /// **'Realiseret'**
  String get realizedPnl;

  /// No description provided for @refreshQuotes.
  ///
  /// In da, this message translates to:
  /// **'Opdater live kurser'**
  String get refreshQuotes;

  /// No description provided for @refreshing.
  ///
  /// In da, this message translates to:
  /// **'Opdaterer…'**
  String get refreshing;

  /// No description provided for @liveDataUpdated.
  ///
  /// In da, this message translates to:
  /// **'Live kurser opdateret'**
  String get liveDataUpdated;

  /// No description provided for @offlineFallbackNotice.
  ///
  /// In da, this message translates to:
  /// **'Viser offline snapshot (tjek netværk for live kurser)'**
  String get offlineFallbackNotice;

  /// No description provided for @freshnessLive.
  ///
  /// In da, this message translates to:
  /// **'Live'**
  String get freshnessLive;

  /// No description provided for @freshnessDelayed.
  ///
  /// In da, this message translates to:
  /// **'15m forsinket'**
  String get freshnessDelayed;

  /// No description provided for @freshnessEod.
  ///
  /// In da, this message translates to:
  /// **'Dagskurs'**
  String get freshnessEod;

  /// No description provided for @freshnessOffline.
  ///
  /// In da, this message translates to:
  /// **'Offline snapshot'**
  String get freshnessOffline;

  /// No description provided for @wealthOptimizerTitle.
  ///
  /// In da, this message translates to:
  /// **'Formue-optimering'**
  String get wealthOptimizerTitle;

  /// No description provided for @wealthOptimizerSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Foreslåede simulerede handler for at maksimere risikojusteret formue'**
  String get wealthOptimizerSubtitle;

  /// No description provided for @wealthOptimizerEmpty.
  ///
  /// In da, this message translates to:
  /// **'Din portefølje er i balance med dit nuværende tidsperspektiv.'**
  String get wealthOptimizerEmpty;

  /// No description provided for @simulateBuy.
  ///
  /// In da, this message translates to:
  /// **'Simuler køb'**
  String get simulateBuy;

  /// No description provided for @simulateSell.
  ///
  /// In da, this message translates to:
  /// **'Simuler salg'**
  String get simulateSell;

  /// No description provided for @myHoldings.
  ///
  /// In da, this message translates to:
  /// **'Mine positioner'**
  String get myHoldings;

  /// No description provided for @noHoldingsTitle.
  ///
  /// In da, this message translates to:
  /// **'Ingen aktier i porteføljen endnu'**
  String get noHoldingsTitle;

  /// No description provided for @noHoldingsBody.
  ///
  /// In da, this message translates to:
  /// **'Udforsk live kurser eller følg et forslag fra vurderingsmotoren for at lave din første simulerede handel.'**
  String get noHoldingsBody;

  /// No description provided for @exploreMarketCta.
  ///
  /// In da, this message translates to:
  /// **'Udforsk markedet'**
  String get exploreMarketCta;

  /// No description provided for @sharesUnit.
  ///
  /// In da, this message translates to:
  /// **'stk.'**
  String get sharesUnit;

  /// No description provided for @avgCostLabel.
  ///
  /// In da, this message translates to:
  /// **'GAK'**
  String get avgCostLabel;

  /// No description provided for @searchHint.
  ///
  /// In da, this message translates to:
  /// **'Søg ticker eller selskab (fx NOVO-B.CO, NVDA)'**
  String get searchHint;

  /// No description provided for @lookupCustomTicker.
  ///
  /// In da, this message translates to:
  /// **'Hent live ticker'**
  String get lookupCustomTicker;

  /// No description provided for @tickerNotFound.
  ///
  /// In da, this message translates to:
  /// **'Kunne ikke finde kurs for tickeren'**
  String get tickerNotFound;

  /// No description provided for @filterAll.
  ///
  /// In da, this message translates to:
  /// **'Alle'**
  String get filterAll;

  /// No description provided for @filterDanish.
  ///
  /// In da, this message translates to:
  /// **'Danske C25'**
  String get filterDanish;

  /// No description provided for @filterUsTech.
  ///
  /// In da, this message translates to:
  /// **'US Tech'**
  String get filterUsTech;

  /// No description provided for @filterEtf.
  ///
  /// In da, this message translates to:
  /// **'ETF'**
  String get filterEtf;

  /// No description provided for @filterBuySignals.
  ///
  /// In da, this message translates to:
  /// **'Købssignaler'**
  String get filterBuySignals;

  /// No description provided for @signalEngineTitle.
  ///
  /// In da, this message translates to:
  /// **'Vurderingsmotor'**
  String get signalEngineTitle;

  /// No description provided for @signalEngineSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Skift tidsperspektiv for at genberegne alle købs- og salgssignaler'**
  String get signalEngineSubtitle;

  /// No description provided for @scoreLabel.
  ///
  /// In da, this message translates to:
  /// **'Score'**
  String get scoreLabel;

  /// No description provided for @confidenceLabel.
  ///
  /// In da, this message translates to:
  /// **'Tillid'**
  String get confidenceLabel;

  /// No description provided for @targetWeightLabel.
  ///
  /// In da, this message translates to:
  /// **'Målvægt'**
  String get targetWeightLabel;

  /// No description provided for @expectedReturnLabel.
  ///
  /// In da, this message translates to:
  /// **'Est. afkast'**
  String get expectedReturnLabel;

  /// No description provided for @factorBreakdown.
  ///
  /// In da, this message translates to:
  /// **'Faktor-nedbrydning'**
  String get factorBreakdown;

  /// No description provided for @factorRsi.
  ///
  /// In da, this message translates to:
  /// **'RSI (14)'**
  String get factorRsi;

  /// No description provided for @factorTrend.
  ///
  /// In da, this message translates to:
  /// **'Trend (EMA/SMA)'**
  String get factorTrend;

  /// No description provided for @factorMomentum.
  ///
  /// In da, this message translates to:
  /// **'Momentum'**
  String get factorMomentum;

  /// No description provided for @factorVolatility.
  ///
  /// In da, this message translates to:
  /// **'Stabilitet & Risiko'**
  String get factorVolatility;

  /// No description provided for @factorValuation.
  ///
  /// In da, this message translates to:
  /// **'Værdiansættelse'**
  String get factorValuation;

  /// No description provided for @factorBollinger.
  ///
  /// In da, this message translates to:
  /// **'Priszone / Band'**
  String get factorBollinger;

  /// No description provided for @tradeSheetTitle.
  ///
  /// In da, this message translates to:
  /// **'Simuler handel'**
  String get tradeSheetTitle;

  /// No description provided for @buyTab.
  ///
  /// In da, this message translates to:
  /// **'Køb'**
  String get buyTab;

  /// No description provided for @sellTab.
  ///
  /// In da, this message translates to:
  /// **'Sælg'**
  String get sellTab;

  /// No description provided for @sharesInputLabel.
  ///
  /// In da, this message translates to:
  /// **'Antal aktier (stk.)'**
  String get sharesInputLabel;

  /// No description provided for @amountInputLabel.
  ///
  /// In da, this message translates to:
  /// **'Beløb i porteføljevaluta'**
  String get amountInputLabel;

  /// No description provided for @useAmountMode.
  ///
  /// In da, this message translates to:
  /// **'Beløb'**
  String get useAmountMode;

  /// No description provided for @useSharesMode.
  ///
  /// In da, this message translates to:
  /// **'Antal'**
  String get useSharesMode;

  /// No description provided for @estimatedFillPrice.
  ///
  /// In da, this message translates to:
  /// **'Est. handelskurs'**
  String get estimatedFillPrice;

  /// No description provided for @simulatedFee.
  ///
  /// In da, this message translates to:
  /// **'Simuleret kurtage'**
  String get simulatedFee;

  /// No description provided for @orderTotal.
  ///
  /// In da, this message translates to:
  /// **'Samlet beløb'**
  String get orderTotal;

  /// No description provided for @projectedWeight.
  ///
  /// In da, this message translates to:
  /// **'Ny porteføljevægt'**
  String get projectedWeight;

  /// No description provided for @concentrationWarning.
  ///
  /// In da, this message translates to:
  /// **'Advarsel: Enkeltaktie overstiger 25% af formuen.'**
  String get concentrationWarning;

  /// No description provided for @errorInsufficientCash.
  ///
  /// In da, this message translates to:
  /// **'Ikke nok kontanter til denne handel.'**
  String get errorInsufficientCash;

  /// No description provided for @errorInsufficientShares.
  ///
  /// In da, this message translates to:
  /// **'Du ejer ikke nok aktier til at sælge dette antal.'**
  String get errorInsufficientShares;

  /// No description provided for @errorInvalidQuantity.
  ///
  /// In da, this message translates to:
  /// **'Indtast et gyldigt antal over 0.'**
  String get errorInvalidQuantity;

  /// No description provided for @confirmBuy.
  ///
  /// In da, this message translates to:
  /// **'Bekræft simuleret køb'**
  String get confirmBuy;

  /// No description provided for @confirmSell.
  ///
  /// In da, this message translates to:
  /// **'Bekræft simuleret salg'**
  String get confirmSell;

  /// No description provided for @tradeExecuted.
  ///
  /// In da, this message translates to:
  /// **'Simuleret handel gennemført'**
  String get tradeExecuted;

  /// No description provided for @undoAction.
  ///
  /// In da, this message translates to:
  /// **'Fortryd'**
  String get undoAction;

  /// No description provided for @tradeHistoryTitle.
  ///
  /// In da, this message translates to:
  /// **'Handelslog'**
  String get tradeHistoryTitle;

  /// No description provided for @noTradesYet.
  ///
  /// In da, this message translates to:
  /// **'Ingen gennemførte handler endnu.'**
  String get noTradesYet;

  /// No description provided for @exportCsv.
  ///
  /// In da, this message translates to:
  /// **'Eksportér CSV'**
  String get exportCsv;

  /// No description provided for @csvCopied.
  ///
  /// In da, this message translates to:
  /// **'Handelslog kopieret som CSV'**
  String get csvCopied;

  /// No description provided for @settingsTitle.
  ///
  /// In da, this message translates to:
  /// **'Indstillinger & Gratis API\'er'**
  String get settingsTitle;

  /// No description provided for @adjustWealthTitle.
  ///
  /// In da, this message translates to:
  /// **'Juster eller nulstil fiktiv formue'**
  String get adjustWealthTitle;

  /// No description provided for @topUpCashCta.
  ///
  /// In da, this message translates to:
  /// **'Tilføj +25.000'**
  String get topUpCashCta;

  /// No description provided for @resetWealthCta.
  ///
  /// In da, this message translates to:
  /// **'Nulstil formue'**
  String get resetWealthCta;

  /// No description provided for @feeToggleTitle.
  ///
  /// In da, this message translates to:
  /// **'Realistisk kurtage & valutagebyr'**
  String get feeToggleTitle;

  /// No description provided for @feeToggleSubtitle.
  ///
  /// In da, this message translates to:
  /// **'0,10–0,15% kurtage (min. 29 kr.) + 0,25% valuta + UK/FR børsskat'**
  String get feeToggleSubtitle;

  /// No description provided for @freeApisTitle.
  ///
  /// In da, this message translates to:
  /// **'Gratis Live Kurs-API\'er'**
  String get freeApisTitle;

  /// No description provided for @freeApisSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Yahoo Finance, Stooq og ECB-valuta virker automatisk uden nøgle. Tilføj evt. din egen gratis Finnhub- eller Twelve Data-nøgle.'**
  String get freeApisSubtitle;

  /// No description provided for @finnhubKeyLabel.
  ///
  /// In da, this message translates to:
  /// **'Finnhub gratis API-nøgle (60 kald/min)'**
  String get finnhubKeyLabel;

  /// No description provided for @twelveDataKeyLabel.
  ///
  /// In da, this message translates to:
  /// **'Twelve Data gratis API-nøgle (800 kald/dag)'**
  String get twelveDataKeyLabel;

  /// No description provided for @saveApiKeys.
  ///
  /// In da, this message translates to:
  /// **'Gem API-nøgler lokalt'**
  String get saveApiKeys;

  /// No description provided for @apiKeysSaved.
  ///
  /// In da, this message translates to:
  /// **'API-nøgler gemt lokalt på enheden'**
  String get apiKeysSaved;

  /// No description provided for @languageLabel.
  ///
  /// In da, this message translates to:
  /// **'Sprog'**
  String get languageLabel;

  /// No description provided for @themeLabel.
  ///
  /// In da, this message translates to:
  /// **'Mørkt tema'**
  String get themeLabel;

  /// No description provided for @priceChartTitle.
  ///
  /// In da, this message translates to:
  /// **'90-dages kursudvikling'**
  String get priceChartTitle;

  /// No description provided for @currentWeightLabel.
  ///
  /// In da, this message translates to:
  /// **'Nu'**
  String get currentWeightLabel;

  /// No description provided for @applyPlanAction.
  ///
  /// In da, this message translates to:
  /// **'Handl'**
  String get applyPlanAction;

  /// No description provided for @cancelAction.
  ///
  /// In da, this message translates to:
  /// **'Annuller'**
  String get cancelAction;

  /// No description provided for @saveAction.
  ///
  /// In da, this message translates to:
  /// **'Gem'**
  String get saveAction;

  /// No description provided for @newCapitalPrompt.
  ///
  /// In da, this message translates to:
  /// **'Ny fiktiv startformue'**
  String get newCapitalPrompt;

  /// No description provided for @factorMacro.
  ///
  /// In da, this message translates to:
  /// **'Makroregime (FRED)'**
  String get factorMacro;

  /// No description provided for @factorNews.
  ///
  /// In da, this message translates to:
  /// **'Nyhedssentiment (Multi-kilde)'**
  String get factorNews;

  /// No description provided for @macroCardTitle.
  ///
  /// In da, this message translates to:
  /// **'Makro-kompas (Gratis FRED-data)'**
  String get macroCardTitle;

  /// No description provided for @macroRegimeRiskOn.
  ///
  /// In da, this message translates to:
  /// **'Risk-On (Roligt marked)'**
  String get macroRegimeRiskOn;

  /// No description provided for @macroRegimeNeutral.
  ///
  /// In da, this message translates to:
  /// **'Neutral makro'**
  String get macroRegimeNeutral;

  /// No description provided for @macroRegimeElevatedFear.
  ///
  /// In da, this message translates to:
  /// **'Høj uro (Forsigtig vægtning)'**
  String get macroRegimeElevatedFear;

  /// No description provided for @newsSectionTitle.
  ///
  /// In da, this message translates to:
  /// **'Multi-kilde nyheder & analyse'**
  String get newsSectionTitle;

  /// No description provided for @sourcesUsedLabel.
  ///
  /// In da, this message translates to:
  /// **'Datakilder i vurderingen'**
  String get sourcesUsedLabel;

  /// No description provided for @executeFullPlanCta.
  ///
  /// In da, this message translates to:
  /// **'Udfør hele optimeringsplanen'**
  String get executeFullPlanCta;

  /// No description provided for @planExecutedNotice.
  ///
  /// In da, this message translates to:
  /// **'Optimeringsplan gennemført'**
  String get planExecutedNotice;

  /// No description provided for @projectedHorizonWealth.
  ///
  /// In da, this message translates to:
  /// **'Est. formue på valgt sigt'**
  String get projectedHorizonWealth;

  /// No description provided for @filterNordic.
  ///
  /// In da, this message translates to:
  /// **'Norden'**
  String get filterNordic;

  /// No description provided for @filterEurope.
  ///
  /// In da, this message translates to:
  /// **'Europa'**
  String get filterEurope;

  /// No description provided for @filterAsia.
  ///
  /// In da, this message translates to:
  /// **'Asien'**
  String get filterAsia;

  /// No description provided for @profileSectionTitle.
  ///
  /// In da, this message translates to:
  /// **'Investeringsprofil'**
  String get profileSectionTitle;

  /// No description provided for @profilePickerSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Vælg din investeringstilgang — eller lad vores lokale AI-motor tilpasse strategien automatisk på din enhed.'**
  String get profilePickerSubtitle;

  /// No description provided for @profileLocalAiTitle.
  ///
  /// In da, this message translates to:
  /// **'Lokal AI Autopilot'**
  String get profileLocalAiTitle;

  /// No description provided for @profileLocalAiDesc.
  ///
  /// In da, this message translates to:
  /// **'100% lokal AI-motor tilpasser risiko, kontantbuffer og handler automatisk efter markedet.'**
  String get profileLocalAiDesc;

  /// No description provided for @profileConservativeTitle.
  ///
  /// In da, this message translates to:
  /// **'Forsigtig'**
  String get profileConservativeTitle;

  /// No description provided for @profileConservativeDesc.
  ///
  /// In da, this message translates to:
  /// **'Lav risiko, 20% kontantbuffer og fokus på stabile selskaber og udbytte.'**
  String get profileConservativeDesc;

  /// No description provided for @profileBalancedTitle.
  ///
  /// In da, this message translates to:
  /// **'Balanceret'**
  String get profileBalancedTitle;

  /// No description provided for @profileBalancedDesc.
  ///
  /// In da, this message translates to:
  /// **'Stabil formueopbygning med 10% kontantbuffer og bred spredning.'**
  String get profileBalancedDesc;

  /// No description provided for @profileGrowthTitle.
  ///
  /// In da, this message translates to:
  /// **'Vækst & Momentum'**
  String get profileGrowthTitle;

  /// No description provided for @profileGrowthDesc.
  ///
  /// In da, this message translates to:
  /// **'Højere afkastpotentiale med fokus på stærk trend og omsætningsvækst.'**
  String get profileGrowthDesc;

  /// No description provided for @profileSwingTitle.
  ///
  /// In da, this message translates to:
  /// **'Aktiv Swing'**
  String get profileSwingTitle;

  /// No description provided for @profileSwingDesc.
  ///
  /// In da, this message translates to:
  /// **'Kort sigt med fokus på RSI-udsving, EMA-kryds og nyhedskatalysatorer.'**
  String get profileSwingDesc;

  /// No description provided for @localAiCardTitle.
  ///
  /// In da, this message translates to:
  /// **'Lokal AI-motor (On-device)'**
  String get localAiCardTitle;

  /// No description provided for @localAiPostureDefensive.
  ///
  /// In da, this message translates to:
  /// **'Defensiv skjold-tilstand'**
  String get localAiPostureDefensive;

  /// No description provided for @localAiPostureBalanced.
  ///
  /// In da, this message translates to:
  /// **'Balanceret vækst-tilstand'**
  String get localAiPostureBalanced;

  /// No description provided for @localAiPostureGrowth.
  ///
  /// In da, this message translates to:
  /// **'Offensiv muligheds-tilstand'**
  String get localAiPostureGrowth;

  /// No description provided for @localAiRunCta.
  ///
  /// In da, this message translates to:
  /// **'Lad Lokal AI optimere min formue'**
  String get localAiRunCta;

  /// No description provided for @cashBufferLabel.
  ///
  /// In da, this message translates to:
  /// **'Kontantbuffer'**
  String get cashBufferLabel;

  /// No description provided for @maxPositionLabel.
  ///
  /// In da, this message translates to:
  /// **'Maks. pr. aktie'**
  String get maxPositionLabel;

  /// No description provided for @breadthLabel.
  ///
  /// In da, this message translates to:
  /// **'Markedsbredde'**
  String get breadthLabel;

  /// No description provided for @adviceRadarTitle.
  ///
  /// In da, this message translates to:
  /// **'Dagens strategiråd'**
  String get adviceRadarTitle;

  /// No description provided for @adviceCountBuy.
  ///
  /// In da, this message translates to:
  /// **'Køb'**
  String get adviceCountBuy;

  /// No description provided for @adviceCountHold.
  ///
  /// In da, this message translates to:
  /// **'Hold'**
  String get adviceCountHold;

  /// No description provided for @adviceCountSell.
  ///
  /// In da, this message translates to:
  /// **'Sælg'**
  String get adviceCountSell;

  /// No description provided for @adviceEmptyFilter.
  ///
  /// In da, this message translates to:
  /// **'Ingen aktier i denne kategori lige nu.'**
  String get adviceEmptyFilter;

  /// No description provided for @filterWatchlist.
  ///
  /// In da, this message translates to:
  /// **'Favoritter'**
  String get filterWatchlist;

  /// No description provided for @alphaVsMarketLabel.
  ///
  /// In da, this message translates to:
  /// **'vs. S&P 500'**
  String get alphaVsMarketLabel;

  /// No description provided for @guardrailsTitle.
  ///
  /// In da, this message translates to:
  /// **'Auto Stop-Loss & Take-Profit'**
  String get guardrailsTitle;

  /// No description provided for @guardrailsOff.
  ///
  /// In da, this message translates to:
  /// **'Fra'**
  String get guardrailsOff;

  /// No description provided for @guardrailsBalanced.
  ///
  /// In da, this message translates to:
  /// **'-8% / +18%'**
  String get guardrailsBalanced;

  /// No description provided for @guardrailsWide.
  ///
  /// In da, this message translates to:
  /// **'-12% / +25%'**
  String get guardrailsWide;

  /// No description provided for @guardrailsActiveLabel.
  ///
  /// In da, this message translates to:
  /// **'Beskyttelse aktiv'**
  String get guardrailsActiveLabel;

  /// No description provided for @portfolioTrendingUp.
  ///
  /// In da, this message translates to:
  /// **'På vej op'**
  String get portfolioTrendingUp;

  /// No description provided for @portfolioTrendingDown.
  ///
  /// In da, this message translates to:
  /// **'På vej ned'**
  String get portfolioTrendingDown;

  /// No description provided for @portfolioTrendingFlat.
  ///
  /// In da, this message translates to:
  /// **'Stabil'**
  String get portfolioTrendingFlat;

  /// No description provided for @todayChangeLabel.
  ///
  /// In da, this message translates to:
  /// **'I dag'**
  String get todayChangeLabel;

  /// No description provided for @startBaselineLabel.
  ///
  /// In da, this message translates to:
  /// **'Start'**
  String get startBaselineLabel;

  /// No description provided for @whyDecisionTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvorfor denne vurdering?'**
  String get whyDecisionTitle;

  /// No description provided for @decisionDriversLabel.
  ///
  /// In da, this message translates to:
  /// **'Det trækker op'**
  String get decisionDriversLabel;

  /// No description provided for @decisionWatchoutLabel.
  ///
  /// In da, this message translates to:
  /// **'Vær opmærksom på'**
  String get decisionWatchoutLabel;

  /// No description provided for @strategyNextActionsTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvad strategien vil gøre næste gang'**
  String get strategyNextActionsTitle;

  /// No description provided for @strategyRecentActionsTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvad der allerede er udført'**
  String get strategyRecentActionsTitle;

  /// No description provided for @strategyNothingPlanned.
  ///
  /// In da, this message translates to:
  /// **'Porteføljen er i balance — ingen nye handler planlagt lige nu.'**
  String get strategyNothingPlanned;

  /// No description provided for @strategyNoHistoryYet.
  ///
  /// In da, this message translates to:
  /// **'Ingen udførte handler endnu. Brug knappen ovenfor eller tryk på en aktie.'**
  String get strategyNoHistoryYet;

  /// No description provided for @strategyRunCta.
  ///
  /// In da, this message translates to:
  /// **'Udfør planlagte handler'**
  String get strategyRunCta;

  /// No description provided for @strategySwitchModeCta.
  ///
  /// In da, this message translates to:
  /// **'Skift profil'**
  String get strategySwitchModeCta;

  /// No description provided for @aiBrainScreenTitle.
  ///
  /// In da, this message translates to:
  /// **'AI Investor & Ræsonnement'**
  String get aiBrainScreenTitle;

  /// No description provided for @aiBrainOpenCta.
  ///
  /// In da, this message translates to:
  /// **'Se ræsonnement & regler'**
  String get aiBrainOpenCta;

  /// No description provided for @aiStatusRunning.
  ///
  /// In da, this message translates to:
  /// **'Auto-pilot KØRER'**
  String get aiStatusRunning;

  /// No description provided for @aiStatusPaused.
  ///
  /// In da, this message translates to:
  /// **'På pause (manuel godkendelse)'**
  String get aiStatusPaused;

  /// No description provided for @aiToggleAutoTitle.
  ///
  /// In da, this message translates to:
  /// **'Automatisk papirhandel ved live-opdatering'**
  String get aiToggleAutoTitle;

  /// No description provided for @aiToggleAutoOnDesc.
  ///
  /// In da, this message translates to:
  /// **'Kører hvert 60. sek. og udfører planlagte køb/salg automatisk efter reglerne nedenfor.'**
  String get aiToggleAutoOnDesc;

  /// No description provided for @aiToggleAutoOffDesc.
  ///
  /// In da, this message translates to:
  /// **'Analyserer live hvert 60. sek., men handler IKKE før du selv trykker på knappen.'**
  String get aiToggleAutoOffDesc;

  /// No description provided for @aiWhatIsEngineTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvad er vores lokale AI-motor?'**
  String get aiWhatIsEngineTitle;

  /// No description provided for @aiWhatIsEngineBody.
  ///
  /// In da, this message translates to:
  /// **'Stokko bruger en 100 % lokal, deterministisk beslutningsmotor på din telefon (ikke en sky-LLM som ChatGPT). Den måler live markedsbredde, VIX-uro, trend (SMA20/50), RSI, momentum, nøgletal og nyheder — helt gratis, privat og uden gætterier.'**
  String get aiWhatIsEngineBody;

  /// No description provided for @aiRulesTitle.
  ///
  /// In da, this message translates to:
  /// **'Eksakte regler for køb, salg & pause'**
  String get aiRulesTitle;

  /// No description provided for @aiRuleBuyTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvornår den køber'**
  String get aiRuleBuyTitle;

  /// No description provided for @aiRuleSellTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvornår den sælger / reducerer'**
  String get aiRuleSellTitle;

  /// No description provided for @aiRulePauseTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvornår den holder pause'**
  String get aiRulePauseTitle;

  /// No description provided for @aiReasoningLogTitle.
  ///
  /// In da, this message translates to:
  /// **'Live tænkelog (seneste skridt)'**
  String get aiReasoningLogTitle;

  /// No description provided for @marketOpenLabel.
  ///
  /// In da, this message translates to:
  /// **'Åben'**
  String get marketOpenLabel;

  /// No description provided for @marketClosedLabel.
  ///
  /// In da, this message translates to:
  /// **'Lukket'**
  String get marketClosedLabel;

  /// No description provided for @marketOpenFullLabel.
  ///
  /// In da, this message translates to:
  /// **'Børs åben · Live kurser'**
  String get marketOpenFullLabel;

  /// No description provided for @marketClosedFullLabel.
  ///
  /// In da, this message translates to:
  /// **'Børs lukket · Seneste lukkekurs'**
  String get marketClosedFullLabel;

  /// No description provided for @filterOpenMarkets.
  ///
  /// In da, this message translates to:
  /// **'Åbne nu'**
  String get filterOpenMarkets;

  /// No description provided for @aiTradeBadgeLabel.
  ///
  /// In da, this message translates to:
  /// **'AI-handel'**
  String get aiTradeBadgeLabel;

  /// No description provided for @aiPickFavoritesCta.
  ///
  /// In da, this message translates to:
  /// **'Lad AI markere top-favoritter'**
  String get aiPickFavoritesCta;

  /// No description provided for @aiPickedFavoritesNotice.
  ///
  /// In da, this message translates to:
  /// **'AI tilføjede top-favoritter til din liste'**
  String get aiPickedFavoritesNotice;

  /// No description provided for @aiLearningTitle.
  ///
  /// In da, this message translates to:
  /// **'Selvlærende AI-loop (On-device)'**
  String get aiLearningTitle;

  /// No description provided for @aiLearningEmpty.
  ///
  /// In da, this message translates to:
  /// **'Afventer første lukkede handel (salg). Når en handel afsluttes, lærer motoren lokalt af nettoafkastet efter gebyrer.'**
  String get aiLearningEmpty;

  /// No description provided for @aiLearningTradesLabel.
  ///
  /// In da, this message translates to:
  /// **'Lærte handler'**
  String get aiLearningTradesLabel;

  /// No description provided for @aiLearningWinRateLabel.
  ///
  /// In da, this message translates to:
  /// **'Træfsikkerhed'**
  String get aiLearningWinRateLabel;

  /// No description provided for @aiLearningThresholdLabel.
  ///
  /// In da, this message translates to:
  /// **'Købskrav-korrektion'**
  String get aiLearningThresholdLabel;

  /// No description provided for @aiLearningResetCta.
  ///
  /// In da, this message translates to:
  /// **'Nulstil læring'**
  String get aiLearningResetCta;

  /// No description provided for @profileDayTradingTitle.
  ///
  /// In da, this message translates to:
  /// **'Day Trading'**
  String get profileDayTradingTitle;

  /// No description provided for @profileDayTradingDesc.
  ///
  /// In da, this message translates to:
  /// **'Kun åbne børser · Auto -2% Stop-Loss / +4% Take-Profit (1:2) · Dagligt tabsstop på -3%.'**
  String get profileDayTradingDesc;

  /// No description provided for @dayTradingRulesNote.
  ///
  /// In da, this message translates to:
  /// **'Day Trading-beskyttelse: Kun åbne markeder, maks. 12% pr. aktie, auto -2% SL / +4% TP (1:2) og automatisk pause ved -3% dagstab.'**
  String get dayTradingRulesNote;

  /// No description provided for @newsLlmTitle.
  ///
  /// In da, this message translates to:
  /// **'Lokal Nyheds-AI (MediaPipe)'**
  String get newsLlmTitle;

  /// No description provided for @newsLlmDesc.
  ///
  /// In da, this message translates to:
  /// **'Valgfri lille sprogmodel (Qwen2.5-0.5B · ~521 MB) der kører 100% lokalt på din telefon for at forstå og tolke finansnyheder. Appen virker også helt uden.'**
  String get newsLlmDesc;

  /// No description provided for @newsLlmStatusReady.
  ///
  /// In da, this message translates to:
  /// **'Klar på enhed'**
  String get newsLlmStatusReady;

  /// No description provided for @newsLlmStatusOptional.
  ///
  /// In da, this message translates to:
  /// **'Valgfri download'**
  String get newsLlmStatusOptional;

  /// No description provided for @newsLlmStatusUnsupported.
  ///
  /// In da, this message translates to:
  /// **'Kun Android-enhed'**
  String get newsLlmStatusUnsupported;

  /// No description provided for @newsLlmDownloadCta.
  ///
  /// In da, this message translates to:
  /// **'Hent MediaPipe-model (~521 MB)'**
  String get newsLlmDownloadCta;

  /// No description provided for @newsLlmDeleteCta.
  ///
  /// In da, this message translates to:
  /// **'Slet model'**
  String get newsLlmDeleteCta;

  /// No description provided for @newsLlmInsightTitle.
  ///
  /// In da, this message translates to:
  /// **'MediaPipe Nyheds-tolkning'**
  String get newsLlmInsightTitle;

  /// No description provided for @newsLlmAnalyzeNowCta.
  ///
  /// In da, this message translates to:
  /// **'Analyser nyheder nu'**
  String get newsLlmAnalyzeNowCta;

  /// No description provided for @newsLlmAnalyzingNow.
  ///
  /// In da, this message translates to:
  /// **'Analyserer nyheder...'**
  String get newsLlmAnalyzingNow;

  /// No description provided for @newsLlmResultsTitle.
  ///
  /// In da, this message translates to:
  /// **'Systematisk nyhedstolkning'**
  String get newsLlmResultsTitle;

  /// No description provided for @newsLlmResultsEmpty.
  ///
  /// In da, this message translates to:
  /// **'Ingen nyheder analyseret endnu. Tryk \'Analyser nyheder nu\' eller åbn en aktie for at se gruppering og konklusion.'**
  String get newsLlmResultsEmpty;

  /// No description provided for @newsLlmDriversLabel.
  ///
  /// In da, this message translates to:
  /// **'Vigtigste drivere'**
  String get newsLlmDriversLabel;

  /// No description provided for @newsLlmGroupedByThemeLabel.
  ///
  /// In da, this message translates to:
  /// **'Grupperet efter tema'**
  String get newsLlmGroupedByThemeLabel;

  /// No description provided for @newsStanceBullish.
  ///
  /// In da, this message translates to:
  /// **'Positiv'**
  String get newsStanceBullish;

  /// No description provided for @newsStanceNeutral.
  ///
  /// In da, this message translates to:
  /// **'Neutral'**
  String get newsStanceNeutral;

  /// No description provided for @newsStanceBearish.
  ///
  /// In da, this message translates to:
  /// **'Negativ'**
  String get newsStanceBearish;

  /// No description provided for @newsCatEarnings.
  ///
  /// In da, this message translates to:
  /// **'Regnskab & Guidance'**
  String get newsCatEarnings;

  /// No description provided for @newsCatAnalyst.
  ///
  /// In da, this message translates to:
  /// **'Analytikere & Kursmål'**
  String get newsCatAnalyst;

  /// No description provided for @newsCatProduct.
  ///
  /// In da, this message translates to:
  /// **'Produkt & Kontrakter'**
  String get newsCatProduct;

  /// No description provided for @newsCatMacro.
  ///
  /// In da, this message translates to:
  /// **'Makro & Renter'**
  String get newsCatMacro;

  /// No description provided for @newsCatRisk.
  ///
  /// In da, this message translates to:
  /// **'Risiko & Regulering'**
  String get newsCatRisk;

  /// No description provided for @newsCatGeneral.
  ///
  /// In da, this message translates to:
  /// **'Øvrige nyheder'**
  String get newsCatGeneral;

  /// No description provided for @enginePopupOpenLabel.
  ///
  /// In da, this message translates to:
  /// **'Motor'**
  String get enginePopupOpenLabel;

  /// No description provided for @enginePopupTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvad motoren laver lige nu'**
  String get enginePopupTitle;

  /// No description provided for @enginePopupNowLabel.
  ///
  /// In da, this message translates to:
  /// **'Aktiv status'**
  String get enginePopupNowLabel;

  /// No description provided for @enginePopupConsideringTitle.
  ///
  /// In da, this message translates to:
  /// **'Overvejer nu'**
  String get enginePopupConsideringTitle;

  /// No description provided for @enginePopupConsideringEmpty.
  ///
  /// In da, this message translates to:
  /// **'Ingen handler nødvendige lige nu — afventer stærkere signal eller ledig kontantbuffer.'**
  String get enginePopupConsideringEmpty;

  /// No description provided for @enginePopupTimelineTitle.
  ///
  /// In da, this message translates to:
  /// **'Live motor-tidslinje'**
  String get enginePopupTimelineTitle;

  /// No description provided for @enginePopupTimelineEmpty.
  ///
  /// In da, this message translates to:
  /// **'Tryk \'Opdater kurser\' eller \'Analyser nyheder nu\' for at følge motoren trin for trin.'**
  String get enginePopupTimelineEmpty;

  /// No description provided for @homeTuneAiCta.
  ///
  /// In da, this message translates to:
  /// **'Tilpas AI'**
  String get homeTuneAiCta;

  /// No description provided for @homeWealthTitle.
  ///
  /// In da, this message translates to:
  /// **'Din samlede formue'**
  String get homeWealthTitle;

  /// No description provided for @homeFreeCashLabel.
  ///
  /// In da, this message translates to:
  /// **'Fri på kontoen'**
  String get homeFreeCashLabel;

  /// No description provided for @homeInStocksLabel.
  ///
  /// In da, this message translates to:
  /// **'I aktier'**
  String get homeInStocksLabel;

  /// No description provided for @aiAssistantTitle.
  ///
  /// In da, this message translates to:
  /// **'Din AI-assistent'**
  String get aiAssistantTitle;

  /// No description provided for @aiAutopilotOnShort.
  ///
  /// In da, this message translates to:
  /// **'Autopilot til'**
  String get aiAutopilotOnShort;

  /// No description provided for @aiAutopilotPausedShort.
  ///
  /// In da, this message translates to:
  /// **'Spørg først'**
  String get aiAutopilotPausedShort;

  /// No description provided for @aiStateWorkingTitle.
  ///
  /// In da, this message translates to:
  /// **'Opdaterer kurser og tjekker markedet nu'**
  String get aiStateWorkingTitle;

  /// No description provided for @aiStatePausedIdeasTitle.
  ///
  /// In da, this message translates to:
  /// **'Venter på dig — forslag ligger klar'**
  String get aiStatePausedIdeasTitle;

  /// No description provided for @aiStatePausedIdeasBody.
  ///
  /// In da, this message translates to:
  /// **'Autopilot er slået fra, så AI\'en handler ikke selv. Gennemfør forslagene med ét tryk, eller tænd Autopilot.'**
  String get aiStatePausedIdeasBody;

  /// No description provided for @aiStateAutopilotIdeasTitle.
  ///
  /// In da, this message translates to:
  /// **'Autopilot er aktiv og har fundet muligheder'**
  String get aiStateAutopilotIdeasTitle;

  /// No description provided for @aiStateAutopilotIdeasBody.
  ///
  /// In da, this message translates to:
  /// **'Handler automatisk ved næste live-opdatering (hvert 60. sek.) — eller tryk nedenfor for at udføre nu.'**
  String get aiStateAutopilotIdeasBody;

  /// No description provided for @aiStateDailyLossTitle.
  ///
  /// In da, this message translates to:
  /// **'Sat på sikkerhedspause for i dag'**
  String get aiStateDailyLossTitle;

  /// No description provided for @aiStateDailyLossBody.
  ///
  /// In da, this message translates to:
  /// **'Dagens udsving nåede grænsen på -3%, så AI\'en beskytter din formue resten af dagen.'**
  String get aiStateDailyLossBody;

  /// No description provided for @aiStateMarketsClosedTitle.
  ///
  /// In da, this message translates to:
  /// **'Børserne holder lukket lige nu'**
  String get aiStateMarketsClosedTitle;

  /// No description provided for @aiStateMarketsClosedBody.
  ///
  /// In da, this message translates to:
  /// **'Du har valgt kun at handle på åbne børser. AI\'en står klar, så snart børsen åbner igen.'**
  String get aiStateMarketsClosedBody;

  /// No description provided for @aiStateCashBufferTitle.
  ///
  /// In da, this message translates to:
  /// **'Ingen nye køb — kontantbufferen beskytter resten'**
  String get aiStateCashBufferTitle;

  /// No description provided for @aiStateCashBufferBody.
  ///
  /// In da, this message translates to:
  /// **'AI\'en gemmer din valgte kontantreserve på kontoen. Skru ned for kontantbufferen, hvis den skal investere mere.'**
  String get aiStateCashBufferBody;

  /// No description provided for @aiStateWaitingSignalTitle.
  ///
  /// In da, this message translates to:
  /// **'Ingen aktier er stærke nok lige nu'**
  String get aiStateWaitingSignalTitle;

  /// No description provided for @aiStateWaitingSignalBody.
  ///
  /// In da, this message translates to:
  /// **'AI\'en venter tålmodigt på bedre muligheder. Skru op for risiko eller tempo, hvis den skal handle tidligere.'**
  String get aiStateWaitingSignalBody;

  /// No description provided for @aiStateFeeHoldTitle.
  ///
  /// In da, this message translates to:
  /// **'Venter — kurtage ville æde for meget af gevinsten'**
  String get aiStateFeeHoldTitle;

  /// No description provided for @aiStateFeeHoldBody.
  ///
  /// In da, this message translates to:
  /// **'De mulige handler er for små i forhold til gebyret, så AI\'en undgår unødige småhandler.'**
  String get aiStateFeeHoldBody;

  /// No description provided for @aiStateBalancedTitle.
  ///
  /// In da, this message translates to:
  /// **'Alt er i ro — du ejer allerede top-valgene'**
  String get aiStateBalancedTitle;

  /// No description provided for @aiStateBalancedBody.
  ///
  /// In da, this message translates to:
  /// **'Din formue passer til din risikoprofil, og AI\'en holder løbende øje med markedet for dig.'**
  String get aiStateBalancedBody;

  /// No description provided for @aiClosedExchangesNote.
  ///
  /// In da, this message translates to:
  /// **'Børserne er lukket lige nu (aften/weekend), så kurserne står stille på seneste lukkekurs.'**
  String get aiClosedExchangesNote;

  /// No description provided for @aiClosestCandidateHint.
  ///
  /// In da, this message translates to:
  /// **'Tættest på kravet'**
  String get aiClosestCandidateHint;

  /// No description provided for @riskDialTitle.
  ///
  /// In da, this message translates to:
  /// **'Risikovillighed'**
  String get riskDialTitle;

  /// No description provided for @riskLevel1Label.
  ///
  /// In da, this message translates to:
  /// **'Meget forsigtig'**
  String get riskLevel1Label;

  /// No description provided for @riskLevel2Label.
  ///
  /// In da, this message translates to:
  /// **'Forsigtig'**
  String get riskLevel2Label;

  /// No description provided for @riskLevel3Label.
  ///
  /// In da, this message translates to:
  /// **'Balanceret'**
  String get riskLevel3Label;

  /// No description provided for @riskLevel4Label.
  ///
  /// In da, this message translates to:
  /// **'Modig'**
  String get riskLevel4Label;

  /// No description provided for @riskLevel5Label.
  ///
  /// In da, this message translates to:
  /// **'Offensiv'**
  String get riskLevel5Label;

  /// No description provided for @riskLevel1Desc.
  ///
  /// In da, this message translates to:
  /// **'Ekstra stor kontantreserve og fokus på rolige, stabile selskaber.'**
  String get riskLevel1Desc;

  /// No description provided for @riskLevel2Desc.
  ///
  /// In da, this message translates to:
  /// **'Mindre udsving og en god sikkerhedsreserve på kontoen.'**
  String get riskLevel2Desc;

  /// No description provided for @riskLevel3Desc.
  ///
  /// In da, this message translates to:
  /// **'Sund balance mellem stabilitet og langsigtet vækst.'**
  String get riskLevel3Desc;

  /// No description provided for @riskLevel4Desc.
  ///
  /// In da, this message translates to:
  /// **'Mere vægt på stærke vækstaktier med højere potentiale.'**
  String get riskLevel4Desc;

  /// No description provided for @riskLevel5Desc.
  ///
  /// In da, this message translates to:
  /// **'Fuld fokus på vækst og trends — tåler større udsving undervejs.'**
  String get riskLevel5Desc;

  /// No description provided for @tempoDialTitle.
  ///
  /// In da, this message translates to:
  /// **'Handels-tempo'**
  String get tempoDialTitle;

  /// No description provided for @tempoDialSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Skal AI\'en kun vælge de allerstærkeste aktier eller handle oftere?'**
  String get tempoDialSubtitle;

  /// No description provided for @tempoLevel1Label.
  ///
  /// In da, this message translates to:
  /// **'Kun topscorere'**
  String get tempoLevel1Label;

  /// No description provided for @tempoLevel2Label.
  ///
  /// In da, this message translates to:
  /// **'Kræsen'**
  String get tempoLevel2Label;

  /// No description provided for @tempoLevel3Label.
  ///
  /// In da, this message translates to:
  /// **'Normal'**
  String get tempoLevel3Label;

  /// No description provided for @tempoLevel4Label.
  ///
  /// In da, this message translates to:
  /// **'Aktiv'**
  String get tempoLevel4Label;

  /// No description provided for @tempoLevel5Label.
  ///
  /// In da, this message translates to:
  /// **'Meget aktiv'**
  String get tempoLevel5Label;

  /// No description provided for @tunerTitle.
  ///
  /// In da, this message translates to:
  /// **'Tilpas din AI-assistent'**
  String get tunerTitle;

  /// No description provided for @tunerSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Skru op eller ned for risiko og spilleregler — du ser effekten med det samme.'**
  String get tunerSubtitle;

  /// No description provided for @tunerResetCta.
  ///
  /// In da, this message translates to:
  /// **'Nulstil'**
  String get tunerResetCta;

  /// No description provided for @tunerAutopilotSection.
  ///
  /// In da, this message translates to:
  /// **'Hvordan skal AI\'en handle?'**
  String get tunerAutopilotSection;

  /// No description provided for @tunerAskFirstTitle.
  ///
  /// In da, this message translates to:
  /// **'Spørg mig først'**
  String get tunerAskFirstTitle;

  /// No description provided for @tunerAskFirstDesc.
  ///
  /// In da, this message translates to:
  /// **'Finder forslag, men venter på dit tryk.'**
  String get tunerAskFirstDesc;

  /// No description provided for @tunerAutoTitle.
  ///
  /// In da, this message translates to:
  /// **'Autopilot til'**
  String get tunerAutoTitle;

  /// No description provided for @tunerAutoDesc.
  ///
  /// In da, this message translates to:
  /// **'Udfører automatisk hvert 60. sek.'**
  String get tunerAutoDesc;

  /// No description provided for @tunerCashBufferTitle.
  ///
  /// In da, this message translates to:
  /// **'Kontant-sikkerhed på kontoen'**
  String get tunerCashBufferTitle;

  /// No description provided for @tunerCashBufferSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Andel af din formue der altid gemmes som kontant reserve.'**
  String get tunerCashBufferSubtitle;

  /// No description provided for @tunerMaxStockTitle.
  ///
  /// In da, this message translates to:
  /// **'Maks. i én enkelt aktie'**
  String get tunerMaxStockTitle;

  /// No description provided for @tunerMaxStockSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Spreder risikoen så ét selskab aldrig fylder for meget.'**
  String get tunerMaxStockSubtitle;

  /// No description provided for @tunerSafetyNetTitle.
  ///
  /// In da, this message translates to:
  /// **'Automatisk sikkerhedsnet'**
  String get tunerSafetyNetTitle;

  /// No description provided for @tunerSafetyNetSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Sælg automatisk ved større fald eller når gevinstmålet rammes.'**
  String get tunerSafetyNetSubtitle;

  /// No description provided for @safetyNetAutoLabel.
  ///
  /// In da, this message translates to:
  /// **'Auto'**
  String get safetyNetAutoLabel;

  /// No description provided for @safetyNetOffLabel.
  ///
  /// In da, this message translates to:
  /// **'Fra'**
  String get safetyNetOffLabel;

  /// No description provided for @safetyNetGentleLabel.
  ///
  /// In da, this message translates to:
  /// **'Blid (-12% / +25%)'**
  String get safetyNetGentleLabel;

  /// No description provided for @safetyNetStandardLabel.
  ///
  /// In da, this message translates to:
  /// **'Standard (-8% / +18%)'**
  String get safetyNetStandardLabel;

  /// No description provided for @safetyNetTightLabel.
  ///
  /// In da, this message translates to:
  /// **'Stram (-4% / +10%)'**
  String get safetyNetTightLabel;

  /// No description provided for @tunerOpenMarketsTitle.
  ///
  /// In da, this message translates to:
  /// **'Handl kun når børsen er åben'**
  String get tunerOpenMarketsTitle;

  /// No description provided for @tunerOpenMarketsSubtitle.
  ///
  /// In da, this message translates to:
  /// **'Springer nye køb over om aftenen og i weekenden.'**
  String get tunerOpenMarketsSubtitle;

  /// No description provided for @tunerExpertModeTitle.
  ///
  /// In da, this message translates to:
  /// **'Avanceret: Skift grundstrategi'**
  String get tunerExpertModeTitle;

  /// No description provided for @tunerApplyWithIdeas.
  ///
  /// In da, this message translates to:
  /// **'Gem indstillinger'**
  String get tunerApplyWithIdeas;

  /// No description provided for @tunerPreviewReadyLabel.
  ///
  /// In da, this message translates to:
  /// **'forslag klar med disse valg'**
  String get tunerPreviewReadyLabel;

  /// No description provided for @homeMoreControlsCta.
  ///
  /// In da, this message translates to:
  /// **'Flere parametre'**
  String get homeMoreControlsCta;

  /// No description provided for @homeRunIdeasCta.
  ///
  /// In da, this message translates to:
  /// **'Gennemfør AI-forslag nu'**
  String get homeRunIdeasCta;

  /// No description provided for @homeAdjustRulesCta.
  ///
  /// In da, this message translates to:
  /// **'Skru på risiko & tempo'**
  String get homeAdjustRulesCta;

  /// No description provided for @homeProposalsTitle.
  ///
  /// In da, this message translates to:
  /// **'AI\'ens forslag lige nu'**
  String get homeProposalsTitle;

  /// No description provided for @homeRecentActivityTitle.
  ///
  /// In da, this message translates to:
  /// **'Seneste handlinger & aktivitet'**
  String get homeRecentActivityTitle;

  /// No description provided for @homeSeeFullBrainCta.
  ///
  /// In da, this message translates to:
  /// **'Se log & detaljer'**
  String get homeSeeFullBrainCta;

  /// No description provided for @homePopularIdeasTitle.
  ///
  /// In da, this message translates to:
  /// **'Udforsk idéer i markedet'**
  String get homePopularIdeasTitle;

  /// No description provided for @homeAvgBuyPriceLabel.
  ///
  /// In da, this message translates to:
  /// **'Købt i snit for'**
  String get homeAvgBuyPriceLabel;

  /// No description provided for @aiBottomBarOpenLabel.
  ///
  /// In da, this message translates to:
  /// **'AI-status'**
  String get aiBottomBarOpenLabel;

  /// No description provided for @tradeBuyRequirementLabel.
  ///
  /// In da, this message translates to:
  /// **'Købskrav'**
  String get tradeBuyRequirementLabel;

  /// No description provided for @tradeSellThresholdLabel.
  ///
  /// In da, this message translates to:
  /// **'Salgsgrænse'**
  String get tradeSellThresholdLabel;

  /// No description provided for @tradeAboveRequirementShort.
  ///
  /// In da, this message translates to:
  /// **'over kravet'**
  String get tradeAboveRequirementShort;

  /// No description provided for @tradeBelowRequirementShort.
  ///
  /// In da, this message translates to:
  /// **'under kravet'**
  String get tradeBelowRequirementShort;

  /// No description provided for @tradeMeetsRequirementShort.
  ///
  /// In da, this message translates to:
  /// **'opfylder kravet'**
  String get tradeMeetsRequirementShort;

  /// No description provided for @tradeBelowSellThresholdShort.
  ///
  /// In da, this message translates to:
  /// **'under grænsen'**
  String get tradeBelowSellThresholdShort;

  /// No description provided for @tradeSafetyNetTriggeredShort.
  ///
  /// In da, this message translates to:
  /// **'Sikkerhedsnet udløst'**
  String get tradeSafetyNetTriggeredShort;

  /// No description provided for @tradeRebalanceOrProfitShort.
  ///
  /// In da, this message translates to:
  /// **'Gevinst / tilpasning'**
  String get tradeRebalanceOrProfitShort;

  /// No description provided for @tradeManualOrderShort.
  ///
  /// In da, this message translates to:
  /// **'Manuel handel'**
  String get tradeManualOrderShort;

  /// No description provided for @tradeExplainSheetTitle.
  ///
  /// In da, this message translates to:
  /// **'Hvorfor denne handel?'**
  String get tradeExplainSheetTitle;

  /// No description provided for @tradeExplainTapHint.
  ///
  /// In da, this message translates to:
  /// **'Tryk for visuel forklaring'**
  String get tradeExplainTapHint;

  /// No description provided for @tradeExplainFactorsTitle.
  ///
  /// In da, this message translates to:
  /// **'Faktor-sliders (0–100)'**
  String get tradeExplainFactorsTitle;

  /// No description provided for @tradeExplainOpenStockCta.
  ///
  /// In da, this message translates to:
  /// **'Åbn aktie & kursgraf'**
  String get tradeExplainOpenStockCta;

  /// No description provided for @tradeHorizonAtExecutionLabel.
  ///
  /// In da, this message translates to:
  /// **'Tidsperspektiv ved handel'**
  String get tradeHorizonAtExecutionLabel;

  /// No description provided for @tradeWaitOpenMarketReason.
  ///
  /// In da, this message translates to:
  /// **'Over kravet — afventer åben børs, målvægt eller fri kontantpulje'**
  String get tradeWaitOpenMarketReason;

  /// No description provided for @tradeHeldBackByLabel.
  ///
  /// In da, this message translates to:
  /// **'Holdes under kravet af'**
  String get tradeHeldBackByLabel;

  /// No description provided for @tradeLiftedByLabel.
  ///
  /// In da, this message translates to:
  /// **'Løftes over kravet af'**
  String get tradeLiftedByLabel;

  /// No description provided for @profileOffensiveTitle.
  ///
  /// In da, this message translates to:
  /// **'Offensiv Trader'**
  String get profileOffensiveTitle;

  /// No description provided for @profileOffensiveDesc.
  ///
  /// In da, this message translates to:
  /// **'95% aktivt budget, købskrav 54 & aktiv rotation · Tvungent -6% Stop-Loss / +14% Take-Profit og maks. 20% pr. aktie.'**
  String get profileOffensiveDesc;

  /// No description provided for @offensiveRulesNote.
  ///
  /// In da, this message translates to:
  /// **'Offensiv-beskyttelse: Tvungent -6% SL / +14% TP (>1:2), maks. 20% pr. aktie, blokering ved regnskabs-/nyhedsrisiko og -3,5% dagligt tabsstop.'**
  String get offensiveRulesNote;

  /// No description provided for @safetyNetActiveGuardLabel.
  ///
  /// In da, this message translates to:
  /// **'Aktiv (-6% / +14%)'**
  String get safetyNetActiveGuardLabel;

  /// No description provided for @homeActiveHuntChipLabel.
  ///
  /// In da, this message translates to:
  /// **'Aktiv Jagt (-6% / +14%)'**
  String get homeActiveHuntChipLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['da', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'da':
      return AppLocalizationsDa();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
