import 'package:flutter/material.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/premium_bottom_sheet.dart';
import '../../data/bangladesh_locations.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class BdLocationSelectorSheet extends StatefulWidget {
  const BdLocationSelectorSheet({required this.onSelected, super.key});

  final ValueChanged<BangladeshCity> onSelected;

  @override
  State<BdLocationSelectorSheet> createState() =>
      _BdLocationSelectorSheetState();
}

class _BdLocationSelectorSheetState extends State<BdLocationSelectorSheet> {
  BangladeshDivision? _selectedDivision;
  BangladeshDistrict? _selectedDistrict;
  BangladeshCity? _selectedCity;

  @override
  void initState() {
    super.initState();
    _selectedDivision = bangladeshLocations.firstWhere(
      (d) => d.name == 'Dhaka',
    );
    _selectedDistrict = _selectedDivision?.districts.firstWhere(
      (d) => d.name == 'Dhaka',
    );
    _selectedCity = _selectedDistrict?.cities.firstWhere(
      (c) => c.name.startsWith('Dhaka City'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final districts = _selectedDivision?.districts ?? [];
    final cities = _selectedDistrict?.cities ?? [];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Division Dropdown
        Text(
          l10n.division,
          style: textTheme.labelLarge?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<BangladeshDivision>(
              value: _selectedDivision,
              isExpanded: true,
              dropdownColor: tokens.cardBackground,
              menuMaxHeight: 250.0,
              style: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
              icon: Icon(
                Icons.arrow_drop_down_rounded,
                color: tokens.primaryAccent,
              ),
              items: bangladeshLocations.map((division) {
                return DropdownMenuItem<BangladeshDivision>(
                  value: division,
                  child: Text(division.name),
                );
              }).toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _selectedDivision = val;
                  _selectedDistrict = val.districts.isNotEmpty
                      ? val.districts.first
                      : null;
                  _selectedCity =
                      _selectedDistrict != null &&
                          _selectedDistrict!.cities.isNotEmpty
                      ? _selectedDistrict!.cities.first
                      : null;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. District Dropdown
        Text(
          l10n.district,
          style: textTheme.labelLarge?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<BangladeshDistrict>(
              value: _selectedDistrict,
              isExpanded: true,
              dropdownColor: tokens.cardBackground,
              menuMaxHeight: 250.0,
              style: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
              icon: Icon(
                Icons.arrow_drop_down_rounded,
                color: tokens.primaryAccent,
              ),
              items: districts.map((district) {
                return DropdownMenuItem<BangladeshDistrict>(
                  value: district,
                  child: Text(district.name),
                );
              }).toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _selectedDistrict = val;
                  _selectedCity = val.cities.isNotEmpty
                      ? val.cities.first
                      : null;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. City/Upazila Dropdown
        Text(
          l10n.cityUpazila,
          style: textTheme.labelLarge?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<BangladeshCity>(
              value: _selectedCity,
              isExpanded: true,
              dropdownColor: tokens.cardBackground,
              menuMaxHeight: 250.0,
              style: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
              icon: Icon(
                Icons.arrow_drop_down_rounded,
                color: tokens.primaryAccent,
              ),
              items: cities.map((city) {
                return DropdownMenuItem<BangladeshCity>(
                  value: city,
                  child: Text(city.name),
                );
              }).toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _selectedCity = val;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // 4. Submit button
        ElevatedButton(
          onPressed: _selectedCity == null
              ? null
              : () => widget.onSelected(_selectedCity!),
          style: ElevatedButton.styleFrom(
            backgroundColor: tokens.primaryAccent,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          child: Text(
            l10n.confirmLocation,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

void showBdLocationSelector(
  BuildContext context,
  ValueChanged<BangladeshCity> onSelected,
) {
  final tokens = context.tokens;
  final l10n = AppLocalizations.of(context);
  showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: tokens.bottomSheetBackground.withValues(alpha: 0),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.5,
        maxChildSize: 0.85,
        builder: (context, controller) {
          return PremiumBottomSheet(
            controller: controller,
            title: l10n.selectLocationOffline,
            subtitle: l10n.selectLocationOfflineDescription,
            children: [
              BdLocationSelectorSheet(
                onSelected: (city) {
                  Navigator.of(context).pop();
                  onSelected(city);
                },
              ),
            ],
          );
        },
      );
    },
  );
}
