import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'widgets/settings_action_tile.dart';
import '../../prayer/data/excused_period_service.dart';
import '../../prayer/data/prayer_gender_service.dart';
import '../../prayer/domain/excused_period.dart';
import '../../prayer/domain/prayer_gender.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/platform/app_platform.dart';
import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'widgets/appearance_settings_card.dart';
import 'widgets/arabic_font_settings_card.dart';
import 'widgets/reading_settings_cards.dart';
import 'widgets/settings_list.dart';
import 'widgets/cloud_sync_auth_card.dart';
import 'widgets/debug_data_card.dart';
import 'widgets/force_repair_sync_card.dart';
import 'widgets/language_settings_card.dart';
import 'widgets/hijri_date_settings_card.dart';
import 'widgets/dhikr_interval_settings_card.dart';
import 'widgets/dhikr_interval_showcase.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import '../../reminders/data/dhikr_interval_settings.dart';
import '../../reminders/presentation/providers/dhikr_interval_providers.dart';
import 'widgets/prayer_settings_summary_card.dart';
import 'widgets/settings_detail_scaffold.dart';
import 'widgets/sign_out_flow.dart';
import 'widgets/time_picker_style_settings_card.dart';
import '../../challenge/data/challenge_handle.dart';
import '../../leaderboard/presentation/nickname_dialog.dart';

class CloudBackupSyncPage extends ConsumerWidget {
  const CloudBackupSyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsCloudSyncTitle,
      subtitle: l10n.settingsCloudSyncSubtitle,
      icon: Icons.cloud_sync_rounded,
      accent: tokens.primaryAccent,
      onRefresh: () async {
        await ref
            .read(phase6ManualPushControllerProvider.notifier)
            .refreshDiagnostics();
        await ref.read(appSyncServiceProvider).requestSync();
      },
      children: const [
        CloudSyncAuthCard(),
        SizedBox(height: AppSpacing.md),
        _SyncNowButton(),
        SizedBox(height: AppSpacing.md),
        // Both cards below show only in debug builds.
        ForceRepairSyncCard(),
        SizedBox(height: AppSpacing.md),
        DebugDataCard(),
      ],
    );
  }
}

/// "এখনই সিঙ্ক করুন" (signed in only), then a short note how it went.
class _SyncNowButton extends ConsumerStatefulWidget {
  const _SyncNowButton();

  @override
  ConsumerState<_SyncNowButton> createState() => _SyncNowButtonState();
}

class _SyncNowButtonState extends ConsumerState<_SyncNowButton> {
  bool _running = false;

  Future<void> _sync() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _running = true);
    try {
      await ref.read(appSyncServiceProvider).requestSync();
    } finally {
      if (mounted) setState(() => _running = false);
    }
    final failed =
        ref.read(autoSyncHealthProvider).status == AutoSyncHealthStatus.failed;
    messenger.showSnackBar(
      SnackBar(content: Text(failed ? l10n.syncNowFailed : l10n.syncNowDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authNotifierProvider) is! AuthAuthenticated) {
      return const SizedBox.shrink();
    }
    final running =
        _running ||
        ref.watch(autoSyncHealthProvider).status ==
            AutoSyncHealthStatus.running;
    return FilledButton.icon(
      key: const ValueKey('sync-now'),
      onPressed: running ? null : _sync,
      icon: running
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.sync_rounded),
      label: Text(AppLocalizations.of(context).syncNowButton),
    );
  }
}

class AppearanceAndLanguagePage extends StatelessWidget {
  const AppearanceAndLanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsTileAppearanceLanguage,
      subtitle: l10n.settingsTileAppearanceLanguageSubtitle,
      icon: Icons.palette_rounded,
      accent: tokens.settingsAccent,
      children: const [
        AppearanceSettingsCard(),
        SizedBox(height: AppSpacing.md),
        LanguageSettingsCard(),
        SizedBox(height: AppSpacing.md),
        TimePickerStyleSettingsCard(),
      ],
    );
  }
}

class TextReadingSettingsPage extends StatelessWidget {
  const TextReadingSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsPlainScaffold(
      title: l10n.settingsTileTextReading,
      children: const [
        AppTextSizeCard(),
        SizedBox(height: AppSpacing.md),
        ArabicFontSettingsCard(),
        SizedBox(height: AppSpacing.md),
        BanglaReadingCard(),
        SizedBox(height: AppSpacing.md),
        EasyReadingCard(),
      ],
    );
  }
}

class PrayerTimeSettingsPage extends StatelessWidget {
  const PrayerTimeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return SettingsDetailScaffold(
      title: l10n.settingsTilePrayerCalendar,
      subtitle: l10n.settingsTilePrayerCalendarSubtitle,
      icon: Icons.mosque_rounded,
      accent: tokens.prayerAccent,
      children: const [
        PrayerSettingsSummaryCard(),
        SizedBox(height: AppSpacing.lg),
        HijriDateSettingsCard(),
      ],
    );
  }
}

class RemindersSettingsPage extends ConsumerStatefulWidget {
  const RemindersSettingsPage({super.key});

  @override
  ConsumerState<RemindersSettingsPage> createState() =>
      _RemindersSettingsPageState();
}

class _RemindersSettingsPageState extends ConsumerState<RemindersSettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
  }

  /// The Durood/Istighfar tour (2.3.1), once its settings are read.
  void _startTour() {
    if (!mounted) return;
    final durood = ref.read(
      dhikrIntervalSettingsProvider(DhikrIntervalKind.durood),
    );
    if (!durood.hasValue) return;
    startShowcaseTour(
      context,
      ref,
      DhikrRemindersShowcase.config(
        context,
        enabled: durood.value!.enabled,
        android: hasAndroidNativeFeatures,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    ref.listen(dhikrIntervalSettingsProvider(DhikrIntervalKind.durood), (
      previous,
      next,
    ) {
      if (previous?.hasValue != true && next.hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
      }
    });
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.dhikrReminders) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
      }
    });

    // Only the Durood/Istighfar reminders (the owner, 2026-12-08): managing
    // reminders and the full-screen setting moved to the Reminder hub's
    // Setup tab, "phone does not block reminders" has its own Settings row.
    return SettingsDetailScaffold(
      title: l10n.settingsDuroodIstighfarTitle,
      subtitle: l10n.dhikrIntervalSettingsSubtitle,
      icon: Icons.notifications_active_rounded,
      accent: tokens.warningColor,
      cacheExtent: 4000,
      children: const [DhikrIntervalSettingsCard(showcase: true)],
    );
  }
}

/// The account's nickname (ছদ্মনাম) on the leaderboard and the Amal
/// Challenge, with a tap to change it.
class _NicknameTile extends ConsumerWidget {
  const _NicknameTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final server = ref.watch(myNicknameProvider);
    final name = server.value ?? ref.watch(challengeHandleProvider).value;
    final subtitle = name ?? (server.isLoading ? '…' : l10n.nicknameNone);
    return SettingsActionTile(
      key: const ValueKey('profile.nickname'),
      icon: Icons.badge_rounded,
      title: l10n.leaderboardPseudonym,
      subtitle: subtitle,
      accent: tokens.primaryAccent,
      onTap: () => showNicknameDialog(context, ref, current: name),
    );
  }
}

class ProfileDetailPage extends ConsumerWidget {
  const ProfileDetailPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authNotifierProvider);
    final autoSyncHealth = ref.watch(autoSyncHealthProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // Pop the page automatically if logged out
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthUnauthenticated) {
        Navigator.of(context).maybePop();
      }
    });

    if (authState is! AuthAuthenticated) {
      return SettingsDetailScaffold(
        title: l10n.settingsProfileTitle,
        subtitle: l10n.settingsDetailProfileSubtitle,
        icon: Icons.account_circle_rounded,
        accent: tokens.primaryAccent,
        children: [
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_circle_outlined,
                  size: 64,
                  color: tokens.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.settingsDetailProfileNotSignedIn,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.settingsDetailProfileSyncInfo,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PremiumPillButton(
                  label: l10n.settingsDetailProfileSignInBtn,
                  onPressed: () {
                    // Navigate to sign in route
                    Navigator.of(context).pop();
                    GoRouter.of(context).push('/auth/signin');
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    final user = authState.user;
    final initial = (user.displayName ?? user.email).isNotEmpty
        ? (user.displayName ?? user.email)[0].toUpperCase()
        : 'U';

    return SettingsDetailScaffold(
      title: l10n.settingsProfileTitle,
      subtitle: l10n.settingsDetailProfileSubtitle,
      icon: Icons.account_circle_rounded,
      accent: tokens.primaryAccent,
      children: [
        PremiumCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              // Avatar
              CircleAvatar(
                radius: 40,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.1),
                child: Text(
                  initial,
                  style: textTheme.headlineMedium?.copyWith(
                    color: tokens.primaryAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Profile info list
              _buildProfileRow(
                context,
                icon: Icons.person_rounded,
                label: l10n.settingsDetailProfileName,
                value: user.displayName ?? l10n.settingsDetailProfileNameNotSet,
              ),
              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.email_rounded,
                label: l10n.settingsDetailProfileEmail,
                value: user.email,
              ),

              const Divider(height: AppSpacing.lg),
              _buildProfileRow(
                context,
                icon: Icons.cloud_done_rounded,
                label: l10n.settingsDetailProfileSyncStatus,
                value:
                    autoSyncHealth.status == AutoSyncHealthStatus.failed &&
                        (authState.restoreStatus == AuthRestoreStatus.idle ||
                            authState.restoreStatus ==
                                AuthRestoreStatus.bootstrapRestored ||
                            authState.restoreStatus ==
                                AuthRestoreStatus.normalPullComplete)
                    ? l10n.cloudStatusSyncFailed
                    : _getSyncStatusString(authState.restoreStatus, l10n),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _NicknameTile(),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                key: const ValueKey('profile.sync-backup'),
                icon: Icons.cloud_sync_rounded,
                title: l10n.profileSyncBackupTitle,
                subtitle: l10n.profileSyncBackupSubtitle,
                accent: tokens.primaryAccent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CloudBackupSyncPage(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Log Out Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => runSignOutFlow(context, ref),
                  icon: Icon(Icons.logout_rounded, color: colorScheme.error),
                  label: Text(
                    l10n.settingsDetailProfileLogOut,
                    style: TextStyle(
                      color: colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    side: BorderSide(
                      color: colorScheme.error.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getSyncStatusString(AuthRestoreStatus status, AppLocalizations l10n) {
    return switch (status) {
      AuthRestoreStatus.restoring => l10n.settingsSyncRestoring,
      AuthRestoreStatus.bootstrapRestored => l10n.settingsSyncComplete,
      AuthRestoreStatus.normalPullComplete => l10n.settingsSyncConnected,
      AuthRestoreStatus.syncFailed => l10n.cloudStatusSyncFailed,
      AuthRestoreStatus.pendingOffline => l10n.settingsSyncPendingOffline,
      AuthRestoreStatus.failed => l10n.settingsSyncFailed,
      AuthRestoreStatus.blocked => l10n.settingsSyncBlocked,
      AuthRestoreStatus.idle => l10n.settingsSyncConnected,
    };
  }

  Widget _buildProfileRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: tokens.primaryAccent, size: 20),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Settings → নামাজ → "নামাজের হিসাব (ভাই / বোন)": the brother / sister
/// choice and, for a sister, her excused days. It lived on the profile
/// page until 2026-12-14 (Settings audit: it changes prayer counting, so it
/// belongs with prayer). The Settings row never names the excused days
/// (the owner: no "ছাড়" on the Settings home, for sisters' privacy).
class PrayerTrackingPage extends StatelessWidget {
  const PrayerTrackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsDetailScaffold(
      title: l10n.profilePrayerGenderTitle,
      subtitle: l10n.settingsPrayerTrackingSubtitle,
      icon: Icons.person_outline_rounded,
      accent: context.tokens.prayerAccent,
      children: const [PrayerGenderCard()],
    );
  }
}

/// "নামাজের হিসাব: ভাই / বোন" (gender plan, 2026-11-17). Works signed out
/// too; changing it fits the prayer page and the widgets.
/// A sister's excused days (haiz / nifas): the five prayer reminders stay
/// quiet, the prayers count as excused, and it turns itself off after
/// [excusedPeriodDays] days.
class _ExcusedPeriodSwitch extends ConsumerWidget {
  const _ExcusedPeriodSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final start = ref.watch(prayerExcusedPeriodStartProvider).value;
    final daysLeft = start == null
        ? 0
        : excusedPeriodDaysLeft(start, DateTime.now());
    final on = daysLeft > 0;

    return SwitchListTile.adaptive(
      key: const ValueKey('profile.excused-period'),
      contentPadding: EdgeInsets.zero,
      value: on,
      onChanged: (value) {
        final service = ref.read(excusedPeriodServiceProvider);
        value ? service.turnOn() : service.turnOff();
      },
      title: Text(
        l10n.excusedPeriodTitle,
        style: textTheme.bodyMedium?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        on
            ? l10n.excusedPeriodOn(
                AppTimeFormatter.localizeDigits('$daysLeft', l10n.localeName),
              )
            : l10n.excusedPeriodDescription,
        style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
    );
  }
}

class PrayerGenderCard extends ConsumerWidget {
  const PrayerGenderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final gender = ref.watch(prayerGenderProvider).value;

    return PremiumCard(
      key: const ValueKey('profile.prayer-gender'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.profilePrayerGenderTitle,
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(switch (gender) {
            PrayerGender.male => l10n.prayerGenderMaleDescription,
            PrayerGender.female => l10n.prayerGenderFemaleDescription,
            null => l10n.prayerGenderSubtitle,
          }, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary)),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<PrayerGender>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: PrayerGender.male,
                icon: const Icon(Icons.man_rounded),
                label: Text(l10n.prayerGenderMale),
              ),
              ButtonSegment(
                value: PrayerGender.female,
                icon: const Icon(Icons.woman_rounded),
                label: Text(l10n.prayerGenderFemale),
              ),
            ],
            selected: {?gender},
            onSelectionChanged: (picked) {
              if (picked.isEmpty) return;
              ref.read(prayerGenderServiceProvider).save(picked.first);
            },
          ),
          // Excused days (haiz / nifas): a woman only, 2026-11-18.
          if (gender == PrayerGender.female) ...[
            const SizedBox(height: AppSpacing.sm),
            const _ExcusedPeriodSwitch(),
          ],
          // Takbir-e-ula / masbuq (decision J3): a man only, off by default.
          if (gender == PrayerGender.male) ...[
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile.adaptive(
              key: const ValueKey('profile.jamaat-split'),
              contentPadding: EdgeInsets.zero,
              value: ref.watch(prayerJamaatSplitProvider).value ?? false,
              onChanged: (on) =>
                  ref.read(prayerGenderServiceProvider).setJamaatSplit(on),
              title: Text(
                l10n.jamaatSplitTitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.jamaatSplitDescription,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
