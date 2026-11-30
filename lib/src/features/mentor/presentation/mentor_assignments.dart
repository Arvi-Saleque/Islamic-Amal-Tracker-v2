import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/life_category.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../focus/presentation/focus_text.dart';
import '../../focus/presentation/time_stats_providers.dart';
import '../../goals/data/goals_repository.dart';
import '../data/mentor_repository.dart';
import '../domain/mentor.dart';
import '../domain/mentor_assignment.dart';
import 'mentor_providers.dart';
import 'mentor_screen.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Both sides' assignments (open ones and the last 60 days).
final mentorAssignmentsProvider = FutureProvider<List<MentorAssignment>>((
  ref,
) async {
  if (ref.watch(mentorUserIdProvider) == null) return const [];
  return ref.watch(mentorRepositoryProvider).assignments();
});

final mentorCommentsProvider =
    FutureProvider.family<List<MentorComment>, String>((ref, linkId) {
      return ref.watch(mentorRepositoryProvider).comments(linkId);
    });

String _categoryName(AppLocalizations l10n, String key) {
  for (final c in LifeCategoryDefault.values) {
    if (c.key == key) return defaultCategoryName(l10n, c);
  }
  return key;
}

String _weekdays(BuildContext context, Set<int> days) {
  final l10n = AppLocalizations.of(context);
  if (days.length == 7) return l10n.mentorEveryDay;
  final names = MaterialLocalizations.of(context).narrowWeekdays;
  // narrowWeekdays starts on Sunday; ours is 1 = Monday … 7 = Sunday.
  return [for (final d in days.toList()..sort()) names[d % 7]].join(' ');
}

/// What an assignment asks, in one line.
String mentorAssignmentText(BuildContext context, MentorAssignment a) {
  final l10n = AppLocalizations.of(context);
  final locale = l10n.localeName;
  return switch (a.kind) {
    MentorAssignmentKind.task =>
      a.due == null
          ? l10n.mentorTaskLine(a.title)
          : l10n.mentorTaskDueLine(
              a.title,
              MaterialLocalizations.of(context).formatShortMonthDay(a.due!),
            ),
    MentorAssignmentKind.dailyTarget => l10n.mentorTargetLine(
      _categoryName(l10n, a.category),
      focusDuration(l10n, a.minutes * 60),
    ),
    MentorAssignmentKind.block => l10n.mentorBlockLine(
      a.title,
      plannerClock(a.start, locale),
      plannerClock(a.end, locale),
      _weekdays(context, a.weekdays),
    ),
  };
}

String mentorAssignmentStatusText(
  AppLocalizations l10n,
  MentorAssignmentStatus s,
) => switch (s) {
  MentorAssignmentStatus.sent => l10n.mentorAssignSent,
  MentorAssignmentStatus.accepted => l10n.mentorAssignAccepted,
  MentorAssignmentStatus.declined => l10n.mentorAssignDeclined,
  MentorAssignmentStatus.done => l10n.mentorAssignDone,
  MentorAssignmentStatus.cancelled => l10n.mentorAssignCancelled,
};

/// Student: accept [a] and add it to the own plan (task, daily target or
/// routine time). The server is told first, so a retry never adds twice.
Future<void> acceptMentorAssignment(WidgetRef ref, MentorAssignment a) async {
  await ref
      .read(mentorRepositoryProvider)
      .updateAssignment(a.id, MentorAssignmentStatus.accepted);
  switch (a.kind) {
    case MentorAssignmentKind.task:
      await ref
          .read(goalsRepositoryProvider)
          .saveTask(title: a.title, note: a.note, day: a.due);
    case MentorAssignmentKind.dailyTarget:
      final targets = await ref.read(focusTargetsProvider.future);
      await saveFocusTargets(ref, {...targets, a.category: a.minutes});
    case MentorAssignmentKind.block:
      await ref
          .read(dayPlannerRepositoryProvider)
          .saveBlock(
            title: a.title,
            category: a.category,
            start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: a.start),
            end: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: a.end),
            repeat: PlanRepeat(weekdays: a.weekdays),
          );
  }
}

/// One assignment with the buttons of the caller's side.
class MentorAssignmentTile extends ConsumerStatefulWidget {
  const MentorAssignmentTile({required this.assignment, super.key});

  final MentorAssignment assignment;

  @override
  ConsumerState<MentorAssignmentTile> createState() =>
      _MentorAssignmentTileState();
}

class _MentorAssignmentTileState extends ConsumerState<MentorAssignmentTile> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    } finally {
      ref.invalidate(mentorAssignmentsProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final a = widget.assignment;
    final repo = ref.read(mentorRepositoryProvider);
    final student = a.role == MentorRole.student;
    final icon = switch (a.kind) {
      MentorAssignmentKind.task => Icons.task_alt_rounded,
      MentorAssignmentKind.dailyTarget => Icons.timer_rounded,
      MentorAssignmentKind.block => Icons.view_timeline_rounded,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: tokens.primaryAccent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mentorAssignmentText(context, a),
                      style: textTheme.bodyMedium,
                    ),
                    if (a.note != null)
                      Text(
                        a.note!,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    Text(
                      mentorAssignmentStatusText(l10n, a.status),
                      style: textTheme.labelSmall?.copyWith(
                        color: a.status == MentorAssignmentStatus.done
                            ? tokens.successColor
                            : tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (student && a.status == MentorAssignmentStatus.sent)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repo.updateAssignment(
                            a.id,
                            MentorAssignmentStatus.declined,
                          ),
                        ),
                  child: Text(l10n.mentorDecline),
                ),
                FilledButton(
                  onPressed: _busy || !a.isValid
                      ? null
                      : () => _run(
                          () => acceptMentorAssignment(ref, a),
                          done: l10n.mentorAssignAddedToPlan,
                        ),
                  child: Text(l10n.mentorAccept),
                ),
              ],
            ),
          if (student && a.status == MentorAssignmentStatus.accepted)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => repo.updateAssignment(
                          a.id,
                          MentorAssignmentStatus.done,
                        ),
                      ),
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.mentorMarkDone),
              ),
            ),
          if (!student && a.status.isOpen)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => repo.updateAssignment(
                          a.id,
                          MentorAssignmentStatus.cancelled,
                        ),
                      ),
                child: Text(l10n.mentorAssignCancel),
              ),
            ),
        ],
      ),
    );
  }
}

/// The assignments of one link (newest first); open ones, then up to 5
/// finished.
class MentorLinkAssignments extends ConsumerWidget {
  const MentorLinkAssignments({required this.linkId, super.key});

  final String linkId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(mentorAssignmentsProvider).value ?? const [];
    final mine = [
      for (final a in all)
        if (a.linkId == linkId) a,
    ];
    final open = mine.where((a) => a.status.isOpen);
    final closed = mine.where((a) => !a.status.isOpen).take(5);
    if (mine.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in [...open, ...closed])
          MentorAssignmentTile(key: ValueKey(a.id), assignment: a),
      ],
    );
  }
}

/// Mentor: send a task, a daily time target or a routine time.
Future<void> showSendAssignmentSheet(BuildContext context, MentorLink link) =>
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (_) => _SendAssignmentSheet(link: link),
    );

class _SendAssignmentSheet extends ConsumerStatefulWidget {
  const _SendAssignmentSheet({required this.link});

  final MentorLink link;

  @override
  ConsumerState<_SendAssignmentSheet> createState() =>
      _SendAssignmentSheetState();
}

class _SendAssignmentSheetState extends ConsumerState<_SendAssignmentSheet> {
  MentorAssignmentKind _kind = MentorAssignmentKind.task;
  final _title = TextEditingController();
  final _note = TextEditingController();
  DateTime? _due;
  String _category = LifeCategoryDefault.study.key;
  int _minutes = 60;
  int _start = 6 * 60;
  int _end = 6 * 60 + 30;
  Set<int> _days = {1, 2, 3, 4, 5, 6, 7};
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool start) async {
    final current = start ? _start : _end;
    final picked = await AppTimePicker.show(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final m = picked.hour * 60 + picked.minute;
      if (start) {
        _start = m;
      } else {
        _end = m;
      }
    });
  }

  Map<String, Object>? _payload() => switch (_kind) {
    MentorAssignmentKind.task =>
      _title.text.trim().isEmpty
          ? null
          : mentorTaskPayload(title: _title.text, note: _note.text, due: _due),
    MentorAssignmentKind.dailyTarget => mentorTargetPayload(
      category: _category,
      minutes: _minutes,
    ),
    MentorAssignmentKind.block =>
      _title.text.trim().isEmpty || _start == _end || _days.isEmpty
          ? null
          : mentorBlockPayload(
              title: _title.text,
              category: _category,
              start: _start,
              end: _end,
              weekdays: _days,
            ),
  };

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final payload = _payload();
    final messenger = ScaffoldMessenger.of(context);
    if (payload == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.mentorAssignIncomplete)),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(mentorRepositoryProvider)
          .sendAssignment(widget.link.id, _kind, payload);
      ref.invalidate(mentorAssignmentsProvider);
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.mentorAssignSentToast)),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final locale = l10n.localeName;
    final names = MaterialLocalizations.of(context).narrowWeekdays;

    Widget categories() => Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final c in LifeCategoryDefault.values)
          PremiumSelectablePill(
            label: defaultCategoryName(l10n, c),
            selected: _category == c.key,
            accent: accent,
            dense: true,
            onTap: () => setState(() => _category = c.key),
          ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: PremiumBottomSheet(
        title: l10n.mentorSendTitle,
        subtitle: widget.link.otherLabel,
        children: [
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final k in MentorAssignmentKind.values)
                PremiumSelectablePill(
                  label: switch (k) {
                    MentorAssignmentKind.task => l10n.mentorKindTask,
                    MentorAssignmentKind.dailyTarget => l10n.mentorKindTarget,
                    MentorAssignmentKind.block => l10n.mentorKindBlock,
                  },
                  selected: _kind == k,
                  accent: accent,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_kind != MentorAssignmentKind.dailyTarget) ...[
            PremiumTextField(
              controller: _title,
              labelText: l10n.mentorAssignTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (_kind == MentorAssignmentKind.task) ...[
            PremiumTextField(
              controller: _note,
              labelText: l10n.mentorAssignNote,
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_rounded),
              label: Text(
                _due == null
                    ? l10n.mentorAssignNoDue
                    : MaterialLocalizations.of(context).formatMediumDate(_due!),
              ),
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _due ?? now,
                  firstDate: DateTime(now.year, now.month, now.day),
                  lastDate: DateTime(now.year + 1, now.month, now.day),
                );
                if (mounted) setState(() => _due = picked);
              },
            ),
          ],
          if (_kind == MentorAssignmentKind.dailyTarget) ...[
            categories(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.mentorTargetPerDay,
                    style: textTheme.bodyMedium,
                  ),
                ),
                IconButton(
                  onPressed: _minutes > mentorTargetMinMinutes
                      ? () => setState(() => _minutes -= 15)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: accent,
                ),
                Text(
                  focusDuration(l10n, _minutes * 60),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: _minutes < mentorTargetMaxMinutes
                      ? () => setState(() => _minutes += 15)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: accent,
                ),
              ],
            ),
          ],
          if (_kind == MentorAssignmentKind.block) ...[
            categories(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(true),
                    child: Text(plannerClock(_start, locale)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  child: Text('–'),
                ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(false),
                    child: Text(plannerClock(_end, locale)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final d in const [6, 7, 1, 2, 3, 4, 5])
                  PremiumSelectablePill(
                    label: names[d % 7],
                    selected: _days.contains(d),
                    accent: accent,
                    dense: true,
                    onTap: () => setState(
                      () => _days = _days.contains(d)
                          ? ({..._days}..remove(d))
                          : {..._days, d},
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.mentorAssignHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(l10n.mentorSendButton),
          ),
        ],
      ),
    );
  }
}

/// Both sides: a link's comments of the last 30 days, and a new one.
Future<void> showMentorCommentsSheet(BuildContext context, MentorLink link) =>
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (_) => _CommentsSheet(link: link),
    );

class _CommentsSheet extends ConsumerStatefulWidget {
  const _CommentsSheet({required this.link});

  final MentorLink link;

  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(mentorRepositoryProvider).addComment(widget.link.id, body);
      _text.clear();
      ref.invalidate(mentorCommentsProvider(widget.link.id));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final comments = ref.watch(mentorCommentsProvider(widget.link.id));
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: PremiumBottomSheet(
        title: l10n.mentorComments,
        subtitle: widget.link.otherLabel,
        children: [
          const SizedBox(height: AppSpacing.md),
          ...switch (comments) {
            AsyncData(:final value) when value.isEmpty => [
              Text(l10n.mentorNoComments, style: textTheme.bodyMedium),
            ],
            AsyncData(:final value) => [
              for (final c in value)
                Align(
                  alignment: c.mine
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: c.mine
                          ? tokens.primaryAccent.withValues(alpha: 0.12)
                          : tokens.cardBackgroundSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.body, style: textTheme.bodyMedium),
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatShortMonthDay(c.createdAt),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            AsyncError(:final error) => [
              Text(mentorErrorText(l10n, error), style: textTheme.bodyMedium),
            ],
            _ => [PremiumLoadingCard(accentColor: tokens.primaryAccent)],
          },
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  maxLength: mentorCommentMaxLength,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(hintText: l10n.mentorCommentHint),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : _send,
                icon: Icon(Icons.send_rounded, color: tokens.primaryAccent),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
