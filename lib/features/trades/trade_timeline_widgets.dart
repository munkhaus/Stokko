import 'package:flutter/material.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/paper_portfolio.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/domain/stock_quote.dart';
import '../../core/theme/stokko_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/fintech_visuals.dart';
import '../../shared/widgets/trade_explanation_visuals.dart';
import 'trade_time_format.dart';

/// Semantic color and icon palette for each [TradeRecencyTier] in light and dark mode.
class TradeRecencyStyle {
  const TradeRecencyStyle({
    required this.color,
    required this.icon,
    required this.showLiveDot,
  });

  final Color color;
  final IconData icon;
  final bool showLiveDot;

  static TradeRecencyStyle forTier(
    TradeRecencyTier tier,
    Brightness brightness,
    ColorScheme scheme,
  ) {
    final isDark = brightness == Brightness.dark;
    return switch (tier) {
      TradeRecencyTier.justNow => TradeRecencyStyle(
          color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
          icon: Icons.bolt_rounded,
          showLiveDot: true,
        ),
      TradeRecencyTier.lastHour => TradeRecencyStyle(
          color: isDark ? const Color(0xFF22D3EE) : const Color(0xFF0891B2),
          icon: Icons.bolt_rounded,
          showLiveDot: false,
        ),
      TradeRecencyTier.today => TradeRecencyStyle(
          color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
          icon: Icons.wb_sunny_outlined,
          showLiveDot: false,
        ),
      TradeRecencyTier.yesterday => TradeRecencyStyle(
          color: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
          icon: Icons.nights_stay_outlined,
          showLiveDot: false,
        ),
      TradeRecencyTier.thisWeek => TradeRecencyStyle(
          color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          icon: Icons.date_range_rounded,
          showLiveDot: false,
        ),
      TradeRecencyTier.older => TradeRecencyStyle(
          color: scheme.onSurfaceVariant,
          icon: Icons.history_rounded,
          showLiveDot: false,
        ),
    };
  }
}

/// Compact consumer filter bar with color-coded time-window pills (`1T`, `I dag`, `I går`, `1U`, `Alle`),
/// a visual Buy-vs-Sell proportion bar, and ▲ Buy / ▼ Sell quick toggles.
class TradeActivityFilterBar extends StatelessWidget {
  const TradeActivityFilterBar({
    super.key,
    required this.trades,
    required this.nowLocal,
    required this.selectedWindow,
    required this.selectedSide,
    required this.isDa,
    required this.l10n,
    required this.onWindowChanged,
    required this.onSideChanged,
  });

  final List<TradeRecord> trades;
  final DateTime nowLocal;
  final TradeTimeWindow selectedWindow;
  final TradeSide? selectedSide;
  final bool isDa;
  final AppLocalizations l10n;
  final ValueChanged<TradeTimeWindow> onWindowChanged;
  final ValueChanged<TradeSide?> onSideChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final isDark = b == Brightness.dark;

    int countForWindow(TradeTimeWindow w) => trades
        .where(
          (t) => TradeTimeFormat.matchesWindow(
            t.timestampUtc.toLocal(),
            w,
            nowLocal: nowLocal,
          ),
        )
        .length;

    final lastHourCount = countForWindow(TradeTimeWindow.lastHour);
    final todayCount = countForWindow(TradeTimeWindow.today);
    final yesterdayCount = countForWindow(TradeTimeWindow.yesterday);
    final weekCount = countForWindow(TradeTimeWindow.oneWeek);
    final buyCount = trades.where((t) => t.side == TradeSide.buy).length;
    final sellCount = trades.length - buyCount;

    final windowSpecs = <(TradeTimeWindow, int, Color, bool)>[
      (TradeTimeWindow.all, trades.length, scheme.primary, false),
      (
        TradeTimeWindow.lastHour,
        lastHourCount,
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        lastHourCount > 0,
      ),
      (
        TradeTimeWindow.today,
        todayCount,
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        false,
      ),
      (
        TradeTimeWindow.yesterday,
        yesterdayCount,
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        false,
      ),
      (
        TradeTimeWindow.oneWeek,
        weekCount,
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
        false,
      ),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (window, count, color, liveDot) in windowSpecs) ...[
                  _ActivityPill(
                    key: Key('trade_window_${window.name}'),
                    label: TradeTimeFormat.windowLabel(window, isDa: isDa),
                    count: count,
                    selected: selectedWindow == window,
                    activeColor: color,
                    showLiveDot: liveDot,
                    onTap: () => onWindowChanged(window),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          if (buyCount > 0 && sellCount > 0) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 5,
                child: Row(
                  children: [
                    Expanded(
                      flex: buyCount,
                      child: Container(color: StokkoColors.positive(b)),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      flex: sellCount,
                      child: Container(color: StokkoColors.negative(b)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ActivityPill(
                    key: const Key('trade_filter_all'),
                    label: isDa ? 'Alle' : 'All',
                    count: trades.length,
                    selected: selectedSide == null,
                    activeColor: scheme.primary,
                    onTap: () => onSideChanged(null),
                  ),
                  const SizedBox(width: 6),
                  _ActivityPill(
                    key: const Key('trade_filter_buy'),
                    label: '↑ ${l10n.buyTab}',
                    count: buyCount,
                    selected: selectedSide == TradeSide.buy,
                    activeColor: StokkoColors.positive(b),
                    onTap: () => onSideChanged(TradeSide.buy),
                  ),
                  const SizedBox(width: 6),
                  _ActivityPill(
                    key: const Key('trade_filter_sell'),
                    label: '↓ ${l10n.sellTab}',
                    count: sellCount,
                    selected: selectedSide == TradeSide.sell,
                    activeColor: StokkoColors.negative(b),
                    onTap: () => onSideChanged(TradeSide.sell),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityPill extends StatelessWidget {
  const _ActivityPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.activeColor,
    required this.onTap,
    this.showLiveDot = false,
  });

  final String label;
  final int count;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  final bool showLiveDot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? activeColor : scheme.onSurfaceVariant;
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
            horizontal: 10,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.65)
                  : scheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLiveDot) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                '$label ($count)',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visual timeline day header with color-coded recency pill and buy/sell micro-badges.
class TradeDaySectionHeader extends StatelessWidget {
  const TradeDaySectionHeader({
    super.key,
    required this.group,
    required this.nowLocal,
    required this.isDa,
  });

  final TradeDayGroup group;
  final DateTime nowLocal;
  final bool isDa;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final latestLocal = group.trades.first.timestampUtc.toLocal();
    final tier = TradeTimeFormat.recencyTierOf(latestLocal, nowLocal: nowLocal);
    final style = TradeRecencyStyle.forTier(tier, b, scheme);

    return Padding(
      key: Key('trade_day_header_${group.dayKey}'),
      padding: const EdgeInsetsDirectional.fromSTEB(0, 6, 0, 5),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 9,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: style.color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (style.showLiveDot) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: style.color,
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: style.color.withValues(alpha: 0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ] else ...[
                  Icon(style.icon, size: 13, color: style.color),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    TradeTimeFormat.formatDayHeader(
                      group.dayLocal,
                      nowLocal: nowLocal,
                      isDa: isDa,
                    ),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: style.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              if (group.buyCount > 0)
                _DayCountChip(
                  text: isDa
                      ? '▲ ${group.buyCount} køb'
                      : '▲ ${group.buyCount} ${group.buyCount == 1 ? 'buy' : 'buys'}',
                  color: StokkoColors.positive(b),
                ),
              if (group.sellCount > 0)
                _DayCountChip(
                  text: isDa
                      ? '▼ ${group.sellCount} salg'
                      : '▼ ${group.sellCount} ${group.sellCount == 1 ? 'sell' : 'sells'}',
                  color: StokkoColors.negative(b),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCountChip extends StatelessWidget {
  const _DayCountChip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// Consumer-grade trade card (Trade Republic / Revolut / Robinhood inspired) with:
/// - Branded [TickerAvatar] + directional ▲/▼ badge
/// - Color-coded recency heat pill (`Lige nu`, `12 min siden`, `1 time siden`, `I går`) + exact clock
/// - Live "siden køb" performance pill on buys and realized PnL pill on sells
/// - Visual 0–100 score-vs-requirement bar
class ConsumerTradeTimelineCard extends StatelessWidget {
  const ConsumerTradeTimelineCard({
    super.key,
    required this.trade,
    required this.quote,
    required this.liveAssessment,
    required this.currency,
    required this.requiredBuyScore,
    required this.nowLocal,
    required this.isDa,
    required this.l10n,
    required this.onTap,
    this.isFirstInGroup = false,
    this.isLastInGroup = false,
  });

  final TradeRecord trade;
  final StockQuote? quote;
  final StockSignalAssessment? liveAssessment;
  final PortfolioCurrency currency;
  final int requiredBuyScore;
  final DateTime nowLocal;
  final bool isDa;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final b = theme.brightness;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isBuy = trade.side == TradeSide.buy;
    final sideColor =
        isBuy ? StokkoColors.positive(b) : StokkoColors.negative(b);

    final localTime = trade.timestampUtc.toLocal();
    final tier = TradeTimeFormat.recencyTierOf(localTime, nowLocal: nowLocal);
    final recencyStyle = TradeRecencyStyle.forTier(tier, b, scheme);
    final relativeLabel = TradeTimeFormat.formatRelativeBadge(
      localTime,
      nowLocal: nowLocal,
      isDa: isDa,
    );
    final clockLabel = TradeTimeFormat.formatExactClock(localTime, isDa: isDa);

    // For buys, compute live return since this exact buy execution price.
    double? sinceBuyPct;
    if (isBuy &&
        quote != null &&
        trade.executionPriceNativeMinor > 0 &&
        quote!.currency == trade.nativeCurrency) {
      sinceBuyPct =
          ((quote!.priceMinor - trade.executionPriceNativeMinor) /
                  trade.executionPriceNativeMinor) *
              100.0;
    }

    final avatar = SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          TickerAvatar(
            symbol: trade.symbol,
            category: quote?.category ?? MarketCategory.europe,
            size: 38,
          ),
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: sideColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: StokkoColors.cardSurface(b),
                  width: 1.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                isBuy
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 10,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    final recencyPill = Container(
      key: Key('trade_timestamp_${trade.id}'),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: recencyStyle.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (recencyStyle.showLiveDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: recencyStyle.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ] else ...[
            Icon(recencyStyle.icon, size: 11, color: recencyStyle.color),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              '$relativeLabel · $clockLabel',
              style: theme.textTheme.labelSmall?.copyWith(
                color: recencyStyle.color,
                fontWeight: FontWeight.w800,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    final leftInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              isBuy ? l10n.buyTab : l10n.sellTab,
              style: theme.textTheme.labelMedium?.copyWith(
                color: sideColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              trade.symbol,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (trade.executedByAi)
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 6,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '✦ ${l10n.aiTradeBadgeLabel}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 1),
        Text(
          '${trade.shares.toStringAsFixed(2)} ${l10n.sharesUnit} @ ${MoneyFormatter.format(trade.executionPriceNativeMinor, trade.nativeCurrency)}',
          maxLines: textScale >= 1.5 ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );

    final rightAmount = Text(
      MoneyFormatter.format(trade.netBaseMinor, currency),
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );

    final visualBadgesStrip = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        recencyPill,
        if (!isBuy)
          _ReturnMicroPill(
            text: MoneyFormatter.format(
              trade.realizedPnlBaseMinor,
              currency,
              showSign: true,
            ),
            isPositive: trade.realizedPnlBaseMinor >= 0,
          )
        else if (sinceBuyPct != null)
          _ReturnMicroPill(
            text:
                '${MoneyFormatter.formatPct(sinceBuyPct)} ${isDa ? 'siden køb' : 'since buy'}',
            isPositive: sinceBuyPct >= 0,
          ),
      ],
    );

    final card = Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(color: sideColor, width: 3.5),
          ),
        ),
        child: InkWell(
          key: Key('trade_history_card_${trade.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (textScale >= 1.5) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      avatar,
                      const SizedBox(width: 9),
                      Expanded(child: leftInfo),
                    ],
                  ),
                  const SizedBox(height: 4),
                  rightAmount,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      avatar,
                      const SizedBox(width: 9),
                      Expanded(child: leftInfo),
                      const SizedBox(width: 8),
                      rightAmount,
                    ],
                  ),
                const SizedBox(height: 6),
                visualBadgesStrip,
                const SizedBox(height: 6),
                TradeScoreThresholdSlider.forExecutedTrade(
                  trade: trade,
                  requiredBuyScore: requiredBuyScore,
                  l10n: l10n,
                  liveAssessment: liveAssessment,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (textScale >= 1.5) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 7),
        child: card,
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 7),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 18,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 16,
                  color: isFirstInGroup
                      ? Colors.transparent
                      : scheme.outlineVariant.withValues(alpha: 0.55),
                ),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: sideColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isBuy
                        ? Icons.arrow_drop_up_rounded
                        : Icons.arrow_drop_down_rounded,
                    size: 14,
                    color: sideColor,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLastInGroup
                        ? Colors.transparent
                        : scheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 24),
            child: card,
          ),
        ],
      ),
    );
  }
}

class _ReturnMicroPill extends StatelessWidget {
  const _ReturnMicroPill({required this.text, required this.isPositive});

  final String text;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final color =
        isPositive ? StokkoColors.positive(b) : StokkoColors.negative(b);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        '${isPositive ? '▲' : '▼'} $text',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}
