import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/investment_profile.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import 'profile_selector_sheet.dart';
import 'signal_widgets.dart';

/// Shared plain-language consumer labels for AI status, risk dials, and reasons.
abstract final class AiConsumerLabels {
  static String riskLabel(AppLocalizations l10n, int level) =>
      switch (level.clamp(1, 5)) {
        1 => l10n.riskLevel1Label,
        2 => l10n.riskLevel2Label,
        3 => l10n.riskLevel3Label,
        4 => l10n.riskLevel4Label,
        _ => l10n.riskLevel5Label,
      };

  static String riskDescription(AppLocalizations l10n, int level) =>
      switch (level.clamp(1, 5)) {
        1 => l10n.riskLevel1Desc,
        2 => l10n.riskLevel2Desc,
        3 => l10n.riskLevel3Desc,
        4 => l10n.riskLevel4Desc,
        _ => l10n.riskLevel5Desc,
      };

  static String tempoLabel(AppLocalizations l10n, int tempo) =>
      switch (tempo.clamp(1, 5)) {
        1 => l10n.tempoLevel1Label,
        2 => l10n.tempoLevel2Label,
        3 => l10n.tempoLevel3Label,
        4 => l10n.tempoLevel4Label,
        _ => l10n.tempoLevel5Label,
      };

  static String safetyNetLabel(AppLocalizations l10n, AiSafetyNetPreset p) =>
      switch (p) {
        AiSafetyNetPreset.auto => l10n.safetyNetAutoLabel,
        AiSafetyNetPreset.off => l10n.safetyNetOffLabel,
        AiSafetyNetPreset.gentle => l10n.safetyNetGentleLabel,
        AiSafetyNetPreset.standard => l10n.safetyNetStandardLabel,
        AiSafetyNetPreset.activeGuard => l10n.safetyNetActiveGuardLabel,
        AiSafetyNetPreset.tight => l10n.safetyNetTightLabel,
      };

  static IconData statusIcon(AiAssistantStateKind kind) => switch (kind) {
        AiAssistantStateKind.workingNow => Icons.sync_rounded,
        AiAssistantStateKind.pausedWithSuggestions =>
          Icons.touch_app_outlined,
        AiAssistantStateKind.autopilotReadyWithSuggestions =>
          Icons.bolt_rounded,
        AiAssistantStateKind.dailyLossLimitReached => Icons.shield_outlined,
        AiAssistantStateKind.marketsClosedWaiting =>
          Icons.bedtime_outlined,
        AiAssistantStateKind.cashBufferProtecting =>
          Icons.savings_outlined,
        AiAssistantStateKind.waitingForBetterOpportunity =>
          Icons.hourglass_empty_rounded,
        AiAssistantStateKind.feeProtectionHolding =>
          Icons.verified_user_outlined,
        AiAssistantStateKind.portfolioBalanced =>
          Icons.check_circle_outline_rounded,
      };

  static Color statusAccent(
    BuildContext context,
    AiAssistantStatusSnapshot status,
  ) {
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    return switch (status.kind) {
      AiAssistantStateKind.workingNow => scheme.primary,
      AiAssistantStateKind.pausedWithSuggestions => StokkoColors.warning(b),
      AiAssistantStateKind.autopilotReadyWithSuggestions =>
        StokkoColors.positive(b),
      AiAssistantStateKind.dailyLossLimitReached => StokkoColors.negative(b),
      AiAssistantStateKind.marketsClosedWaiting => scheme.onSurfaceVariant,
      AiAssistantStateKind.cashBufferProtecting => scheme.primary,
      AiAssistantStateKind.waitingForBetterOpportunity => scheme.primary,
      AiAssistantStateKind.feeProtectionHolding => scheme.primary,
      AiAssistantStateKind.portfolioBalanced => StokkoColors.positive(b),
    };
  }

  static String statusHeadline(
    AppLocalizations l10n,
    AiAssistantStatusSnapshot status, {
    required bool isDanish,
  }) {
    return switch (status.kind) {
      AiAssistantStateKind.workingNow => l10n.aiStateWorkingTitle,
      AiAssistantStateKind.pausedWithSuggestions => isDanish
          ? 'Venter på dig — ${status.suggestionCount} forslag klar'
          : 'Waiting for you — ${status.suggestionCount} ideas ready',
      AiAssistantStateKind.autopilotReadyWithSuggestions => isDanish
          ? 'Autopilot aktiv · ${status.suggestionCount} forslag klar'
          : 'Autopilot active · ${status.suggestionCount} ideas ready',
      AiAssistantStateKind.dailyLossLimitReached => l10n.aiStateDailyLossTitle,
      AiAssistantStateKind.marketsClosedWaiting =>
        l10n.aiStateMarketsClosedTitle,
      AiAssistantStateKind.cashBufferProtecting => isDanish
          ? 'Ingen nye køb — kontantbuffer (${status.targetCashBufferPct.toStringAsFixed(0)}%) nået'
          : 'No new buys — ${status.targetCashBufferPct.toStringAsFixed(0)}% cash buffer reached',
      AiAssistantStateKind.waitingForBetterOpportunity =>
        l10n.aiStateWaitingSignalTitle,
      AiAssistantStateKind.feeProtectionHolding => l10n.aiStateFeeHoldTitle,
      AiAssistantStateKind.portfolioBalanced => l10n.aiStateBalancedTitle,
    };
  }

  static String statusExplanation(
    AppLocalizations l10n,
    AiAssistantStatusSnapshot status, {
    required String liveBusyText,
    required bool isDanish,
  }) {
    final base = switch (status.kind) {
      AiAssistantStateKind.workingNow => liveBusyText,
      AiAssistantStateKind.pausedWithSuggestions => l10n.aiStatePausedIdeasBody,
      AiAssistantStateKind.autopilotReadyWithSuggestions =>
        l10n.aiStateAutopilotIdeasBody,
      AiAssistantStateKind.dailyLossLimitReached => l10n.aiStateDailyLossBody,
      AiAssistantStateKind.marketsClosedWaiting =>
        l10n.aiStateMarketsClosedBody,
      AiAssistantStateKind.cashBufferProtecting => l10n.aiStateCashBufferBody,
      AiAssistantStateKind.waitingForBetterOpportunity => () {
          final closest = status.closestCandidateName ??
              status.closestCandidateSymbol;
          final score = status.closestCandidateScore;
          if (closest != null && score != null) {
            final extra = isDanish
                ? ' ${l10n.aiClosestCandidateHint}: $closest ($score/${status.requiredBuyScore}).'
                : ' ${l10n.aiClosestCandidateHint}: $closest ($score/${status.requiredBuyScore}).';
            return '${l10n.aiStateWaitingSignalBody}$extra';
          }
          return l10n.aiStateWaitingSignalBody;
        }(),
      AiAssistantStateKind.feeProtectionHolding => l10n.aiStateFeeHoldBody,
      AiAssistantStateKind.portfolioBalanced => l10n.aiStateBalancedBody,
    };

    if (status.allExchangesClosed &&
        status.kind != AiAssistantStateKind.marketsClosedWaiting &&
        status.kind != AiAssistantStateKind.workingNow) {
      return '$base ${l10n.aiClosedExchangesNote}';
    }
    return base;
  }

  static String bottomBarSummary(
    AppLocalizations l10n,
    AiAssistantStatusSnapshot status, {
    required String liveBusyText,
    required bool isDanish,
  }) {
    return switch (status.kind) {
      AiAssistantStateKind.workingNow => liveBusyText,
      AiAssistantStateKind.pausedWithSuggestions => isDanish
          ? 'Spørg først · ${status.suggestionCount} AI-forslag venter på dig'
          : 'Ask first · ${status.suggestionCount} AI ideas waiting for you',
      AiAssistantStateKind.autopilotReadyWithSuggestions => isDanish
          ? 'Autopilot til · ${status.suggestionCount} forslag klar'
          : 'Autopilot on · ${status.suggestionCount} ideas ready',
      AiAssistantStateKind.marketsClosedWaiting =>
        l10n.aiStateMarketsClosedTitle,
      AiAssistantStateKind.cashBufferProtecting => isDanish
          ? 'Alt i ro · Kontantbuffer (${status.targetCashBufferPct.toStringAsFixed(0)}%) beskytter resten'
          : 'All calm · ${status.targetCashBufferPct.toStringAsFixed(0)}% cash buffer protecting rest',
      AiAssistantStateKind.waitingForBetterOpportunity => isDanish
          ? 'Afventer stærkere muligheder (krav ${status.requiredBuyScore}/100)'
          : 'Waiting for stronger setups (bar ${status.requiredBuyScore}/100)',
      AiAssistantStateKind.dailyLossLimitReached => l10n.aiStateDailyLossTitle,
      AiAssistantStateKind.feeProtectionHolding => l10n.aiStateFeeHoldTitle,
      AiAssistantStateKind.portfolioBalanced => isDanish
          ? 'Alt i ro · Overvåger ${status.totalQuoteCount} aktier'
          : 'All calm · Watching ${status.totalQuoteCount} stocks',
    };
  }
}

/// Opens the Airbnb "Filters"-inspired interactive AI Assistant Tuner modal.
Future<void> showAiAssistantTunerSheet(
  BuildContext context, {
  required StokkoController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: StokkoColors.cardSurface(Theme.of(context).brightness),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AiAssistantTunerSheet(controller: controller),
  );
}

class _AiAssistantTunerSheet extends StatefulWidget {
  const _AiAssistantTunerSheet({required this.controller});

  final StokkoController controller;

  @override
  State<_AiAssistantTunerSheet> createState() => _AiAssistantTunerSheetState();
}

class _AiAssistantTunerSheetState extends State<_AiAssistantTunerSheet> {
  late AiAssistantTuning _draft;
  late InvestmentHorizon _horizon;
  late bool _autoTrade;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.portfolio;
    _draft = p.tuning;
    _horizon = p.horizon;
    _autoTrade = p.aiAutoTradeEnabled;
  }

  void _resetToDefaults() {
    HapticFeedback.selectionClick();
    setState(() {
      _draft = AiAssistantTuning.defaults;
      _horizon = InvestmentHorizon.mediumTerm;
    });
  }

  Future<void> _apply() async {
    HapticFeedback.lightImpact().ignore();
    await widget.controller.updateAiTuning(
      _draft,
      horizon: _horizon,
      autoTradeEnabled: _autoTrade,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final ctrl = widget.controller;
    final currency = ctrl.portfolio.baseCurrency;
    final totalWealth = ctrl.totalWealthMinor;

    final baseCfg = ctrl.baseProfileConfig;
    final effectiveCfg = _draft.applyTo(baseCfg);
    final previewPlan = AiAssistantDiagnostics.previewPlanForTuning(
      state: ctrl.portfolio,
      candidateTuning: _draft,
      baseConfig: baseCfg,
      quotes: ctrl.quotes,
      fx: ctrl.fxRates,
      macro: ctrl.macroContext,
      fundamentals: ctrl.fundamentals,
      newsSentiment: ctrl.newsSentiment,
      candidateHorizon: _horizon,
    );

    final cashBufferMinor =
        (totalWealth * (effectiveCfg.minCashReservePct / 100.0)).round();
    final maxStockMinor =
        (totalWealth * (effectiveCfg.maxSinglePositionPct / 100.0)).round();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          key: const Key('ai_assistant_tuner_sheet'),
          children: [
            // Header bar (Airbnb modal header style)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tunerTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    key: const Key('ai_tuner_reset_button'),
                    onPressed: _resetToDefaults,
                    child: Text(l10n.tunerResetCta),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: StokkoColors.hairline(b)),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 24),
                children: [
                  Text(
                    l10n.tunerSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 1. How should your AI trade? (Ask first vs Autopilot)
                  Text(
                    l10n.tunerAutopilotSection,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (textScale >= 1.45)
                    Column(
                      children: [
                        _modeChoiceCard(
                          key: const Key('tuner_mode_ask_first'),
                          selected: !_autoTrade,
                          icon: Icons.touch_app_outlined,
                          title: l10n.tunerAskFirstTitle,
                          subtitle: l10n.tunerAskFirstDesc,
                          onTap: () => setState(() => _autoTrade = false),
                        ),
                        const SizedBox(height: 10),
                        _modeChoiceCard(
                          key: const Key('tuner_mode_autopilot'),
                          selected: _autoTrade,
                          icon: Icons.bolt_rounded,
                          title: l10n.tunerAutoTitle,
                          subtitle: l10n.tunerAutoDesc,
                          onTap: () => setState(() => _autoTrade = true),
                        ),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _modeChoiceCard(
                            key: const Key('tuner_mode_ask_first'),
                            selected: !_autoTrade,
                            icon: Icons.touch_app_outlined,
                            title: l10n.tunerAskFirstTitle,
                            subtitle: l10n.tunerAskFirstDesc,
                            onTap: () => setState(() => _autoTrade = false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _modeChoiceCard(
                            key: const Key('tuner_mode_autopilot'),
                            selected: _autoTrade,
                            icon: Icons.bolt_rounded,
                            title: l10n.tunerAutoTitle,
                            subtitle: l10n.tunerAutoDesc,
                            onTap: () => setState(() => _autoTrade = true),
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 20),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 18),

                  // 2. Risk Appetite (1..5 slider)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.riskDialTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_draft.riskLevel}/5 · ${AiConsumerLabels.riskLabel(l10n, _draft.riskLevel)}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AiConsumerLabels.riskDescription(l10n, _draft.riskLevel),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Slider.adaptive(
                    key: const Key('tuner_risk_slider'),
                    value: _draft.riskLevel.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: AiConsumerLabels.riskLabel(l10n, _draft.riskLevel),
                    onChanged: (val) {
                      final next = val.round().clamp(1, 5);
                      if (next == _draft.riskLevel) return;
                      HapticFeedback.selectionClick();
                      setState(() {
                        _draft = _draft.copyWith(
                          riskLevel: next,
                          clearCustomCashBuffer: true,
                          clearCustomMaxPosition: true,
                        );
                      });
                    },
                  ),

                  const SizedBox(height: 12),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 18),

                  // 3. Activity Tempo / Selectivity (1..5 slider)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.tempoDialTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: StokkoColors.subtleTrack(b),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${AiConsumerLabels.tempoLabel(l10n, _draft.activityTempo)} (≥${effectiveCfg.minBuyScoreThreshold}/100)',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: StokkoColors.ink(b),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tempoDialSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Slider.adaptive(
                    key: const Key('tuner_tempo_slider'),
                    value: _draft.activityTempo.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label:
                        AiConsumerLabels.tempoLabel(l10n, _draft.activityTempo),
                    onChanged: (val) {
                      final next = val.round().clamp(1, 5);
                      if (next == _draft.activityTempo) return;
                      HapticFeedback.selectionClick();
                      setState(() {
                        _draft = _draft.copyWith(activityTempo: next);
                      });
                    },
                  ),

                  const SizedBox(height: 12),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 18),

                  // 4. Time Horizon
                  Text(
                    l10n.onboardingHorizonLabel,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  HorizonSelectorBar(
                    selected: _horizon,
                    onSelected: (h) => setState(() => _horizon = h),
                  ),

                  const SizedBox(height: 20),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 18),

                  // 5. Cash Safety Buffer (0..50%)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.tunerCashBufferTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${effectiveCfg.minCashReservePct.toStringAsFixed(0)}% (~${MoneyFormatter.format(cashBufferMinor, currency)})',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tunerCashBufferSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Slider.adaptive(
                    key: const Key('tuner_cash_buffer_slider'),
                    value: effectiveCfg.minCashReservePct.clamp(0.0, 50.0),
                    min: 0,
                    max: 50,
                    divisions: 10,
                    onChanged: (val) {
                      final snapped = (val / 5.0).round() * 5.0;
                      setState(() {
                        _draft = _draft.copyWith(customCashBufferPct: snapped);
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  // 6. Max per Single Stock (10..25%)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.tunerMaxStockTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${effectiveCfg.maxSinglePositionPct.toStringAsFixed(0)}% (~${MoneyFormatter.format(maxStockMinor, currency)})',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tunerMaxStockSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Slider.adaptive(
                    key: const Key('tuner_max_stock_slider'),
                    value: effectiveCfg.maxSinglePositionPct.clamp(10.0, 25.0),
                    min: 10,
                    max: 25,
                    divisions: 3,
                    onChanged: (val) {
                      final snapped = ((val / 5.0).round() * 5.0).clamp(
                        10.0,
                        25.0,
                      );
                      setState(() {
                        _draft = _draft.copyWith(customMaxPositionPct: snapped);
                      });
                    },
                  ),

                  const SizedBox(height: 12),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 18),

                  // 7. Automatic Safety Net (Stop-Loss / Take-Profit) & Open Market Hours
                  Text(
                    l10n.tunerSafetyNetTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tunerSafetyNetSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AiSafetyNetPreset.values.map((preset) {
                      final selected = _draft.safetyNet == preset;
                      final isDark = b == Brightness.dark;
                      return InkWell(
                        key: Key('tuner_safetynet_${preset.name}'),
                        borderRadius: BorderRadius.circular(999),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _draft = _draft.copyWith(safetyNet: preset);
                          });
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? StokkoColors.ink(b)
                                : StokkoColors.subtleTrack(b),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AiConsumerLabels.safetyNetLabel(l10n, preset),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: selected
                                  ? (isDark
                                      ? StokkoColors.inkPrimaryLight
                                      : Colors.white)
                                  : StokkoColors.ink(b),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    key: const Key('tuner_open_markets_switch'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.tunerOpenMarketsTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      l10n.tunerOpenMarketsSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    value: _draft.effectiveOnlyOpenMarkets(
                      ctrl.portfolio.profileType,
                    ),
                    onChanged: ctrl.portfolio.profileType ==
                            InvestmentProfileType.dayTrading
                        ? null
                        : (v) => setState(
                              () => _draft = _draft.copyWith(
                                onlyOpenMarkets: v,
                              ),
                            ),
                  ),

                  const SizedBox(height: 8),
                  Divider(height: 1, color: StokkoColors.hairline(b)),
                  const SizedBox(height: 12),

                  // 8. Progressive disclosure: Switch base expert profile if desired
                  ListTile(
                    key: const Key('tuner_switch_base_strategy_tile'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      ProfileUiHelper.icon(ctrl.portfolio.profileType),
                      color: scheme.primary,
                    ),
                    title: Text(
                      l10n.tunerExpertModeTitle,
                      style: theme.textTheme.labelLarge,
                    ),
                    subtitle: Text(
                      ProfileUiHelper.title(l10n, ctrl.portfolio.profileType),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      // Zero Sheet-on-Sheet: close tuner before opening base profile sheet.
                      Navigator.of(context).pop();
                      showProfileSelectorSheet(context, controller: ctrl);
                    },
                  ),
                ],
              ),
            ),

            // Sticky Airbnb-style live-impact footer bar
            Container(
              decoration: BoxDecoration(
                color: StokkoColors.cardSurface(b),
                border: Border(
                  top: BorderSide(color: StokkoColors.hairline(b)),
                ),
              ),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 14),
              child: SafeArea(
                top: false,
                child: textScale >= 1.45
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${previewPlan.length} ${l10n.tunerPreviewReadyLabel}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: previewPlan.isNotEmpty
                                  ? StokkoColors.positive(b)
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            key: const Key('ai_tuner_apply_button'),
                            onPressed: _apply,
                            child: Text(l10n.tunerApplyWithIdeas),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${previewPlan.length} ${l10n.tunerPreviewReadyLabel}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: previewPlan.isNotEmpty
                                        ? StokkoColors.positive(b)
                                        : StokkoColors.ink(b),
                                  ),
                                ),
                                Text(
                                  '${AiConsumerLabels.riskLabel(l10n, _draft.riskLevel)} · ${effectiveCfg.minCashReservePct.toStringAsFixed(0)}% ${Localizations.localeOf(context).languageCode == 'da' ? 'kontant' : 'cash'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            key: const Key('ai_tuner_apply_button'),
                            onPressed: _apply,
                            child: Text(l10n.tunerApplyWithIdeas),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _modeChoiceCard({
    required Key key,
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final b = theme.brightness;
    final ink = StokkoColors.ink(b);

    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsetsDirectional.all(14),
        decoration: BoxDecoration(
          color: selected
              ? StokkoColors.subtleTrack(b)
              : StokkoColors.cardSurface(b),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? ink : StokkoColors.hairline(b),
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
