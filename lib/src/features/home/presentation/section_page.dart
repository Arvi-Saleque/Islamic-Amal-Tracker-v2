import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../dua/presentation/dua_screen.dart';
import '../../prayer/presentation/prayer_screen.dart';
import '../../progress_reports/presentation/reports_screen.dart';
import '../../partner_sharing/presentation/friend_sharing_screen.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../routines/presentation/routines_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../stats/presentation/stats_screen.dart';
import '../../tracker/presentation/daily_amal/daily_amal_screen.dart';
import '../../tracker/presentation/dhikr_screen.dart';
import '../../tracker/presentation/reading_screen.dart';
import '../../tracker/presentation/reflection_screen.dart';
import 'models/app_section.dart';
import 'home_screen.dart';
import 'widgets/foundation_overview.dart';

export 'models/app_section.dart';

class SectionPage extends ConsumerWidget {
  const SectionPage({required this.section, super.key});

  final AppSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (section == AppSection.today) {
      return const HomeScreen();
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
    if (section == AppSection.friendSharing) {
      return const FriendSharingScreen();
    }
    if (section == AppSection.reminders) {
      return const RemindersScreen();
    }
    if (section == AppSection.routines) {
      return const RoutinesScreen();
    }
    if (section == AppSection.settings) {
      return const SettingsScreen();
    }

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
      },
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
      ],
    );
  }
}
