import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/services/live_market_client.dart';
import '../../core/services/stokko_controller.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/trade_explanation_visuals.dart';
import '../trade/stock_detail_sheet.dart';
import 'trade_time_format.dart';

/// Tab 4: Simulated Trade Ledger, CSV Export, Fictional Wealth Controls & Free API Config.
class TradesAndSettingsScreen extends StatefulWidget {
  const TradesAndSettingsScreen({super.key, required this.controller});

  final StokkoController controller;

  @override
  State<TradesAndSettingsScreen> createState() =>
      _TradesAndSettingsScreenState();
}

class _TradesAndSettingsScreenState extends State<TradesAndSettingsScreen> {
  late TextEditingController _finnhubController;
  late TextEditingController _twelveDataController;
  bool _showAllTrades = false;
  TradeSide? _sideFilter;

  @override
  void initState() {
    super.initState();
    _finnhubController = TextEditingController(
      text: widget.controller.apiConfig.finnhubApiKey,
    );
    _twelveDataController = TextEditingController(
      text: widget.controller.apiConfig.twelveDataApiKey,
    );
  }

  @override
  void dispose() {
    _finnhubController.dispose();
    _twelveDataController.dispose();
    super.dispose();
  }

  Future<void> _exportCsv() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final csv = widget.controller.exportLedgerCsv();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.csvCopied)));
  }

  Future<void> _exportBackupJson() async {
    final isDa = widget.controller.locale.languageCode == 'da';
    final messenger = ScaffoldMessenger.of(context);
    final raw = await widget.controller.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: raw));
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isDa
              ? 'Backup gemt som stokko_backup.json og kopieret til udklipsholder.'
              : 'Backup saved as stokko_backup.json and copied to clipboard.',
        ),
      ),
    );
  }

  Future<void> _showRestoreBackupDialog() async {
    final isDa = widget.controller.locale.languageCode == 'da';
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final pasteController = TextEditingController();

    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final clipText = clip?.text?.trim() ?? '';
    if (clipText.startsWith('{') && clipText.contains('"portfolio"')) {
      pasteController.text = clipText;
    }
    if (!mounted) {
      pasteController.dispose();
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDa ? 'Gendan backup (JSON)' : 'Restore backup (JSON)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isDa
                  ? 'Indsæt din backup-JSON nedenfor, eller gendan direkte fra stokko_backup.json på enheden.'
                  : 'Paste your backup JSON below, or restore directly from stokko_backup.json on device.',
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('restore_backup_input'),
              controller: pasteController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: isDa ? 'Backup JSON' : 'Backup JSON',
                hintText: '{"portfolio": ...}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancelAction),
          ),
          TextButton(
            key: const Key('restore_backup_from_file_btn'),
            onPressed: () => Navigator.of(ctx).pop('file'),
            child: Text(isDa ? 'Hent fra fil' : 'From file'),
          ),
          FilledButton(
            key: const Key('restore_backup_confirm_btn'),
            onPressed: () => Navigator.of(ctx).pop('json'),
            child: Text(isDa ? 'Gendan' : 'Restore'),
          ),
        ],
      ),
    );

    final pasted = pasteController.text;
    pasteController.dispose();
    if (action == null) return;

    final ok = action == 'file'
        ? await widget.controller.restoreFromBackupFile()
        : await widget.controller.importBackupJson(pasted);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isDa ? 'Backup gendannet!' : 'Backup restored!')
              : (isDa
                  ? 'Kunne ikke læse backup (ugyldig JSON eller ingen fil fundet).'
                  : 'Could not read backup (invalid JSON or file not found).'),
        ),
      ),
    );
  }

  Future<void> _showResetDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final currency = widget.controller.portfolio.baseCurrency;
    final fieldController = TextEditingController(
      text: (widget.controller.portfolio.startingCapitalMinor ~/ 100).toString(),
    );
    final confirmed = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resetWealthCta),
        content: TextField(
          key: const Key('reset_wealth_input'),
          controller: fieldController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.newCapitalPrompt,
            suffixText: currency.isoCode,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancelAction),
          ),
          FilledButton(
            key: const Key('reset_wealth_confirm'),
            onPressed: () {
              final cleaned = fieldController.text
                  .replaceAll(' ', '')
                  .replaceAll('.', '')
                  .replaceAll(',', '');
              final major = int.tryParse(cleaned) ?? 100000;
              Navigator.of(ctx).pop(major.clamp(1000, 100000000) * 100);
            },
            child: Text(l10n.saveAction),
          ),
        ],
      ),
    );
    fieldController.dispose();
    if (confirmed != null) {
      await widget.controller.resetPortfolio(newStartingCapitalMinor: confirmed);
    }
  }

  Future<void> _saveApiKeys() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await widget.controller.updateApiConfig(
      MarketApiConfig(
        finnhubApiKey: _finnhubController.text.trim(),
        twelveDataApiKey: _twelveDataController.text.trim(),
      ),
    );
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.apiKeysSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final portfolio = widget.controller.portfolio;
    final currency = portfolio.baseCurrency;
    final trades = portfolio.trades;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final requiredBuyScore =
        widget.controller.aiAssistantStatus.requiredBuyScore;
    final isDa = widget.controller.locale.languageCode == 'da';
    final unrealizedMinor = portfolio.totalUnrealizedPnlMinor(
      widget.controller.quotes,
      widget.controller.fxRates,
    );
    final realizedMinor = portfolio.realizedPnlMinor;
    final feesMinor = portfolio.totalFeesPaidMinor;
    final nowLocal = DateTime.now();
    final buyCountTotal =
        trades.where((t) => t.side == TradeSide.buy).length;
    final sellCountTotal = trades.length - buyCountTotal;
    final showSideFilter = buyCountTotal > 0 && sellCountTotal > 0;
    final activeSideFilter = showSideFilter ? _sideFilter : null;
    final filteredTrades = activeSideFilter == null
        ? trades
        : trades.where((t) => t.side == activeSideFilter).toList(growable: false);
    final visibleTrades = _showAllTrades
        ? filteredTrades
        : filteredTrades.take(15).toList(growable: false);
    final dayGroups = TradeTimeFormat.groupTradesByLocalDay(visibleTrades);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navTrades)),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 32),
        children: [
          if (textScale >= 1.5)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 4, bottom: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.tradeHistoryTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('export_csv_button'),
                    onPressed: _exportCsv,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(l10n.exportCsv),
                  ),
                ],
              ),
            )
          else
            AppSectionHeader(
              title: l10n.tradeHistoryTitle,
              trailing: TextButton.icon(
                key: const Key('export_csv_button'),
                onPressed: _exportCsv,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(l10n.exportCsv),
              ),
            ),
          if (trades.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Text(
                  l10n.noTradesYet,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            if (showSideFilter)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _TradeFilterPill(
                      key: const Key('trade_filter_all'),
                      label: isDa
                          ? 'Alle (${trades.length})'
                          : 'All (${trades.length})',
                      selected: activeSideFilter == null,
                      activeColor: scheme.primary,
                      onTap: () => setState(() => _sideFilter = null),
                    ),
                    _TradeFilterPill(
                      key: const Key('trade_filter_buy'),
                      label: '${l10n.buyTab} ($buyCountTotal)',
                      selected: activeSideFilter == TradeSide.buy,
                      activeColor: StokkoColors.positive(b),
                      onTap: () => setState(() => _sideFilter = TradeSide.buy),
                    ),
                    _TradeFilterPill(
                      key: const Key('trade_filter_sell'),
                      label: '${l10n.sellTab} ($sellCountTotal)',
                      selected: activeSideFilter == TradeSide.sell,
                      activeColor: StokkoColors.negative(b),
                      onTap: () => setState(() => _sideFilter = TradeSide.sell),
                    ),
                  ],
                ),
              ),
            if (filteredTrades.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(16),
                  child: Text(
                    _sideFilter == TradeSide.buy
                        ? (isDa ? 'Ingen køb endnu.' : 'No buys yet.')
                        : (isDa ? 'Ingen salg endnu.' : 'No sells yet.'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              for (final group in dayGroups) ...[
                Padding(
                  key: Key('trade_day_header_${group.dayKey}'),
                  padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 2, 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              TradeTimeFormat.formatDayHeader(
                                group.dayLocal,
                                nowLocal: nowLocal,
                                isDa: isDa,
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        TradeTimeFormat.formatDaySummary(
                          buyCount: group.buyCount,
                          sellCount: group.sellCount,
                          isDa: isDa,
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                ...group.trades.map((t) {
                  final isBuy = t.side == TradeSide.buy;
                  final sideColor = isBuy
                      ? StokkoColors.positive(b)
                      : StokkoColors.negative(b);
                  final timestampLabel = TradeTimeFormat.formatTradeTimestamp(
                    t.timestampUtc.toLocal(),
                    nowLocal: nowLocal,
                    isDa: isDa,
                  );
                  final leftInfo = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: sideColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              (isBuy ? l10n.buyTab : l10n.sellTab)
                                  .toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: sideColor,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          Text(
                            t.symbol,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (t.executedByAi)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '✦ ${l10n.aiTradeBadgeLabel}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        key: Key('trade_timestamp_${t.id}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: timestampLabel,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        ' · ${t.shares.toStringAsFixed(2)} ${l10n.sharesUnit} @ ${MoneyFormatter.format(t.executionPriceNativeMinor, t.nativeCurrency)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                  final rightAmounts = Column(
                    crossAxisAlignment: textScale >= 1.5
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    children: [
                      Text(
                        MoneyFormatter.format(t.netBaseMinor, currency),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (!isBuy)
                        Text(
                          '${l10n.realizedPnl}: ${MoneyFormatter.format(t.realizedPnlBaseMinor, currency, showSign: true)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: t.realizedPnlBaseMinor >= 0
                                ? StokkoColors.positive(b)
                                : StokkoColors.negative(b),
                          ),
                        ),
                    ],
                  );
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 6),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: InkWell(
                        key: Key('trade_history_card_${t.id}'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showTradeExplanationSheet(
                          context,
                          controller: widget.controller,
                          trade: t,
                          onOpenStockDetail: () => showStockDetailSheet(
                            context,
                            controller: widget.controller,
                            symbol: t.symbol,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (textScale >= 1.5) ...[
                                leftInfo,
                                const SizedBox(height: 4),
                                rightAmounts,
                              ] else
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: leftInfo),
                                    const SizedBox(width: 8),
                                    rightAmounts,
                                  ],
                                ),
                              const SizedBox(height: 6),
                              TradeScoreThresholdSlider.forExecutedTrade(
                                trade: t,
                                requiredBuyScore: requiredBuyScore,
                                l10n: l10n,
                                liveAssessment:
                                    widget.controller.assessments[t.symbol],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            if (filteredTrades.length > 15)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('toggle_all_trades_button'),
                  onPressed: () =>
                      setState(() => _showAllTrades = !_showAllTrades),
                  child: Text(
                    _showAllTrades
                        ? (isDa ? 'Vis færre' : 'Show fewer')
                        : (isDa
                            ? 'Vis alle ${filteredTrades.length} handler'
                            : 'Show all ${filteredTrades.length} trades'),
                  ),
                ),
              ),
          ],
          AppSectionHeader(title: l10n.adjustWealthTitle),
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('topup_cash_button'),
                        onPressed: () =>
                            widget.controller.depositVirtualCash(2500000),
                        icon: const Icon(Icons.add_circle_outline),
                        label: Text(l10n.topUpCashCta),
                      ),
                      OutlinedButton.icon(
                        key: const Key('reset_wealth_button'),
                        onPressed: _showResetDialog,
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: Text(l10n.resetWealthCta),
                      ),
                    ],
                  ),
                  if (trades.isNotEmpty) ...[
                    const Divider(height: 20),
                    Wrap(
                      key: const Key('trade_ledger_summary_card'),
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _LedgerStatPill(
                          label: isDa ? 'Handler' : 'Trades',
                          value: '${trades.length}',
                          valueColor: scheme.onSurface,
                        ),
                        _LedgerStatPill(
                          label: isDa ? 'Urealiseret' : 'Unrealized',
                          value: MoneyFormatter.format(
                            unrealizedMinor,
                            currency,
                            showSign: true,
                          ),
                          valueColor: unrealizedMinor >= 0
                              ? StokkoColors.positive(b)
                              : StokkoColors.negative(b),
                        ),
                        _LedgerStatPill(
                          label: l10n.realizedPnl,
                          value: MoneyFormatter.format(
                            realizedMinor,
                            currency,
                            showSign: true,
                          ),
                          valueColor: realizedMinor >= 0
                              ? StokkoColors.positive(b)
                              : StokkoColors.negative(b),
                        ),
                        _LedgerStatPill(
                          label: isDa ? 'Gebyrer' : 'Fees',
                          value: MoneyFormatter.format(feesMinor, currency),
                          valueColor: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          AppSectionHeader(title: l10n.settingsTitle),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('fee_toggle_switch'),
                  title: Text(l10n.feeToggleTitle),
                  subtitle: Text(l10n.feeToggleSubtitle),
                  value: portfolio.feeEnabled,
                  onChanged: widget.controller.setFeeEnabled,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  key: const Key('theme_toggle_switch'),
                  title: Text(l10n.themeLabel),
                  value: widget.controller.themeMode == ThemeMode.dark,
                  onChanged: (dark) => widget.controller
                      .setThemeMode(dark ? ThemeMode.dark : ThemeMode.light),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.languageLabel,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      ChoiceChip(
                        key: const Key('lang_chip_da'),
                        label: const Text('DA'),
                        selected:
                            widget.controller.locale.languageCode == 'da',
                        onSelected: (_) =>
                            widget.controller.setLocale(const Locale('da')),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        key: const Key('lang_chip_en'),
                        label: const Text('EN'),
                        selected:
                            widget.controller.locale.languageCode == 'en',
                        onSelected: (_) =>
                            widget.controller.setLocale(const Locale('en')),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('export_backup_json_button'),
                        onPressed: _exportBackupJson,
                        icon: const Icon(Icons.backup_outlined, size: 18),
                        label: Text(isDa ? 'Gem backup (JSON)' : 'Save backup (JSON)'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('restore_backup_json_button'),
                        onPressed: _showRestoreBackupDialog,
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: Text(isDa ? 'Gendan backup' : 'Restore backup'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppSectionHeader(title: l10n.freeApisTitle),
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.freeApisSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('finnhub_key_field'),
                    controller: _finnhubController,
                    decoration: InputDecoration(
                      labelText: l10n.finnhubKeyLabel,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('twelvedata_key_field'),
                    controller: _twelveDataController,
                    decoration: InputDecoration(
                      labelText: l10n.twelveDataKeyLabel,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    key: const Key('save_api_keys_button'),
                    label: l10n.saveApiKeys,
                    onPressed: _saveApiKeys,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppDisclaimerBanner(message: l10n.disclaimerFull),
        ],
      ),
    );
  }
}

class _TradeFilterPill extends StatelessWidget {
  const _TradeFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected
          ? activeColor.withValues(alpha: 0.16)
          : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 11,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.6)
                  : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? activeColor : scheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerStatPill extends StatelessWidget {
  const _LedgerStatPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextSpan(
            text: value,
            style: theme.textTheme.labelMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
