import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../dua/presentation/dua_screen.dart';
import '../../prayer/presentation/prayer_screen.dart';
import '../../progress_reports/presentation/reports_screen.dart';
import '../../tracker/presentation/daily_amal_screen.dart';
import '../../tracker/presentation/dhikr_screen.dart';
import '../../tracker/presentation/reflection_screen.dart';
import '../../tracker/presentation/reading_screen.dart';
import 'today_dashboard.dart';

class SectionPage extends ConsumerWidget {
  const SectionPage({required this.section, super.key});

  final AppSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (section == AppSection.today) {
      return const TodayDashboard();
    }
    if (section == AppSection.amal) {
      return const DailyAmalScreen();
    }
    if (section == AppSection.prayer) {
      return const PrayerScreen();
    }
    if (section == AppSection.dhikr) {
      return const DhikrScreen();
    }
    if (section == AppSection.reading) {
      return const ReadingScreen();
    }
    if (section == AppSection.dua) {
      return const DuaScreen();
    }
    if (section == AppSection.reflection) {
      return const ReflectionScreen();
    }
    if (section == AppSection.reports) {
      return const ReportsScreen();
    }

    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            section.label(l10n),
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            section.subtitle(l10n),
            style: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _FoundationBanner(section: section),
          const SizedBox(height: AppSpacing.lg),
          _PrincipleCard(
            icon: Icons.offline_bolt_outlined,
            color: tokens.success,
            title: l10n.offlineFirst,
            description: l10n.offlineFirstDescription,
          ),
          const SizedBox(height: AppSpacing.md),
          _PrincipleCard(
            icon: Icons.tune_outlined,
            color: section.accentColor(tokens),
            title: l10n.dynamicEngine,
            description: l10n.dynamicEngineDescription,
          ),
          const SizedBox(height: AppSpacing.md),
          _PrincipleCard(
            icon: Icons.lock_outline,
            color: tokens.warning,
            title: l10n.privacyFirst,
            description: l10n.privacyFirstDescription,
          ),
          if (section == AppSection.settings) ...[
            const SizedBox(height: AppSpacing.xl),
            _ThemePicker(
              selectedTheme: ref.watch(themeControllerProvider),
              onThemeSelected: (theme) {
                ref.read(themeControllerProvider.notifier).selectTheme(theme);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _FoundationBanner extends StatelessWidget {
  const _FoundationBanner({required this.section});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final accent = section.accentColor(tokens);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: accent.withValues(alpha: 0.14),
              foregroundColor: accent,
              child: Icon(section.selectedIcon),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.foundationStatus,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.foundationDescription,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrincipleCard extends StatelessWidget {
  const _PrincipleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker({
    required this.selectedTheme,
    required this.onThemeSelected,
  });

  final AppThemePreset selectedTheme;
  final ValueChanged<AppThemePreset> onThemeSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.themeSectionTitle,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.themeSectionDescription,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final theme in AppThemePreset.values) ...[
          _ThemeOption(
            theme: theme,
            selected: selectedTheme == theme,
            onTap: () => onThemeSelected(theme),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _ThemeSwatch(theme: theme),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  theme.label(l10n),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? tokens.success : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme});

  final AppThemePreset theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.previewColors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox(
        width: 48,
        height: 32,
        child: Row(
          children: [
            for (final color in colors)
              Expanded(child: ColoredBox(color: color)),
          ],
        ),
      ),
    );
  }
}

enum AppSection {
  today,
  prayer,
  amal,
  dhikr,
  reading,
  dua,
  reflection,
  reports,
  settings;

  IconData get icon {
    return switch (this) {
      AppSection.today => Icons.today_outlined,
      AppSection.prayer => Icons.mosque_outlined,
      AppSection.amal => Icons.checklist_outlined,
      AppSection.dhikr => Icons.repeat_outlined,
      AppSection.reading => Icons.auto_stories_outlined,
      AppSection.dua => Icons.menu_book_outlined,
      AppSection.reflection => Icons.shield_outlined,
      AppSection.reports => Icons.insights_outlined,
      AppSection.settings => Icons.settings_outlined,
    };
  }

  IconData get selectedIcon {
    return switch (this) {
      AppSection.today => Icons.today,
      AppSection.prayer => Icons.mosque,
      AppSection.amal => Icons.checklist,
      AppSection.dhikr => Icons.repeat,
      AppSection.reading => Icons.auto_stories,
      AppSection.dua => Icons.menu_book,
      AppSection.reflection => Icons.shield,
      AppSection.reports => Icons.insights,
      AppSection.settings => Icons.settings,
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.today,
      AppSection.prayer => l10n.prayer,
      AppSection.amal => l10n.amal,
      AppSection.dhikr => l10n.dhikr,
      AppSection.reading => l10n.reading,
      AppSection.dua => l10n.dua,
      AppSection.reflection => l10n.reflection,
      AppSection.reports => l10n.reports,
      AppSection.settings => l10n.settings,
    };
  }

  String subtitle(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.todaySubtitle,
      AppSection.prayer => l10n.prayerSubtitle,
      AppSection.amal => l10n.amalSubtitle,
      AppSection.dhikr => l10n.dhikrSubtitle,
      AppSection.reading => l10n.readingSubtitle,
      AppSection.dua => l10n.duaSubtitle,
      AppSection.reflection => l10n.reflectionSubtitle,
      AppSection.reports => l10n.reportsSubtitle,
      AppSection.settings => l10n.settingsSubtitle,
    };
  }

  Color accentColor(AppThemeTokens tokens) {
    return switch (this) {
      AppSection.today => tokens.success,
      AppSection.prayer => tokens.prayer,
      AppSection.amal => tokens.amal,
      AppSection.dhikr => tokens.dhikr,
      AppSection.reading => tokens.dua,
      AppSection.dua => tokens.dua,
      AppSection.reflection => tokens.warning,
      AppSection.reports => tokens.success,
      AppSection.settings => tokens.warning,
    };
  }
}

extension AppThemePresetPresentation on AppThemePreset {
  String label(AppLocalizations l10n) {
    return switch (this) {
      AppThemePreset.minimalWhite => l10n.themeMinimalWhite,
      AppThemePreset.softGreen => l10n.themeSoftGreen,
      AppThemePreset.ivoryGold => l10n.themeIvoryGold,
      AppThemePreset.blackGold => l10n.themeBlackGold,
      AppThemePreset.ramadanEmber => l10n.themeRamadanEmber,
      AppThemePreset.mosqueAqua => l10n.themeMosqueAqua,
      AppThemePreset.emeraldEmber => l10n.themeEmeraldEmber,
      AppThemePreset.deepTealNight => l10n.themeDeepTealNight,
      AppThemePreset.manuscriptSepia => l10n.themeManuscriptSepia,
      AppThemePreset.lanternGold => l10n.themeLanternGold,
    };
  }
}
