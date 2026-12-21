import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_personal.dart';
import '../quran_l10n.dart';
import 'quran_collection_sheet.dart';
import 'quran_look.dart';

/// "২২ ডিসেম্বর ২০২৬ • সকাল ৭:৩০" for [at], in the app's language.
String quranReminderWhenLabel(BuildContext context, DateTime at) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final day = DateFormat.yMMMMd(locale).format(at);
  final time = MaterialLocalizations.of(
    context,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
  return context.qn('$day • $time');
}

/// Screen 11, "রিমাইন্ডার দিন": when (tomorrow, in 3 or 7 days, or a
/// picked day), at what time, a summary, and "রিমাইন্ডার সেট করুন". One
/// time only. An ayah that already has one shows it with "বদলান" and
/// "বাতিল". The notification opens the ayah (quran_ayah_reminder_sync).
Future<void> showQuranReminderSheet(BuildContext context, QuranRef ayah) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ReminderSheet(parentContext: context, ayah: ayah),
  );
}

class _ReminderSheet extends ConsumerStatefulWidget {
  const _ReminderSheet({required this.parentContext, required this.ayah});

  final BuildContext parentContext;
  final QuranRef ayah;

  @override
  ConsumerState<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<_ReminderSheet> {
  QuranReminderPreset _preset = QuranReminderPreset.tomorrow;
  DateTime? _pickedDay;
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 30);
  bool _started = false;
  bool _saving = false;
  String? _error;

  DateTime get _day => _preset == QuranReminderPreset.pick && _pickedDay != null
      ? _pickedDay!
      : quranReminderDay(_preset, DateTime.now());

  DateTime get _at =>
      DateTime(_day.year, _day.month, _day.day, _time.hour, _time.minute);

  void _startFrom(QuranAyahReminder? active) {
    if (_started) return;
    _started = true;
    if (active == null) return;
    final at = active.at;
    _time = TimeOfDay.fromDateTime(at);
    _preset = QuranReminderPreset.pick;
    _pickedDay = DateTime(at.year, at.month, at.day);
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isBefore(now) ? now : _day,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _preset = QuranReminderPreset.pick;
      _pickedDay = picked;
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    setState(() {
      _time = picked;
      _error = null;
    });
  }

  void _snack(String text, {bool long = false}) {
    final context = widget.parentContext;
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: Duration(seconds: long ? 6 : 4),
        ),
      );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final at = _at;
    if (!at.isAfter(DateTime.now())) {
      setState(() => _error = l10n.quranReminderPast);
      return;
    }
    setState(() => _saving = true);
    var allowed = true;
    try {
      final service = ref.read(reminderNotificationServiceProvider);
      await service.initialize();
      allowed = await service.checkNotificationPermission();
      if (!allowed) allowed = await service.requestNotificationPermission();
    } catch (_) {
      // Checking can fail on some phones; the reminder is still kept.
    }
    try {
      await ref.read(quranReaderStoreProvider).setAyahReminder(widget.ayah, at);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.quranReminderFailed;
      });
      return;
    }
    if (!mounted) return;
    final when = quranReminderWhenLabel(context, at);
    Navigator.of(context).pop();
    _snack(
      allowed
          ? l10n.quranReminderSetDone(when)
          : '${l10n.quranReminderSetDone(when)}\n'
                '${l10n.quranReminderNoPermission}',
      long: !allowed,
    );
  }

  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    await ref.read(quranReaderStoreProvider).cancelAyahReminder(widget.ayah);
    if (!mounted) return;
    Navigator.of(context).pop();
    _snack(l10n.quranReminderCancelled);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final reminders = ref.watch(quranAyahRemindersProvider).value;
    final active = reminders
        ?.where((r) => r.ref == widget.ayah && r.isActive(now))
        .firstOrNull;
    if (reminders != null) _startFrom(active);

    Widget choice(QuranReminderPreset p, String label, {IconData? icon}) {
      final selected = _preset == p;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: OutlinedButton(
            onPressed: p == QuranReminderPreset.pick
                ? _pickDay
                : () => setState(() {
                    _preset = p;
                    _error = null;
                  }),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: selected ? tokens.quranSoft : null,
              foregroundColor: tokens.textPrimary,
              side: BorderSide(
                color: selected
                    ? tokens.quranAccent
                    : tokens.quranAccent.withValues(alpha: 0.45),
                width: selected ? 1.6 : 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg + 2),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected)
                  Icon(Icons.check_rounded, color: tokens.quranInk, size: 20)
                else if (icon != null)
                  Icon(icon, color: tokens.quranInk, size: 20),
                if (selected || icon != null)
                  const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    final picked = _preset == QuranReminderPreset.pick && _pickedDay != null
        ? context.qn(
            DateFormat.MMMd(
              Localizations.localeOf(context).toLanguageTag(),
            ).format(_pickedDay!),
          )
        : l10n.quranReminderPickDate;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: tokens.quranInk,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranSetReminder,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      quranShortAyahLabel(context, widget.ayah),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: tokens.quranInk),
              ),
            ],
          ),
          if (active != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: tokens.quranSoft,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    color: tokens.quranInk,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.quranReminderActive(
                        quranReminderWhenLabel(context, active.at),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _cancel,
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.dangerColor,
                    ),
                    child: Text(l10n.quranReminderCancel),
                  ),
                ],
              ),
            ),
          ],
          heading(l10n.quranReminderWhen),
          Row(
            children: [
              choice(QuranReminderPreset.tomorrow, l10n.quranReminderTomorrow),
              choice(
                QuranReminderPreset.threeDays,
                l10n.quranReminderInDays(context.qn(3)),
              ),
            ],
          ),
          Row(
            children: [
              choice(
                QuranReminderPreset.sevenDays,
                l10n.quranReminderInDays(context.qn(7)),
              ),
              choice(
                QuranReminderPreset.pick,
                picked,
                icon: Icons.calendar_month_outlined,
              ),
            ],
          ),
          heading(l10n.quranReminderTime),
          OutlinedButton(
            onPressed: _pickTime,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              foregroundColor: tokens.textPrimary,
              side: BorderSide(
                color: tokens.quranAccent.withValues(alpha: 0.45),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg + 2),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    context.qn(
                      MaterialLocalizations.of(context).formatTimeOfDay(_time),
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: tokens.quranInk),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            ),
            child: Row(
              children: [
                Icon(Icons.event_available_outlined, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quranReminderWhenLabel(context, _at),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.quranReminderOnce,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.dangerColor,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          QuranPrimaryButton(
            icon: Icons.notifications_none_rounded,
            label: active == null
                ? l10n.quranReminderSet
                : l10n.quranReminderUpdate,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}

/// The ayah reminders still to ring, for the reminders page ("কুরআনের
/// আয়াতের রিমাইন্ডার"): each with "বদলান" and "বাতিল". Nothing when
/// there are none.
class QuranAyahRemindersSection extends ConsumerWidget {
  const QuranAyahRemindersSection({required this.onOpen, super.key});

  /// Opens the reader at an ayah.
  final ValueChanged<QuranRef> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final list = [
      for (final r in ref.watch(quranAyahRemindersProvider).value ?? const [])
        if (r.isActive(now)) r,
    ]..sort((a, b) => a.at.compareTo(b.at));
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.quranAyahReminders,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final r in list)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Material(
                color: tokens.cardBackground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  side: BorderSide(color: tokens.borderColor),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md,
                    end: AppSpacing.xs,
                  ),
                  leading: Icon(
                    Icons.menu_book_outlined,
                    color: tokens.quranInk,
                  ),
                  title: Text(quranShortAyahLabel(context, r.ref)),
                  subtitle: Text(quranReminderWhenLabel(context, r.at)),
                  onTap: () => onOpen(r.ref),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.quranReminderEdit,
                        onPressed: () => showQuranReminderSheet(context, r.ref),
                        icon: Icon(
                          Icons.edit_outlined,
                          color: tokens.textSecondary,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.quranReminderCancel,
                        onPressed: () => ref
                            .read(quranReaderStoreProvider)
                            .cancelAyahReminder(r.ref),
                        icon: Icon(
                          Icons.notifications_off_outlined,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
