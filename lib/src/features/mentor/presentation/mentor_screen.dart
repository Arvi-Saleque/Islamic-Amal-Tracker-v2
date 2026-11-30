import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../focus/presentation/focus_text.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import '../data/mentor_repository.dart';
import '../domain/mentor.dart';
import 'mentor_assignments.dart';
import 'mentor_dashboard_screen.dart';
import 'mentor_providers.dart';
import 'mentor_unlock.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

String mentorScopeLabel(AppLocalizations l10n, MentorScope scope) =>
    switch (scope) {
      MentorScope.routine => l10n.mentorScopeRoutine,
      MentorScope.time => l10n.mentorScopeTime,
      MentorScope.waste => l10n.mentorScopeWaste,
      MentorScope.locks => l10n.mentorScopeLocks,
      MentorScope.ibadah => l10n.mentorScopeIbadah,
    };

String mentorErrorText(AppLocalizations l10n, Object error) =>
    switch (error is MentorException ? error.reason : MentorFailure.failed) {
      MentorFailure.notSignedIn => l10n.mentorNeedSignIn,
      MentorFailure.noInternet => l10n.mentorNoInternet,
      MentorFailure.codeNotFound => l10n.mentorCodeNotFound,
      MentorFailure.ownCode => l10n.mentorOwnCode,
      MentorFailure.failed => l10n.mentorFailed,
    };

/// Mentor mode (phase 6a): "My mentors" (share my own progress) and "I am
/// a mentor" (my code, requests, students).
class MentorScreen extends ConsumerStatefulWidget {
  const MentorScreen({super.key});

  @override
  ConsumerState<MentorScreen> createState() => _MentorScreenState();
}

class _MentorScreenState extends ConsumerState<MentorScreen> {
  final _code = TextEditingController();
  Set<MentorScope> _newScopes = {...mentorDefaultScopes};
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      ref.invalidate(mentorLinksProvider);
      if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mentorErrorText(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(MentorLink link) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showPremiumConfirmDialog(
      context: context,
      title: l10n.mentorRemoveTitle,
      content: link.role == MentorRole.student
          ? l10n.mentorRemoveStudentSide(link.otherLabel)
          : l10n.mentorRemoveMentorSide(link.otherLabel),
      cancelText: l10n.cancel,
      confirmText: l10n.mentorRemove,
    );
    if (ok != true) return;
    await _run(() => ref.read(mentorRepositoryProvider).remove(link.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final signedIn = ref.watch(mentorUserIdProvider) != null;
    final linksAsync = ref.watch(mentorLinksProvider);
    final links = linksAsync.value ?? const <MentorLink>[];
    final mentors = links.where((l) => l.role == MentorRole.student).toList();
    final students = links.where((l) => l.role == MentorRole.mentor).toList();

    return SettingsDetailScaffold(
      title: l10n.mentorTitle,
      subtitle: l10n.mentorSubtitle,
      icon: Icons.school_rounded,
      accent: accent,
      onRefresh: () async {
        refreshMentor(ref);
        ref.invalidate(mentorAssignmentsProvider);
        ref.invalidate(myMentorCodeProvider);
      },
      children: [
        PremiumInfoStrip(
          icon: Icons.verified_user_rounded,
          accent: accent,
          child: Text(l10n.mentorPrinciple, style: textTheme.bodySmall),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!signedIn)
          PremiumEmptyState(
            icon: Icons.login_rounded,
            title: l10n.mentorNeedSignIn,
            body: l10n.mentorNeedSignInBody,
          )
        else ...[
          if (linksAsync.hasError)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                mentorErrorText(l10n, linksAsync.error!),
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.warningColor,
                ),
              ),
            ),
          // --- My mentors (I share) ---
          PremiumSectionTitle(label: l10n.mentorMyMentors),
          const SizedBox(height: AppSpacing.sm),
          for (final link in mentors) ...[
            _StudentSideCard(
              link: link,
              busy: _busy,
              onScopes: (scopes) => _run(
                () => ref
                    .read(mentorRepositoryProvider)
                    .updateScopes(link.id, scopes),
              ),
              onRemove: () => _remove(link),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.mentorAddTitle,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                PremiumTextField(
                  controller: _code,
                  labelText: l10n.mentorCodeField,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.mentorWhatShared, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                _ScopeChips(
                  scopes: _newScopes,
                  enabled: !_busy,
                  onChanged: (s) => setState(() => _newScopes = s),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.mentorConsent,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final code = normalizeMentorCode(_code.text);
                          if (!isMentorCodeShape(code)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.mentorCodeShape)),
                            );
                            return;
                          }
                          _run(() async {
                            await ref
                                .read(mentorRepositoryProvider)
                                .requestLink(code, _newScopes);
                            _code.clear();
                          }, done: l10n.mentorRequestSent);
                        },
                  child: Text(l10n.mentorSendRequest),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // --- I am a mentor ---
          PremiumSectionTitle(label: l10n.mentorIAmMentor),
          const SizedBox(height: AppSpacing.sm),
          const _MyCodeCard(),
          const SizedBox(height: AppSpacing.sm),
          // Phase 6b: accepted students live on the dashboard.
          if (students.any((l) => l.isAccepted)) ...[
            const MentorDashboardCard(),
            const SizedBox(height: AppSpacing.sm),
          ],
          for (final link in students.where((l) => !l.isAccepted)) ...[
            _MentorSideCard(
              link: link,
              busy: _busy,
              onRespond: (accept) => _run(
                () => ref
                    .read(mentorRepositoryProvider)
                    .respond(link.id, accept: accept),
              ),
              onRemove: () => _remove(link),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (students.isEmpty)
            Text(
              l10n.mentorNoStudents,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
        ],
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _ScopeChips extends StatelessWidget {
  const _ScopeChips({
    required this.scopes,
    required this.enabled,
    required this.onChanged,
  });

  final Set<MentorScope> scopes;
  final bool enabled;
  final ValueChanged<Set<MentorScope>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final scope in MentorScope.values)
          PremiumSelectablePill(
            label: mentorScopeLabel(l10n, scope),
            selected: scopes.contains(scope),
            accent: tokens.primaryAccent,
            dense: true,
            enabled: enabled,
            onTap: () => onChanged(
              scopes.contains(scope)
                  ? ({...scopes}..remove(scope))
                  : {...scopes, scope},
            ),
          ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.accepted});

  final bool accepted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final color = accepted ? tokens.successColor : tokens.warningColor;
    return Text(
      accepted ? l10n.mentorStatusAccepted : l10n.mentorStatusPending,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// A mentor I share with: what goes, and stop sharing.
class _StudentSideCard extends StatelessWidget {
  const _StudentSideCard({
    required this.link,
    required this.busy,
    required this.onScopes,
    required this.onRemove,
  });

  final MentorLink link;
  final bool busy;
  final ValueChanged<Set<MentorScope>> onScopes;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return PremiumCard(
      accent: link.isAccepted ? tokens.primaryAccent : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.person_rounded, color: tokens.primaryAccent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.otherLabel,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _StatusChip(accepted: link.isAccepted),
                  ],
                ),
              ),
              TextButton(
                onPressed: busy ? null : onRemove,
                child: Text(l10n.mentorStopSharing),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.mentorWhatShared, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          _ScopeChips(scopes: link.scopes, enabled: !busy, onChanged: onScopes),
          // Phase 6c-1: what the mentor sent, and comments.
          if (link.isAccepted) ...[
            const SizedBox(height: AppSpacing.sm),
            MentorLinkAssignments(linkId: link.id),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => showMentorCommentsSheet(context, link),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(l10n.mentorComments),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A student on my side: accept or decline a request, see their week,
/// end the link.
class _MentorSideCard extends ConsumerWidget {
  const _MentorSideCard({
    required this.link,
    required this.busy,
    required this.onRespond,
    required this.onRemove,
  });

  final MentorLink link;
  final bool busy;
  final ValueChanged<bool> onRespond;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final days = link.isAccepted
        ? ref.watch(mentorStudentDaysProvider(link.otherId))
        : null;
    final today = days?.value?.firstOrNull;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: link.isAccepted
          ? () => showAppBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              useRootNavigator: true,
              builder: (_) => MentorStudentWeekSheet(link: link),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.school_rounded, color: tokens.primaryAccent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.otherLabel,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (!link.isAccepted)
                      Text(
                        l10n.mentorWantsToShare,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      )
                    else
                      Text(
                        today == null
                            ? l10n.mentorNoSummaryYet
                            : mentorDayLine(l10n, today),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (link.isAccepted)
                IconButton(
                  tooltip: l10n.mentorRemove,
                  onPressed: busy ? null : onRemove,
                  icon: Icon(Icons.link_off_rounded, color: tokens.textMuted),
                ),
            ],
          ),
          if (!link.isAccepted) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${l10n.mentorWhatShared} ${[for (final s in link.scopes) mentorScopeLabel(l10n, s)].join(', ')}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : () => onRespond(false),
                    child: Text(l10n.mentorDecline),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : () => onRespond(true),
                    child: Text(l10n.mentorAccept),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One line for a student's day (only the shared parts).
String mentorDayLine(AppLocalizations l10n, MentorDaySummary d) {
  String n(int v) => focusDigits(l10n, v);
  return [
    if (d.routineScore != null) l10n.mentorLineRoutine(n(d.routineScore!)),
    if (d.studyMinutes != null) l10n.mentorLineStudy(n(d.studyMinutes!)),
    if (d.focusMinutes != null) l10n.mentorLineFocus(n(d.focusMinutes!)),
    if (d.wasteMinutes != null) l10n.mentorLineWaste(n(d.wasteMinutes!)),
    if (d.prayers != null) l10n.mentorLinePrayers(n(d.prayers!)),
    if (d.unlocks != null && d.unlocks! > 0)
      l10n.mentorLineUnlocks(n(d.unlocks!)),
  ].join(' · ');
}

class MentorStudentWeekSheet extends ConsumerWidget {
  const MentorStudentWeekSheet({required this.link, super.key});

  final MentorLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final days = ref.watch(mentorStudentDaysProvider(link.otherId));
    return PremiumBottomSheet(
      title: link.otherLabel,
      subtitle: l10n.mentorWeekSubtitle,
      children: [
        const SizedBox(height: AppSpacing.md),
        // Phase 6c-1: send something, comments, what was sent.
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumPillButton(
              label: l10n.mentorSendTitle,
              leadingIcon: Icons.send_rounded,
              accentColor: tokens.primaryAccent,
              onPressed: () => showSendAssignmentSheet(context, link),
            ),
            PremiumPillButton(
              label: l10n.mentorComments,
              leadingIcon: Icons.chat_bubble_outline_rounded,
              accentColor: tokens.primaryAccent,
              onPressed: () => showMentorCommentsSheet(context, link),
            ),
          ],
        ),
        MentorLinkAssignments(linkId: link.id),
        const SizedBox(height: AppSpacing.sm),
        // Phase 6c-2: the code that opens the student's hard locks.
        MentorUnlockCodeCard(link: link),
        const SizedBox(height: AppSpacing.md),
        ...switch (days) {
          AsyncData(:final value) when value.isEmpty => [
            Text(l10n.mentorNoSummaryYet, style: textTheme.bodyMedium),
          ],
          AsyncData(:final value) => [
            for (final d in value) ...[
              Text(
                MaterialLocalizations.of(context).formatMediumDate(d.day),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                mentorDayLine(l10n, d),
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
          AsyncError(:final error) => [
            Text(mentorErrorText(l10n, error), style: textTheme.bodyMedium),
          ],
          _ => [PremiumLoadingCard(accentColor: tokens.primaryAccent)],
        },
      ],
    );
  }
}

/// My mentor code: show, copy.
class _MyCodeCard extends ConsumerWidget {
  const _MyCodeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final code = ref.watch(myMentorCodeProvider);
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.mentorMyCode, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: switch (code) {
                  AsyncData(:final value) => SelectableText(
                    '${value.substring(0, 4)} ${value.substring(4)}',
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.primaryAccent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                  AsyncError(:final error) => Text(
                    mentorErrorText(l10n, error),
                    style: textTheme.bodySmall,
                  ),
                  _ => const LinearProgressIndicator(),
                },
              ),
              if (code.value != null)
                IconButton(
                  tooltip: l10n.mentorCopyCode,
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: code.value!));
                    messenger.showSnackBar(
                      SnackBar(content: Text(l10n.mentorCodeCopied)),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.mentorMyCodeHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// "You share with N mentors" on the Time tab (always visible while
/// sharing); opens the mentor page.
class MentorTimeCard extends ConsumerWidget {
  const MentorTimeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final links = ref.watch(mentorLinksProvider).value ?? const [];
    final mentors = links.where((l) => l.role == MentorRole.student).length;
    final students = links
        .where((l) => l.role == MentorRole.mentor && l.isAccepted)
        .length;
    final line = mentors > 0
        ? l10n.mentorCardSharing(focusDigits(l10n, mentors))
        : students > 0
        ? l10n.mentorCardStudents(focusDigits(l10n, students))
        : l10n.mentorCardOff;
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      accent: mentors > 0 ? tokens.primaryAccent : null,
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const MentorScreen())),
      child: Row(
        children: [
          Icon(Icons.school_rounded, color: tokens.primaryAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mentorTitle,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  line,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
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
