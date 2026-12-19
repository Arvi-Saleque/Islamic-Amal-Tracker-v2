import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../challenge/data/challenge_handle.dart';
import '../../challenge/data/challenge_server.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/presentation/widgets/prayer_gender_choices.dart';
import '../application/leaderboard_providers.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';
import '../domain/points_rules.dart';
import 'leaderboard_rules_sheet.dart';
import 'leaderboard_widgets.dart';

/// Opens the full leaderboard.
Future<void> openLeaderboard(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()),
  );
}

/// The member's boards in detail (a brother: the brothers' board and
/// Rijalul Fajr; a sister: the sisters' board), each with an "i" at the top
/// right for its rules, and My progress. Every colour comes from the theme.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(leaderboardSignedInProvider);
    final gender = ref.watch(leaderboardGenderProvider);

    Scaffold plain(Widget body, {List<Widget> actions = const []}) => Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        title: Text(l10n.leaderboardTitle),
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        actions: actions,
      ),
      body: body,
    );

    if (!signedIn) {
      return plain(
        _Prompt(
          text: l10n.leaderboardSignInBody,
          action: l10n.leaderboardSignIn,
          onPressed: () => context.push('/auth/signin'),
        ),
      );
    }
    if (gender == null) {
      return plain(
        _Prompt(
          text: l10n.leaderboardGenderBody,
          action: l10n.leaderboardGenderButton,
          onPressed: () => askPrayerGender(context, ref),
        ),
      );
    }

    final status = ref.watch(leaderboardStatusProvider);
    final value = status.value;
    if (value == null) {
      return plain(
        status.hasError
            ? _Prompt(
                text: l10n.leaderboardError,
                action: l10n.leaderboardRetry,
                onPressed: () => ref.read(leaderboardActionsProvider).refresh(),
              )
            : Center(
                child: CircularProgressIndicator(color: tokens.primaryAccent),
              ),
      );
    }
    if (!value.joined) {
      return plain(_JoinView(gender: gender, status: value));
    }

    final boards = boardsFor(value.gender ?? gender);
    return DefaultTabController(
      length: boards.length + 1,
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(
          title: Text(l10n.leaderboardTitle),
          backgroundColor: tokens.pageBackground,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              key: const ValueKey('leaderboard-settings'),
              tooltip: l10n.leaderboardSettings,
              icon: Icon(
                Icons.visibility_outlined,
                color: tokens.textSecondary,
              ),
              onPressed: () => _showModeSheet(context, value),
            ),
            // The board's rules (the owner: an "i" at the top right).
            Builder(
              builder: (context) => IconButton(
                key: const ValueKey('leaderboard-rules-info'),
                tooltip: l10n.leaderboardRulesTooltip,
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: tokens.primaryAccent,
                ),
                onPressed: () {
                  final index = DefaultTabController.of(context).index;
                  showLeaderboardRulesSheet(
                    context,
                    index < boards.length ? boards[index] : boards.first,
                  );
                },
              ),
            ),
          ],
          bottom: TabBar(
            labelColor: tokens.textPrimary,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primaryAccent,
            labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            tabs: [
              for (final board in boards)
                _TabLabel(leaderboardTabName(l10n, board)),
              _TabLabel(l10n.leaderboardTabProgress),
            ],
          ),
        ),
        body: Column(
          children: [
            if (value.genderLocked)
              _Note(text: l10n.leaderboardGenderLocked),
            Expanded(
              child: TabBarView(
                children: [
                  for (final board in boards) _BoardView(board: board),
                  _ProgressView(status: value),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tab's name on one line, shrunk to fit rather than cut.
class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1),
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({
    required this.text,
    required this.action,
    required this.onPressed,
  });

  final String text;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.leaderboard_rounded,
              size: 48,
              color: tokens.primaryAccent,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onPressed, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tone.tint,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tone.border),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tone.ink),
      ),
    );
  }
}

/// The niyyah line (the friend's words) at the top of the join view and
/// every board.
class _NiyyahLine extends StatelessWidget {
  const _NiyyahLine();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.favorite_border_rounded,
          size: AppIconSizes.sm,
          color: tokens.textMuted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            AppLocalizations.of(context).leaderboardNiyyah,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: tokens.textMuted,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Joining and who sees the member
// ---------------------------------------------------------------------------

class _JoinView extends ConsumerWidget {
  const _JoinView({required this.gender, required this.status});

  final PrayerGender gender;
  final LeaderboardStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        120,
      ),
      children: [
        Text(
          l10n.leaderboardJoinTitle,
          style: text.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.leaderboardJoinBody,
          style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        const _NiyyahLine(),
        const SizedBox(height: AppSpacing.lg),
        _ModePicker(
          initial: LeaderboardMode.self,
          handle: status.handle,
          actionLabel: l10n.leaderboardJoin,
          onSave: (mode) =>
              ref.read(leaderboardActionsProvider).join(gender, mode),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => showLeaderboardRulesSheet(
              context,
              boardsFor(gender).first,
            ),
            icon: const Icon(Icons.info_outline_rounded),
            label: Text(l10n.leaderboardRulesTooltip),
          ),
        ),
      ],
    );
  }
}

/// Who sees the member, and leaving the boards: a page of its own (the
/// nickname field needs the keyboard's room).
Future<void> _showModeSheet(BuildContext context, LeaderboardStatus status) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _ModeSheet(status: status),
    ),
  );
}

class _ModeSheet extends ConsumerWidget {
  const _ModeSheet({required this.status});

  final LeaderboardStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        title: Text(l10n.leaderboardModeTitle),
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          120,
        ),
        children: [
          _ModePicker(
            initial: status.mode,
            handle: status.handle,
            actionLabel: l10n.leaderboardSave,
            onSave: (mode) async {
              await ref.read(leaderboardActionsProvider).setMode(mode);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          Divider(color: tokens.borderColor),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const ValueKey('leaderboard-leave'),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  backgroundColor: tokens.cardBackground,
                  title: Text(l10n.leaderboardLeave),
                  content: Text(l10n.leaderboardLeaveBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      child: Text(l10n.leaderboardCancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      child: Text(l10n.leaderboardLeave),
                    ),
                  ],
                ),
              );
              if (yes != true || !context.mounted) return;
              try {
                await ref.read(leaderboardActionsProvider).leave();
              } on LeaderboardException {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.leaderboardError)));
                }
                return;
              }
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.logout_rounded),
            label: Text(l10n.leaderboardLeave),
          ),
        ],
      ),
    );
  }
}

/// "Only me" / "without a name" / "with my nickname", and the nickname
/// itself when there is none yet (the challenge's name: one per account).
class _ModePicker extends ConsumerStatefulWidget {
  const _ModePicker({
    required this.initial,
    required this.handle,
    required this.actionLabel,
    required this.onSave,
  });

  final LeaderboardMode initial;
  final String? handle;
  final String actionLabel;
  final Future<void> Function(LeaderboardMode mode) onSave;

  @override
  ConsumerState<_ModePicker> createState() => _ModePickerState();
}

class _ModePickerState extends ConsumerState<_ModePicker> {
  late LeaderboardMode _mode = widget.initial;
  final _name = TextEditingController();
  String? _handle;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _handle = widget.handle;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _handleProblem(AppLocalizations l10n, ChallengeHandleProblem p) =>
      switch (p) {
        ChallengeHandleProblem.empty => l10n.challengeHandleEmpty,
        ChallengeHandleProblem.invalid => l10n.challengeHandleInvalid,
        ChallengeHandleProblem.taken => l10n.challengeHandleTaken,
        ChallengeHandleProblem.offline => l10n.challengeHandleOffline,
      };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == LeaderboardMode.handle && _handle == null) {
        final problem = await ref
            .read(challengeServerProvider)
            .claim(_name.text);
        if (problem != null) {
          setState(() => _error = _handleProblem(l10n, problem));
          return;
        }
        _handle = normalizeChallengeHandle(_name.text);
      }
      await widget.onSave(_mode);
    } on LeaderboardException {
      if (mounted) setState(() => _error = l10n.leaderboardError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    Widget option(LeaderboardMode mode, String title, String body) {
      final selected = _mode == mode;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Material(
          color: selected ? tokens.tones.progress.tint : tokens.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            key: ValueKey('leaderboard-mode-${mode.value}'),
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => setState(() => _mode = mode),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? tokens.primaryAccent : tokens.borderColor,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected
                        ? tokens.primaryAccent
                        : tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: text.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.leaderboardModeTitle,
          style: text.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        option(
          LeaderboardMode.self,
          l10n.leaderboardModeSelf,
          l10n.leaderboardModeSelfBody,
        ),
        option(
          LeaderboardMode.anon,
          l10n.leaderboardModeAnon,
          l10n.leaderboardModeAnonBody,
        ),
        option(
          LeaderboardMode.handle,
          l10n.leaderboardModeHandle,
          _handle == null
              ? l10n.leaderboardModeHandleNone
              : l10n.leaderboardModeHandleBody(_handle!),
        ),
        if (_mode == LeaderboardMode.handle && _handle == null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: TextField(
              key: const ValueKey('leaderboard-handle-field'),
              controller: _name,
              maxLength: challengeHandleMaxLength,
              decoration: InputDecoration(labelText: l10n.leaderboardHandleHint),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              _error!,
              style: text.bodyMedium?.copyWith(color: tokens.dangerColor),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton(
          key: const ValueKey('leaderboard-mode-save'),
          onPressed: _busy ? null : _save,
          child: _busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.textInverse,
                  ),
                )
              : Text(widget.actionLabel),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A board
// ---------------------------------------------------------------------------

class _BoardView extends ConsumerStatefulWidget {
  const _BoardView({required this.board});

  final LeaderboardBoard board;

  @override
  ConsumerState<_BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends ConsumerState<_BoardView>
    with AutomaticKeepAliveClientMixin {
  LeaderboardPeriod _period = LeaderboardPeriod.week;
  int _page = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final board = widget.board;
    final rows = ref.watch(
      leaderboardPageProvider((board: board, period: _period, page: _page)),
    );
    final summary = ref.watch(
      leaderboardSummaryProvider((board: board, period: _period)),
    );
    final people = summary.value?.people ?? 0;
    final pages = people == 0 ? 1 : (people / leaderboardPageSize).ceil();
    final me = summary.value?.me;
    final meOnPage = rows.value?.any((r) => r.isMe) ?? false;

    return RefreshIndicator(
      color: tokens.primaryAccent,
      onRefresh: () async {
        ref.read(leaderboardActionsProvider).refresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          120,
        ),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final period in LeaderboardPeriod.values)
                ChoiceChip(
                  key: ValueKey('leaderboard-period-${period.name}'),
                  label: Text(leaderboardPeriodName(l10n, period)),
                  selected: _period == period,
                  selectedColor: tokens.tones.progress.tint,
                  backgroundColor: tokens.cardBackground,
                  side: BorderSide(
                    color: _period == period
                        ? tokens.primaryAccent
                        : tokens.borderColor,
                  ),
                  labelStyle: text.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() {
                    _period = period;
                    _page = 0;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (me != null && !meOnPage) ...[
            LeaderboardRowTile(row: me, board: board),
            const SizedBox(height: AppSpacing.md),
          ],
          ...rows.when(
            loading: () => [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: CircularProgressIndicator(
                    color: tokens.primaryAccent,
                  ),
                ),
              ),
            ],
            error: (_, _) => [
              _Prompt(
                text: l10n.leaderboardError,
                action: l10n.leaderboardRetry,
                onPressed: () => ref.read(leaderboardActionsProvider).refresh(),
              ),
            ],
            data: (list) => list.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        l10n.leaderboardEmpty,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ]
                : [
                    for (final row in list) ...[
                      LeaderboardRowTile(row: row, board: board),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
          ),
          if (pages > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  key: const ValueKey('leaderboard-page-previous'),
                  tooltip: l10n.leaderboardPrevious,
                  onPressed: _page > 0
                      ? () => setState(() => _page--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Flexible(
                  child: Text(
                    leaderboardDigits(
                      l10n,
                      l10n.leaderboardPageNumber('${_page + 1}'),
                    ),
                    style: text.labelLarge?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('leaderboard-page-next'),
                  tooltip: l10n.leaderboardNext,
                  onPressed: _page + 1 < pages
                      ? () => setState(() => _page++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          const _NiyyahLine(),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.leaderboardUpdating,
            style: text.bodySmall?.copyWith(color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// My progress
// ---------------------------------------------------------------------------

class _ProgressView extends ConsumerWidget {
  const _ProgressView({required this.status});

  final LeaderboardStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final weeks = ref.watch(leaderboardMyWeeksProvider);
    String n(Object value) => leaderboardDigits(l10n, '$value');

    Widget card(List<Widget> children) => Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    final nextBadge = PointsRules.nextBadgeAfter(status.bestStreak);
    final streak = card([
      Row(
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            color: tokens.secondaryAccent,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              leaderboardDigits(
                l10n,
                l10n.leaderboardStreakNow('${status.currentStreak}'),
              ),
              style: text.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        leaderboardDigits(l10n, l10n.leaderboardBestStreak('${status.bestStreak}')),
        style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
      ),
      if (status.badge > 0) ...[
        const SizedBox(height: AppSpacing.xs),
        LeaderboardBadge(days: status.badge),
      ],
      if (nextBadge != null) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          leaderboardDigits(l10n, l10n.leaderboardNextBadge('$nextBadge')),
          style: text.bodySmall?.copyWith(color: tokens.textMuted),
        ),
      ],
    ]);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        120,
      ),
      children: [
        ...weeks.when(
          loading: () => [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: CircularProgressIndicator(color: tokens.primaryAccent),
              ),
            ),
          ],
          error: (_, _) => [
            _Prompt(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.read(leaderboardActionsProvider).refresh(),
            ),
          ],
          data: (data) {
            int sum(List<LeaderboardDay> days) =>
                days.fold(0, (total, d) => total + d.points);
            final thisWeek = sum(data.thisWeek);
            final lastWeek = sum(data.lastWeek);
            final diff = thisWeek - lastWeek;
            final perfect = data.thisWeek.where((d) => d.perfect).length;
            final locale = l10n.localeName;
            return [
              card([
                Row(
                  children: [
                    Expanded(
                      child: _Figure(
                        label: l10n.leaderboardThisWeek,
                        value: leaderboardDigits(
                          l10n,
                          l10n.leaderboardPointsValue('$thisWeek'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _Figure(
                        label: l10n.leaderboardLastWeek,
                        value: leaderboardDigits(
                          l10n,
                          l10n.leaderboardPointsValue('$lastWeek'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  leaderboardDigits(
                    l10n,
                    diff > 0
                        ? l10n.leaderboardMore('$diff')
                        : diff < 0
                        ? l10n.leaderboardLess('${-diff}')
                        : l10n.leaderboardSame,
                  ),
                  style: text.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  leaderboardDigits(
                    l10n,
                    l10n.leaderboardPerfectDays('$perfect'),
                  ),
                  style: text.bodySmall?.copyWith(color: tokens.textMuted),
                ),
              ]),
              streak,
              Text(
                l10n.leaderboardDaysTitle,
                style: text.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final day in data.thisWeek.reversed)
                card([
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          leaderboardDigits(
                            l10n,
                            intl.DateFormat('EEEE, d MMM', locale).format(
                              day.day,
                            ),
                          ),
                          style: text.titleSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        day.eligible
                            ? leaderboardDigits(
                                l10n,
                                '${day.points}/${day.maxPoints}',
                              )
                            : l10n.leaderboardDayNotCounted,
                        style: text.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  if (day.eligible) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final part in const [
                          'fard',
                          'sunnah',
                          'amal',
                          'dhikr',
                          'quran',
                          'target',
                        ])
                          _PartChip(
                            label: _partName(l10n, part),
                            value: n(day.parts[part] ?? 0),
                          ),
                      ],
                    ),
                  ],
                ]),
            ];
          },
        ),
        if (!weeks.hasValue) streak,
        const _NiyyahLine(),
      ],
    );
  }
}

String _partName(AppLocalizations l10n, String part) => switch (part) {
  'fard' => l10n.leaderboardPartFard,
  'sunnah' => l10n.leaderboardPartSunnah,
  'amal' => l10n.leaderboardPartAmal,
  'dhikr' => l10n.leaderboardPartDhikr,
  'quran' => l10n.leaderboardPartQuran,
  _ => l10n.leaderboardPartTarget,
};

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: tokens.textMuted)),
        Text(
          value,
          style: text.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _PartChip extends StatelessWidget {
  const _PartChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tone.tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        '$label $value',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: tone.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
