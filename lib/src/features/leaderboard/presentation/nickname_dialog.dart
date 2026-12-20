import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../challenge/data/challenge_handle.dart';
import '../../challenge/data/challenge_server.dart';
import '../../whats_new/whats_new.dart';
import '../application/leaderboard_providers.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';

/// Every account has one nickname (ছদ্মনাম), shown on the leaderboard and
/// the Amal Challenge instead of the email (the owner, 2026-12-20). It is
/// the challenge's name (`challenge_handles`, one per account, unique):
/// asked once after sign-in when the account has none, again the first
/// time the leaderboard opens, and changed from the profile page.

String nicknameProblemText(AppLocalizations l10n, ChallengeHandleProblem p) =>
    switch (p) {
      ChallengeHandleProblem.empty => l10n.challengeHandleEmpty,
      ChallengeHandleProblem.invalid => l10n.challengeHandleInvalid,
      ChallengeHandleProblem.taken => l10n.challengeHandleTaken,
      ChallengeHandleProblem.offline => l10n.challengeHandleOffline,
    };

/// Asks for the nickname ([current] filled in to change it). Returns the
/// saved name, or null when closed with "পরে" / "বাতিল".
Future<String?> showNicknameDialog(
  BuildContext context,
  WidgetRef ref, {
  String? current,
}) async {
  final saved = await showDialog<String>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (_) => _NicknameDialog(current: current),
  );
  if (saved != null) {
    await showMemberByNickname(ref);
    ref.invalidate(myNicknameProvider);
  }
  return saved;
}

/// Everyone on the leaderboard is shown by their nickname (the owner,
/// 2026-12-20: no "only me" or "without a name" choice). A member who
/// joined before that, or before having a nickname, is moved to it here.
/// Nothing happens for someone not on the boards yet.
Future<void> showMemberByNickname(WidgetRef ref) async {
  if (ref.read(leaderboardEnabledProvider)) {
    try {
      await ref
          .read(leaderboardRepositoryProvider)
          .setMode(LeaderboardMode.handle);
    } catch (_) {
      // Not joined yet, or offline: the next open tries again.
    }
  }
  ref.invalidate(leaderboardStatusProvider);
}

/// The account's nickname as the server has it (null: none yet). Errors
/// when the server cannot be reached.
final myNicknameProvider = FutureProvider.autoDispose<String?>((ref) {
  if (ref.watch(authNotifierProvider) is! AuthAuthenticated) {
    return Future.value();
  }
  return ref.watch(challengeServerProvider).myHandle();
});

class _NicknameDialog extends ConsumerStatefulWidget {
  const _NicknameDialog({this.current});

  final String? current;

  @override
  ConsumerState<_NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends ConsumerState<_NicknameDialog> {
  late final _name = TextEditingController(text: widget.current ?? '');
  String? _error;
  bool _busy = false;

  bool get _editing => widget.current != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = normalizeChallengeHandle(_name.text);
    if (_editing && name == widget.current) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final problem = await ref.read(challengeServerProvider).claim(name);
    if (!mounted) return;
    if (problem != null) {
      setState(() {
        _busy = false;
        _error = nicknameProblemText(l10n, problem);
      });
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      key: const ValueKey('nickname-dialog'),
      backgroundColor: tokens.elevatedCardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      title: Text(
        _editing ? l10n.nicknameEditTitle : l10n.nicknameAskTitle,
        style: text.titleLarge?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.nicknameAskBody,
              style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('nickname-field'),
              controller: _name,
              autofocus: true,
              enabled: !_busy,
              maxLength: challengeHandleMaxLength,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _busy ? null : _save(),
              decoration: InputDecoration(
                labelText: l10n.leaderboardPseudonym,
                helperText: l10n.challengeHandleHelper,
                helperMaxLines: 3,
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('nickname-later'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(_editing ? l10n.leaderboardCancel : l10n.nicknameLater),
        ),
        FilledButton(
          key: const ValueKey('nickname-save'),
          onPressed: _busy ? null : _save,
          child: _busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                )
              : Text(l10n.leaderboardSave),
        ),
      ],
    );
  }
}

/// Asks a signed-in account with no nickname for one, once per app run and
/// account: on the main screens after start-up, and after any sign-in
/// (email, Google, a new account). Skipped when the server cannot be
/// reached (asked again next time) or the leaderboard is turned off.
class NicknamePromptListener extends ConsumerStatefulWidget {
  const NicknamePromptListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NicknamePromptListener> createState() =>
      _NicknamePromptListenerState();
}

class _NicknamePromptListenerState
    extends ConsumerState<NicknamePromptListener> {
  /// The accounts already checked in this app run.
  static final _checked = <String>{};

  /// Lets the screen settle (sign-in pages close, start-up sheets) first.
  static const _settle = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => Future.delayed(_settle, _check),
    );
  }

  Future<void> _check() async {
    if (!mounted || !ref.read(leaderboardEnabledProvider)) return;
    final auth = ref.read(authNotifierProvider);
    if (auth is! AuthAuthenticated) return;
    final id = auth.user.id;
    if (_checked.contains(id)) return;
    final String? handle;
    try {
      handle = await ref.read(challengeServerProvider).myHandle();
    } catch (_) {
      return;
    }
    if (!mounted || _checked.contains(id)) return;
    _checked.add(id);
    final still = ref.read(authNotifierProvider);
    if (handle != null || still is! AuthAuthenticated || still.user.id != id) {
      return;
    }
    // After the "what's new" popup, never on top of it.
    await WhatsNewGate.idle();
    if (!mounted) return;
    final now = ref.read(authNotifierProvider);
    if (now is! AuthAuthenticated || now.user.id != id) return;
    await showNicknameDialog(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated && previous is! AuthAuthenticated) {
        Future.delayed(_settle, _check);
      }
    });
    return widget.child;
  }
}
