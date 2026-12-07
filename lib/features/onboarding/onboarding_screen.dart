import 'package:flutter/material.dart';
import 'package:kit_ui/kit_ui.dart';

import '../../core/domain/currency.dart';
import '../../core/domain/signal_engine.dart';
import '../../core/services/stokko_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/stokko_formatters.dart';

/// First-launch onboarding: enter custom fictional wealth, currency, and time horizon.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
  });

  final StokkoController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _capitalController =
      TextEditingController(text: '100000');
  PortfolioCurrency _currency = PortfolioCurrency.dkk;
  InvestmentHorizon _horizon = InvestmentHorizon.mediumTerm;

  static const List<int> _presets = <int>[50000, 100000, 250000, 500000];

  @override
  void dispose() {
    _capitalController.dispose();
    super.dispose();
  }

  int _parseCapitalMinor() {
    final cleaned = _capitalController.text
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '');
    final major = int.tryParse(cleaned) ?? 100000;
    return (major.clamp(1000, 100000000)) * 100;
  }

  Future<void> _submit() async {
    await widget.controller.completeOnboarding(
      startingCapitalMinor: _parseCapitalMinor(),
      currency: _currency,
      horizon: _horizon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.show_chart_rounded,
                      color: scheme.onPrimary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.appTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                l10n.onboardingTitle,
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.onboardingSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.onboardingCapitalLabel,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('onboarding_capital_field'),
                controller: _capitalController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  suffixText: _currency.isoCode,
                  prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((amount) {
                  return ActionChip(
                    label: Text(
                      MoneyFormatter.format(amount * 100, _currency),
                    ),
                    onPressed: () {
                      setState(() {
                        _capitalController.text = amount.toString();
                      });
                    },
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.onboardingCurrencyLabel,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PortfolioCurrency.baseOptions.map((c) {
                  return ChoiceChip(
                    key: Key('onboarding_currency_${c.isoCode}'),
                    label: Text('${c.isoCode} (${c.symbol})'),
                    selected: _currency == c,
                    onSelected: (_) => setState(() => _currency = c),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.onboardingHorizonLabel,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...InvestmentHorizon.values.map((h) {
                final selected = _horizon == h;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: InkWell(
                    key: Key('onboarding_horizon_${h.name}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _horizon = h),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsetsDirectional.all(14),
                      decoration: BoxDecoration(
                        color: selected
                            ? scheme.primaryContainer.withValues(alpha: 0.55)
                            : theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? scheme.primary
                              : scheme.outlineVariant.withValues(alpha: 0.5),
                          width: selected ? 1.8 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: selected
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  StokkoLabels.horizonTitle(l10n, h),
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  StokkoLabels.horizonSubtitle(l10n, h),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              AppDisclaimerBanner(message: l10n.disclaimerShort),
              const SizedBox(height: 20),
              AppPrimaryButton(
                key: const Key('onboarding_start_button'),
                label: l10n.onboardingStartCta,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
