import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/time_picker/app_time_picker.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../reminders/data/dhikr_interval_service.dart';
import '../../../reminders/data/dhikr_interval_settings.dart';
import '../../../reminders/data/reminder_message_text.dart';
import '../../../reminders/data/reminder_reliability_service.dart';
import '../../../reminders/presentation/providers/dhikr_interval_providers.dart';
import 'settings_section_card.dart';
import '../../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import 'dhikr_interval_showcase.dart';

/// "Next reminder: 10:18 AM", "Next reminder: tomorrow 5:48 AM", or with
/// the date when it is further away.
String dhikrIntervalNextText(
  AppLocalizations l10n,
  DateTime next,
  DateTime now,
) {
  final time = AppTimeFormatter.formatDateTime(next, l10n.localeName);
  final days =
      (DateTime(
                next.year,
                next.month,
                next.day,
              ).difference(DateTime(now.year, now.month, now.day)).inHours /
              24)
          .round();
  if (days <= 0) return l10n.dhikrIntervalNext(time);
  if (days == 1) return l10n.dhikrIntervalNextTomorrow(time);
  final date = AppTimeFormatter.localizeDigits(
    DateFormat.MMMd(l10n.localeName).format(next),
    l10n.localeName,
  );
  return l10n.dhikrIntervalNext('$date, $time');
}

/// The paused kinds' name for "… off for today".
String dhikrIntervalPausedNames(
  AppLocalizations l10n,
  Set<DhikrIntervalKind> kinds,
) {
  if (kinds.length > 1) return l10n.dhikrIntervalNotifBothTitle;
  return kinds.first == DhikrIntervalKind.durood
      ? l10n.dhikrIntervalKindDurood
      : l10n.dhikrIntervalKindIstighfar;
}

/// Settings → Reminders: Durood and Istighfar reminders every so often from
/// Fajr until bedtime.
class DhikrIntervalSettingsCard extends ConsumerWidget {
  const DhikrIntervalSettingsCard({super.key, this.showcase = false});

  /// Carries the Durood/Istighfar tour's targets (Settings → Reminders
  /// only; the dhikr menu shows the card too).
  final bool showcase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final hasLocation =
        ref.watch(prayerTimeSettingsProvider).asData?.value.hasLocation ?? true;
    final status = ref.watch(dhikrIntervalStatusProvider).asData?.value;
    final next = status?.nextFire;
    final paused = status?.paused ?? const <DhikrIntervalKind>{};
    final anyOn = DhikrIntervalKind.values.any(
      (kind) =>
          ref
              .watch(dhikrIntervalSettingsProvider(kind))
              .asData
              ?.value
              .enabled ??
          false,
    );

    TextStyle note() =>
        TextStyle(color: tokens.textSecondary, fontSize: 12, height: 1.4);
    final tour = DhikrRemindersShowcase.config(
      context,
      enabled:
          ref
              .watch(dhikrIntervalSettingsProvider(DhikrIntervalKind.durood))
              .asData
              ?.value
              .enabled ??
          false,
      android: hasAndroidNativeFeatures,
    );
    Widget target(GlobalKey key, Widget child) => showcase
        ? showcaseStepTarget(config: tour, key: key, child: child)
        : child;

    return SettingsSectionCard(
      title: l10n.dhikrIntervalSettingsTitle,
      description: l10n.dhikrIntervalSettingsSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.dhikrIntervalStartsAfterFajr, style: note()),
          if (!hasLocation) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.dhikrIntervalNoLocation,
              style: note().copyWith(color: tokens.warningColor),
            ),
          ],
          if (paused.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.dhikrIntervalPausedToday(
                dhikrIntervalPausedNames(l10n, paused),
              ),
              key: const ValueKey('dhikr-interval-paused'),
              style: note().copyWith(color: tokens.warningColor),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('dhikr-interval-resume-today'),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(l10n.dhikrIntervalResumeToday),
                onPressed: () async {
                  await ref.read(dhikrIntervalServiceProvider).resumeToday();
                  ref.invalidate(dhikrIntervalStatusProvider);
                },
              ),
            ),
          ],
          if (anyOn && next != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              dhikrIntervalNextText(l10n, next, DateTime.now()),
              key: const ValueKey('dhikr-interval-next'),
              style: note().copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (hasAndroidNativeFeatures) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: target(
                DhikrRemindersShowcase.previewBothKey,
                OutlinedButton.icon(
                  key: const ValueKey('dhikr-interval-preview-both'),
                  icon: const Icon(Icons.timer_rounded, size: 18),
                  label: Text(l10n.dhikrIntervalPreviewBoth),
                  onPressed: () async {
                    final scheduled = await ref
                        .read(dhikrIntervalServiceProvider)
                        .previewTogether();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          scheduled
                              ? l10n.dhikrIntervalPreviewBothScheduled
                              : l10n.dhikrIntervalPreviewFailed,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          // iOS: what differs there (fewer reminders a day, no full screen).
          if (!hasAndroidNativeFeatures) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.dhikrIntervalIosNote, style: note()),
          ],
          const SizedBox(height: AppSpacing.md),
          _KindSection(kind: DhikrIntervalKind.durood, showcase: showcase),
          const SizedBox(height: AppSpacing.md),
          const _KindSection(kind: DhikrIntervalKind.istighfar),
        ],
      ),
    );
  }
}

class _KindSection extends ConsumerWidget {
  const _KindSection({required this.kind, this.showcase = false});

  final DhikrIntervalKind kind;

  /// Carries the tour's targets (the Durood part on Settings → Reminders).
  final bool showcase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final settings = ref
        .watch(dhikrIntervalSettingsProvider(kind))
        .asData
        ?.value;
    final fullScreenAllowed =
        ref
            .watch(reminderReliabilityStatusProvider)
            .asData
            ?.value
            .fullScreenIntentLikelyAllowed ??
        true;
    final name = kind == DhikrIntervalKind.durood
        ? l10n.dhikrIntervalKindDurood
        : l10n.dhikrIntervalKindIstighfar;

    String time(int minuteOfDay) => AppTimeFormatter.formatTimeOfDay(
      TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60),
      l10n.localeName,
    );
    String digits(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    String interval(int minutes) =>
        formatReminderRemaining(l10n, Duration(minutes: minutes));

    Future<void> save(DhikrIntervalSettings next) async {
      await ref.read(dhikrIntervalServiceProvider).save(next);
      ref.invalidate(dhikrIntervalStatusProvider);
    }

    Future<int?> pickMinute(int initial, String title) async {
      final picked = await AppTimePicker.show(
        context: context,
        initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
        title: title,
      );
      return picked == null ? null : picked.hour * 60 + picked.minute;
    }

    final tour = DhikrRemindersShowcase.config(
      context,
      enabled: settings?.enabled ?? false,
      android: hasAndroidNativeFeatures,
    );
    Widget target(GlobalKey key, Widget child) => showcase
        ? showcaseStepTarget(config: tour, key: key, child: child)
        : child;
    final status = settings == null || !settings.enabled
        ? l10n.dhikrIntervalStatusOff
        : l10n.dhikrIntervalStatusOn(
            interval(settings.intervalMinutes),
            time(settings.endMinute),
          );

    return Container(
      key: ValueKey('dhikr-interval-${kind.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          target(
            DhikrRemindersShowcase.switchKey,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: ValueKey('dhikr-interval-${kind.id}-switch'),
                  value: settings?.enabled ?? false,
                  onChanged: settings == null
                      ? null
                      : (value) => save(settings.copyWith(enabled: value)),
                ),
              ],
            ),
          ),
          if (settings != null && settings.enabled) ...[
            const SizedBox(height: AppSpacing.sm),
            _Label(l10n.dhikrIntervalEvery),
            target(
              DhikrRemindersShowcase.everyKey,
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final minutes in DhikrIntervalSettings.intervalPresets)
                    ChoiceChip(
                      key: ValueKey('dhikr-interval-${kind.id}-every-$minutes'),
                      label: Text(interval(minutes)),
                      selected: settings.intervalMinutes == minutes,
                      onSelected: (_) =>
                          save(settings.copyWith(intervalMinutes: minutes)),
                    ),
                  ChoiceChip(
                    key: ValueKey('dhikr-interval-${kind.id}-every-custom'),
                    label: Text(
                      DhikrIntervalSettings.intervalPresets.contains(
                            settings.intervalMinutes,
                          )
                          ? l10n.dhikrIntervalCustom
                          : interval(settings.intervalMinutes),
                    ),
                    selected: !DhikrIntervalSettings.intervalPresets.contains(
                      settings.intervalMinutes,
                    ),
                    onSelected: (_) async {
                      final minutes = await _askNumber(
                        context,
                        title: l10n.dhikrIntervalCustomTitle,
                        initial: settings.intervalMinutes,
                        min: DhikrIntervalSettings.minIntervalMinutes,
                        max: DhikrIntervalSettings.maxIntervalMinutes,
                        invalidText: l10n.dhikrIntervalCustomInvalid,
                      );
                      if (minutes != null) {
                        await save(settings.copyWith(intervalMinutes: minutes));
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            target(
              DhikrRemindersShowcase.untilKey,
              _Row(
                key: ValueKey('dhikr-interval-${kind.id}-until'),
                label: l10n.dhikrIntervalUntil,
                value: time(settings.endMinute),
                onTap: () async {
                  final minute = await pickMinute(
                    settings.endMinute,
                    l10n.dhikrIntervalUntil,
                  );
                  if (minute != null) {
                    await save(settings.copyWith(endMinute: minute));
                  }
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Label(l10n.dhikrIntervalSound),
            SegmentedButton<bool>(
              key: ValueKey('dhikr-interval-${kind.id}-sound'),
              segments: [
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(l10n.dhikrIntervalSoundAudio),
                ),
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.notifications_off_rounded, size: 18),
                  label: Text(l10n.dhikrIntervalSoundSilent),
                ),
              ],
              selected: {settings.audio},
              onSelectionChanged: (value) =>
                  save(settings.copyWith(audio: value.first)),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (hasAndroidNativeFeatures) ...[
              SwitchListTile(
                key: ValueKey('dhikr-interval-${kind.id}-full-screen'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.dhikrIntervalFullScreen,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  l10n.dhikrIntervalFullScreenDesc,
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                ),
                value: settings.fullScreen,
                onChanged: (value) =>
                    save(settings.copyWith(fullScreen: value)),
              ),
              if (settings.fullScreen && !fullScreenAllowed)
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: tokens.warningColor,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        l10n.fullScreenPermissionOff,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(reminderReliabilityStatusProvider.notifier)
                          .openAction(
                            ReminderReliabilityAction
                                .openFullScreenIntentSettings,
                          ),
                      child: Text(l10n.fullScreenPermissionOpenSettings),
                    ),
                  ],
                ),
            ],
            const SizedBox(height: AppSpacing.sm),
            target(
              DhikrRemindersShowcase.quietKey,
              _Label(l10n.dhikrIntervalQuietSlots),
            ),
            Text(
              l10n.dhikrIntervalQuietSlotsHint,
              style: TextStyle(color: tokens.textMuted, fontSize: 12),
            ),
            for (final (index, slot) in settings.quietSlots.indexed)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.dhikrIntervalQuietSlotRange(
                        time(slot.startMinute),
                        time(slot.endMinute),
                      ),
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                  ),
                  IconButton(
                    key: ValueKey(
                      'dhikr-interval-${kind.id}-quiet-$index-remove',
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => save(
                      settings.copyWith(
                        quietSlots: [...settings.quietSlots]..removeAt(index),
                      ),
                    ),
                  ),
                ],
              ),
            if (settings.quietSlots.length <
                DhikrIntervalSettings.maxQuietSlots)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: ValueKey('dhikr-interval-${kind.id}-quiet-add'),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.dhikrIntervalAddQuietSlot),
                  onPressed: () async {
                    final start = await pickMinute(
                      14 * 60,
                      l10n.dhikrIntervalQuietSlotStart,
                    );
                    if (start == null || !context.mounted) return;
                    final end = await pickMinute(
                      (start + 120) % (24 * 60),
                      l10n.dhikrIntervalQuietSlotEnd,
                    );
                    if (end == null || end == start) return;
                    await save(
                      settings.copyWith(
                        quietSlots: [
                          ...settings.quietSlots,
                          DhikrQuietSlot(startMinute: start, endMinute: end),
                        ],
                      ),
                    );
                  },
                ),
              ),
            target(
              DhikrRemindersShowcase.countKey,
              _Row(
                key: ValueKey('dhikr-interval-${kind.id}-count'),
                label: l10n.dhikrIntervalCountPerTap,
                value: digits(settings.countPerTap),
                onTap: () async {
                  final count = await _askNumber(
                    context,
                    title: l10n.dhikrIntervalCountPerTap,
                    initial: settings.countPerTap,
                    min: 1,
                    max: DhikrIntervalSettings.maxCountPerTap,
                    invalidText: l10n.dhikrIntervalCountInvalid,
                  );
                  if (count != null) {
                    await save(settings.copyWith(countPerTap: count));
                  }
                },
              ),
            ),
            _DayPlanNote(kind: kind),
            _Row(
              key: ValueKey('dhikr-interval-${kind.id}-message'),
              label: l10n.dhikrIntervalOwnMessage,
              value: settings.message == null
                  ? l10n.dhikrIntervalOwnMessageApp
                  : l10n.dhikrIntervalOwnMessageMine,
              onTap: () async {
                final result = await _askMessage(
                  context,
                  initial: settings.message,
                  appText: kind == DhikrIntervalKind.durood
                      ? l10n.dhikrIntervalNotifDuroodBody
                      : l10n.dhikrIntervalNotifIstighfarBody,
                );
                if (result == null) return;
                await save(
                  result.isEmpty
                      ? settings.copyWith(clearMessage: true)
                      : settings.copyWith(message: result),
                );
              },
            ),
            if (hasAndroidNativeFeatures) ...[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: target(
                  DhikrRemindersShowcase.previewKey,
                  OutlinedButton.icon(
                    key: ValueKey('dhikr-interval-${kind.id}-preview'),
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: Text(l10n.dhikrIntervalPreview),
                    onPressed: () async {
                      final shown = await ref
                          .read(dhikrIntervalServiceProvider)
                          .preview(kind);
                      if (shown || !context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.dhikrIntervalPreviewFailed),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// "দিনে ১৭টা রিমাইন্ডার × ১৫ = ২৫৫ বার", and today's target when it is
/// lower ("Not today", or the settings changed today).
class _DayPlanNote extends ConsumerWidget {
  const _DayPlanNote({required this.kind});

  final DhikrIntervalKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(dhikrIntervalTodayPlanProvider(kind)).asData?.value;
    if (plan == null || plan.reminders == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final full = plan.reminders * plan.count;
    final text = l10n.dhikrIntervalDayPlan(
      digits(plan.reminders),
      digits(plan.count),
      digits(full),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        plan.target == full
            ? text
            : '$text · ${l10n.dhikrIntervalTodayTarget(digits(plan.target))}',
        style: TextStyle(color: tokens.textSecondary, fontSize: 12),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: TextStyle(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.edit_rounded, size: 16, color: tokens.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Reads Bangla or ASCII digits.
int? parseDhikrIntervalNumber(String text) {
  const bangla = '০১২৩৪৫৬৭৮৯';
  final ascii = StringBuffer();
  for (final char in text.trim().split('')) {
    final index = bangla.indexOf(char);
    ascii.write(index >= 0 ? '$index' : char);
  }
  return int.tryParse(ascii.toString());
}

/// The user's own reminder text. Returns the text, `''` to go back to the
/// app's text, or null when cancelled.
Future<String?> _askMessage(
  BuildContext context, {
  required String? initial,
  required String appText,
}) {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: initial ?? '');
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.dhikrIntervalOwnMessage),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.reminderOwnMessageHelp,
            style: TextStyle(color: context.tokens.textMuted, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const ValueKey('dhikr-interval-message-field'),
            controller: controller,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            maxLength: DhikrIntervalSettings.maxMessageLength,
            decoration: InputDecoration(hintText: appText),
          ),
        ],
      ),
      actions: [
        if (initial != null)
          TextButton(
            key: const ValueKey('dhikr-interval-message-reset'),
            onPressed: () => Navigator.of(dialogContext).pop(''),
            child: Text(l10n.reminderOwnMessageReset),
          ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.dhikrIntervalCancel),
        ),
        FilledButton(
          key: const ValueKey('dhikr-interval-message-save'),
          onPressed: () =>
              Navigator.of(dialogContext).pop(controller.text.trim()),
          child: Text(l10n.dhikrIntervalSave),
        ),
      ],
    ),
  );
}

Future<int?> _askNumber(
  BuildContext context, {
  required String title,
  required int initial,
  required int min,
  required int max,
  required String invalidText,
}) {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: '$initial');
  return showDialog<int>(
    context: context,
    builder: (dialogContext) {
      String? error;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: TextField(
            key: const ValueKey('dhikr-interval-number-field'),
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(errorText: error),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.dhikrIntervalCancel),
            ),
            FilledButton(
              key: const ValueKey('dhikr-interval-number-save'),
              onPressed: () {
                final value = parseDhikrIntervalNumber(controller.text);
                if (value == null || value < min || value > max) {
                  setState(() => error = invalidText);
                  return;
                }
                Navigator.of(dialogContext).pop(value);
              },
              child: Text(l10n.dhikrIntervalSave),
            ),
          ],
        ),
      );
    },
  );
}
