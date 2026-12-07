import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/sync/application/app_sync_service.dart';
import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/app_theme_options.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_links.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'help_contact_page.dart';
import 'locks_hub_page.dart';
import 'phone_reliability_page.dart';
import '../../prayer/data/prayer_gender_service.dart';
import '../../prayer/presentation/widgets/prayer_gender_choices.dart';
import 'settings_detail_pages.dart';
import 'settings_expansion_pages.dart';
import 'widgets/settings_list.dart';
import 'widgets/settings_showcase.dart';
import 'widgets/debug_data_card.dart';
import 'widgets/sign_out_flow.dart';
import '../../app_guide/presentation/app_guide_screen.dart';
import '../../../core/feature_flags.dart';
import '../../../core/platform/app_platform.dart';
import '../../mentor/presentation/mentor_screen.dart';
import '../../prayer/data/jamaah_settings_repository.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/presentation/jamaah_times_screen.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../reminders/data/dhikr_interval_settings.dart';
import '../../reminders/presentation/providers/dhikr_interval_providers.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../data/text_reading_settings_repository.dart';
import 'widgets/arabic_font_settings_card.dart' show arabicFontLabel;
import 'widgets/reading_settings_cards.dart' show appTextScaleLabel;

/// How many of the app's widgets are on the home screen (Android).
final _installedWidgetCountProvider = FutureProvider<int>((ref) async {
  if (!hasAndroidNativeFeatures) return 0;
  try {
    return (await const HomeWidgetPluginGateway().installedAndroidClassNames())
        .length;
  } catch (_) {
    return 0;
  }
});

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

/// One row of the Settings home: its group, what it shows (the current
/// state where there is one) and words it can be found by.
class _SettingsEntry {
  const _SettingsEntry({
    required this.group,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
    this.keywords = '',
    this.trailing,
    this.wrap,
    this.searchOnly = false,
  });

  final String group;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;
  final String keywords;
  final Widget? trailing;
  final Widget Function(Widget child)? wrap;

  /// Only found by search, not listed: a setting that lives on another
  /// page (ভাই / বোন on the profile page) listed twice reads as two
  /// settings (the user's report, 2026-11-20).
  final bool searchOnly;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '$title $subtitle $keywords $group'.toLowerCase().contains(q);
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleShowcaseStart();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleShowcaseStart() {
    if (!mounted) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = SettingsShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.settings) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      _clearSearch();
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    if (_query.isNotEmpty) setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.settings) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final authState = ref.watch(authNotifierProvider);
    final autoSyncHealth = ref.watch(autoSyncHealthProvider);
    final syncNeedsAttention =
        authState is AuthAuthenticated &&
        (authState.restoreStatus == AuthRestoreStatus.syncFailed ||
            authState.restoreStatus == AuthRestoreStatus.failed ||
            authState.restoreStatus == AuthRestoreStatus.blocked ||
            autoSyncHealth.status == AutoSyncHealthStatus.failed);
    final entries = _entries(context);
    final searching = _query.trim().isNotEmpty;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref
            .read(phase6ManualPushControllerProvider.notifier)
            .refreshDiagnostics();
        await ref.read(appSyncServiceProvider).requestSync();
      },
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Semantics(
            header: true,
            child: Text(
              l10n.settings,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SearchBar(
          controller: _searchController,
          hintText: l10n.settingsSearchHint,
          leading: const Icon(Icons.search_rounded),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(
            Color.alphaBlend(
              tokens.primaryAccent.withValues(alpha: 0.10),
              tokens.cardBackgroundSoft,
            ),
          ),
          trailing: [
            if (searching)
              IconButton(
                tooltip: l10n.settingsSearchClear,
                onPressed: _clearSearch,
                icon: const Icon(Icons.close_rounded),
              ),
          ],
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: AppSpacing.md),
        if (searching)
          ..._searchResults(context, entries)
        else ...[
          SettingsShowcase.buildProfileTarget(
            context: context,
            child: SettingsGroup(
              children: [
                SettingsRow(
                  leading: _Avatar(
                    name: authState is AuthAuthenticated
                        ? (authState.user.displayName ?? authState.user.email)
                        : null,
                  ),
                  title: authState is AuthAuthenticated
                      ? (authState.user.displayName ?? authState.user.email)
                      : l10n.settingsProfileTitle,
                  subtitle: authState is AuthAuthenticated
                      ? l10n.settingsProfileAndSync
                      : l10n.settingsAccountSignedOut,
                  trailing: authState is AuthAuthenticated
                      ? SettingsStatusChip(
                          icon: syncNeedsAttention
                              ? Icons.error_outline_rounded
                              : Icons.check_rounded,
                          label: syncNeedsAttention
                              ? l10n.settingsSyncProblem
                              : l10n.settingsSyncOk,
                          positive: !syncNeedsAttention,
                          warning: syncNeedsAttention,
                        )
                      : null,
                  onTap: () => _openDetail(context, const ProfileDetailPage()),
                ),
              ],
            ),
          ),
          for (final group in _groupOrder(l10n))
            if (entries.any((e) => e.group == group && !e.searchOnly)) ...[
              SettingsGroupLabel(group),
              SettingsGroup(
                children: [
                  for (final entry in entries.where(
                    (e) => e.group == group && !e.searchOnly,
                  ))
                    _tile(entry),
                ],
              ),
            ],
          if (authState is AuthAuthenticated) ...[
            const SizedBox(height: AppSpacing.lg),
            SettingsGroup(
              children: [
                InkWell(
                  onTap: () => _confirmSignOut(context),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Center(
                      child: Text(
                        l10n.signOut,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final info = snapshot.data;
              if (info == null) return const SizedBox.shrink();
              return Center(
                child: Text(
                  l10n.settingsVersionLine(
                    AppNumberFormatter.localizeDigits(
                      '${info.version} (${info.buildNumber})',
                      l10n.localeName,
                    ),
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              );
            },
          ),
          // Developer tools (debug builds only).
          if (!kReleaseMode) ...[
            const SizedBox(height: AppSpacing.lg),
            const DebugDataCard(),
          ],
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  List<String> _groupOrder(AppLocalizations l10n) => [
    l10n.settingsGroupDisplay,
    l10n.settingsGroupPrayer,
    l10n.settingsGroupReminders,
    l10n.settingsGroupFocus,
    l10n.settingsGroupAccount,
    l10n.settingsGroupHelp,
  ];

  /// Every row, in order. Subtitles show the current state where the app
  /// knows it.
  List<_SettingsEntry> _entries(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    final theme = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final language = locale?.languageCode == 'en'
        ? l10n.settingsLanguageEnglish
        : l10n.settingsLanguageBangla;
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final textSettings =
        ref.watch(appTextSettingsProvider).value ?? const AppTextSettings();
    final prayerSettings = ref.watch(prayerTimeSettingsProvider).value;
    final place = prayerSettings?.locationLabel?.trim() ?? '';
    final prayerSummary = [
      if (place.isNotEmpty) place,
      if (prayerSettings != null)
        prayerSettings.madhab == PrayerMadhab.hanafi
            ? l10n.prayerMadhabHanafi
            : l10n.madhabShortStandard,
    ].join(' · ');
    final durood = ref
        .watch(dhikrIntervalSettingsProvider(DhikrIntervalKind.durood))
        .value;
    final reminderSummary = durood != null && durood.enabled
        ? [
            l10n.settingsDuroodEvery(
              AppNumberFormatter.localizeDigits(
                '${durood.intervalMinutes}',
                l10n.localeName,
              ),
            ),
            if (durood.fullScreen) l10n.settingsFullScreenOn,
          ].join(' · ')
        : l10n.settingsRemindersSubtitle;
    final widgetCount = ref.watch(_installedWidgetCountProvider).value ?? 0;
    final locks = locksSummary(ref, l10n);
    final version = ref.watch(_packageInfoProvider).value?.version;
    final jamaahCount =
        ref.watch(jamaahSettingsProvider).value?.regularTimes.length ?? 0;
    // The same list as the page it opens (Android only).
    final missing = android ? watchPhoneChecksMissing(ref) : 0;
    String n(int value) =>
        AppNumberFormatter.localizeDigits('$value', l10n.localeName);

    return [
      _SettingsEntry(
        group: l10n.settingsGroupDisplay,
        icon: Icons.palette_rounded,
        title: l10n.settingsTileAppearanceLanguage,
        subtitle: l10n.settingsAppearanceSummary(
          theme.localizedLabel(l10n),
          language,
        ),
        keywords: 'theme language dark color থিম ভাষা রং অন্ধকার',
        accent: tokens.settingsAccent,
        onTap: () => _openDetail(context, const AppearanceAndLanguagePage()),
        wrap: (child) => SettingsShowcase.buildAppearanceTarget(
          context: context,
          child: child,
        ),
      ),
      _SettingsEntry(
        group: l10n.settingsGroupDisplay,
        icon: Icons.text_fields_rounded,
        title: l10n.settingsTileTextReading,
        subtitle: l10n.textReadingSummary(
          textSettings.followPhone
              ? l10n.textSizeFollowPhoneShort
              : appTextScaleLabel(l10n, textSettings.scale),
          arabicFontLabel(l10n, reading.fontMode),
        ),
        keywords:
            'font arabic text size easy reading ফন্ট আরবি লেখা আকার বড় সহজে পড়ার মোড উচ্চারণ অর্থ',
        accent: tokens.duaAccent,
        onTap: () => _openDetail(context, const TextReadingSettingsPage()),
      ),
      if (hasAndroidNativeFeatures)
        _SettingsEntry(
          group: l10n.settingsGroupDisplay,
          icon: Icons.widgets_rounded,
          title: l10n.settingsWidgetsTitle,
          subtitle: widgetCount > 0
              ? l10n.settingsWidgetsCount(n(widgetCount))
              : l10n.settingsWidgetsSubtitle,
          keywords: 'widget home screen উইজেট হোম',
          accent: tokens.amalAccent,
          onTap: () => _openDetail(context, const HomeScreenWidgetsPage()),
          wrap: (child) => SettingsShowcase.buildWidgetTarget(
            context: context,
            child: child,
          ),
        ),
      _SettingsEntry(
        group: l10n.settingsGroupPrayer,
        icon: Icons.mosque_rounded,
        title: l10n.settingsTilePrayerCalendar,
        subtitle: prayerSummary.isNotEmpty
            ? prayerSummary
            : l10n.settingsTilePrayerCalendarSubtitle,
        keywords:
            'prayer time location madhab নামাজের সময় লোকেশন মাযহাব হানাফি',
        accent: tokens.prayerAccent,
        onTap: () => _openDetail(context, const PrayerTimeSettingsPage()),
      ),
      _SettingsEntry(
        group: l10n.settingsGroupPrayer,
        icon: Icons.groups_rounded,
        title: l10n.jamaahTimesTitle,
        subtitle: jamaahCount > 0
            ? l10n.settingsJamaahSummary(n(jamaahCount))
            : l10n.jamaahTimesSubtitle,
        keywords: 'jamaat mosque জামাত মসজিদ',
        accent: tokens.prayerAccent,
        onTap: () => _openDetail(context, const JamaahTimesScreen()),
      ),
      // ভাই / বোন lives on the profile page; found here by search only.
      _SettingsEntry(
        searchOnly: true,
        group: l10n.settingsGroupPrayer,
        icon: Icons.person_outline_rounded,
        title: l10n.profilePrayerGenderTitle,
        subtitle: prayerGenderLabel(
          l10n,
          ref.watch(prayerGenderProvider).value,
        ),
        keywords: 'gender male female brother sister ভাই বোন পুরুষ মহিলা',
        accent: tokens.prayerAccent,
        onTap: () => _openDetail(context, const ProfileDetailPage()),
      ),
      _SettingsEntry(
        group: l10n.settingsGroupReminders,
        icon: Icons.notifications_active_rounded,
        // Only the Durood/Istighfar reminders live here now; the rest of
        // the reminder setup is in the Reminder hub's Setup tab (the
        // owner, 2026-12-08).
        title: l10n.settingsDuroodIstighfarTitle,
        subtitle: reminderSummary,
        keywords:
            'reminder notification alarm durood istighfar full screen রিমাইন্ডার নোটিফিকেশন অ্যালার্ম দরুদ দরূদ ইস্তিগফার ইস্তেগফার',
        accent: tokens.warningColor,
        onTap: () => _openDetail(context, const RemindersSettingsPage()),
      ),
      if (android)
        _SettingsEntry(
          group: l10n.settingsGroupReminders,
          icon: Icons.verified_user_rounded,
          title: l10n.settingsReliabilityTitle,
          subtitle: l10n.settingsReliabilitySubtitle,
          keywords:
              'permission battery exact alarm autostart অনুমতি ব্যাটারি অটো স্টার্ট',
          accent: missing > 0 ? tokens.warningColor : tokens.successColor,
          trailing: missing > 0
              ? SettingsStatusChip(
                  label: l10n.settingsReliabilityBadge(n(missing)),
                  warning: true,
                )
              : null,
          onTap: () => _openDetail(context, const PhoneReliabilityPage()),
        ),
      if (android)
        _SettingsEntry(
          group: l10n.settingsGroupFocus,
          icon: Icons.lock_rounded,
          title: l10n.settingsLocksTitle,
          subtitle: locks ?? l10n.settingsLocksSubtitle,
          keywords: 'lock salah focus sleep limit লক নামাজ ফোকাস ঘুম সীমা',
          accent: tokens.primaryAccent,
          onTap: () => _openDetail(context, const LocksHubPage()),
        ),
      // Sharing progress with a mentor (held back, see FeatureFlags.mentor).
      if (FeatureFlags.mentor)
        _SettingsEntry(
          group: l10n.settingsGroupAccount,
          icon: Icons.school_rounded,
          title: l10n.mentorTitle,
          subtitle: l10n.mentorSubtitle,
          keywords: 'mentor মেন্টর',
          accent: tokens.primaryAccent,
          onTap: () => _openDetail(context, const MentorScreen()),
        ),
      _SettingsEntry(
        group: l10n.settingsGroupHelp,
        icon: Icons.menu_book_rounded,
        title: l10n.settingsAppGuideTitle,
        subtitle: l10n.settingsAppGuideSubtitle,
        keywords: 'guide video help গাইড ভিডিও',
        accent: tokens.textSecondary,
        onTap: () => _openDetail(context, const AppGuideScreen()),
        wrap: (child) => SettingsShowcase.buildAppGuideTarget(
          context: context,
          child: child,
        ),
      ),
      // The full guide on the website, in the app's language.
      _SettingsEntry(
        group: l10n.settingsGroupHelp,
        icon: Icons.open_in_new_rounded,
        title: l10n.webGuideTitle,
        subtitle: l10n.webGuideSubtitle,
        keywords:
            'guide manual web pdf how to use গাইড নিয়ম ব্যবহার ওয়েবসাইট',
        accent: tokens.primaryAccent,
        onTap: () => openWebGuide(context),
      ),
      _SettingsEntry(
        group: l10n.settingsGroupHelp,
        icon: Icons.chat_bubble_outline_rounded,
        title: l10n.settingsHelpContactTitle,
        subtitle: l10n.settingsHelpContactSubtitle,
        keywords:
            'faq contact feedback bug share rate প্রশ্ন উত্তর যোগাযোগ ফিডব্যাক সমস্যা শেয়ার রেটিং',
        accent: tokens.infoColor,
        onTap: () => _openDetail(context, const HelpContactPage()),
      ),
      _SettingsEntry(
        group: l10n.settingsGroupHelp,
        icon: Icons.info_outline_rounded,
        title: l10n.settingsAboutTitle,
        subtitle: version == null
            ? l10n.settingsAboutSubtitle
            : l10n.settingsVersion(
                AppNumberFormatter.localizeDigits(version, l10n.localeName),
              ),
        keywords:
            'about privacy licence version পরিচিতি গোপনীয়তা লাইসেন্স সংস্করণ',
        accent: tokens.successColor,
        onTap: () => _openDetail(context, const AboutLegalPage()),
      ),
    ];
  }

  Widget _tile(_SettingsEntry entry, {bool showGroup = false}) {
    final row = SettingsRow(
      icon: entry.icon,
      iconColor: entry.accent,
      title: entry.title,
      subtitle: showGroup
          ? '${entry.group} · ${entry.subtitle}'
          : entry.subtitle,
      trailing: entry.trailing,
      onTap: entry.onTap,
    );
    if (showGroup) return row;
    return entry.wrap?.call(row) ?? row;
  }

  List<Widget> _searchResults(
    BuildContext context,
    List<_SettingsEntry> entries,
  ) {
    final l10n = AppLocalizations.of(context);
    final found = entries.where((e) => e.matches(_query)).toList();
    if (found.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(
            child: Text(
              l10n.settingsSearchEmpty,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
          ),
        ),
      ];
    }
    return [
      SettingsGroupLabel(l10n.settingsSearchResults),
      SettingsGroup(
        children: [for (final entry in found) _tile(entry, showGroup: true)],
      ),
    ];
  }

  // runSignOutFlow asks "সাইন আউট করবেন?" itself.
  Future<void> _confirmSignOut(BuildContext context) =>
      runSignOutFlow(context, ref);

  void _openDetail(BuildContext context, Widget page) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => page));
  }
}

/// The account row's round picture: the name's first letter.
class _Avatar extends StatelessWidget {
  const _Avatar({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final letter = (name ?? '').trim().characters.firstOrNull?.toUpperCase();
    return CircleAvatar(
      radius: 22,
      backgroundColor: tokens.primaryAccent,
      child: letter == null
          ? const Icon(Icons.person_rounded, color: Colors.white)
          : Text(
              letter,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}
