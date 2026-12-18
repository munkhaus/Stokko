import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/services/stokko_controller.dart';
import '../core/theme/stokko_theme.dart';
import '../features/ai/ai_investor_screen.dart';
import '../features/home/portfolio_screen.dart';
import '../features/market/market_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/signals/signals_screen.dart';
import '../features/trades/trades_and_settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/engine_activity_sheet.dart';

/// Root Stokko application shell wiring localization, WCAG Light/Dark themes,
/// onboarding gate, and 4-tab mobile navigation.
class StokkoApp extends StatefulWidget {
  const StokkoApp({
    super.key,
    required this.controller,
    this.initialTabIndex = 0,
  });

  final StokkoController controller;
  final int initialTabIndex;

  @override
  State<StokkoApp> createState() => _StokkoAppState();
}

class _StokkoAppState extends State<StokkoApp> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (ctx) => AppLocalizations.of(ctx)!.appTitle,
          locale: widget.controller.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: StokkoTheme.light(),
          darkTheme: StokkoTheme.dark(),
          themeMode: widget.controller.themeMode,
          home: widget.controller.portfolio.onboardingCompleted
              ? _MainShell(
                  controller: widget.controller,
                  tabIndex: _tabIndex,
                  onTabSelected: (idx) => setState(() => _tabIndex = idx),
                )
              : OnboardingScreen(controller: widget.controller),
        );
      },
    );
  }
}

class _MainShell extends StatelessWidget {
  const _MainShell({
    required this.controller,
    required this.tabIndex,
    required this.onTabSelected,
  });

  final StokkoController controller;
  final int tabIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDa = controller.locale.languageCode == 'da';
    final pages = <Widget>[
      PortfolioScreen(
        controller: controller,
        onExploreMarket: () => onTabSelected(2),
      ),
      AiInvestorScreen(controller: controller),
      MarketScreen(controller: controller),
      SignalsScreen(controller: controller),
      TradesAndSettingsScreen(controller: controller),
    ];

    return Scaffold(
      body: IndexedStack(
        index: tabIndex,
        children: pages,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EngineActivityBottomBar(controller: controller),
          NavigationBar(
            selectedIndex: tabIndex,
            onDestinationSelected: (idx) {
              if (idx != tabIndex) {
                ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
              }
              onTabSelected(idx);
            },
            destinations: <NavigationDestination>[
              NavigationDestination(
                key: const Key('nav_portfolio'),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
                label: l10n.navPortfolio,
              ),
              NavigationDestination(
                key: const Key('nav_agent'),
                icon: const Icon(Icons.auto_awesome_outlined),
                selectedIcon: const Icon(Icons.auto_awesome_rounded),
                label: isDa ? 'Agent' : 'Agent',
              ),
              NavigationDestination(
                key: const Key('nav_market'),
                icon: const Icon(Icons.candlestick_chart_outlined),
                selectedIcon: const Icon(Icons.candlestick_chart_rounded),
                label: l10n.navMarket,
              ),
              NavigationDestination(
                key: const Key('nav_signals'),
                icon: const Icon(Icons.auto_graph_outlined),
                selectedIcon: const Icon(Icons.auto_graph_rounded),
                label: l10n.navSignals,
              ),
              NavigationDestination(
                key: const Key('nav_trades'),
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long_rounded),
                label: l10n.navTrades,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
