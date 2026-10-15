import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:home_widget/home_widget.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../reminders/application/strong_alarm_readiness_controller.dart';
import '../../reminders/data/reminder_reliability_service.dart';
import '../../reminders/presentation/settings/device_alarm_settings_card.dart';
import '../../reminders/presentation/widgets/strong_alarm_readiness_card.dart';
import '../../widgets/services/amal_widget_snapshot_service.dart';
import '../../widgets/services/dhikir_widget_snapshot_service.dart';
import '../../widgets/services/home_widget_update_service.dart';
import '../../widgets/application/reliability_prompt.dart';
import '../../widgets/presentation/reliability_prompt_sheet.dart';
import '../../widgets/services/prayer_widget_snapshot_service.dart';
import 'widgets/privacy_data_card.dart';
import 'widgets/settings_action_tile.dart';
import 'widgets/settings_detail_scaffold.dart';
import 'widgets/settings_section_card.dart';

const _supportEmail = 'alifsalek.as@gmail.com';
const _androidPackageId = 'com.amaltracker.app';
const _playStoreUrl =
    'https://play.google.com/store/apps/details?id=$_androidPackageId';

bool _isBangla(BuildContext context) =>
    AppLocalizations.of(context).localeName == 'bn';

abstract class HomeWidgetPinGateway {
  const HomeWidgetPinGateway();

  Future<bool> isPinSupported();

  Future<List<String>> installedAndroidClassNames();

  Future<void> requestPin({required String qualifiedAndroidName});
}

class HomeWidgetPluginGateway extends HomeWidgetPinGateway {
  const HomeWidgetPluginGateway();

  @override
  Future<bool> isPinSupported() async {
    if (!Platform.isAndroid) {
      return false;
    }
    final supported = await HomeWidget.isRequestPinWidgetSupported();
    return supported ?? false;
  }

  @override
  Future<List<String>> installedAndroidClassNames() async {
    if (!Platform.isAndroid) {
      return const [];
    }

    final widgets = await HomeWidget.getInstalledWidgets();
    return widgets
        .map((widget) => widget.androidClassName?.trim())
        .whereType<String>()
        .where((className) => className.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<void> requestPin({required String qualifiedAndroidName}) {
    return HomeWidget.requestPinWidget(
      qualifiedAndroidName: qualifiedAndroidName,
    );
  }
}

class HomeScreenWidgetsPage extends ConsumerStatefulWidget {
  const HomeScreenWidgetsPage({
    super.key,
    this.pinGateway = const HomeWidgetPluginGateway(),
  });

  final HomeWidgetPinGateway pinGateway;

  @override
  ConsumerState<HomeScreenWidgetsPage> createState() =>
      _HomeScreenWidgetsPageState();
}

class _HomeScreenWidgetsPageState extends ConsumerState<HomeScreenWidgetsPage>
    with WidgetsBindingObserver {
  bool _refreshing = false;
  bool _checkingPinStatus = true;
  bool _pinSupported = false;
  String? _pinningQualifiedName;
  Set<String> _installedAndroidClassNames = const {};
  bool _pinStatusLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(Future.microtask(_refreshPinStatus));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPinStatus(showError: false));
    }
  }

  Future<void> _refreshPinStatus({bool showError = true}) async {
    if (mounted) {
      setState(() => _checkingPinStatus = true);
    }

    try {
      final supported = await widget.pinGateway.isPinSupported();
      final installed = await widget.pinGateway.installedAndroidClassNames();
      if (!mounted) {
        return;
      }

      final prayerWidget =
          PrayerWidgetSnapshotService.androidWidgetQualifiedName;
      final hadPrayerWidget = _isInstalled(prayerWidget);
      final wasLoaded = _pinStatusLoaded;
      setState(() {
        _pinSupported = supported;
        _installedAndroidClassNames = installed.toSet();
        _checkingPinStatus = false;
        _pinStatusLoaded = true;
      });
      if (wasLoaded && !hadPrayerWidget && _isInstalled(prayerWidget)) {
        unawaited(_onPrayerWidgetAdded());
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _pinSupported = false;
        _checkingPinStatus = false;
      });

      if (showError) {
        _showMessage(
          _isBangla(context)
              ? 'Widget status পরীক্ষা করা যায়নি। Manual setup ব্যবহার করুন।'
              : 'Could not check widget status. Use manual setup instead.',
        );
      }
    }
  }

  /// The prayer widget was just added: ask for the settings that keep it
  /// updating on time while the app is closed (only if any are missing).
  Future<void> _onPrayerWidgetAdded() async {
    final show = await ref
        .read(reliabilityPromptCoordinatorProvider)
        .shouldShow(ReliabilityPromptTrigger.widgetAdded);
    if (!show || !mounted) return;
    await showReliabilityPromptSheet(context, ref);
  }

  Future<void> _refreshWidgets() async {
    if (_refreshing) {
      return;
    }

    setState(() => _refreshing = true);
    try {
      await ref.read(homeWidgetUpdateServiceProvider).refreshOnly();
      await _refreshPinStatus(showError: false);
      if (!mounted) {
        return;
      }
      _showMessage(
        _isBangla(context)
            ? 'Widget data ও status refresh করা হয়েছে।'
            : 'Widget data and status have been refreshed.',
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage(
        _isBangla(context)
            ? 'Widget refresh করা যায়নি। আবার চেষ্টা করুন।'
            : 'Could not refresh widgets. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _showPinGuideSheet(_HomeWidgetDefinition definition) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            MediaQuery.of(bottomSheetContext).padding.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.textMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.warningColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.widgets_rounded,
                      color: tokens.warningColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      isBn
                          ? 'উইজেট যোগ করার নির্দেশিকা'
                          : 'Widget Pinning Guide',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: tokens.warningColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(
                    color: tokens.warningColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: tokens.warningColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isBn
                                ? 'ডায়ালগ পপআপ দেখতে পাচ্ছেন না?'
                                : 'Don’t see a confirmation dialog?',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isBn
                          ? 'Xiaomi, POCO, Vivo, Realme বা Samsung ফোনে কাস্টম সিকিউরিটির কারণে সরাসরি পপআপ ব্লক থাকতে পারে।'
                          : 'Due to OEM launcher restrictions on Xiaomi, POCO, Vivo, Realme, or Samsung devices, the direct dialog may be blocked.',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(bottomSheetContext).pop();
                  ref
                      .read(reminderReliabilityStatusProvider.notifier)
                      .openAction(
                        ReminderReliabilityAction
                            .openManufacturerOtherPermissions,
                      );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.primaryAccent,
                  side: BorderSide(color: tokens.primaryAccent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                  ),
                ),
                icon: const Icon(Icons.settings_suggest_rounded),
                label: Text(
                  isBn
                      ? '১-ক্লিকে পপআপ পারমিশন দিন (App Settings)'
                      : 'Grant Pop-up Permission in App Settings',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: Divider(color: tokens.borderColor)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      isBn
                          ? 'অথবা ম্যানুয়ালি যোগ করুন (সহজতম)'
                          : 'OR Add Manually (Easiest)',
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: tokens.borderColor)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _NumberedInstruction(
                number: '১',
                englishNumber: '1',
                text: isBn
                    ? 'Home Screen-এর খালি জায়গায় চেপে ধরে থাকুন (Long press)।'
                    : 'Long-press an empty space on your phone home screen.',
              ),
              _NumberedInstruction(
                number: '২',
                englishNumber: '2',
                text: isBn
                    ? 'Widgets অপশন সিলেক্ট করে "Islamic Amal Tracker" খুঁজুন।'
                    : 'Tap Widgets and find "Islamic Amal Tracker".',
              ),
              _NumberedInstruction(
                number: '৩',
                englishNumber: '3',
                text: isBn
                    ? '${definition.title} টি টেনে (Drag) হোম স্ক্রিনে বসিয়ে দিন।'
                    : 'Drag ${definition.title} onto your home screen.',
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => Navigator.of(bottomSheetContext).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                  ),
                ),
                child: Text(
                  isBn ? 'ঠিক আছে / বুঝেছি' : 'Got It',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _requestPin(_HomeWidgetDefinition definition) async {
    if (_checkingPinStatus || _pinningQualifiedName != null) {
      return;
    }

    if (!_pinSupported) {
      _showMessage(
        _isBangla(context)
            ? 'এই launcher-এ direct add support নেই। নিচের manual setup অনুসরণ করুন।'
            : 'Direct add is not supported by this launcher. Use the manual setup below.',
      );
      return;
    }

    setState(() => _pinningQualifiedName = definition.qualifiedAndroidName);

    try {
      await ref.read(homeWidgetUpdateServiceProvider).refreshOnly();
      await widget.pinGateway.requestPin(
        qualifiedAndroidName: definition.qualifiedAndroidName,
      );
      if (!mounted) {
        return;
      }

      _showPinGuideSheet(definition);
      _schedulePinStatusRefreshes();
    } on PlatformException {
      if (!mounted) {
        return;
      }
      _showMessage(
        _isBangla(context)
            ? 'Widget add request পাঠানো যায়নি। Manual setup ব্যবহার করুন।'
            : 'Could not send the widget add request. Use manual setup instead.',
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage(
        _isBangla(context)
            ? 'Widget add করা যায়নি। আবার চেষ্টা করুন।'
            : 'Could not add the widget. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _pinningQualifiedName = null);
      }
    }
  }

  void _schedulePinStatusRefreshes() {
    for (final delay in const [Duration(seconds: 1), Duration(seconds: 4)]) {
      unawaited(
        Future<void>.delayed(delay, () async {
          if (!mounted) {
            return;
          }
          await _refreshPinStatus(showError: false);
        }),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  bool _isInstalled(String qualifiedAndroidName) {
    final simpleName = qualifiedAndroidName.split('.').last;
    return _installedAndroidClassNames.any((className) {
      return className == qualifiedAndroidName ||
          className == simpleName ||
          className.endsWith('.$simpleName');
    });
  }

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;
    final definitions = [
      _HomeWidgetDefinition(
        keyName: 'prayer',
        icon: Icons.mosque_rounded,
        accent: tokens.prayerAccent,
        title: 'Prayer Widget',
        description: isBn
            ? 'বর্তমান ও পরবর্তী সালাতের সময় দেখায়।'
            : 'Shows the current and next prayer times.',
        qualifiedAndroidName:
            PrayerWidgetSnapshotService.androidWidgetQualifiedName,
      ),
      _HomeWidgetDefinition(
        keyName: 'amal',
        icon: Icons.checklist_rounded,
        accent: tokens.amalAccent,
        title: 'Daily Amal Widget',
        description: isBn
            ? 'আজকের pending Amal দেখায় এবং দ্রুত complete করতে দেয়।'
            : 'Shows today’s pending Amal and supports quick completion.',
        qualifiedAndroidName:
            AmalWidgetSnapshotService.androidWidgetQualifiedName,
      ),
      _HomeWidgetDefinition(
        keyName: 'dhikr',
        icon: Icons.touch_app_rounded,
        accent: tokens.dhikrAccent,
        title: 'Dhikr Widget',
        description: isBn
            ? 'Dhikr progress দেখায় এবং home screen থেকে count করতে দেয়।'
            : 'Shows Dhikr progress and supports counting from the home screen.',
        qualifiedAndroidName:
            DhikirWidgetSnapshotService.androidWidgetQualifiedName,
      ),
    ];

    return SettingsDetailScaffold(
      title: 'Home Screen Widgets',
      subtitle: isBn
          ? 'Prayer, Amal ও Dhikr widget সরাসরি Home Screen-এ যোগ করুন'
          : 'Add Prayer, Amal and Dhikr widgets directly to the Home Screen',
      icon: Icons.widgets_rounded,
      accent: tokens.amalAccent,
      onRefresh: _refreshWidgets,
      children: [
        _NoticeCard(
          icon: _pinSupported
              ? Icons.add_to_home_screen_rounded
              : Icons.android_rounded,
          accent: _pinSupported ? tokens.successColor : tokens.warningColor,
          title: _checkingPinStatus
              ? (isBn
                    ? 'Direct add support পরীক্ষা হচ্ছে'
                    : 'Checking direct add support')
              : _pinSupported
              ? (isBn ? 'এক tap-এ widget যোগ করুন' : 'Add widgets in one tap')
              : (isBn ? 'Manual setup প্রয়োজন' : 'Manual setup required'),
          description: _checkingPinStatus
              ? (isBn
                    ? 'Launcher support ও বর্তমান widget status পরীক্ষা করা হচ্ছে।'
                    : 'Checking launcher support and current widget status.')
              : _pinSupported
              ? (isBn
                    ? 'Add button চাপলে Android-এর confirmation dialog খুলবে। সেখানে Add confirm করুন।'
                    : 'Tap an Add button to open Android’s confirmation dialog, then confirm Add.')
              : (isBn
                    ? 'এই phone launcher direct widget pinning support করে না। নিচের manual setup ব্যবহার করুন।'
                    : 'This phone launcher does not support direct widget pinning. Use the manual setup below.'),
        ),
        if (_isInstalled(
          PrayerWidgetSnapshotService.androidWidgetQualifiedName,
        )) ...[
          const SizedBox(height: AppSpacing.md),
          const _WidgetReliabilityStatusTile(),
        ],
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: 'Available Widgets',
          description: isBn
              ? 'Added status দেখুন অথবা প্রয়োজনীয় widget সরাসরি যোগ করুন।'
              : 'Check the added status or add the required widget directly.',
          child: Column(
            children: [
              for (var index = 0; index < definitions.length; index++) ...[
                _HomeWidgetPinRow(
                  definition: definitions[index],
                  isBangla: isBn,
                  installed: _isInstalled(
                    definitions[index].qualifiedAndroidName,
                  ),
                  checking: _checkingPinStatus,
                  supported: _pinSupported,
                  pinning:
                      _pinningQualifiedName ==
                      definitions[index].qualifiedAndroidName,
                  anyPinRequestRunning: _pinningQualifiedName != null,
                  onPressed: () => _requestPin(definitions[index]),
                ),
                if (index != definitions.length - 1)
                  const Divider(height: AppSpacing.xl),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ref
            .watch(reminderReliabilityStatusProvider)
            .when(
              data: (status) {
                final mBrand = (status.manufacturer ?? 'Device').toUpperCase();
                final rawBrand = status.manufacturer ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: SettingsSectionCard(
                    title: isBn
                        ? '$mBrand বিশেষ উইজেট পারমিশন সেটআপ'
                        : '$mBrand Special Widget Permission Setup',
                    description: isBn
                        ? 'আপনার $rawBrand ফোনে ব্যাকগ্রাউন্ড পপআপ বা উইজেট উইন্ডো ডাইরেক্ট যোগ করার জন্য প্রয়োজনীয় ডিভাইস সেটিং।'
                        : 'Required device settings for background popups and direct widget addition on your $rawBrand phone.',
                    child: DeviceAlarmSettingsCard(manufacturer: rawBrand),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
        SettingsSectionCard(
          title: 'Manual Widget Setup',
          description: isBn
              ? 'Direct add না চললে অথবা launcher support না করলে এই পদ্ধতি ব্যবহার করুন।'
              : 'Use this method if direct add does not work or the launcher does not support it.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NumberedInstruction(
                number: '১',
                englishNumber: '1',
                text: isBn
                    ? 'Phone-এর home screen-এর খালি জায়গায় long press করুন।'
                    : 'Long-press an empty area of the phone home screen.',
              ),
              _NumberedInstruction(
                number: '২',
                englishNumber: '2',
                text: isBn
                    ? 'Widgets অথবা Add widgets option খুলুন।'
                    : 'Open Widgets or Add widgets.',
              ),
              _NumberedInstruction(
                number: '৩',
                englishNumber: '3',
                text: isBn
                    ? 'Islamic Amal Tracker নির্বাচন করে প্রয়োজনীয় widget drag করুন।'
                    : 'Choose Islamic Amal Tracker and drag the required widget.',
              ),
              _NumberedInstruction(
                number: '৪',
                englishNumber: '4',
                text: isBn
                    ? 'Data পুরোনো দেখালে নিচের Refresh button চাপুন।'
                    : 'Use the Refresh button below if the data appears outdated.',
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _refreshing ? null : _refreshWidgets,
                  icon: _refreshing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(
                    isBn
                        ? 'Widget Data ও Status Refresh করুন'
                        : 'Refresh Widget Data and Status',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeWidgetDefinition {
  const _HomeWidgetDefinition({
    required this.keyName,
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
    required this.qualifiedAndroidName,
  });

  final String keyName;
  final IconData icon;
  final Color accent;
  final String title;
  final String description;
  final String qualifiedAndroidName;
}

class _HomeWidgetPinRow extends StatelessWidget {
  const _HomeWidgetPinRow({
    required this.definition,
    required this.isBangla,
    required this.installed,
    required this.checking,
    required this.supported,
    required this.pinning,
    required this.anyPinRequestRunning,
    required this.onPressed,
  });

  final _HomeWidgetDefinition definition;
  final bool isBangla;
  final bool installed;
  final bool checking;
  final bool supported;
  final bool pinning;
  final bool anyPinRequestRunning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final statusText = checking
        ? (isBangla ? 'পরীক্ষা হচ্ছে…' : 'Checking…')
        : installed
        ? (isBangla ? 'যোগ করা আছে' : 'Added')
        : (isBangla ? 'যোগ করা হয়নি' : 'Not added');
    final statusColor = checking
        ? tokens.textSecondary
        : installed
        ? tokens.successColor
        : tokens.warningColor;
    final buttonLabel = !supported && !checking
        ? (isBangla ? 'Manual Setup ব্যবহার করুন' : 'Use Manual Setup')
        : installed
        ? (isBangla ? 'আরেকটি যোগ করুন' : 'Add Another')
        : (isBangla ? 'Home Screen-এ যোগ করুন' : 'Add to Home Screen');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumRoundIconBadge(
              icon: definition.icon,
              accent: definition.accent,
              size: 38,
              iconSize: 19,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    definition.title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    definition.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      height: AppLineHeights.normal,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      if (checking)
                        SizedBox.square(
                          dimension: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: statusColor,
                          ),
                        )
                      else
                        Icon(
                          installed
                              ? Icons.check_circle_rounded
                              : Icons.info_rounded,
                          size: 15,
                          color: statusColor,
                        ),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        key: ValueKey('widget-status-${definition.keyName}'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          key: ValueKey('widget-pin-${definition.keyName}'),
          onPressed: checking || !supported || anyPinRequestRunning
              ? null
              : onPressed,
          icon: pinning
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  installed
                      ? Icons.add_circle_outline_rounded
                      : Icons.add_to_home_screen_rounded,
                ),
          label: Text(buttonLabel),
        ),
      ],
    );
  }
}

class DevicePermissionsPage extends ConsumerStatefulWidget {
  const DevicePermissionsPage({super.key});

  @override
  ConsumerState<DevicePermissionsPage> createState() =>
      _DevicePermissionsPageState();
}

class _DevicePermissionsPageState extends ConsumerState<DevicePermissionsPage> {
  bool _locationServiceEnabled = false;
  LocationPermission _locationPermission = LocationPermission.denied;
  bool _checkingLocation = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshLocationStatus);
  }

  Future<void> _refreshLocationStatus() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      if (!mounted) return;
      setState(() {
        _locationServiceEnabled = serviceEnabled;
        _locationPermission = permission;
        _checkingLocation = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _checkingLocation = false);
    }
  }

  Future<void> _handleLocationAction() async {
    if (!_locationServiceEnabled) {
      await Geolocator.openLocationSettings();
      return;
    }

    if (_locationPermission == LocationPermission.denied) {
      await Geolocator.requestPermission();
      await _refreshLocationStatus();
      return;
    }

    if (_locationPermission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(strongAlarmReadinessProvider);
    await _refreshLocationStatus();
  }

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;
    final locationReady =
        _locationServiceEnabled &&
        (_locationPermission == LocationPermission.always ||
            _locationPermission == LocationPermission.whileInUse);

    String locationStatus() {
      if (_checkingLocation) {
        return 'Checking…';
      }
      if (!_locationServiceEnabled) {
        return isBn ? 'Location বন্ধ' : 'Location off';
      }
      if (_locationPermission == LocationPermission.deniedForever) {
        return isBn ? 'Settings থেকে Allow করুন' : 'Allow from settings';
      }
      if (_locationPermission == LocationPermission.denied) {
        return isBn ? 'Permission প্রয়োজন' : 'Permission required';
      }
      return 'Ready';
    }

    return SettingsDetailScaffold(
      title: 'Device Permissions',
      subtitle: isBn
          ? 'Alarm, notification, background ও location access পরীক্ষা করুন'
          : 'Check alarm, notification, background and location access',
      icon: Icons.admin_panel_settings_rounded,
      accent: tokens.warningColor,
      onRefresh: _refreshAll,
      children: [
        SettingsSectionCard(
          title: 'Alarm & Notification Reliability',
          description: isBn
              ? 'Strong Alarm ও reminder নির্ভরযোগ্যভাবে কাজ করার জন্য প্রয়োজনীয় Android settings।'
              : 'Android settings required for reliable Strong Alarm and reminder delivery.',
          child: const StrongAlarmReadinessCard(),
        ),
        const SizedBox(height: AppSpacing.lg),
        ref
            .watch(reminderReliabilityStatusProvider)
            .when(
              data: (status) {
                final mBrand = (status.manufacturer ?? 'Device').toUpperCase();
                final rawBrand = status.manufacturer ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: SettingsSectionCard(
                    title: isBn
                        ? '$mBrand বিশেষ পারমিশন গাইড'
                        : '$mBrand Device Specific Guide',
                    description: isBn
                        ? 'আপনার $rawBrand ফোনে ব্যাকগ্রাউন্ড পপআপ, অটো-স্টার্ট ও ব্যাটারি সেটিং নির্দেশিকা।'
                        : 'Device-specific guide for background popups, auto-start and battery settings on $rawBrand phones.',
                    child: DeviceAlarmSettingsCard(manufacturer: rawBrand),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: 'Prayer Location',
          description: isBn
              ? 'সঠিক prayer time হিসাবের জন্য location service ও permission প্রয়োজন।'
              : 'Location service and permission are required for accurate prayer times.',
          child: _PermissionStatusRow(
            icon: Icons.location_on_rounded,
            accent: locationReady ? tokens.successColor : tokens.warningColor,
            title: 'Location Access',
            description: locationStatus(),
            ready: locationReady,
            actionLabel: locationReady
                ? null
                : (!_locationServiceEnabled
                      ? (isBn ? 'Location চালু করুন' : 'Turn On Location')
                      : (isBn ? 'Allow করুন' : 'Allow')),
            onPressed: locationReady ? null : _handleLocationAction,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _NoticeCard(
          icon: Icons.info_outline_rounded,
          accent: tokens.infoColor,
          title: isBn
              ? 'Feature settings আলাদা থাকবে'
              : 'Feature settings remain separate',
          description: isBn
              ? 'এই page শুধু phone permission ও reliability দেখায়। Reminder তৈরি বা edit করতে Reminders page ব্যবহার করুন।'
              : 'This page only shows phone permissions and reliability. Use the Reminders page to create or edit reminders.',
        ),
      ],
    );
  }
}

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;
    final faqItems = _faqItems(isBn);

    return SettingsDetailScaffold(
      title: 'Help & Support',
      subtitle: isBn
          ? 'FAQ ও সাধারণ প্রশ্নের উত্তর'
          : 'Frequently Asked Questions (FAQ)',
      icon: Icons.support_agent_rounded,
      accent: tokens.infoColor,
      children: [
        SettingsSectionCard(
          title: 'Frequently Asked Questions',
          child: Column(
            children: [
              for (var index = 0; index < faqItems.length; index++) ...[
                Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(
                      left: AppSpacing.md,
                      right: AppSpacing.md,
                      bottom: AppSpacing.md,
                    ),
                    title: Text(
                      faqItems[index].question,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          faqItems[index].answer,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.textSecondary,
                                height: AppLineHeights.relaxed,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (index != faqItems.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

const _facebookPageUrl = 'https://www.facebook.com/IAM.effytech';
const _facebookGroupUrl = 'https://www.facebook.com/groups/amaltracker';
const _whatsAppUrl = 'https://wa.me/8801730814853';

Future<void> _openExternalUrl(BuildContext context, String urlString) async {
  final uri = Uri.parse(urlString);
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    if (!context.mounted) return;
    String displayCopy = urlString;
    if (urlString.startsWith('mailto:')) {
      displayCopy = urlString.replaceFirst('mailto:', '').split('?').first;
    }
    await Clipboard.setData(ClipboardData(text: displayCopy));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isBangla(context)
              ? 'অ্যাপটি সরাসরি খোলা যায়নি। লিংকটি কপি করা হয়েছে: $displayCopy'
              : 'Could not open app directly. Copied to clipboard: $displayCopy',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class ContactFeedbackPage extends StatelessWidget {
  const ContactFeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: isBn ? 'যোগাযোগ ও ফিডব্যাক' : 'Contact & Feedback',
      subtitle: isBn
          ? 'Bug report, feedback ও সরাসরি যোগাযোগ'
          : 'Bug reports, feedback and direct contact',
      icon: Icons.mark_email_unread_rounded,
      accent: tokens.warningColor,
      children: const [ContactFeedbackCard()],
    );
  }
}

class ContactFeedbackCard extends StatelessWidget {
  const ContactFeedbackCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: isBn ? 'যোগাযোগ ও ফিডব্যাক' : 'CONTACT & FEEDBACK',
      child: Column(
        children: [
          SettingsActionTile(
            icon: Icons.bug_report_rounded,
            title: isBn ? 'বাগ রিপোর্ট করুন' : 'Report an Issue',
            subtitle: isBn
                ? 'WhatsApp, Facebook বা Email-এ সমস্যা জানান'
                : 'Report issues via WhatsApp, Facebook or Email',
            accent: tokens.dangerColor,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReportIssuePage()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SettingsActionTile(
            icon: Icons.rate_review_rounded,
            title: isBn ? 'ফিডব্যাক ও পরামর্শ' : 'Send Feedback',
            subtitle: isBn
                ? 'FB Group, Page বা Email-এ মতামত শেয়ার করুন'
                : 'Share ideas via FB Group, Page or Email',
            accent: tokens.primaryAccent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SendFeedbackPage()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SettingsActionTile(
            icon: Icons.email_rounded,
            title: isBn ? 'যোগাযোগ করুন' : 'Contact Us',
            subtitle: _facebookPageUrl,
            accent: tokens.successColor,
            onTap: () => _openExternalUrl(context, _facebookPageUrl),
          ),
        ],
      ),
    );
  }
}

class ReportIssuePage extends StatelessWidget {
  const ReportIssuePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: isBn ? 'বাগ রিপোর্ট করুন' : 'Report an Issue',
      subtitle: isBn
          ? 'সমস্যা বা ক্রুটি আমাদের সরাসরি জানান'
          : 'Report any issue or bug directly to us',
      icon: Icons.bug_report_rounded,
      accent: tokens.dangerColor,
      children: [
        _SupportFormCard(
          icon: Icons.bug_report_rounded,
          accentColor: tokens.dangerColor,
          title: isBn ? 'বাগ রিপোর্ট করুন' : 'Report an Issue',
          description: isBn
              ? 'আমরা আপনার মতামতকে মূল্য দিয়ে থাকি এবং আপনাকে সেরা ইউজার এক্সপেরিয়েন্স দেয়ার জন্য চেষ্টা করি। আমাদের অ্যাপ ব্যবহার করার সময় যদি কোনো সমস্যা বা ত্রুটির সম্মুখীন হন,তাহলে এখানে সমস্যাটি বিস্তারিত জানিয়ে স্ক্রিনশট /ভিডিও-সহ রিপোর্ট করুন। এতে বাগ দ্রুত শনাক্ত করতে এবং সমাধান করতে সাহায্য করবে।\n\nআমাদের অ্যাপ উন্নত করতে সাহায্য করার জন্য আপনাকে ধন্যবাদ। জাজাকাল্লাহু খায়ের!'
              : 'We value your feedback and strive to provide you with the best user experience. If you encounter any issue or bug while using our app, please report it in detail along with screenshots or videos. This will help us quickly identify and resolve the issue.\n\nThank you for helping us improve our app. Jazakallah Khair!',
          buttons: [
            _ContactActionButton(
              icon: Icons.chat_rounded,
              label: isBn ? 'WhatsApp-এ মেসেজ দিন' : 'Chat on WhatsApp',
              gradient: const LinearGradient(
                colors: [Color(0xFF25D366), Color(0xFF128C7E)],
              ),
              onTap: () => _openExternalUrl(context, _whatsAppUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.forum_rounded,
              label: isBn ? 'Facebook Page-এ কথা বলুন' : 'Chat With Us',
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0084FF),
                  Color(0xFFA200FF),
                  Color(0xFFFF4E50),
                ],
              ),
              onTap: () => _openExternalUrl(context, _facebookPageUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.mail_rounded,
              label: isBn ? 'ইমেইল পাঠান' : 'Write a Mail to Us',
              backgroundColor: const Color(0xFFFCE8E6),
              textColor: const Color(0xFFC5221F),
              iconColor: const Color(0xFFEA4335),
              onTap: () => _sendSupportEmail(
                context,
                subject: 'Islamic Amal Tracker Issue Report',
                prompt: isBn
                    ? 'সমস্যার বিবরণ:\n\nকীভাবে আবার ঘটানো যায়:\n\nExpected result:\n\nActual result:'
                    : 'Issue description:\n\nSteps to reproduce:\n\nExpected result:\n\nActual result:',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class SendFeedbackPage extends StatelessWidget {
  const SendFeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: isBn ? 'ফিডব্যাক ও পরামর্শ' : 'Send Feedback',
      subtitle: isBn
          ? 'অ্যাপ উন্নয়নে আপনার পরামর্শ প্রদান করুন'
          : 'Share your ideas and suggestions to improve the app',
      icon: Icons.rate_review_rounded,
      accent: tokens.primaryAccent,
      children: [
        _SupportFormCard(
          icon: Icons.rate_review_rounded,
          accentColor: tokens.primaryAccent,
          title: isBn ? 'ফিডব্যাক ও পরামর্শ' : 'Send Feedback',
          description: isBn
              ? 'আপনার যেকোনো গঠনমূলক পরামর্শ বা নতুন ফিচারের আইডিয়া আমাদের অ্যাপকে আরও সুন্দর করতে সাহায্য করবে। আপনার মূল্যবান মতামত আমাদের সাথে শেয়ার করুন।\n\nআমাদের অ্যাপ উন্নত করতে সাহায্য করার জন্য আপনাকে ধন্যবাদ। জাজাকাল্লাহু খায়ের!'
              : 'Any constructive suggestions or new feature ideas will help us make the app even better. Please share your valuable thoughts with us.\n\nThank you for helping us improve our app. Jazakallah Khair!',
          buttons: [
            _ContactActionButton(
              icon: Icons.groups_rounded,
              label: isBn ? 'Facebook Group-এ যুক্ত হন' : 'Join Facebook Group',
              gradient: const LinearGradient(
                colors: [Color(0xFF1877F2), Color(0xFF0056B3)],
              ),
              onTap: () => _openExternalUrl(context, _facebookGroupUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.forum_rounded,
              label: isBn
                  ? 'Facebook Page-এ মেসেজ দিন'
                  : 'Message Facebook Page',
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0084FF),
                  Color(0xFFA200FF),
                  Color(0xFFFF4E50),
                ],
              ),
              onTap: () => _openExternalUrl(context, _facebookPageUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.mail_rounded,
              label: isBn ? 'ইমেইল পাঠান' : 'Write a Mail to Us',
              backgroundColor: const Color(0xFFFCE8E6),
              textColor: const Color(0xFFC5221F),
              iconColor: const Color(0xFFEA4335),
              onTap: () => _sendSupportEmail(
                context,
                subject: 'Islamic Amal Tracker Feedback',
                prompt: isBn
                    ? 'আপনার পরামর্শ বা feedback:\n'
                    : 'Your suggestion or feedback:\n',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SupportFormCard extends StatelessWidget {
  const _SupportFormCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.buttons,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 140,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(isDark ? 0.15 : 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accentColor.withOpacity(isDark ? 0.3 : 0.2),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withOpacity(0.12),
                    ),
                  ),
                  Icon(icon, size: 56, color: accentColor),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: isDark ? tokens.textSecondary : const Color(0xFF333333),
              height: 1.6,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 24),
          ...buttons,
        ],
      ),
    );
  }
}

class _ContactActionButton extends StatelessWidget {
  const _ContactActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.gradient,
    this.backgroundColor,
    this.textColor = Colors.white,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color textColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? (backgroundColor ?? Theme.of(context).primaryColor)
            : null,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: (backgroundColor ?? gradient?.colors.first ?? Colors.black)
                .withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: iconColor, size: 22),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SupportAppPage extends StatelessWidget {
  const SupportAppPage({super.key});

  Future<void> _shareApp(BuildContext context) async {
    final isBn = _isBangla(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Islamic Amal Tracker',
          subject: 'Islamic Amal Tracker',
          text: isBn
              ? 'Islamic Amal Tracker দিয়ে Prayer, Daily Amal, Dhikr, Reading ও Islamic routine track করুন।\n$_playStoreUrl'
              : 'Track Prayer, Daily Amal, Dhikr, Reading and Islamic routines with Islamic Amal Tracker.\n$_playStoreUrl',
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      await _copyAppLink(context);
    }
  }

  Future<void> _copyAppLink(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: _playStoreUrl));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isBangla(context)
              ? 'Play Store link copy হয়েছে।'
              : 'Play Store link copied.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _rateApp(BuildContext context) async {
    final marketUri = Uri.parse('market://details?id=$_androidPackageId');
    final webUri = Uri.parse(_playStoreUrl);

    try {
      if (Platform.isAndroid && await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
        return;
      }
      throw StateError('No supported store link handler.');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isBangla(context)
                ? 'Play Store খোলা যায়নি।'
                : 'Could not open the Play Store.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'Support the App',
      subtitle: isBn
          ? 'App share করুন এবং Play Store-এ rating দিন'
          : 'Share the app and rate it on the Play Store',
      icon: Icons.favorite_rounded,
      accent: tokens.primaryAccent,
      children: [
        _NoticeCard(
          icon: Icons.volunteer_activism_rounded,
          accent: tokens.primaryAccent,
          title: isBn ? 'আপনার support গুরুত্বপূর্ণ' : 'Your support matters',
          description: isBn
              ? 'Appটি share করা ও একটি honest rating দেওয়া নতুন ব্যবহারকারীদের কাছে পৌঁছাতে সাহায্য করে।'
              : 'Sharing the app and leaving an honest rating helps it reach more users.',
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: 'Support Actions',
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.share_rounded,
                title: 'Share Islamic Amal Tracker',
                subtitle: isBn
                    ? 'পরিবার ও বন্ধুদের সঙ্গে appটি share করুন'
                    : 'Share the app with family and friends',
                accent: tokens.primaryAccent,
                onTap: () => _shareApp(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.star_rounded,
                title: 'Rate the App',
                subtitle: isBn
                    ? 'Play Store-এ আপনার honest rating দিন'
                    : 'Leave an honest rating on the Play Store',
                accent: tokens.warningColor,
                onTap: () => _rateApp(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.link_rounded,
                title: 'Copy App Link',
                subtitle: _playStoreUrl,
                accent: tokens.infoColor,
                onTap: () => _copyAppLink(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AboutLegalPage extends StatelessWidget {
  const AboutLegalPage({super.key});

  Future<void> _contactDeveloper(BuildContext context) {
    return _sendSupportEmail(
      context,
      subject: 'Islamic Amal Tracker Inquiry',
      prompt: '',
    );
  }

  void _showPrivacyOverview(BuildContext context) {
    final isBn = _isBangla(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy Overview'),
        content: SingleChildScrollView(
          child: Text(
            isBn
                ? '• Tracking data প্রথমে আপনার device-এ সংরক্ষিত হয়।\n\n'
                      '• Sign in করলে supported data cloud-এর সঙ্গে sync হতে পারে।\n\n'
                      '• Partner Sharing চালু করলে শুধু নির্ধারিত summary data আপনার connected partner-এর সঙ্গে share হয়।\n\n'
                      '• Reflection-এর sensitive content local-first রাখা হয়, যদি না app-এর নির্দিষ্ট sync policy অন্যভাবে স্পষ্টভাবে জানায়।'
                : '• Tracking data is stored on your device first.\n\n'
                      '• When you sign in, supported data may sync with the cloud.\n\n'
                      '• Partner Sharing sends only the designated summary data to your connected partner.\n\n'
                      '• Sensitive Reflection content remains local-first unless a specific sync policy clearly states otherwise.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: 'About & Legal',
      subtitle: isBn
          ? 'App version, developer, privacy ও licenses'
          : 'App version, developer, privacy and licenses',
      icon: Icons.info_outline_rounded,
      accent: tokens.successColor,
      children: [
        SettingsSectionCard(
          title: 'Application',
          child: FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final version = snapshot.hasData
                  ? '${snapshot.data!.version} (${snapshot.data!.buildNumber})'
                  : '2.0.1 (35)';
              return _InformationRow(
                icon: Icons.mosque_rounded,
                accent: tokens.successColor,
                title: 'Islamic Amal Tracker',
                description: 'Version: $version',
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: 'Developer',
          child: Column(
            children: [
              _InformationRow(
                icon: Icons.code_rounded,
                accent: tokens.primaryAccent,
                title: isBn ? 'সালেক বিন হোসাইন' : 'Salek Bin Hossain',
                description: 'Effy Tech',
              ),
              const Divider(height: AppSpacing.lg),
              SettingsActionTile(
                icon: Icons.email_rounded,
                title: 'Contact Developer',
                subtitle: _supportEmail,
                accent: tokens.primaryAccent,
                onTap: () => _contactDeveloper(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const PrivacyDataCard(),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: 'Privacy & Legal',
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.privacy_tip_rounded,
                title: 'Privacy Information',
                subtitle: isBn
                    ? 'Local storage, cloud sync ও Partner Sharing'
                    : 'Local storage, cloud sync and Partner Sharing',
                accent: tokens.successColor,
                onTap: () => _showPrivacyOverview(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.article_outlined,
                title: 'Open-source Licenses',
                subtitle: isBn
                    ? 'ব্যবহৃত software package ও license দেখুন'
                    : 'View software packages and licenses used by the app',
                accent: tokens.textSecondary,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Islamic Amal Tracker',
                  applicationIcon: PremiumRoundIconBadge(
                    icon: Icons.mosque_rounded,
                    accent: tokens.successColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _sendSupportEmail(
  BuildContext context, {
  required String subject,
  required String prompt,
}) async {
  final isBn = _isBangla(context);
  final localeName = AppLocalizations.of(context).localeName;
  final packageInfo = await PackageInfo.fromPlatform();
  final diagnostics = <String>[
    prompt,
    '',
    '---',
    'App: Islamic Amal Tracker',
    'Version: ${packageInfo.version} (${packageInfo.buildNumber})',
    'Platform: ${Platform.operatingSystem}',
    'OS version: ${Platform.operatingSystemVersion}',
    'Language: $localeName',
  ].join('\n');

  String encodeQueryParam(String param) =>
      Uri.encodeComponent(param).replaceAll('+', '%20');

  final mailUrl =
      'mailto:$_supportEmail?subject=${encodeQueryParam(subject)}&body=${encodeQueryParam(diagnostics)}';
  final emailUri = Uri.parse(mailUrl);

  try {
    final launched = await launchUrl(
      emailUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      final fallback = await launchUrl(
        emailUri,
        mode: LaunchMode.platformDefault,
      );
      if (!fallback) {
        throw StateError('No mail handler.');
      }
    }
  } catch (_) {
    await Clipboard.setData(const ClipboardData(text: _supportEmail));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isBn
              ? 'Mail app খোলা যায়নি। Email address copy করা হয়েছে: $_supportEmail'
              : 'Could not open mail app. Email address copied: $_supportEmail',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

List<_FaqItem> _faqItems(bool isBn) => [
  _FaqItem(
    question: isBn
        ? 'Sign in না করলে কি app ব্যবহার করা যাবে?'
        : 'Can I use the app without signing in?',
    answer: isBn
        ? 'হ্যাঁ। App offline-first, তাই মূল tracking feature sign in ছাড়াই ব্যবহার করা যায়। Sign in করলে supported data cloud sync ও device recovery সুবিধা পাওয়া যায়।'
        : 'Yes. The app is offline-first, so core tracking works without signing in. Signing in enables supported cloud sync and device recovery.',
  ),
  _FaqItem(
    question: isBn
        ? 'আমার data কোথায় সংরক্ষিত হয়?'
        : 'Where is my data stored?',
    answer: isBn
        ? 'Tracking data প্রথমে device-এর local database-এ সংরক্ষিত হয়। Signed-in user-এর supported data পরে cloud-এর সঙ্গে sync হতে পারে।'
        : 'Tracking data is stored in the device’s local database first. Supported data for signed-in users may then sync with the cloud.',
  ),
  _FaqItem(
    question: isBn
        ? 'Alarm বা reminder কাজ না করলে কী করব?'
        : 'What should I do if alarms or reminders do not work?',
    answer: isBn
        ? 'Settings → Device Permissions খুলে Notification, Exact Alarm, Full-screen এবং Battery/Auto-start status পরীক্ষা করুন। Reminder তৈরি বা সময় পরিবর্তন Reminders page থেকে করুন।'
        : 'Open Settings → Device Permissions and check Notification, Exact Alarm, Full-screen and Battery/Auto-start status. Create or edit reminder times from the Reminders page.',
  ),
  _FaqItem(
    question: isBn
        ? 'Location permission কেন প্রয়োজন?'
        : 'Why is location permission needed?',
    answer: isBn
        ? 'আপনার এলাকার সঠিক prayer time হিসাবের জন্য location ব্যবহৃত হয়। Prayer settings-এ automatic অথবা manual location বেছে নেওয়া যায়।'
        : 'Location is used to calculate accurate prayer times for your area. Prayer settings support automatic or manual location selection.',
  ),
  _FaqItem(
    question: isBn
        ? 'কত দিনের পুরোনো tracking data edit করা যাবে?'
        : 'How far back can tracking data be edited?',
    answer: isBn
        ? 'Daily Amal, Dhikr, Reading ও Reflection-এ আজসহ সর্বশেষ ৭ দিনের data edit করা যায়। Future date এবং এর চেয়ে পুরোনো data edit করা যায় না।'
        : 'Daily Amal, Dhikr, Reading and Reflection can be edited for the latest 7 days including today. Future dates and older records cannot be edited.',
  ),
  _FaqItem(
    question: isBn
        ? 'Home screen widget update না হলে কী করব?'
        : 'What should I do if a home screen widget does not update?',
    answer: isBn
        ? 'Settings → Home Screen Widgets থেকে Widget Data Refresh চাপুন। এরপরও সমস্যা থাকলে battery restriction ও background access পরীক্ষা করুন।'
        : 'Use Widget Data Refresh under Settings → Home Screen Widgets. If the issue remains, check battery restrictions and background access.',
  ),
  _FaqItem(
    question: isBn
        ? 'Partner Sharing-এ কী share হয়?'
        : 'What is shared through Partner Sharing?',
    answer: isBn
        ? 'শুধু feature-এর জন্য নির্ধারিত summary/stat data connected partner-এর সঙ্গে share হয়। Sensitive Reflection content defaultভাবে public করা হয় না।'
        : 'Only the summary/stat data designated for the feature is shared with a connected partner. Sensitive Reflection content is not made public by default.',
  ),
];

class _FaqItem {
  const _FaqItem({required this.question, required this.answer});

  final String question;
  final String answer;
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(icon: icon, accent: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.tokens.textSecondary,
                    height: AppLineHeights.relaxed,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumRoundIconBadge(
          icon: icon,
          accent: accent,
          size: 36,
          iconSize: 18,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.tokens.textSecondary,
                  height: AppLineHeights.normal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PermissionStatusRow extends StatelessWidget {
  const _PermissionStatusRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
    required this.ready,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String description;
  final bool ready;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PremiumRoundIconBadge(
          icon: icon,
          accent: accent,
          size: 36,
          iconSize: 18,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    ready ? Icons.check_circle_rounded : Icons.warning_rounded,
                    size: 15,
                    color: accent,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (actionLabel != null && onPressed != null)
          TextButton(onPressed: onPressed, child: Text(actionLabel!)),
      ],
    );
  }
}

class _NumberedInstruction extends StatelessWidget {
  const _NumberedInstruction({
    required this.number,
    required this.englishNumber,
    required this.text,
  });

  final String number;
  final String englishNumber;
  final String text;

  @override
  Widget build(BuildContext context) {
    final isBn = _isBangla(context);
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(
              isBn ? number : englishNumber,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether the prayer widget can update on time while the app is closed;
/// tapping opens the setup sheet.
class _WidgetReliabilityStatusTile extends ConsumerWidget {
  const _WidgetReliabilityStatusTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(reminderReliabilityStatusProvider).asData?.value;
    if (status == null) return const SizedBox.shrink();
    final ok = status.exactAlarmAllowed && status.batteryOptimizationIgnored;
    final accent = ok ? tokens.successColor : tokens.warningColor;

    return Material(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: InkWell(
        key: const ValueKey('widget-reliability-status'),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: () =>
            showReliabilityPromptSheet(context, ref, fromSettings: true),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                ok ? Icons.check_circle_rounded : Icons.schedule_rounded,
                color: accent,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.widgetReliabilityStatusTitle,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ok
                          ? l10n.widgetReliabilityStatusOk
                          : l10n.widgetReliabilityStatusFix,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
