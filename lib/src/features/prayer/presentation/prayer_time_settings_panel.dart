import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/prayer_settings_localizer.dart';
import 'helpers/location_setup_handler.dart';
import 'widgets/prayer_helpers.dart';
import '../data/prayer_notification_scheduler.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_settings_saver.dart';
import '../../reminders/data/reminder_repository.dart';
import 'providers/prayer_time_settings_form_controller.dart';
import 'widgets/prayer_time_settings/prayer_calculation_method_section.dart';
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
                  
                  // Location Action Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => handleLocationSetupFlow(context, ref),
                      icon: const Icon(Icons.my_location_rounded, size: 20),
                      label: Text(AppLocalizations.of(context).locationSettingsUpdateBtn),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppThemeTokens.of(context).cardRadius),
                        ),
                        side: BorderSide(
                          color: AppThemeTokens.of(context).primaryAccent.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: AppSpacing.md),
                  PrayerCalculationMethodSection(
                    method: _formController.method,
                    madhab: _formController.madhab,
                    onMethodChanged: _formController.setMethod,
                    onMadhabChanged: _formController.setMadhab,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrayerSettingsActionButtons(
                    saving: _formController.saving,
                    onSave: _saveSettings,
                  ),
                ],
              ),
            );
          },
        );
      },
      error: (error, _) =>
          PrayerSettingsErrorCard(message: getLocalizedError(context, error)),
      loading: () => const PrayerSettingsLoadingCard(),
    );
  }

  Future<void> _saveSettings({bool showSavedMessage = true}) async {
    if (!_formController.formKey.currentState!.validate()) {
      return;
    }

    _formController.setSaving(true);

    try {
      final newSettings = _formController.toSettings();
      await ref.read(prayerSettingsSaverProvider).saveSettings(newSettings);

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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(warningStr)));
      }
    } finally {
      if (mounted) {
        _formController.setSaving(false);
      }
    }
  }
}
