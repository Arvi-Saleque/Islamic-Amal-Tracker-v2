import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/prayer_settings_localizer.dart';
import 'widgets/prayer_helpers.dart';
import '../data/prayer_location_service.dart';
import '../data/prayer_notification_scheduler.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_settings_saver.dart';
import '../../reminders/data/reminder_repository.dart';
import 'providers/prayer_time_settings_form_controller.dart';
import 'widgets/prayer_time_settings/prayer_api_preview_section.dart';
import 'widgets/prayer_time_settings/prayer_calculation_method_section.dart';
import 'widgets/prayer_time_settings/prayer_coordinate_fields.dart';
import 'widgets/prayer_time_settings/prayer_location_section.dart';
import 'widgets/prayer_time_settings/prayer_settings_action_buttons.dart';
import 'widgets/prayer_time_settings/prayer_settings_error_card.dart';
import 'widgets/prayer_time_settings/prayer_settings_loading_card.dart';
import 'widgets/prayer_time_settings/prayer_time_settings_header.dart';

class PrayerTimeSettingsPanel extends ConsumerStatefulWidget {
  const PrayerTimeSettingsPanel({super.key});

  @override
  ConsumerState<PrayerTimeSettingsPanel> createState() =>
      _PrayerTimeSettingsPanelState();
}

class _PrayerTimeSettingsPanelState
    extends ConsumerState<PrayerTimeSettingsPanel> {
  late final PrayerTimeSettingsFormController _formController;

  @override
  void initState() {
    super.initState();
    _formController = PrayerTimeSettingsFormController();
  }

  @override
  void dispose() {
    _formController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(prayerTimeSettingsProvider);

    return settings.when(
      data: (value) {
        _formController.sync(value);

        return AnimatedBuilder(
          animation: _formController,
          builder: (context, _) {
            return Form(
              key: _formController.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PrayerTimeSettingsHeader(),
                  const SizedBox(height: AppSpacing.md),
                  PrayerLocationSection(
                    controller: _formController.locationController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PrayerCoordinateFields(
                    latitudeController: _formController.latitudeController,
                    longitudeController: _formController.longitudeController,
                    coordinateValidator: _formController.coordinateValidator,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PrayerCalculationMethodSection(
                    method: _formController.method,
                    madhab: _formController.madhab,
                    highLatitudeRule: _formController.highLatitudeRule,
                    onMethodChanged: _formController.setMethod,
                    onMadhabChanged: _formController.setMadhab,
                    onHighLatitudeRuleChanged:
                        _formController.setHighLatitudeRule,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrayerSettingsActionButtons(
                    saving: _formController.saving,
                    locating: _formController.locating,
                    onUseCurrentLocation: _useCurrentLocation,
                    onSave: _saveSettings,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const PrayerApiPreviewSection(),
                ],
              ),
            );
          },
        );
      },
      error: (error, _) => PrayerSettingsErrorCard(message: getLocalizedError(context, error)),
      loading: () => const PrayerSettingsLoadingCard(),
    );
  }

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    _formController.setLocating(true);

    try {
      final result = await PrayerLocationService().getCurrentPosition();
      _formController.setLocation(
        locationName: result.locationName ?? l10n.currentLocation,
        latitude: result.position.latitude,
        longitude: result.position.longitude,
      );
      await _saveSettings(showSavedMessage: false);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.prayerTimeSettingsSaved)));
      }
    } on PrayerLocationException catch (error) {
      if (mounted) {
        if (error.error == PrayerLocationError.permissionDeniedForever) {
          Geolocator.openAppSettings();
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_locationErrorMessage(error))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).locationError)),
        );
      }
    } finally {
      if (mounted) {
        _formController.setLocating(false);
      }
    }
  }

  Future<void> _saveSettings({bool showSavedMessage = true}) async {
    if (!_formController.formKey.currentState!.validate()) {
      return;
    }

    _formController.setSaving(true);

    try {
      final newSettings = _formController.toSettings();
      await ref
          .read(prayerSettingsSaverProvider)
          .saveSettings(newSettings);

      // Force-reschedule so that existing prayer-relative notifications
      // are cancelled and rescheduled with the updated prayer times.
      if (newSettings.hasLocation) {
        try {
          final rules = await ref
              .read(reminderRepositoryProvider)
              .getPrayerRelativeRules();
          await ref
              .read(prayerNotificationSchedulerProvider)
              .scheduleIfNeeded(
                settings: newSettings,
                prayerRelativeRules: rules,
                force: true,
              );
        } catch (_) {
          // Best-effort — don't fail the save if scheduling fails.
        }
      }

      if (mounted && showSavedMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).prayerTimeSettingsSaved),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final String warningStr;
        if (e is PrayerSettingsException) {
          warningStr = PrayerSettingsLocalizer.errorLabel(context, e.type);
        } else {
          warningStr = AppLocalizations.of(context).locationError;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warningStr)),
        );
      }
    } finally {
      if (mounted) {
        _formController.setSaving(false);
      }
    }
  }

  String _locationErrorMessage(PrayerLocationException error) {
    final l10n = AppLocalizations.of(context);
    return switch (error.error) {
      PrayerLocationError.locationServicesDisabled =>
        l10n.locationServicesDisabled,
      PrayerLocationError.permissionDenied => l10n.locationPermissionDenied,
      PrayerLocationError.permissionDeniedForever =>
        l10n.locationPermissionDeniedForever,
      PrayerLocationError.locationTimeout => l10n.locationTimeout,
    };
  }
}
