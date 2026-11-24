import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../routines/presentation/widgets/routine_helpers.dart';
import '../routine_times_providers.dart';
import 'more_routine_times.dart';

/// The routine times a dhikr or reading item is in, with an optional
/// target in each. Keys no picker shows (a time from a newer app version)
/// are kept, with their targets.
class RoutineTimeTargetsController extends ChangeNotifier {
  RoutineTimeTargetsController({
    required TrackerItem? item,
    required String Function(double value) format,
    Map<String, double>? targets,
    bool useFallback = true,
  }) : _keys = RoutineTimeKey.listFromValue(item?.routineSlot).toList(),
       _stored = targets ?? item?.slotTargets ?? const {},
       _fallback = useFallback ? item?.sessionTarget : null,
       _format = format;

  final List<RoutineTimeKey> _keys;
  final Map<String, double> _stored;

  /// The old single per-session target, used for every time when the item
  /// has no per-time targets yet.
  final double? _fallback;
  final String Function(double value) _format;
  final Map<RoutineTimeKey, TextEditingController> _fields = {};

  List<RoutineTimeKey> get keys => List.unmodifiable(_keys);

  bool contains(RoutineTimeKey key) => _keys.contains(key);

  void toggle(RoutineTimeKey key) {
    if (!_keys.remove(key)) _keys.add(key);
    notifyListeners();
  }

  TextEditingController fieldFor(RoutineTimeKey key) => _fields.putIfAbsent(
    key,
    () {
      final value = _stored[key.value] ?? (_stored.isEmpty ? _fallback : null);
      // Typing in a field tells listeners (the dhikr form's day total).
      return TextEditingController(text: value == null ? '' : _format(value))
        ..addListener(notifyListeners);
    },
  );

  /// The target of each chosen time ([parse] reads a field; null or not
  /// above 0 = no target). A time without a field keeps its stored target.
  Map<String, double> targets(double? Function(String text) parse) {
    final result = <String, double>{};
    for (final key in _keys) {
      final field = _fields[key];
      if (field != null) {
        final value = parse(field.text.trim());
        if (value != null && value > 0) result[key.value] = value;
      } else if (_stored[key.value] case final value?) {
        result[key.value] = value;
      }
    }
    return result;
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }
}

/// "Add to routine" chips (every built-in and own time) and, for each
/// chosen time, an optional target field from [fieldBuilder].
class RoutineTimeTargetsField extends ConsumerWidget {
  const RoutineTimeTargetsField({
    required this.controller,
    required this.accent,
    required this.fieldBuilder,
    this.targetsTitle,
    this.afterChips,
    super.key,
  });

  final RoutineTimeTargetsController controller;
  final Color accent;
  final Widget Function(TextEditingController field) fieldBuilder;

  /// The heading over the per-time fields (default: the session target).
  final String? targetsTitle;

  /// Shown between the chips and the per-time fields (the dhikr form's
  /// count: the times are picked first, so the count's meaning, per day or
  /// per time, is known before it is typed).
  final Widget? afterChips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final options = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    );

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final chosen = [
          for (final option in options)
            if (controller.contains(option.key)) option,
        ];
        final own = [
          for (final option in options)
            if (option.own) option,
        ];
        Widget chip(RoutineTimeOption option) => FilterChip(
          label: Text(option.label),
          selected: controller.contains(option.key),
          onSelected: (_) => controller.toggle(option.key),
          selectedColor: accent.withValues(alpha: 0.15),
          checkmarkColor: accent,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.assignToRoutine,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final option in options)
                  if (!option.own) chip(option),
              ],
            ),
            MoreRoutineTimes(
              count: own.length,
              anyPicked: own.any((option) => controller.contains(option.key)),
              accent: accent,
              builder: (context) => Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [for (final option in own) chip(option)],
              ),
            ),
            if (afterChips case final between?) ...[
              const SizedBox(height: AppSpacing.lg),
              between,
            ],
            if (chosen.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                targetsTitle ?? l10n.dhikrSessionTargetOptional,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final option in chosen)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(option.icon, size: 20, color: accent),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          option.label,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      SizedBox(
                        width: 140,
                        child: fieldBuilder(controller.fieldFor(option.key)),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
