import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../data/mentor_repository.dart';
import '../domain/mentor.dart';
import 'mentor_providers.dart';
import 'mentor_screen.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

String mentorAlertText(AppLocalizations l10n, MentorAlert alert) {
  String n(int? v) => focusDigits(l10n, v ?? 0);
  return switch (alert.kind) {
    MentorAlertKind.noSummary => l10n.mentorAlertNoSummary(n(alert.value)),
    MentorAlertKind.lowRoutine => l10n.mentorAlertLowRoutine(
      n(mentorStreakDays),
    ),
    MentorAlertKind.noStudy => l10n.mentorAlertNoStudy(n(mentorStreakDays)),
    MentorAlertKind.lockOff => l10n.mentorAlertLockOff,
    MentorAlertKind.hardOff => l10n.mentorAlertHardOff,
    MentorAlertKind.noPermission => l10n.mentorAlertNoPermission,
    MentorAlertKind.manyUnlocks => l10n.mentorAlertManyUnlocks(n(alert.value)),
    MentorAlertKind.highWaste => l10n.mentorAlertHighWaste(
      focusDuration(l10n, (alert.value ?? 0) * 60),
    ),
    MentorAlertKind.filterOff => l10n.mentorAlertFilterOff,
  };
}

enum _Sort { alerts, routine, name }

/// The mentor's view of all accepted students (phase 6b): alerts first,
/// groups, a 7-day routine trend, and per student: their week, a group,
/// end the link.
class MentorDashboardScreen extends ConsumerStatefulWidget {
  const MentorDashboardScreen({super.key});

  @override
  ConsumerState<MentorDashboardScreen> createState() =>
      _MentorDashboardScreenState();
}

/// Group filter: null = all, '' = without a group, else a group id.
class _MentorDashboardScreenState extends ConsumerState<MentorDashboardScreen> {
  String? _group;
  _Sort _sort = _Sort.alerts;

  Future<void> _act(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      refreshMentor(ref);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    }
  }

  Future<void> _pickGroup(
    MentorStudentRow row,
    List<MentorGroup> groups,
  ) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showAppBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => PremiumBottomSheet(
        title: l10n.mentorPutInGroup,
        subtitle: row.link.otherLabel,
        children: [
          for (final g in groups)
            ListTile(
              leading: Icon(
                row.link.groupId == g.id
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
              ),
              title: Text(g.name),
              onTap: () => Navigator.of(context).pop(g.id),
            ),
          ListTile(
            leading: Icon(
              row.link.groupId == null
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
            ),
            title: Text(l10n.mentorNoGroup),
            onTap: () => Navigator.of(context).pop(''),
          ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(l10n.mentorGroupsEmpty),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final groupId = picked.isEmpty ? null : picked;
    if (groupId == row.link.groupId) return;
    await _act(
      () =>
          ref.read(mentorRepositoryProvider).setLinkGroup(row.link.id, groupId),
    );
  }

  Future<void> _remove(MentorStudentRow row) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showPremiumConfirmDialog(
      context: context,
      title: l10n.mentorRemoveTitle,
      content: l10n.mentorRemoveMentorSide(row.link.otherLabel),
      cancelText: l10n.cancel,
      confirmText: l10n.mentorRemove,
    );
    if (ok == true) {
      await _act(() => ref.read(mentorRepositoryProvider).remove(row.link.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final rowsAsync = ref.watch(mentorStudentRowsProvider);
    final groups = ref.watch(mentorGroupsProvider).value ?? const [];
    final groupName = {for (final g in groups) g.id: g.name};
    final all = rowsAsync.value ?? const <MentorStudentRow>[];
    final rows = [
      for (final r in all)
        if (_group == null ||
            (_group!.isEmpty && r.link.groupId == null) ||
            r.link.groupId == _group)
          r,
    ];
    int routine(MentorStudentRow r) => r.latest?.routineScore ?? -1;
    rows.sort(
      (a, b) => switch (_sort) {
        _Sort.alerts =>
          b.alerts.length != a.alerts.length
              ? b.alerts.length.compareTo(a.alerts.length)
              : routine(a).compareTo(routine(b)),
        _Sort.routine => routine(b).compareTo(routine(a)),
        _Sort.name => a.link.otherLabel.toLowerCase().compareTo(
          b.link.otherLabel.toLowerCase(),
        ),
      },
    );
    final withAlerts = all.where((r) => r.alerts.isNotEmpty).length;

    return SettingsDetailScaffold(
      title: l10n.mentorDashboardTitle,
      subtitle: l10n.mentorDashboardSubtitle,
      icon: Icons.groups_rounded,
      accent: accent,
      onRefresh: () async => refreshMentor(ref),
      children: [
        Row(
          children: [
            Expanded(
              child: PremiumStatTile(
                icon: Icons.school_rounded,
                title: l10n.mentorDashboardStudents,
                value: focusDigits(l10n, all.length),
                accent: accent,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PremiumStatTile(
                icon: Icons.warning_amber_rounded,
                title: l10n.mentorDashboardNeedAttention,
                value: focusDigits(l10n, withAlerts),
                accent: tokens.warningColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(child: PremiumSectionTitle(label: l10n.mentorGroups)),
            TextButton.icon(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                useRootNavigator: true,
                builder: (_) => const _GroupsSheet(),
              ),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: Text(l10n.mentorManageGroups),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              label: l10n.mentorAllStudents,
              selected: _group == null,
              accent: accent,
              dense: true,
              onTap: () => setState(() => _group = null),
            ),
            for (final g in groups)
              PremiumSelectablePill(
                label: g.name,
                selected: _group == g.id,
                accent: accent,
                dense: true,
                onTap: () => setState(() => _group = g.id),
              ),
            if (groups.isNotEmpty)
              PremiumSelectablePill(
                label: l10n.mentorNoGroup,
                selected: _group == '',
                accent: accent,
                dense: true,
                onTap: () => setState(() => _group = ''),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.mentorSortBy, style: textTheme.bodySmall),
            for (final s in _Sort.values)
              PremiumSelectablePill(
                label: switch (s) {
                  _Sort.alerts => l10n.mentorSortAlerts,
                  _Sort.routine => l10n.mentorSortRoutine,
                  _Sort.name => l10n.mentorSortName,
                },
                selected: _sort == s,
                accent: accent,
                dense: true,
                onTap: () => setState(() => _sort = s),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (rowsAsync.isLoading && all.isEmpty)
          PremiumLoadingCard(accentColor: accent)
        else if (rowsAsync.hasError)
          Text(
            mentorErrorText(l10n, rowsAsync.error!),
            style: textTheme.bodyMedium?.copyWith(color: tokens.warningColor),
          )
        else if (rows.isEmpty)
          Text(
            l10n.mentorNoStudents,
            style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
          )
        else
          for (final row in rows) ...[
            _StudentRowCard(
              row: row,
              groupName: groupName[row.link.groupId],
              onGroup: () => _pickGroup(row, groups),
              onRemove: () => _remove(row),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.md),
        PremiumInfoStrip(
          icon: Icons.info_outline_rounded,
          accent: tokens.textMuted,
          child: Text(l10n.mentorDashboardNote, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _StudentRowCard extends StatelessWidget {
  const _StudentRowCard({
    required this.row,
    required this.groupName,
    required this.onGroup,
    required this.onRemove,
  });

  final MentorStudentRow row;
  final String? groupName;
  final VoidCallback onGroup;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final latest = row.latest;
    return PremiumCard(
      accent: row.alerts.isNotEmpty ? tokens.warningColor : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => showAppBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (_) => MentorStudentWeekSheet(link: row.link),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.link.otherLabel,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (groupName != null)
                      Text(
                        groupName!,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<int>(
                onSelected: (v) => v == 0 ? onGroup() : onRemove(),
                itemBuilder: (context) => [
                  PopupMenuItem(value: 0, child: Text(l10n.mentorPutInGroup)),
                  PopupMenuItem(value: 1, child: Text(l10n.mentorRemove)),
                ],
              ),
            ],
          ),
          Text(
            latest == null
                ? l10n.mentorNoSummaryYet
                : '${MaterialLocalizations.of(context).formatShortMonthDay(latest.day)} · ${mentorDayLine(l10n, latest)}',
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RoutineTrend(days: row.days),
          if (row.alerts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final alert in row.alerts)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: tokens.warningColor,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        mentorAlertText(l10n, alert),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.warningColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Seven small bars of the routine score, oldest left; a day without a
/// summary is a thin grey bar.
class _RoutineTrend extends ConsumerWidget {
  const _RoutineTrend({required this.days});

  final List<MentorDaySummary> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final byDay = {
      for (final d in days) DateTime(d.day.year, d.day.month, d.day.day): d,
    };
    const height = 28.0;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = mentorDashboardDays - 1; i >= 0; i--) ...[
            Expanded(
              child: () {
                final d =
                    byDay[DateTime(today.year, today.month, today.day - i)];
                final score = d?.routineScore;
                return Container(
                  height: score == null
                      ? 3
                      : (height * (score.clamp(5, 100) / 100)),
                  decoration: BoxDecoration(
                    color: score == null
                        ? tokens.borderColor
                        : score < mentorLowRoutinePercent
                        ? tokens.warningColor
                        : tokens.primaryAccent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }(),
            ),
            if (i > 0) const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}

/// The mentor's groups: add, rename, delete.
class _GroupsSheet extends ConsumerWidget {
  const _GroupsSheet();

  Future<String?> _askName(BuildContext context, String? initial) {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: initial ?? '');
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          initial == null ? l10n.mentorNewGroup : l10n.mentorRenameGroup,
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(hintText: l10n.mentorGroupNameHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      refreshMentor(ref);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final groups = ref.watch(mentorGroupsProvider).value ?? const [];
    final repo = ref.read(mentorRepositoryProvider);
    return PremiumBottomSheet(
      title: l10n.mentorGroups,
      subtitle: l10n.mentorGroupsHint,
      children: [
        const SizedBox(height: AppSpacing.sm),
        for (final g in groups)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.folder_rounded, color: tokens.primaryAccent),
            title: Text(g.name),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.mentorRenameGroup,
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () async {
                    final name = await _askName(context, g.name);
                    if (name == null || name.isEmpty || !context.mounted) {
                      return;
                    }
                    await _act(context, ref, () => repo.saveGroup(g.id, name));
                  },
                ),
                IconButton(
                  tooltip: l10n.delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: tokens.dangerColor,
                  ),
                  onPressed: () =>
                      _act(context, ref, () => repo.deleteGroup(g.id)),
                ),
              ],
            ),
          ),
        if (groups.isEmpty) Text(l10n.mentorGroupsEmpty),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PremiumPillButton(
            label: l10n.mentorNewGroup,
            leadingIcon: Icons.add_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () async {
              final name = await _askName(context, null);
              if (name == null || name.isEmpty || !context.mounted) return;
              await _act(context, ref, () => repo.saveGroup(null, name));
            },
          ),
        ),
      ],
    );
  }
}

/// "My students: N · M need attention" on the mentor page; opens the
/// dashboard.
class MentorDashboardCard extends ConsumerWidget {
  const MentorDashboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final rows = ref.watch(mentorStudentRowsProvider).value ?? const [];
    final attention = rows.where((r) => r.alerts.isNotEmpty).length;
    return PremiumCard(
      accent: attention > 0 ? tokens.warningColor : tokens.primaryAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MentorDashboardScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.groups_rounded, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mentorDashboardTitle,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.mentorDashboardCardLine(
                    focusDigits(l10n, rows.length),
                    focusDigits(l10n, attention),
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: attention > 0
                        ? tokens.warningColor
                        : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
        ],
      ),
    );
  }
}
