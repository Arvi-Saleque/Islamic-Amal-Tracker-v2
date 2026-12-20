import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../challenge/data/challenge_handle.dart';
import '../../challenge/data/challenge_server.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/presentation/widgets/prayer_gender_choices.dart';
import '../application/leaderboard_providers.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';
import 'points_breakdown_screen.dart';
import 'leaderboard_rules_sheet.dart';
import 'leaderboard_widgets.dart';
import 'nickname_dialog.dart';

/// Opens the full leaderboard.
Future<void> openLeaderboard(BuildContext context) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
}

/// The member's boards in detail (a brother: the brothers' board and
/// Rijalul Fajr; a sister: the sisters' board), each with an "i" at the top
/// right for its rules, and My progress. Every colour comes from the theme.
///
/// The first time it opens without a nickname or ভাই / বোন it asks for
/// them in turn (the owner, 2026-12-20): the nickname, then ভাই / বোন.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askWhatIsMissing());
  }

  /// Nickname first, then ভাই / বোন; each only when missing. Closing one
  /// leaves the page's own prompts in place.
  Future<void> _askWhatIsMissing() async {
    if (!mounted || !ref.read(leaderboardSignedInProvider)) return;
    final String? handle;
    try {
      handle = await ref.read(challengeServerProvider).myHandle();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    if (handle == null) {
      await showNicknameDialog(context, ref);
      if (!mounted) return;
    }
    if (ref.read(leaderboardGenderProvider) == null) {
      await askPrayerGender(context, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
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

    return _LeaderboardHome(status: value, gender: gender);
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
            onPressed: () =>
                showLeaderboardRulesSheet(context, boardsFor(gender).first),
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.leaderboardError)),
                  );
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
              decoration: InputDecoration(
                labelText: l10n.leaderboardHandleHint,
              ),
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
                  onPressed: _page > 0 ? () => setState(() => _page--) : null,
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
// The leaderboard's first page (the owner's design, 2026-12-20): the
// pseudonym, this week's place on each board and the Points Breakdown row.
// ---------------------------------------------------------------------------

/// Opens one board's full list (its own page with its rules).
Future<void> openLeaderboardBoard(
  BuildContext context,
  LeaderboardBoard board,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LeaderboardBoardScreen(board: board),
    ),
  );
}

/// One board, every member in pages, with the board's rules at the top
/// right.
class LeaderboardBoardScreen extends StatelessWidget {
  const LeaderboardBoardScreen({required this.board, super.key});

  final LeaderboardBoard board;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        title: Text(leaderboardBoardName(l10n, board)),
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            key: const ValueKey('leaderboard-board-rules-info'),
            tooltip: l10n.leaderboardRulesTooltip,
            icon: Icon(Icons.info_outline_rounded, color: tokens.textPrimary),
            onPressed: () => showLeaderboardRulesSheet(context, board),
          ),
        ],
      ),
      body: _BoardView(board: board),
    );
  }
}

class _LeaderboardHome extends ConsumerWidget {
  const _LeaderboardHome({required this.status, required this.gender});

  final LeaderboardStatus status;
  final PrayerGender gender;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final boards = boardsFor(status.gender ?? gender);
    final main = boards.first;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        title: Text(l10n.leaderboardTitle),
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            key: const ValueKey('leaderboard-rules-info'),
            tooltip: l10n.leaderboardRulesTooltip,
            icon: Icon(Icons.info_outline_rounded, color: tokens.textPrimary),
            onPressed: () => showLeaderboardRulesSheet(context, main),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: tokens.primaryAccent,
        onRefresh: () async {
          ref.read(leaderboardActionsProvider).refresh();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            if (status.genderLocked) ...[
              _Note(text: l10n.leaderboardGenderLocked),
              const SizedBox(height: AppSpacing.md),
            ],
            _PseudonymCard(status: status),
            const SizedBox(height: AppSpacing.xl),
            Semantics(
              header: true,
              child: Text(
                l10n.leaderboardThisWeekPlace,
                style: text.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _MainBoardCard(board: main),
            if (boards.contains(LeaderboardBoard.fajr)) ...[
              const SizedBox(height: AppSpacing.md),
              const _FajrBoardCard(),
            ],
            const SizedBox(height: AppSpacing.md),
            _BreakdownRow(status: status),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => showLeaderboardRulesSheet(context, main),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.favorite_border_rounded,
                        size: AppIconSizes.md,
                        color: tokens.textMuted,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          l10n.leaderboardNiyyahShort,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The name others see (or "only me"), with a pencil that opens who sees
/// the member and leaving the boards.
class _PseudonymCard extends StatelessWidget {
  const _PseudonymCard({required this.status});

  final LeaderboardStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final handle = status.handle?.trim();
    final name = switch (status.mode) {
      LeaderboardMode.handle when handle != null && handle.isNotEmpty => handle,
      LeaderboardMode.self => l10n.leaderboardPseudonymSelf,
      _ => leaderboardDigits(l10n, l10n.leaderboardMember(status.code ?? '')),
    };
    return ToneCard(
      onTap: () => _showModeSheet(context, status),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tone.solid,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_rounded,
                color: tone.onSolid,
                size: AppIconSizes.lg,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${l10n.leaderboardPseudonym}  ',
                      style: text.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    TextSpan(
                      text: name,
                      style: text.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              key: const ValueKey('leaderboard-settings'),
              tooltip: l10n.leaderboardSettings,
              icon: Icon(Icons.edit_outlined, color: tokens.textSecondary),
              onPressed: () => _showModeSheet(context, status),
            ),
          ],
        ),
      ),
    );
  }
}

/// A board's card: the badge, the name, the art, and under a line the
/// member's place on the left and [trailing] on the right.
class _BoardCard extends StatelessWidget {
  const _BoardCard({
    required this.cardKey,
    required this.icon,
    required this.title,
    required this.onTap,
    required this.placeText,
    required this.placeNote,
    required this.trailing,
    this.subtitle,
  });

  final Key cardKey;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final String placeText;
  final String placeNote;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final text = Theme.of(context).textTheme;
    return ToneCard(
      key: cardKey,
      onTap: onTap,
      child: Stack(
        children: [
          const LeaderboardCoverArt(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _SolidBadge(icon: icon, tone: tone),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: text.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: text.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: tokens.dividerColor),
                const SizedBox(height: AppSpacing.md),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              placeText,
                              style: text.headlineSmall?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              placeNote,
                              style: text.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: tokens.dividerColor,
                        ),
                      ),
                      Expanded(flex: 5, child: Center(child: trailing)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SolidBadge extends StatelessWidget {
  const _SolidBadge({required this.icon, required this.tone});

  final IconData icon;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: tone.solid,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: tone.onSolid, size: 28),
    );
  }
}

class _MainBoardCard extends ConsumerWidget {
  const _MainBoardCard({required this.board});

  final LeaderboardBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(
      leaderboardSummaryProvider((
        board: board,
        period: LeaderboardPeriod.week,
      )),
    );
    final me = summary.value?.me;
    final people = summary.value?.people ?? 0;
    return _BoardCard(
      cardKey: ValueKey('leaderboard-card-${board.value}'),
      icon: Icons.public_rounded,
      title: l10n.leaderboardGlobal,
      subtitle: leaderboardBoardName(l10n, board),
      onTap: () => openLeaderboardBoard(context, board),
      placeText: me == null
          ? '—'
          : leaderboardDigits(l10n, l10n.leaderboardPlace('${me.place}')),
      placeNote: me == null
          ? (summary.hasError ? l10n.leaderboardError : l10n.leaderboardNoPlace)
          : leaderboardDigits(l10n, l10n.leaderboardOfPeople('$people')),
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          me == null ? '—' : leaderboardScoreText(l10n, board, me.score),
          style: text.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Rijalul Fajr: the place and this week's seven days, one circle each
/// (filled: Fajr in jamaat from the first takbir).
class _FajrBoardCard extends ConsumerWidget {
  const _FajrBoardCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayDateProvider);
    final weekStart = leaderboardWeekStart(today);
    final summary = ref.watch(
      leaderboardSummaryProvider((
        board: LeaderboardBoard.fajr,
        period: LeaderboardPeriod.week,
      )),
    );
    final days = ref
        .watch(
          leaderboardDaysProvider((
            from: weekStart,
            to: DateTime(today.year, today.month, today.day),
          )),
        )
        .value;
    final done = <int>{
      for (final day in days ?? const <LeaderboardDay>[])
        if (day.fajrTakbir) day.day.difference(weekStart).inDays,
    };
    final me = summary.value?.me;
    return _BoardCard(
      cardKey: const ValueKey('leaderboard-card-fajr'),
      icon: Icons.wb_twilight_rounded,
      title: l10n.leaderboardBoardFajr,
      onTap: () => openLeaderboardBoard(context, LeaderboardBoard.fajr),
      placeText: me == null
          ? '—'
          : leaderboardDigits(l10n, l10n.leaderboardPlace('${me.place}')),
      placeNote: leaderboardDigits(
        l10n,
        l10n.leaderboardDaysOf('${done.length}', '7'),
      ),
      trailing: Semantics(
        label: leaderboardDigits(
          l10n,
          l10n.leaderboardDaysOf('${done.length}', '7'),
        ),
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                DayCircle(done: done.contains(i), size: 30),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "পয়েন্টের হিসাব": opens the Points Breakdown page.
class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.status});

  final LeaderboardStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return ToneCard(
      key: const ValueKey('leaderboard-breakdown-row'),
      onTap: () => openPointsBreakdown(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        child: Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: tokens.tones.progress.solid),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l10n.pointsBreakdownTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
          ],
        ),
      ),
    );
  }
}
