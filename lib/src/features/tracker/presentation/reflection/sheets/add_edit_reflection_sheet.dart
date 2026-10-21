import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_reflection_date_controller.dart';

// ---------------------------------------------------------------------------
// Helper: resolve ReflectionMode label
// ---------------------------------------------------------------------------
String _reflectionModeLabel(AppLocalizations l10n, ReflectionMode mode) {
  return switch (mode) {
    ReflectionMode.selfControl => l10n.reflectionModeSelfControl,
    ReflectionMode.habitResistance => l10n.reflectionModeHabitResistance,
    ReflectionMode.repentance => l10n.reflectionModeRepentance,
    ReflectionMode.gratitude => l10n.reflectionModeGratitude,
    ReflectionMode.dailyReview => l10n.reflectionModeDailyReview,
    ReflectionMode.custom => l10n.reflectionModeCustom,
  };
}

// ---------------------------------------------------------------------------
// Helper: resolve RoutineSlot label
// ---------------------------------------------------------------------------
String _routineSlotLabel(AppLocalizations l10n, RoutineSlot? slot) {
  if (slot == null) return l10n.routineSlotNone;
  return switch (slot) {
    RoutineSlot.afterFajr => l10n.routineSlotAfterFajr,

    RoutineSlot.afterAsr => l10n.routineSlotAfterAsr,
    RoutineSlot.afterMaghrib => l10n.routineSlotAfterMaghrib,
    RoutineSlot.afterIsha => l10n.routineSlotAfterIsha,
    RoutineSlot.beforeSleep => l10n.routineSlotBeforeSleep,
    RoutineSlot.tahajjud => l10n.routineSlotTahajjud,
    RoutineSlot.afterDhuhr => l10n.routineSlotAfterDhuhr,
    RoutineSlot.friday => l10n.routineSlotFriday,
  };
}

// ---------------------------------------------------------------------------
// metadataJson encode / decode helpers
// ---------------------------------------------------------------------------

/// Decodes a metadataJson string into a mutable map.
/// Returns an empty map if null or invalid – never crashes.
Map<String, dynamic> _decodeMetadata(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return Map<String, dynamic>.from(decoded);
    }
  } catch (_) {}
  return {};
}

/// Encodes a metadata map back to a JSON string.
/// Returns null if the map is empty (avoids storing `{}`).
String? _encodeMetadata(Map<String, dynamic> map) {
  if (map.isEmpty) return null;
  return jsonEncode(map);
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

class AddEditReflectionSheet extends ConsumerStatefulWidget {
  const AddEditReflectionSheet({super.key, this.item, this.initialMode});

  final TrackerItem? item;
  final ReflectionMode? initialMode;

  @override
  ConsumerState<AddEditReflectionSheet> createState() =>
      _AddEditReflectionSheetState();
}

class _AddEditReflectionSheetState
    extends ConsumerState<AddEditReflectionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _intentionController = TextEditingController();
  final _promptController = TextEditingController();

  String? _selectedCategoryId;
  ReflectionMode _selectedMode = ReflectionMode.selfControl;
  RoutineSlot? _selectedRoutineSlot;
  RoutineSlot? _initialRoutineSlot;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      _initialRoutineSlot = RoutineSlot.firstFromValue(item.routineSlot);
      _selectedRoutineSlot = _initialRoutineSlot;

      // Parse metadata — preserve any unknown keys
      final meta = _decodeMetadata(item.metadataJson);
      final modeRaw = meta['reflectionMode'] as String?;
      _selectedMode = ReflectionMode.fromValue(modeRaw);
      _intentionController.text = (meta['intention'] as String?) ?? '';
      _promptController.text = (meta['defaultPrompt'] as String?) ?? '';
    } else if (widget.initialMode != null) {
      _selectedMode = widget.initialMode!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _intentionController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final categories = ref.watch(reflectionCategoriesProvider);
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = Theme.of(context).textTheme;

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
              // ── Header ──────────────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.reflectionAccent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: tokens.reflectionAccent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Icon(
                      Icons.self_improvement_rounded,
                      color: tokens.reflectionAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    _isEditing ? l10n.editReflection : l10n.addReflection,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Reflection name ─────────────────────────────────────────
              PremiumTextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                labelText: l10n.reflectionName,
                prefixIcon: Icons.edit_note_rounded,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.reflectionNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Category ────────────────────────────────────────────────
              categories.when(
                data: (categoryList) {
                  final selectedValue =
                      _selectedCategoryId ??
                      (categoryList.isEmpty ? null : categoryList.first.id);

                  return PremiumDropdownField<String>(
                    value: selectedValue,
                    labelText: l10n.category,
                    items: [for (final c in categoryList) c.id],
                    itemLabelBuilder: (id) =>
                        categoryList.firstWhere((c) => c.id == id).name,
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  );
                },
                error: (e, _) => PremiumErrorCard(message: e.toString()),
                loading: () =>
                    PremiumLoadingCard(accentColor: tokens.reflectionAccent),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Reflection mode ─────────────────────────────────────────
              if (_selectedMode != ReflectionMode.gratitude) ...[
                PremiumDropdownField<ReflectionMode>(
                  value: _selectedMode,
                  labelText: l10n.reflectionMode,
                  items: ReflectionMode.values,
                  itemLabelBuilder: (mode) => _reflectionModeLabel(l10n, mode),
                  onChanged: (mode) {
                    if (mode != null) setState(() => _selectedMode = mode);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // ── Intention ───────────────────────────────────────────────
              PremiumTextField(
                controller: _intentionController,
                textInputAction: TextInputAction.next,
                labelText: l10n.reflectionIntention,
                hintText: l10n.reflectionIntentionHint,
                prefixIcon: Icons.lightbulb_outline_rounded,
                minLines: 1,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Default reflection prompt ────────────────────────────────
              PremiumTextField(
                controller: _promptController,
                textInputAction: TextInputAction.done,
                labelText: l10n.defaultReflectionPrompt,
                hintText: l10n.defaultReflectionPromptHint,
                prefixIcon: Icons.help_outline_rounded,
                minLines: 1,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Routine slot ────────────────────────────────────────────
              _buildRoutineSlotPicker(l10n, tokens, textTheme),
              const SizedBox(height: AppSpacing.sm),

              // ── Reminder hint ───────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    size: 14,
                    color: tokens.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.reflectionSetupHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Actions ─────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.reflectionAccent,
                      ),
                      onPressed: _saving ? null : _save,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Routine slot picker
  // -------------------------------------------------------------------------

  Widget _buildRoutineSlotPicker(
    AppLocalizations l10n,
    AppThemeTokens tokens,
    TextTheme textTheme,
  ) {
    final slots = [null, ...RoutineSlot.values];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reflectionRoutineSlot,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: slots.map((slot) {
            final isSelected = _selectedRoutineSlot == slot;
            final label = _routineSlotLabel(l10n, slot);
            return ChoiceChip(
              label: Text(label),
              selected: isSelected,
              selectedColor: tokens.reflectionAccent.withValues(alpha: 0.18),
              labelStyle: TextStyle(
                color: isSelected
                    ? tokens.reflectionAccent
                    : tokens.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              side: BorderSide(
                color: isSelected
                    ? tokens.reflectionAccent
                    : tokens.borderColor,
              ),
              backgroundColor: tokens.cardBackground,
              showCheckmark: false,
              onSelected: (_) {
                setState(() => _selectedRoutineSlot = slot);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Save
  // -------------------------------------------------------------------------

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final categories =
        ref
            .read(reflectionCategoriesProvider)
            .whenOrNull(data: (cats) => cats) ??
        [];
    final categoryId =
        _selectedCategoryId ??
        (categories.isEmpty ? null : categories.first.id);

    if (categoryId == null) return;

    setState(() => _saving = true);

    final repository = ref.read(trackerRepositoryProvider);
    final item = widget.item;

    // Build metadata — start from existing metadata to preserve unknown keys
    final existingMeta = item != null
        ? _decodeMetadata(item.metadataJson)
        : <String, dynamic>{};

    existingMeta['reflectionMode'] = _selectedMode.value;

    final intention = _intentionController.text.trim();
    if (intention.isNotEmpty) {
      existingMeta['intention'] = intention;
    } else {
      existingMeta.remove('intention');
    }

    final prompt = _promptController.text.trim();
    if (prompt.isNotEmpty) {
      existingMeta['defaultPrompt'] = prompt;
    } else {
      existingMeta.remove('defaultPrompt');
    }

    final metadataJson = _encodeMetadata(existingMeta);

    final String targetId;

    if (item == null) {
      targetId = await repository.createTrackerItem(
        section: TrackerSection.gunah,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.reflection,
        iconKey: 'lock',
        colorToken: 'reflection',
        metadataJson: metadataJson,
      );
    } else {
      targetId = item.id;
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        description: item.description,
        targetValue: item.targetValue,
        sessionTarget: item.sessionTarget,
        unit: item.unit,
        iconKey: item.iconKey,
        colorToken: item.colorToken,
        metadataJson: metadataJson,
      );
    }

    // Persist routine slot separately (the shared updateTrackerItem does not
    // expose routineSlot). Other routines the item is in are kept.
    if (item == null || _selectedRoutineSlot != _initialRoutineSlot) {
      await repository.moveTrackerItemRoutineSlot(
        trackerItemId: targetId,
        from: _initialRoutineSlot,
        to: _selectedRoutineSlot,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

// ---------------------------------------------------------------------------
// Bottom sheet helpers
// ---------------------------------------------------------------------------

Future<void> showAddReflectionSheet(
  BuildContext context, {
  ReflectionMode? initialMode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => AddEditReflectionSheet(initialMode: initialMode),
  );
}

Future<void> showEditReflectionSheet(BuildContext context, TrackerItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => AddEditReflectionSheet(item: item),
  );
}

Future<bool> showReflectionConfirmDialog({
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
