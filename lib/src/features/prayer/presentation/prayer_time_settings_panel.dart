import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_location_service.dart';
import '../data/prayer_settings_repository.dart';
import '../data/prayer_time_models.dart';

class PrayerTimeSettingsPanel extends ConsumerStatefulWidget {
  const PrayerTimeSettingsPanel({super.key});

  @override
  ConsumerState<PrayerTimeSettingsPanel> createState() =>
      _PrayerTimeSettingsPanelState();
}

class _PrayerTimeSettingsPanelState
    extends ConsumerState<PrayerTimeSettingsPanel> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  PrayerCalculationMethod _method = PrayerCalculationMethod.muslimWorldLeague;
  PrayerMadhab _madhab = PrayerMadhab.standard;
  HighLatitudeRule _highLatitudeRule = HighLatitudeRule.angleBased;
  String? _settingsSignature;
  bool _saving = false;
  bool _locating = false;

  @override
  void dispose() {
    _locationController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(prayerTimeSettingsProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return settings.when(
      data: (value) {
        _syncControllers(value);

        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prayerTimeSettingsTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.prayerTimeSettingsDescription,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: AppLineHeights.normal,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumTextField(
                controller: _locationController,
                labelText: l10n.prayerLocationLabel,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: PremiumTextField(
                      controller: _latitudeController,
                      labelText: l10n.latitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) => _coordinateValidator(
                        value,
                        min: -90,
                        max: 90,
                        message: l10n.latitudeInvalid,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PremiumTextField(
                      controller: _longitudeController,
                      labelText: l10n.longitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) => _coordinateValidator(
                        value,
                        min: -180,
                        max: 180,
                        message: l10n.longitudeInvalid,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<PrayerCalculationMethod>(
                value: _method,
                labelText: l10n.calculationMethod,
                items: PrayerCalculationMethod.values,
                itemLabelBuilder: (method) => method.label,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _method = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<PrayerMadhab>(
                value: _madhab,
                labelText: l10n.asrRule,
                items: PrayerMadhab.values,
                itemLabelBuilder: (madhab) => madhab.label,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _madhab = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<HighLatitudeRule>(
                value: _highLatitudeRule,
                labelText: l10n.highLatitudeRule,
                items: HighLatitudeRule.values,
                itemLabelBuilder: (rule) => rule.label,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _highLatitudeRule = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving || _locating
                          ? null
                          : _useCurrentLocation,
                      icon: const Icon(Icons.my_location_rounded),
                      label: Text(
                        _locating
                            ? l10n.fetchingLocation
                            : l10n.useCurrentLocation,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving || _locating ? null : _saveSettings,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(l10n.savePrayerTimeSettings),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              PremiumInfoStrip(
                icon: Icons.info_outline_rounded,
                accent: tokens.prayer,
                child: Text(
                  l10n.prayerTimeApiSource,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: AppLineHeights.normal,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      error: (error, _) => PremiumErrorCard(message: error.toString()),
      loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
    );
  }

  void _syncControllers(PrayerTimeSettings settings) {
    final signature = [
      settings.locationLabel ?? '',
      settings.latitude?.toStringAsFixed(6) ?? '',
      settings.longitude?.toStringAsFixed(6) ?? '',
      settings.calculationMethod.name,
      settings.madhab.name,
      settings.highLatitudeRule.name,
    ].join('|');

    if (_settingsSignature == signature) {
      return;
    }

    _settingsSignature = signature;
    _locationController.text = settings.locationLabel ?? '';
    _latitudeController.text = settings.latitude?.toStringAsFixed(6) ?? '';
    _longitudeController.text = settings.longitude?.toStringAsFixed(6) ?? '';
    _method = settings.calculationMethod;
    _madhab = settings.madhab;
    _highLatitudeRule = settings.highLatitudeRule;
  }

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _locating = true);

    try {
      final result = await PrayerLocationService().getCurrentPosition();
      _locationController.text =
          result.locationName ?? l10n.currentLocation;
      _latitudeController.text = result.position.latitude.toStringAsFixed(6);
      _longitudeController.text = result.position.longitude.toStringAsFixed(6);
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
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _saveSettings({bool showSavedMessage = true}) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final latitude = double.parse(_latitudeController.text.trim());
    final longitude = double.parse(_longitudeController.text.trim());

    setState(() => _saving = true);

    try {
      await ref
          .read(prayerSettingsRepositoryProvider)
          .savePrayerTimeSettings(
            PrayerTimeSettings(
              latitude: latitude,
              longitude: longitude,
              locationLabel: _locationController.text.trim(),
              calculationMethod: _method,
              madhab: _madhab,
              highLatitudeRule: _highLatitudeRule,
            ),
          );

      if (mounted && showSavedMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).prayerTimeSettingsSaved),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _coordinateValidator(
    String? value, {
    required double min,
    required double max,
    required String message,
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < min || parsed > max) {
      return message;
    }
    return null;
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
