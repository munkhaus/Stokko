part of 'agent_cockpit_widgets.dart';

/// 4. Monzo Pots (Working Budget vs Locked Safe Pot) + Nest Sleep-Safe Limit Card
class MoneyPotsAndBudgetCard extends StatelessWidget {
  const MoneyPotsAndBudgetCard({
    super.key,
    required this.controller,
    required this.metrics,
    required this.isDa,
  });

  final StokkoController controller;
  final AgentCockpitMetrics metrics;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final currency = controller.portfolio.baseCurrency;
    final tuning = controller.portfolio.tuning;
    final total = math.max(1, metrics.totalWealthMinor);

    final lockedFlex = ((metrics.lockedPotMinor / total) * 100).round();
    final cashFlex = ((metrics.availableAgentCashMinor / total) * 100).round();
    final protectedFlex = ((metrics.protectedStocksMinor / total) * 100).round();
    final freeFlex = ((metrics.freeStocksMinor / total) * 100).round();

    final budgetMinor = (total * (tuning.agentBudgetPct / 100.0)).round();
    final lockedTargetMinor = math.max(0, total - budgetMinor);

    return Container(
      key: const Key('agent_money_pots_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Dine penge-krukker & budget'
                      : 'Money Pots & Working Budget',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                MoneyFormatter.format(metrics.totalWealthMinor, currency),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Stacked visual money bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (lockedFlex > 0)
                    Expanded(
                      flex: math.max(1, lockedFlex),
                      child: Container(color: StokkoColors.positive(b)),
                    ),
                  if (protectedFlex > 0)
                    Expanded(
                      flex: math.max(1, protectedFlex),
                      child: Container(color: scheme.primary),
                    ),
                  if (freeFlex > 0)
                    Expanded(
                      flex: math.max(1, freeFlex),
                      child: Container(color: StokkoColors.warning(b)),
                    ),
                  if (cashFlex > 0)
                    Expanded(
                      flex: math.max(1, cashFlex),
                      child: Container(color: StokkoColors.subtleTrack(b)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: StokkoColors.positive(b),
                label: isDa
                    ? 'Låst krukke: ${MoneyFormatter.format(lockedTargetMinor, currency)}'
                    : 'Locked pot: ${MoneyFormatter.format(lockedTargetMinor, currency)}',
              ),
              _LegendDot(
                color: scheme.primary,
                label: isDa
                    ? 'Beskyttede aktier: ${MoneyFormatter.format(metrics.protectedStocksMinor, currency)}'
                    : 'Protected stocks: ${MoneyFormatter.format(metrics.protectedStocksMinor, currency)}',
              ),
              _LegendDot(
                color: StokkoColors.warning(b),
                label: isDa
                    ? 'Frie aktier: ${MoneyFormatter.format(metrics.freeStocksMinor, currency)}'
                    : 'Free stocks: ${MoneyFormatter.format(metrics.freeStocksMinor, currency)}',
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 12),

          // Agent Working Budget slider (Monzo Pots)
          Row(
            children: [
              Expanded(
                child: Text(
                  isDa
                      ? 'Agentens arbejdsbudget'
                      : "Agent's working budget",
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                '${tuning.agentBudgetPct.round()}% (${MoneyFormatter.format(budgetMinor, currency)})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('agent_budget_slider'),
            value: tuning.agentBudgetPct,
            min: 20,
            max: 100,
            divisions: 16,
            onChanged: (v) {
              controller.updateAiTuning(
                tuning.copyWith(agentBudgetPct: v.roundToDouble()),
              );
            },
          ),
          Text(
            isDa
                ? 'Resten (${MoneyFormatter.format(lockedTargetMinor, currency)}) er låst i din trygge krukke og røres aldrig af agenten.'
                : 'The remaining ${MoneyFormatter.format(lockedTargetMinor, currency)} stays locked in your safe pot and is never spent.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 14),

          // Nest-style Sleep-Safe daily drop limit in currency
          Row(
            children: [
              Expanded(
                child: Text(
                  isDa ? 'Nattesøvn-grænse (dagsfald)' : 'Sleep-safe daily limit',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                '-${MoneyFormatter.format(metrics.sleepSafeDropMinor, currency)} (-${tuning.sleepSafeDailyDropPct.toStringAsFixed(1)}%)',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: StokkoColors.warning(b),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('agent_sleep_safe_slider'),
            value: tuning.sleepSafeDailyDropPct,
            min: 1.0,
            max: 10.0,
            divisions: 18,
            onChanged: (v) {
              controller.updateAiTuning(
                tuning.copyWith(
                  sleepSafeDailyDropPct: double.parse(v.toStringAsFixed(1)),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}

/// 5. Flighty & Tibber-inspired 4-Step Trade Radar with 1-tap Approve / Boost
class TradeRadarCard extends StatelessWidget {
  const TradeRadarCard({
    super.key,
    required this.controller,
    required this.metrics,
    required this.isDa,
  });

  final StokkoController controller;
  final AgentCockpitMetrics metrics;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final currency = controller.portfolio.baseCurrency;

    final steps = isDa
        ? const ['Scanner', 'Vurderer', 'Sikkerhed', 'Klar']
        : const ['Scanning', 'Scoring', 'Safety', 'Ready'];

    return Container(
      key: const Key('agent_trade_radar_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.radar_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa ? 'Handels-radar' : 'Trade Radar',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                isDa
                    ? 'Trin ${metrics.radarStep} af 4'
                    : 'Step ${metrics.radarStep} of 4',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Flighty 4-step progress strip
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 2.5,
                      color: (i + 1) <= metrics.radarStep
                          ? StokkoColors.positive(b)
                          : StokkoColors.subtleTrack(b),
                    ),
                  ),
                Flexible(
                  flex: 2,
                  child: Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (i + 1) <= metrics.radarStep
                              ? StokkoColors.positive(b)
                              : StokkoColors.subtleTrack(b),
                        ),
                        child: Center(
                          child: Icon(
                            (i + 1) < metrics.radarStep
                                ? Icons.check_rounded
                                : (i + 1) == metrics.radarStep
                                    ? Icons.bolt_rounded
                                    : Icons.circle,
                            size: (i + 1) <= metrics.radarStep ? 14 : 6,
                            color: (i + 1) <= metrics.radarStep
                                ? Colors.white
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        steps[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 12,
                          fontWeight: (i + 1) == metrics.radarStep
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: (i + 1) <= metrics.radarStep
                              ? StokkoColors.ink(b)
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),
          if (metrics.radarCandidates.isEmpty)
            Text(
              isDa
                  ? 'Ingen aktive kandidater lige nu — tjek dine No-Go zoner.'
                  : 'No active candidates right now — check your No-Go zones.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            ...metrics.radarCandidates.map((c) {
              final l10n = AppLocalizations.of(context)!;
              final accent = c.isReadyToTrade
                  ? StokkoColors.positive(b)
                  : scheme.primary;
              final assessment = controller.assessments[c.symbol];
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showStockDetailSheet(
                    context,
                    controller: controller,
                    symbol: c.symbol,
                    initialSide: c.suggestion?.side ?? TradeSide.buy,
                    initialShares: c.suggestion?.suggestedShares,
                  ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: StokkoColors.subtleTrack(b).withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: c.isReadyToTrade
                            ? accent.withValues(alpha: 0.45)
                            : StokkoColors.hairline(b),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.name} (${c.symbol})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 6),
                        TradeScoreThresholdSlider.forBuyOrCandidate(
                          key: Key('radar_score_slider_${c.symbol}'),
                          score: c.score,
                          requiredBuyScore: c.requiredScore,
                          l10n: l10n,
                          assessment: assessment,
                          isReadyToTrade: c.isReadyToTrade,
                        ),
                        if (c.suggestion != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isDa
                                      ? 'Klar: ${c.suggestion!.side == TradeSide.buy ? 'Køb' : 'Sælg'} ~${MoneyFormatter.format(c.suggestion!.suggestedAmountBaseMinor, currency)}'
                                      : 'Ready: ${c.suggestion!.side == TradeSide.buy ? 'Buy' : 'Sell'} ~${MoneyFormatter.format(c.suggestion!.suggestedAmountBaseMinor, currency)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                key: Key('radar_approve_${c.symbol}'),
                                onPressed: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  await HapticFeedback.mediumImpact();
                                  final ok = await controller
                                      .executeSingleSuggestion(c.suggestion!);
                                  if (!context.mounted || !ok) return;
                                  messenger.clearSnackBars();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isDa
                                            ? 'Handel godkendt for ${c.name}'
                                            : 'Trade approved for ${c.name}',
                                      ),
                                      action: SnackBarAction(
                                        label: isDa ? 'Fortryd' : 'Undo',
                                        onPressed: () {
                                          controller.undoLastTrade();
                                        },
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.bolt_rounded, size: 16),
                                label: Text(isDa ? 'Godkend' : 'Approve'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context)!;
              final requiredBuyScore =
                  controller.aiAssistantStatus.requiredBuyScore;
              final hasBelowBarInRadar = metrics.radarCandidates
                  .any((c) => c.score < c.requiredScore);
              if (hasBelowBarInRadar || metrics.radarCandidates.isEmpty) {
                return const SizedBox.shrink();
              }
              final tuning = controller.portfolio.tuning;
              final closestBelow = controller.quotesSortedByScore
                  .where((q) {
                    final a = controller.assessments[q.symbol];
                    if (a == null || a.score >= requiredBuyScore) return false;
                    return !tuning.blockedCategories.contains(q.category) &&
                        !tuning.blockedSymbols.contains(q.symbol);
                  })
                  .firstOrNull;
              if (closestBelow == null) return const SizedBox.shrink();
              final belowAssessment =
                  controller.assessments[closestBelow.symbol]!;
              return InkWell(
                key: Key('radar_below_bar_${closestBelow.symbol}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => showStockDetailSheet(
                  context,
                  controller: controller,
                  symbol: closestBelow.symbol,
                ),
                child: Container(
                  padding: const EdgeInsetsDirectional.all(12),
                  decoration: BoxDecoration(
                    color: StokkoColors.warning(b).withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: StokkoColors.warning(b).withValues(alpha: 0.30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.aiClosestCandidateHint}: ${closestBelow.name} (${closestBelow.symbol})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      TradeScoreThresholdSlider.forBuyOrCandidate(
                        key: Key('radar_below_slider_${closestBelow.symbol}'),
                        score: belowAssessment.score,
                        requiredBuyScore: requiredBuyScore,
                        l10n: l10n,
                        assessment: belowAssessment,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 6. Roborock No-Go Zones + Plum Taste Focus + Locked Holdings + Homey "If -> Then" Rules
class ZonesTasteAndRulesCard extends StatelessWidget {
  const ZonesTasteAndRulesCard({
    super.key,
    required this.controller,
    required this.isDa,
  });

  final StokkoController controller;
  final bool isDa;

  String _categoryLabel(MarketCategory cat) => switch (cat) {
        MarketCategory.danishC25 => isDa ? '🇩🇰 Danmark' : '🇩🇰 Denmark',
        MarketCategory.nordic => isDa ? '🇸🇪 Norden' : '🇸🇪 Nordic',
        MarketCategory.europe => isDa ? '🇪🇺 Europa' : '🇪🇺 Europe',
        MarketCategory.usTech => '🇺🇸 USA Tech',
        MarketCategory.asiaGlobal => isDa ? '🌏 Asien' : '🌏 Asia',
        MarketCategory.etf => isDa ? '🌍 ETF\'er' : '🌍 ETFs',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final tuning = controller.portfolio.tuning;
    final ownedSymbols = controller.portfolio.positions.keys.toList();

    return Container(
      key: const Key('agent_zones_rules_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Roborock No-Go Zones
          Row(
            children: [
              Icon(Icons.public_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Hjemmebane & No-Go zoner'
                      : 'Allowed Markets & No-Go Zones',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isDa
                ? 'Tryk på et marked for at slå det til eller fra for agenten.'
                : 'Tap any market to allow or block the agent from buying there.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MarketCategory.values.map((cat) {
              final allowed = !tuning.blockedCategories.contains(cat);
              return FilterChip(
                key: Key('zone_chip_${cat.name}'),
                selected: allowed,
                label: Text(_categoryLabel(cat)),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  controller.toggleCategoryZone(cat);
                },
              );
            }).toList(growable: false),
          ),

          const SizedBox(height: 16),
          // Plum Taste Focus
          Text(
            isDa ? 'Investerings-smag' : 'Investment Taste',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              (AiTasteFocus.balanced, isDa ? '🧠 AI blander' : '🧠 AI Blend'),
              (AiTasteFocus.dividend, isDa ? '💸 Udbytte' : '💸 Dividend'),
              (
                AiTasteFocus.steadyGiants,
                isDa ? '🛡️ Stabile kæmper' : '🛡️ Steady Giants'
              ),
              (AiTasteFocus.growth, isDa ? '🚀 Vækst' : '🚀 Growth'),
            ].map((item) {
              final selected = tuning.tasteFocus == item.$1;
              return ChoiceChip(
                key: Key('taste_chip_${item.$1.name}'),
                selected: selected,
                label: Text(item.$2),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  controller.updateAiTuning(
                    tuning.copyWith(tasteFocus: item.$1),
                  );
                },
              );
            }).toList(growable: false),
          ),

          // Locked Holdings (if user owns stocks)
          if (ownedSymbols.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              isDa
                  ? 'Fredede aktier (agenten må ikke sælge)'
                  : 'Locked Holdings (agent will never sell)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ownedSymbols.map((sym) {
                final locked = tuning.lockedSymbols.contains(sym);
                return FilterChip(
                  key: Key('lock_holding_$sym'),
                  selected: locked,
                  avatar: Icon(
                    locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                    size: 16,
                  ),
                  label: Text(sym),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    controller.toggleLockSymbol(sym);
                  },
                );
              }).toList(growable: false),
            ),
          ],

          const SizedBox(height: 16),
          Divider(height: 1, color: StokkoColors.hairline(b)),
          const SizedBox(height: 8),

          // Homey Flow "Hvis -> Så" simple rule switches
          Text(
            isDa ? 'Simple "Hvis → Så"-regler' : 'Simple "If → Then" Rules',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_pause_on_drop'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Hvis porteføljen falder kraftigt → Hold pause'
                  : 'If portfolio drops sharply → Pause new buys',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.pauseOnMarketDrop,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(pauseOnMarketDrop: v),
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_only_open_markets'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Hvis børsen er lukket → Vent til åbning'
                  : 'If exchange is closed → Wait for open',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.onlyOpenMarkets,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(onlyOpenMarkets: v),
            ),
          ),
          SwitchListTile.adaptive(
            key: const Key('rule_auto_safety_net'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              isDa
                  ? 'Ved nye køb → Sæt automatisk sikkerhedsnet'
                  : 'On new buys → Attach automatic safety net',
              style: theme.textTheme.bodyMedium,
            ),
            value: tuning.safetyNet != AiSafetyNetPreset.off,
            onChanged: (v) => controller.updateAiTuning(
              tuning.copyWith(
                safetyNet:
                    v ? AiSafetyNetPreset.standard : AiSafetyNetPreset.off,
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

/// 7. Wealthfront Path-inspired 12-Month Fan Projection Card in Base Currency
class ProjectionFanCard extends StatelessWidget {
  const ProjectionFanCard({
    super.key,
    required this.metrics,
    required this.currency,
    required this.isDa,
  });

  final AgentCockpitMetrics metrics;
  final PortfolioCurrency currency;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;

    return Container(
      key: const Key('agent_projection_fan_card'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: stokkoAirbnbCardDecoration(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_graph_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isDa
                      ? 'Forventet spænd (næste 12 mdr.)'
                      : 'Illustrative 12-month range',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 84,
            width: double.infinity,
            child: CustomPaint(
              painter: _ProjectionFanPainter(
                primary: scheme.primary,
                positive: StokkoColors.positive(b),
                negative: StokkoColors.negative(b),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Godt år' : 'Good year',
                  value:
                      '+${MoneyFormatter.format(metrics.fanGoodYearDeltaMinor, currency)}',
                  color: StokkoColors.positive(b),
                ),
              ),
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Typisk' : 'Typical',
                  value:
                      '+${MoneyFormatter.format(metrics.fanTypicalYearDeltaMinor, currency)}',
                  color: scheme.primary,
                ),
              ),
              Expanded(
                child: _FanStat(
                  label: isDa ? 'Dårligt år' : 'Tough year',
                  value: MoneyFormatter.format(
                    metrics.fanBadYearDeltaMinor,
                    currency,
                  ),
                  color: StokkoColors.negative(b),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isDa
                ? 'Forventet måneds-udsving: ±${MoneyFormatter.format(metrics.estimatedMonthlySwingMinor, currency)} · ca. ${metrics.estimatedTradesPerMonth} handler/md (illustrative estimater).'
                : 'Typical monthly swing: ±${MoneyFormatter.format(metrics.estimatedMonthlySwingMinor, currency)} · ~${metrics.estimatedTradesPerMonth} trades/mo (illustrative).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _FanStat extends StatelessWidget {
  const _FanStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ProjectionFanPainter extends CustomPainter {
  _ProjectionFanPainter({
    required this.primary,
    required this.positive,
    required this.negative,
  });

  final Color primary;
  final Color positive;
  final Color negative;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final startY = h * 0.56;

    // Upper & lower cone fill
    final fanPath = Path()
      ..moveTo(0, startY)
      ..quadraticBezierTo(w * 0.5, h * 0.28, w, h * 0.10)
      ..lineTo(w, h * 0.90)
      ..quadraticBezierTo(w * 0.5, h * 0.72, 0, startY)
      ..close();

    canvas.drawPath(
      fanPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            positive.withValues(alpha: 0.24),
            primary.withValues(alpha: 0.14),
            negative.withValues(alpha: 0.18),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Typical median curve
    final midPath = Path()
      ..moveTo(0, startY)
      ..quadraticBezierTo(w * 0.52, h * 0.45, w, h * 0.34);
    canvas.drawPath(
      midPath,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Start & end dots
    canvas.drawCircle(Offset(4, startY), 4, Paint()..color = primary);
    canvas.drawCircle(Offset(w - 4, h * 0.34), 4.5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _ProjectionFanPainter oldDelegate) => false;
}
