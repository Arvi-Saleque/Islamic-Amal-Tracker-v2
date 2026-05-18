import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../dua/presentation/dua_screen.dart';
import '../../onboarding/data/onboarding_repository.dart';
import '../../prayer/presentation/prayer_screen.dart';
import '../../progress_reports/presentation/reports_screen.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../routines/presentation/routines_screen.dart';
import '../../stats/presentation/stats_screen.dart';
import '../../tracker/presentation/daily_amal_screen.dart';
import '../../tracker/presentation/dhikr_screen.dart';
import '../../tracker/presentation/reading_screen.dart';
import '../../tracker/presentation/reflection_screen.dart';
import 'models/app_section.dart';
import 'today_dashboard.dart';
import 'widgets/foundation_overview.dart';
import 'widgets/prayer_settings_section.dart';
import 'widgets/theme_picker.dart';

export 'models/app_section.dart';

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
    if (section == AppSection.stats) {
      return const StatsScreen();
    }
    if (section == AppSection.reports) {
      return const ReportsScreen();
    }
    if (section == AppSection.reminders) {
      return const RemindersScreen();
    }
    if (section == AppSection.routines) {
      return const RoutinesScreen();
    }

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: section.label(l10n),
        subtitle: section.subtitle(l10n),
        icon: section.selectedIcon,
        accent: section.accentColor(tokens),
      ),
      children: [
        FoundationBanner(section: section),
        const SizedBox(height: AppSpacing.lg),
        PrincipleCard(
          icon: Icons.offline_bolt_outlined,
          color: tokens.success,
          title: l10n.offlineFirst,
          description: l10n.offlineFirstDescription,
        ),
        const SizedBox(height: AppSpacing.md),
        PrincipleCard(
          icon: Icons.tune_outlined,
          color: section.accentColor(tokens),
          title: l10n.dynamicEngine,
          description: l10n.dynamicEngineDescription,
        ),
        const SizedBox(height: AppSpacing.md),
        PrincipleCard(
          icon: Icons.lock_outline,
          color: tokens.warning,
          title: l10n.privacyFirst,
          description: l10n.privacyFirstDescription,
        ),
        if (section == AppSection.settings) ...[
          const SizedBox(height: AppSpacing.xl),
          ThemePicker(
            selectedTheme: ref.watch(themeControllerProvider),
            onThemeSelected: (theme) {
              ref.read(themeControllerProvider.notifier).selectTheme(theme);
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          PremiumSettingTile(
            icon: Icons.restart_alt_rounded,
            title: l10n.resetOnboardingTitle,
            subtitle: l10n.resetOnboardingDescription,
            accent: tokens.settingsAccent,
            onTap: () async {
              await ref.read(onboardingRepositoryProvider).reset();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.resetOnboardingDone)),
                );
              }
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          const PrayerSettingsSection(),
        ],
      ],
    );
  }
}
