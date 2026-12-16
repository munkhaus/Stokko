import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/market_intelligence.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/profile_selector_sheet.dart';
import '../../shared/widgets/signal_widgets.dart';
import '../../shared/widgets/stokko_formatters.dart';
import '../../shared/widgets/trade_explanation_visuals.dart';
import '../trade/stock_detail_sheet.dart';

/// Tab 3: Horizon-Aware Quantitative Evaluation Engine & Wealth Optimizer.
class SignalsScreen extends StatelessWidget {
  const SignalsScreen({super.key, required this.controller});

  final StokkoController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final portfolio = controller.portfolio;
    final currency = portfolio.baseCurrency;
    final macro = controller.macroContext;
    final plan = controller.wealthPlan;
    final ranked = controller.quotesSortedByScore;

    final regimeLabel = switch (macro.regime) {
      MacroRegime.riskOn => l10n.macroRegimeRiskOn,
      MacroRegime.neutral => l10n.macroRegimeNeutral,
      MacroRegime.elevatedFear => l10n.macroRegimeElevatedFear,
    };
    final regimeColor = switch (macro.regime) {
      MacroRegime.riskOn => StokkoColors.positive(b),
      MacroRegime.neutral => scheme.primary,
      MacroRegime.elevatedFear => StokkoColors.warning(b),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.signalEngineTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        children: [
          Text(
            l10n.signalEngineSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          HorizonSelectorBar(
            selected: portfolio.horizon,
            onSelected: controller.setHorizon,
          ),
          const SizedBox(height: 6),
          Text(
            StokkoLabels.horizonSubtitle(l10n, portfolio.horizon),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ActiveProfilePill(controller: controller),
          ),
          const SizedBox(height: 12),
          Card(
            key: const Key('macro_compass_card'),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.macroCardTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    regimeLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: regimeColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      Text(
                        'VIX ${macro.vixLevel.toStringAsFixed(1)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        '10Y ${macro.treasury10yPct.toStringAsFixed(2)}%',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        '10Y-2Y ${macro.yieldSpread10y2yPct >= 0 ? '+' : ''}${macro.yieldSpread10y2yPct.toStringAsFixed(2)}%',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        macro.source,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppDisclaimerBanner(message: l10n.disclaimerShort),
          AppSectionHeader(title: l10n.wealthOptimizerTitle),
          if (plan.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(14),
                child: Text(
                  l10n.wealthOptimizerEmpty,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 12),
              child: AppPrimaryButton(
                key: const Key('execute_full_plan_button'),
                label: '${l10n.executeFullPlanCta} (${plan.length})',
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final count = await controller.executeWealthPlan();
                  if (!context.mounted || count == 0) return;
                  messenger.clearSnackBars();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('${l10n.planExecutedNotice} ($count)'),
                      action: SnackBarAction(
                        label: l10n.undoAction,
                        onPressed: () {
                          controller.undoLastTrade();
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            ...plan.map((action) {
              final isBuy = action.side == TradeSide.buy;
              final accent = StokkoLabels.stanceColor(context, action.stance);
              final requiredBuyScore =
                  controller.aiAssistantStatus.requiredBuyScore;
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${action.symbol} · ${isBuy ? l10n.buyTab : l10n.sellTab}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: accent),
                                  ),
                                  Text(
                                    '${l10n.currentWeightLabel} ${action.currentWeightPct}% · ${l10n.targetWeightLabel} ${action.targetWeightPct}%',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              key: Key('plan_trade_${action.symbol}'),
                              onPressed: () => showStockDetailSheet(
                                context,
                                controller: controller,
                                symbol: action.symbol,
                                initialSide: action.side,
                                initialShares: action.suggestedShares,
                              ),
                              child: Text(l10n.applyPlanAction),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${action.suggestedShares.toStringAsFixed(2)} ${l10n.sharesUnit} (~${MoneyFormatter.format(action.suggestedAmountBaseMinor, currency)})',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        TradeScoreThresholdSlider.forSuggestion(
                          suggestion: action,
                          requiredBuyScore: requiredBuyScore,
                          l10n: l10n,
                          assessment: controller.assessments[action.symbol],
                          showDriverSummary: true,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
          AppSectionHeader(title: l10n.signalEngineTitle),
          ...ranked.map((quote) {
            final a = controller.assessments[quote.symbol]!;
            final requiredBuyScore =
                controller.aiAssistantStatus.requiredBuyScore;
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Card(
                child: InkWell(
                  key: Key('signal_card_${quote.symbol}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => showStockDetailSheet(
                    context,
                    controller: controller,
                    symbol: quote.symbol,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            TickerAvatar(
                              symbol: quote.symbol,
                              category: quote.category,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    quote.symbol,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    quote.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SignalScoreGauge(assessment: a, size: 52),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TradeScoreThresholdSlider.forBuyOrCandidate(
                          score: a.score,
                          requiredBuyScore: requiredBuyScore,
                          l10n: l10n,
                          showScoreInHeader: false,
                          showDriverSummary: false,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SignalBadge(assessment: a, compact: true),
                            Text(
                              '${l10n.targetWeightLabel}: ${a.targetAllocationPct}%',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              '${l10n.expectedReturnLabel}: ${MoneyFormatter.formatPct(a.expectedHorizonReturnPct)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: a.expectedHorizonReturnPct >= 0
                                    ? StokkoColors.positive(b)
                                    : StokkoColors.negative(b),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          StokkoLabels.decisionExplanation(
                            l10n,
                            a,
                            isDanish: controller.locale.languageCode == 'da',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
