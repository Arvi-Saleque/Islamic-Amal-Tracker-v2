import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_options.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../shared/widgets/cards/app_theme_choice_card.dart';
import 'settings_section_card.dart';

class AppearanceSettingsCard extends ConsumerWidget {
  const AppearanceSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedTheme = ref.watch(themeControllerProvider);

    return SettingsSectionCard(
      title: l10n.settingsAppearanceTitle,
      description: l10n.settingsAppearanceDescription,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;

          final cards = [
            for (final preset in appThemePresetOptions)
              AppThemeChoiceCard(
                preset: preset,
                title: preset.localizedLabel(l10n),
                selected: selectedTheme == preset,
                onTap: () {
                  ref
                      .read(themeControllerProvider.notifier)
                      .selectTheme(preset);
                },
              ),
          ];

          return compact ? _ThemeColumn(cards) : _ThemeTwoColumnGrid(cards);
        },
      ),
    );
  }
}

class _ThemeColumn extends StatelessWidget {
  const _ThemeColumn(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < cards.length; index++) ...[
          cards[index],
          if (index != cards.length - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _ThemeTwoColumnGrid extends StatelessWidget {
  const _ThemeTwoColumnGrid(this.cards);

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < cards.length; index += 2) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[index]),
              const SizedBox(width: AppSpacing.md),
              if (index + 1 < cards.length)
                Expanded(child: cards[index + 1])
              else
                const Spacer(),
            ],
          ),
          if (index + 2 < cards.length) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
