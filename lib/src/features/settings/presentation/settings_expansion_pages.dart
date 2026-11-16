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
import '../../widgets/services/routine_widget_snapshot_service.dart';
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
          AppLocalizations.of(context).widgetsPageStatusCheckFailed,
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
        AppLocalizations.of(context).widgetsPageRefreshed,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage(
        AppLocalizations.of(context).widgetsPageRefreshFailed,
      );
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _showPinGuideSheet(_HomeWidgetDefinition definition) {
    final l10n = AppLocalizations.of(context);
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
                      l10n.widgetsPagePinGuideTitle,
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
                            l10n.widgetsPageNoDialogTitle,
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
                      l10n.widgetsPageNoDialogBody,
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
                  l10n.widgetsPageGrantPopup,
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
                      l10n.widgetsPageOrManual,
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
                text: l10n.widgetsPageGuideStep1,
              ),
              _NumberedInstruction(
                number: '২',
                englishNumber: '2',
                text: l10n.widgetsPageGuideStep2,
              ),
              _NumberedInstruction(
                number: '৩',
                englishNumber: '3',
                text: l10n.widgetsPageGuideStep3(definition.title),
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
                  l10n.widgetsPageGotIt,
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
        AppLocalizations.of(context).widgetsPageDirectAddUnsupported,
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
        AppLocalizations.of(context).widgetsPagePinRequestFailed,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage(
        AppLocalizations.of(context).widgetsPageAddFailed,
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final definitions = [
      _HomeWidgetDefinition(
        keyName: 'prayer',
        icon: Icons.mosque_rounded,
        accent: tokens.prayerAccent,
        title: l10n.widgetsPagePrayerWidget,
        description: l10n.widgetsPagePrayerDescription,
        qualifiedAndroidName:
            PrayerWidgetSnapshotService.androidWidgetQualifiedName,
      ),
      _HomeWidgetDefinition(
        keyName: 'amal',
        icon: Icons.checklist_rounded,
        accent: tokens.amalAccent,
        title: l10n.widgetsPageAmalWidget,
        description: l10n.widgetsPageAmalDescription,
        qualifiedAndroidName:
            AmalWidgetSnapshotService.androidWidgetQualifiedName,
      ),
      _HomeWidgetDefinition(
        keyName: 'dhikr',
        icon: Icons.touch_app_rounded,
        accent: tokens.dhikrAccent,
        title: l10n.widgetsPageDhikrWidget,
        description: l10n.widgetsPageDhikrDescription,
        qualifiedAndroidName:
            DhikirWidgetSnapshotService.androidWidgetQualifiedName,
      ),
      // "Today's routine" (W4/W5): was missing from this list.
      _HomeWidgetDefinition(
        keyName: 'routine',
        icon: Icons.view_timeline_rounded,
        accent: tokens.primaryAccent,
        title: l10n.widgetsPageRoutineWidget,
        description: l10n.widgetsPageRoutineDescription,
        qualifiedAndroidName:
            RoutineWidgetSnapshotService.androidWidgetQualifiedName,
      ),
    ];

    return SettingsDetailScaffold(
      title: l10n.settingsWidgetsTitle,
      subtitle: l10n.widgetsPageSubtitle,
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
              ? l10n.widgetsPageCheckingSupport
              : _pinSupported
              ? l10n.widgetsPageOneTap
              : l10n.widgetsPageManualNeeded,
          description: _checkingPinStatus
              ? l10n.widgetsPageCheckingDescription
              : _pinSupported
              ? l10n.widgetsPageOneTapDescription
              : l10n.widgetsPageManualDescription,
        ),
        if (_isInstalled(
          PrayerWidgetSnapshotService.androidWidgetQualifiedName,
        )) ...[
          const SizedBox(height: AppSpacing.md),
          const _WidgetReliabilityStatusTile(),
        ],
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: l10n.widgetsPageAvailable,
          description: l10n.widgetsPageAvailableDescription,
          child: Column(
            children: [
              for (var index = 0; index < definitions.length; index++) ...[
                _HomeWidgetPinRow(
                  definition: definitions[index],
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
                final mBrand = (status.manufacturer ?? l10n.settingsDeviceFallback).toUpperCase();
                final rawBrand = status.manufacturer ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: SettingsSectionCard(
                    title: l10n.widgetsPageBrandSetupTitle(mBrand),
                    description: l10n.widgetsPageBrandSetupDescription(rawBrand),
                    child: DeviceAlarmSettingsCard(manufacturer: rawBrand),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
        SettingsSectionCard(
          title: l10n.widgetsPageManualSetupTitle,
          description: l10n.widgetsPageManualSetupDescription,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NumberedInstruction(
                number: '১',
                englishNumber: '1',
                text: l10n.widgetsPageManualStep1,
              ),
              _NumberedInstruction(
                number: '২',
                englishNumber: '2',
                text: l10n.widgetsPageManualStep2,
              ),
              _NumberedInstruction(
                number: '৩',
                englishNumber: '3',
                text: l10n.widgetsPageManualStep3,
              ),
              _NumberedInstruction(
                number: '৪',
                englishNumber: '4',
                text: l10n.widgetsPageManualStep4,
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
                    l10n.widgetsPageRefreshButton,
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
    required this.installed,
    required this.checking,
    required this.supported,
    required this.pinning,
    required this.anyPinRequestRunning,
    required this.onPressed,
  });

  final _HomeWidgetDefinition definition;
  final bool installed;
  final bool checking;
  final bool supported;
  final bool pinning;
  final bool anyPinRequestRunning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final statusText = checking
        ? l10n.settingsCheckingStatus
        : installed
        ? l10n.widgetsPageAdded
        : l10n.widgetsPageNotAdded;
    final statusColor = checking
        ? tokens.textSecondary
        : installed
        ? tokens.successColor
        : tokens.warningColor;
    final buttonLabel = !supported && !checking
        ? l10n.widgetsPageUseManual
        : installed
        ? l10n.widgetsPageAddAnother
        : l10n.widgetsPageAddToHome;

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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final locationReady =
        _locationServiceEnabled &&
        (_locationPermission == LocationPermission.always ||
            _locationPermission == LocationPermission.whileInUse);

    String locationStatus() {
      if (_checkingLocation) {
        return l10n.settingsCheckingStatus;
      }
      if (!_locationServiceEnabled) {
        return l10n.permissionsPageLocationOff;
      }
      if (_locationPermission == LocationPermission.deniedForever) {
        return l10n.permissionsPageAllowFromSettings;
      }
      if (_locationPermission == LocationPermission.denied) {
        return l10n.permissionsPagePermissionNeeded;
      }
      return l10n.permissionsPageReady;
    }

    return SettingsDetailScaffold(
      title: l10n.settingsTileDevicePermissions,
      subtitle: l10n.permissionsPageSubtitle,
      icon: Icons.admin_panel_settings_rounded,
      accent: tokens.warningColor,
      onRefresh: _refreshAll,
      children: [
        SettingsSectionCard(
          title: l10n.permissionsPageAlarmTitle,
          description: l10n.permissionsPageAlarmDescription,
          child: const StrongAlarmReadinessCard(),
        ),
        const SizedBox(height: AppSpacing.lg),
        ref
            .watch(reminderReliabilityStatusProvider)
            .when(
              data: (status) {
                final mBrand = (status.manufacturer ?? l10n.settingsDeviceFallback).toUpperCase();
                final rawBrand = status.manufacturer ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: SettingsSectionCard(
                    title: l10n.permissionsPageBrandGuideTitle(mBrand),
                    description: l10n.permissionsPageBrandGuideDescription(rawBrand),
                    child: DeviceAlarmSettingsCard(manufacturer: rawBrand),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: l10n.permissionsPagePrayerLocation,
          description: l10n.permissionsPageLocationDescription,
          child: _PermissionStatusRow(
            icon: Icons.location_on_rounded,
            accent: locationReady ? tokens.successColor : tokens.warningColor,
            title: l10n.permissionsPageLocationAccess,
            description: locationStatus(),
            ready: locationReady,
            actionLabel: locationReady
                ? null
                : (!_locationServiceEnabled
                      ? l10n.permissionsPageTurnOnLocation
                      : l10n.permissionsPageAllow),
            onPressed: locationReady ? null : _handleLocationAction,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _NoticeCard(
          icon: Icons.info_outline_rounded,
          accent: tokens.infoColor,
          title: l10n.permissionsPageSeparateTitle,
          description: l10n.permissionsPageSeparateDescription,
        ),
      ],
    );
  }
}

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final faqItems = _faqItems(l10n);

    return SettingsDetailScaffold(
      title: l10n.settingsFaqTitle,
      subtitle: l10n.faqPageSubtitle,
      icon: Icons.support_agent_rounded,
      accent: tokens.infoColor,
      children: [
        SettingsSectionCard(
          title: l10n.faqSectionTitle,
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
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).contactOpenFailedCopied(displayCopy),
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: l10n.settingsContactTitle,
      subtitle: l10n.contactPageSubtitle,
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: l10n.settingsContactTitle,
      child: Column(
        children: [
          SettingsActionTile(
            icon: Icons.bug_report_rounded,
            title: l10n.contactReportIssue,
            subtitle: l10n.contactReportIssueSubtitle,
            accent: tokens.dangerColor,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReportIssuePage()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SettingsActionTile(
            icon: Icons.rate_review_rounded,
            title: l10n.contactSendFeedback,
            subtitle: l10n.contactSendFeedbackSubtitle,
            accent: tokens.primaryAccent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SendFeedbackPage()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SettingsActionTile(
            icon: Icons.email_rounded,
            title: l10n.contactUs,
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: l10n.contactReportIssue,
      subtitle: l10n.contactReportIssuePageSubtitle,
      icon: Icons.bug_report_rounded,
      accent: tokens.dangerColor,
      children: [
        _SupportFormCard(
          icon: Icons.bug_report_rounded,
          accentColor: tokens.dangerColor,
          title: l10n.contactReportIssue,
          description: l10n.contactReportIssueBody,
          buttons: [
            _ContactActionButton(
              icon: Icons.chat_rounded,
              label: l10n.contactWhatsApp,
              gradient: const LinearGradient(
                colors: [Color(0xFF25D366), Color(0xFF128C7E)],
              ),
              onTap: () => _openExternalUrl(context, _whatsAppUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.forum_rounded,
              label: l10n.contactFacebookChat,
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
              label: l10n.contactEmail,
              backgroundColor: const Color(0xFFFCE8E6),
              textColor: const Color(0xFFC5221F),
              iconColor: const Color(0xFFEA4335),
              onTap: () => _sendSupportEmail(
                context,
                subject: 'Islamic Amal Tracker Issue Report',
                prompt: l10n.contactIssueEmailPrompt,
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: l10n.contactSendFeedback,
      subtitle: l10n.contactSendFeedbackPageSubtitle,
      icon: Icons.rate_review_rounded,
      accent: tokens.primaryAccent,
      children: [
        _SupportFormCard(
          icon: Icons.rate_review_rounded,
          accentColor: tokens.primaryAccent,
          title: l10n.contactSendFeedback,
          description: l10n.contactSendFeedbackBody,
          buttons: [
            _ContactActionButton(
              icon: Icons.groups_rounded,
              label: l10n.contactJoinFacebookGroup,
              gradient: const LinearGradient(
                colors: [Color(0xFF1877F2), Color(0xFF0056B3)],
              ),
              onTap: () => _openExternalUrl(context, _facebookGroupUrl),
            ),
            const SizedBox(height: AppSpacing.md),
            _ContactActionButton(
              icon: Icons.forum_rounded,
              label: l10n.contactMessageFacebookPage,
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
              label: l10n.contactEmail,
              backgroundColor: const Color(0xFFFCE8E6),
              textColor: const Color(0xFFC5221F),
              iconColor: const Color(0xFFEA4335),
              onTap: () => _sendSupportEmail(
                context,
                subject: 'Islamic Amal Tracker Feedback',
                prompt: l10n.contactFeedbackEmailPrompt,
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
    final l10n = AppLocalizations.of(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Islamic Amal Tracker',
          subject: 'Islamic Amal Tracker',
          text: l10n.supportShareText(_playStoreUrl),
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
          AppLocalizations.of(context).supportLinkCopied,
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
            AppLocalizations.of(context).supportStoreOpenFailed,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: l10n.settingsSupportAppTitle,
      subtitle: l10n.supportPageSubtitle,
      icon: Icons.favorite_rounded,
      accent: tokens.primaryAccent,
      children: [
        _NoticeCard(
          icon: Icons.volunteer_activism_rounded,
          accent: tokens.primaryAccent,
          title: l10n.supportMattersTitle,
          description: l10n.supportMattersDescription,
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: l10n.supportActionsTitle,
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.share_rounded,
                title: l10n.supportShareTitle,
                subtitle: l10n.supportShareSubtitle,
                accent: tokens.primaryAccent,
                onTap: () => _shareApp(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.star_rounded,
                title: l10n.supportRateTitle,
                subtitle: l10n.supportRateSubtitle,
                accent: tokens.warningColor,
                onTap: () => _rateApp(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.link_rounded,
                title: l10n.supportCopyLinkTitle,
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
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aboutPrivacyOverviewTitle),
        content: SingleChildScrollView(
          child: Text(
            l10n.aboutPrivacyOverviewBody,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsDetailScaffold(
      title: l10n.settingsAboutTitle,
      subtitle: l10n.settingsAboutSubtitle,
      icon: Icons.info_outline_rounded,
      accent: tokens.successColor,
      children: [
        SettingsSectionCard(
          title: l10n.aboutApplicationTitle,
          child: FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final version = snapshot.hasData
                  ? '${snapshot.data!.version} (${snapshot.data!.buildNumber})'
                  : '…';
              return _InformationRow(
                icon: Icons.mosque_rounded,
                accent: tokens.successColor,
                title: 'Islamic Amal Tracker',
                description: l10n.settingsVersion(version),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsSectionCard(
          title: l10n.aboutDeveloperTitle,
          child: Column(
            children: [
              _InformationRow(
                icon: Icons.code_rounded,
                accent: tokens.primaryAccent,
                title: l10n.aboutDeveloperName,
                description: 'Effy Tech',
              ),
              const Divider(height: AppSpacing.lg),
              SettingsActionTile(
                icon: Icons.email_rounded,
                title: l10n.aboutContactDeveloper,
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
          title: l10n.aboutPrivacyLegalTitle,
          child: Column(
            children: [
              SettingsActionTile(
                icon: Icons.privacy_tip_rounded,
                title: l10n.aboutPrivacyInfoTitle,
                subtitle: l10n.aboutPrivacyInfoSubtitle,
                accent: tokens.successColor,
                onTap: () => _showPrivacyOverview(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              SettingsActionTile(
                icon: Icons.article_outlined,
                title: l10n.aboutLicensesTitle,
                subtitle: l10n.aboutLicensesSubtitle,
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
  final l10n = AppLocalizations.of(context);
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
          l10n.supportEmailCopied(_supportEmail),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

List<_FaqItem> _faqItems(AppLocalizations l10n) => [
  _FaqItem(
    question: l10n.faqQ1,
    answer: l10n.faqA1,
  ),
  _FaqItem(
    question: l10n.faqQ2,
    answer: l10n.faqA2,
  ),
  _FaqItem(
    question: l10n.faqQ3,
    answer: l10n.faqA3,
  ),
  _FaqItem(
    question: l10n.faqQ4,
    answer: l10n.faqA4,
  ),
  _FaqItem(
    question: l10n.faqQ5,
    answer: l10n.faqA5,
  ),
  _FaqItem(
    question: l10n.faqQ6,
    answer: l10n.faqA6,
  ),
  _FaqItem(
    question: l10n.faqQ7,
    answer: l10n.faqA7,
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
