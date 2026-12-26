import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/platform/app_platform.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/dhikr_per_time.dart';
import '../../../../data/tracker_repository.dart';
import '../../providers/selected_dhikr_date_controller.dart';
import 'dhikr_category_selector.dart';
import 'dhikr_sheet_actions.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../../core/utils/app_number_formatter.dart';
import '../../../../../../core/utils/app_time_formatter.dart';
import 'dhikr_target_field.dart';
import 'dhikr_title_field.dart';
import '../../../../../routines/presentation/widgets/routine_helpers.dart';
import '../../../../../routine_times/presentation/routine_time_targets.dart';
import '../../widgets/dhikr_item_menu.dart' show openDhikrIntervalSettings;

class AddEditDhikrSheet extends ConsumerStatefulWidget {
  const AddEditDhikrSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddEditDhikrSheet> createState() => _AddEditDhikrSheetState();
}

class _AddEditDhikrSheetState extends ConsumerState<AddEditDhikrSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  String? _selectedCategoryId;
  // "প্রতিবার" (2026-11-20): with routine times the main number is the
  // count per time, and a time's own field holds only a different number.
  late final double? _perTime = _initialPerTime(widget.item);
  late final RoutineTimeTargetsController _times = RoutineTimeTargetsController(
    item: widget.item,
    format: (value) => value.round().toString(),
    targets: {
      for (final entry in (widget.item?.slotTargets ?? const {}).entries)
        if (entry.value != _perTime) entry.key: entry.value,
    },
    useFallback: false,
  );

  static double? _initialPerTime(TrackerItem? item) {
    if (item == null) return null;
    final stored = ItemMetadataSync.decode(item.metadataJson)[dhikrPerTimeKey];
    return stored is num && stored > 0 ? stored.toDouble() : item.targetValue;
  }

  static double? _parse(String text) {
    final value = int.tryParse(AppNumberFormatter.normalizeDigits(text.trim()));
    return value == null || value <= 0 ? null : value.toDouble();
  }

  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;

    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      if (_perTime != null) {
        _targetController.text = _perTime.round().toString();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _times.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? l10n.editDhikr : l10n.addDhikr,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              // The hint is about the reminders, which the browser build lacks.
              if (!_isEditing && hasDeviceReminders) ...[
                _DuroodIstighfarHint(l10n: l10n),
                const SizedBox(height: AppSpacing.md),
              ],
              DhikrTitleField(
                titleController: _titleController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.dhikrNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DhikrCategorySelector(
                selectedCategoryId: _selectedCategoryId,
                onChanged: (value) =>
                    setState(() => _selectedCategoryId = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Times first, then the count (QA 2026-11-24: 20 typed as a
              // day's count became 20 per time once times were picked).
              RoutineTimeTargetsField(
                controller: _times,
                accent: context.tokens.primaryAccent,
                targetsTitle: l10n.dhikrOwnCountTitle,
                afterChips: _countField(l10n),
                fieldBuilder: (field) => PremiumNumberField(
                  controller: field,
                  labelText: l10n.dhikrOwnCountField,
                  hintText: _targetController.text.trim(),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final normalized = AppNumberFormatter.normalizeDigits(
                      value.trim(),
                    );
                    final parsed = int.tryParse(normalized);
                    if (parsed == null || parsed <= 0) {
                      return l10n.targetCountInvalid;
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DhikrSheetActions(
                saving: _saving,
                onCancel: Navigator.of(context).pop,
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The main count: per day, or per time once routine times are picked,
  /// with the day it makes ("৩টা সময় × ২০ = দিনে ৬০ বার").
  Widget _countField(AppLocalizations l10n) {
    return ListenableBuilder(
      listenable: Listenable.merge([_times, _targetController]),
      builder: (context, _) {
        final perTime = _times.keys.isNotEmpty;
        final total = perTime ? _dayTotal() : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DhikrTargetField(
              targetController: _targetController,
              labelText: perTime
                  ? l10n.dhikrCountEachTime
                  : l10n.dhikrCountPerDay,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return null; // target is optional
                }
                final normalized = AppNumberFormatter.normalizeDigits(
                  value.trim(),
                );
                final parsed = int.tryParse(normalized);
                if (parsed == null || parsed <= 0) {
                  return l10n.targetCountInvalid;
                }
                return null;
              },
            ),
            if (total != null && total > 0)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  left: AppSpacing.sm,
                ),
                child: Text(
                  _dayTotalText(l10n, total),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.tokens.textSecondary,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// "৩টা সময় × ২০ = দিনে ৬০ বার" when every time has the main count;
  /// with a time of its own count, the day's total only.
  String _dayTotalText(AppLocalizations l10n, double total) {
    String digits(num value) =>
        AppTimeFormatter.localizeDigits('${value.round()}', l10n.localeName);
    final each = _parse(_targetController.text);
    final times = _times.keys.length;
    if (each != null && each * times == total) {
      return l10n.dhikrDayTotalTimesFormula(
        digits(times),
        digits(each),
        digits(total),
      );
    }
    return l10n.dhikrDayTotalFromTimes(digits(total));
  }

  /// The form as stored: with times, the main number per time and each
  /// time's own number where it differs; the day's target is their sum
  /// ([dhikrPerTimeTargets]). Without times, the main number per day.
  DhikrPerTimeTargets _targets(String? metadataJson) {
    final perTime = _parse(_targetController.text);
    final keys = [for (final key in _times.keys) key.value];
    final own = {
      for (final entry in _times.targets(_parse).entries)
        if (entry.value != perTime) entry.key: entry.value,
    };
    final metadata = ItemMetadataSync.decode(metadataJson)
      ..remove(dhikrPerTimeKey)
      ..remove('slot_targets');
    if (own.isNotEmpty) metadata['slot_targets'] = own;
    if (perTime != null && keys.isNotEmpty) {
      metadata[dhikrPerTimeKey] = perTime;
    }
    return dhikrPerTimeTargets(
      keys: keys,
      metadata: metadata,
      targetValue: perTime,
      sessionTarget: null,
    );
  }

  /// The day's total the form adds up to (null without a per-time count).
  double? _dayTotal() {
    if (_parse(_targetController.text) == null) return null;
    return _targets(widget.item?.metadataJson).targetValue;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categories =
        ref
            .read(dhikrCategoriesProvider)
            .whenOrNull(data: (categories) => categories) ??
        [];
    final categoryId =
        _selectedCategoryId ??
        (categories.isEmpty ? null : categories.first.id);

    if (categoryId == null) {
      return;
    }

    setState(() => _saving = true);

    try {
      final repository = ref.read(trackerRepositoryProvider);
      final item = widget.item;
      final targets = _targets(item?.metadataJson);
      final target = targets.targetValue;
      final fallbackSessionTarget = targets.sessionTarget;
      // A Durood/Istighfar reminder keeps this dhikr's target (reminders ×
      // count, plus its times). A day count the user types here (no times)
      // is theirs and stays when it is larger; with times, the times are.
      final reminderTarget = dhikrReminderTargetOf(item);
      if (item != null && reminderTarget > 0) {
        if (_times.keys.isNotEmpty) {
          targets.metadata.remove(dhikrUserDayTargetKey);
        } else if (target != null &&
            target.round() != item.targetValue?.round()) {
          targets.metadata[dhikrUserDayTargetKey] = target.round();
        }
      }
      final metadataJson = ItemMetadataSync.encode(targets.metadata) ?? '';

      String newItemId;
      if (item == null) {
        newItemId = await repository.createTrackerItem(
          section: TrackerSection.dhikr,
          categoryId: categoryId,
          title: _titleController.text.trim(),
          trackerType: TrackerType.counter,
          targetValue: target,
          sessionTarget: fallbackSessionTarget,
          unit: 'count',
          iconKey: 'repeat',
          colorToken: 'dhikr',
          metadataJson: metadataJson.isEmpty ? null : metadataJson,
        );
      } else {
        await repository.updateTrackerItem(
          trackerItemId: item.id,
          categoryId: categoryId,
          title: _titleController.text.trim(),
          targetValue: target,
          sessionTarget: fallbackSessionTarget,
          unit: 'count',
          iconKey: item.iconKey,
          colorToken: item.colorToken,
          metadataJson: metadataJson.isEmpty ? null : metadataJson,
        );
        newItemId = item.id;
      }

      await repository.setItemTimeKeys(
        trackerItemId: newItemId,
        keys: _times.keys,
      );
      // Put the reminders' part back on top of what the form saved.
      if (reminderTarget > 0) {
        await repository.applyDhikrReminderTarget(newItemId, reminderTarget);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

Future<bool> showDhikrConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showPremiumConfirmDialog(
    context: context,
    title: title,
    content: message,
    cancelText: l10n.cancel,
    confirmText: l10n.archive,
    isDanger: true,
  );

  return result ?? false;
}

/// Adding a dhikr: Durood and Istighfar need no card of one's own, their
/// reminders bring it (the user's ask, 2026-12-07: two cards were made).
class _DuroodIstighfarHint extends StatelessWidget {
  const _DuroodIstighfarHint({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('dhikr-add-durood-hint'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.dhikrAccent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.notifications_active_rounded,
                size: 18,
                color: tokens.dhikrAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.dhikrAddDuroodHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => openDhikrIntervalSettings(context),
              child: Text(l10n.dhikrAddDuroodHintAction),
            ),
          ),
        ],
      ),
    );
  }
}
