import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../prayer/data/prayer_location_service.dart';
import '../../../prayer/data/prayer_settings_saver.dart';
import '../models/onboarding_prayer_setup_mode.dart';
import '../widgets/onboarding_choice_card.dart';
import '../widgets/onboarding_primary_button.dart';
import '../widgets/onboarding_secondary_button.dart';

class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({
    required this.selectedMode,
    required this.onSelected,
    super.key,
  });

  final OnboardingPrayerSetupMode selectedMode;
  final ValueChanged<OnboardingPrayerSetupMode> onSelected;

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  var _locating = false;
  var _savingManualLocation = false;
  _LocationStatus? _status;

  @override
  void dispose() {
    _locationController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingLocationTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.onboardingLocationBoldMessage,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _LocationMessageCard(
          icon: Icons.privacy_tip_outlined,
          message: l10n.onboardingLocationTrackingInfo,
          accent: tokens.infoColor,
        ),
        const SizedBox(height: AppSpacing.md),
        _LocationMessageCard(
          icon: Icons.notifications_paused_outlined,
          message: l10n.onboardingLocationDisabledWarning,
          accent: tokens.warningColor,
        ),
        const SizedBox(height: AppSpacing.xl),
        OnboardingChoiceCard(
          icon: Icons.my_location_rounded,
          title: l10n.onboardingUseCurrentLocation,
          description: l10n.onboardingUseCurrentLocationDescription,
          selected:
              widget.selectedMode ==
              OnboardingPrayerSetupMode.useCurrentLocation,
          onTap: _locating ? () {} : _useCurrentLocation,
          accent: tokens.prayerAccent,
        ),
        if (_locating) ...[
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(color: tokens.prayerAccent),
        ],
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.edit_location_alt_outlined,
          title: l10n.onboardingManualLocation,
          description: l10n.onboardingManualLocationDescription,
          selected:
              widget.selectedMode == OnboardingPrayerSetupMode.manualLocation,
          onTap: () {
            widget.onSelected(OnboardingPrayerSetupMode.manualLocation);
            setState(() => _status = null);
          },
          accent: tokens.prayerAccent,
        ),
        if (widget.selectedMode == OnboardingPrayerSetupMode.manualLocation)
          _ManualLocationForm(
            formKey: _formKey,
            locationController: _locationController,
            latitudeController: _latitudeController,
            longitudeController: _longitudeController,
            saving: _savingManualLocation,
            onSave: _saveManualLocation,
          ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.location_off_outlined,
          title: l10n.onboardingSkipLocation,
          description: l10n.onboardingSkipLocationDescription,
          selected: widget.selectedMode == OnboardingPrayerSetupMode.skip,
          onTap: _skipLocation,
          accent: tokens.textMuted,
        ),
        if (_status != null) ...[
          const SizedBox(height: AppSpacing.md),
          _LocationStatusCard(
            status: _status!,
            onTryAgain: _useCurrentLocation,
            onSkip: _skipLocation,
          ),
        ],
      ],
    );
  }

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    widget.onSelected(OnboardingPrayerSetupMode.useCurrentLocation);
    setState(() {
      _locating = true;
      _status = null;
    });

    try {
      final result = await PrayerLocationService().getCurrentPosition();
      await ref
          .read(prayerSettingsSaverProvider)
          .saveLocation(
            latitude: result.position.latitude,
            longitude: result.position.longitude,
            locationLabel: result.locationName ?? '',
          );

      if (!mounted) return;
      setState(() {
        _status = _LocationStatus.success(l10n.onboardingLocationSuccess);
      });
    } on PrayerLocationException catch (_) {
      if (!mounted) return;
      setState(() {
        _status = _LocationStatus.denied(l10n.onboardingLocationDeniedManual);
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString();
      final errorMsg = message.contains('Internet required')
          ? l10n.homePrayerTimesOfflineSettingsChangeRequired
          : l10n.onboardingLocationDeniedManual;
      setState(() {
        _status = _LocationStatus.denied(errorMsg);
      });
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _saveManualLocation() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    final latitude = double.parse(_latitudeController.text.trim());
    final longitude = double.parse(_longitudeController.text.trim());

    setState(() => _savingManualLocation = true);
    try {
      await ref
          .read(prayerSettingsSaverProvider)
          .saveLocation(
            latitude: latitude,
            longitude: longitude,
            locationLabel: _locationController.text.trim(),
          );

      if (!mounted) return;
      widget.onSelected(OnboardingPrayerSetupMode.manualLocation);
      setState(() {
        _status = _LocationStatus.success(l10n.onboardingLocationSuccess);
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString();
      final errorMsg = message.contains('Internet required')
          ? l10n.homePrayerTimesOfflineSettingsChangeRequired
          : l10n.onboardingLocationDeniedManual;
      setState(() {
        _status = _LocationStatus.denied(errorMsg);
      });
    } finally {
      if (mounted) {
        setState(() => _savingManualLocation = false);
      }
    }
  }

  void _skipLocation() {
    widget.onSelected(OnboardingPrayerSetupMode.skip);
    setState(() => _status = null);
  }
}

class _ManualLocationForm extends StatelessWidget {
  const _ManualLocationForm({
    required this.formKey,
    required this.locationController,
    required this.latitudeController,
    required this.longitudeController,
    required this.saving,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController locationController;
  final TextEditingController latitudeController;
  final TextEditingController longitudeController;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.onboardingManualLocationHelper,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: AppLineHeights.normal,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: locationController,
              decoration: InputDecoration(
                labelText: l10n.onboardingLocationNameLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: latitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.latitude),
              validator: (value) => _coordinateValidator(
                value,
                min: -90,
                max: 90,
                message: l10n.latitudeInvalid,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: longitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.longitude),
              validator: (value) => _coordinateValidator(
                value,
                min: -180,
                max: 180,
                message: l10n.longitudeInvalid,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OnboardingPrimaryButton(
              label: l10n.onboardingSaveManualLocation,
              onPressed: saving ? null : onSave,
              accent: tokens.prayerAccent,
              icon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }

  String? _coordinateValidator(
    String? value, {
    required double min,
    required double max,
    required String message,
  }) {
    final coordinate = double.tryParse(value?.trim() ?? '');
    if (coordinate == null || coordinate < min || coordinate > max) {
      return message;
    }
    return null;
  }
}

class _LocationMessageCard extends StatelessWidget {
  const _LocationMessageCard({
    required this.icon,
    required this.message,
    required this.accent,
    this.child,
  });

  final IconData icon;
  final String message;
  final Color accent;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.08),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: Color.alphaBlend(
            accent.withValues(alpha: 0.20),
            tokens.borderColor,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: AppIconSizes.md),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    height: AppLineHeights.normal,
                  ),
                ),
                ?child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationStatusCard extends StatelessWidget {
  const _LocationStatusCard({
    required this.status,
    required this.onTryAgain,
    required this.onSkip,
  });

  final _LocationStatus status;
  final VoidCallback onTryAgain;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = status.success ? tokens.successColor : tokens.warningColor;

    return _LocationMessageCard(
      icon: status.success ? Icons.check_circle_outline : Icons.info_outline,
      message: status.message,
      accent: accent,
      child: status.success
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                OnboardingPrimaryButton(
                  label: l10n.onboardingLocationTryAgain,
                  onPressed: onTryAgain,
                  accent: tokens.prayerAccent,
                  icon: Icons.refresh_rounded,
                ),
                const SizedBox(height: AppSpacing.sm),
                OnboardingSecondaryButton(
                  label: l10n.onboardingSkipLocation,
                  onPressed: onSkip,
                ),
              ],
            ),
    );
  }
}

class _LocationStatus {
  const _LocationStatus._({required this.message, required this.success});

  factory _LocationStatus.success(String message) {
    return _LocationStatus._(message: message, success: true);
  }

  factory _LocationStatus.denied(String message) {
    return _LocationStatus._(message: message, success: false);
  }

  final String message;
  final bool success;
}
