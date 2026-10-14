import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_settings_saver.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../widgets/onboarding_choice_card.dart';

class PrayerRulesStep extends ConsumerStatefulWidget {
  const PrayerRulesStep({super.key});

  @override
  ConsumerState<PrayerRulesStep> createState() => _PrayerRulesStepState();
}

class _PrayerRulesStepState extends ConsumerState<PrayerRulesStep> {
  PrayerCalculationMethod? _method;
  PrayerMadhab? _madhab;
  HighLatitudeRule? _highLatitudeRule;
  bool? _jumuahTrackingEnabled;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(prayerTimeSettingsProvider);
    final jumuahTracking = ref.watch(jumuahTrackingEnabledProvider);

    return settings.when(
      data: (value) {
        _syncSettings(value);
        final jumuahEnabled = jumuahTracking.value ?? false;
        _jumuahTrackingEnabled ??= jumuahEnabled;

        return _PrayerRulesContent(
          settings: value,
          method: _method!,
          madhab: _madhab!,
          highLatitudeRule: _highLatitudeRule!,
          jumuahTrackingEnabled: _jumuahTrackingEnabled!,
          onMadhabSelected: _setMadhab,
          onMethodSelected: _setMethod,
          onHighLatitudeRuleSelected: _setHighLatitudeRule,
          onJumuahTrackingChanged: _setJumuahTrackingEnabled,
        );
      },
      error: (error, _) => PremiumErrorCard(message: error.toString()),
      loading: () => const PremiumLoadingCard(),
    );
  }

  void _syncSettings(PrayerTimeSettings settings) {
    _method ??= settings.calculationMethod;
    _madhab ??= settings.madhab;
    _highLatitudeRule ??= settings.highLatitudeRule;
  }

  Future<void> _setMadhab(PrayerMadhab value) async {
    final prev = _madhab;
    setState(() => _madhab = value);
    await _saveRules(prevMadhab: prev);
  }

  Future<void> _setMethod(PrayerCalculationMethod value) async {
    final prev = _method;
    setState(() => _method = value);
    await _saveRules(prevMethod: prev);
  }

  Future<void> _setHighLatitudeRule(HighLatitudeRule value) async {
    final prev = _highLatitudeRule;
    setState(() => _highLatitudeRule = value);
    await _saveRules(prevHighLatitudeRule: prev);
  }

  Future<void> _setJumuahTrackingEnabled(bool enabled) async {
    setState(() => _jumuahTrackingEnabled = enabled);
    await ref
        .read(prayerSettingsRepositoryProvider)
        .setJumuahTrackingEnabled(enabled);
  }

  Future<void> _saveRules({
    PrayerCalculationMethod? prevMethod,
    PrayerMadhab? prevMadhab,
    HighLatitudeRule? prevHighLatitudeRule,
  }) async {
    try {
      final repository = ref.read(prayerSettingsRepositoryProvider);
      final currentSettings = await repository.getPrayerTimeSettings();

      await ref
          .read(prayerSettingsSaverProvider)
          .saveSettings(
            currentSettings.copyWith(
              calculationMethod: _method,
              madhab: _madhab,
              highLatitudeRule: _highLatitudeRule,
            ),
          );
    } catch (e) {
      if (mounted) {
        setState(() {
          if (prevMethod != null) _method = prevMethod;
          if (prevMadhab != null) _madhab = prevMadhab;
          if (prevHighLatitudeRule != null) {
            _highLatitudeRule = prevHighLatitudeRule;
          }
        });

        // Saving is fully offline now; the only failure left is settings
        // that cannot produce prayer times.
        final warningStr = e is PrayerSettingsException
            ? PrayerSettingsLocalizer.errorLabel(context, e.type)
            : AppLocalizations.of(context).locationError;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(warningStr)));
      }
    }
  }
}

class _PrayerRulesContent extends StatelessWidget {
  const _PrayerRulesContent({
    required this.settings,
    required this.method,
    required this.madhab,
    required this.highLatitudeRule,
    required this.jumuahTrackingEnabled,
    required this.onMadhabSelected,
    required this.onMethodSelected,
    required this.onHighLatitudeRuleSelected,
    required this.onJumuahTrackingChanged,
  });

  final PrayerTimeSettings settings;
  final PrayerCalculationMethod method;
  final PrayerMadhab madhab;
  final HighLatitudeRule highLatitudeRule;
  final bool jumuahTrackingEnabled;
  final ValueChanged<PrayerMadhab> onMadhabSelected;
  final ValueChanged<PrayerCalculationMethod> onMethodSelected;
  final ValueChanged<HighLatitudeRule> onHighLatitudeRuleSelected;
  final ValueChanged<bool> onJumuahTrackingChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingPrayerRulesTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingPrayerRulesDescription,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        if (!settings.hasLocation) ...[
          const SizedBox(height: AppSpacing.md),
          _RulesInfoCard(message: l10n.onboardingPrayerRulesNoLocationInfo),
        ],
        const SizedBox(height: AppSpacing.xl),
        _RulesSection(
          title: l10n.onboardingMadhhabSection,
          child: Column(
            children: [
              OnboardingChoiceCard(
                icon: Icons.school_outlined,
                title: PrayerSettingsLocalizer.madhabLabel(
                  context,
                  PrayerMadhab.hanafi,
                ),
                description: l10n.onboardingMadhhabHanafiDescription,
                selected: madhab == PrayerMadhab.hanafi,
                onTap: () => onMadhabSelected(PrayerMadhab.hanafi),
                accent: tokens.prayerAccent,
              ),
              const SizedBox(height: AppSpacing.md),
              OnboardingChoiceCard(
                icon: Icons.school_outlined,
                title: PrayerSettingsLocalizer.madhabLabel(
                  context,
                  PrayerMadhab.standard,
                ),
                description: l10n.onboardingMadhhabStandardDescription,
                selected: madhab == PrayerMadhab.standard,
                onTap: () => onMadhabSelected(PrayerMadhab.standard),
                accent: tokens.prayerAccent,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _RulesSection(
          title: l10n.calculationMethod,
          child: PremiumDropdownField<PrayerCalculationMethod>(
            value: method,
            labelText: l10n.calculationMethod,
            items: PrayerCalculationMethod.values,
            itemLabelBuilder: (method) =>
                PrayerSettingsLocalizer.methodLabel(context, method),
            onChanged: (value) {
              if (value != null) onMethodSelected(value);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _RulesSection(
          title: l10n.highLatitudeRule,
          child: PremiumDropdownField<HighLatitudeRule>(
            value: highLatitudeRule,
            labelText: l10n.highLatitudeRule,
            items: HighLatitudeRule.values,
            itemLabelBuilder: (rule) =>
                PrayerSettingsLocalizer.highLatitudeRuleLabel(context, rule),
            onChanged: (value) {
              if (value != null) onHighLatitudeRuleSelected(value);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _RulesSection(
          title: l10n.jumuahMode,
          child: PremiumCard(
            accent: tokens.prayerAccent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: jumuahTrackingEnabled,
              onChanged: onJumuahTrackingChanged,
              title: Text(
                l10n.jumuahTracking,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.jumuahTrackingDescription,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  height: AppLineHeights.normal,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RulesSection extends StatelessWidget {
  const _RulesSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    );
  }
}

class _RulesInfoCard extends StatelessWidget {
  const _RulesInfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.infoColor,
      padding: EdgeInsets.all(tokens.cardPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: tokens.infoColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: AppLineHeights.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
