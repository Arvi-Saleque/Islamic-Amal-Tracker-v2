import 'dart:async';

import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_error_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_number_formatter.dart';

/// How long Supabase makes one user wait between two emails. It matches
/// "Minimum interval per user" in the Supabase Auth rate limits.
const authEmailResendCooldown = Duration(seconds: 60);

/// Whole seconds left before another email can go out, or 0 when it can go
/// now. [sentAt] null means no email went out yet.
int resendSecondsLeft({
  required DateTime? sentAt,
  required DateTime now,
  Duration cooldown = authEmailResendCooldown,
}) {
  if (sentAt == null) return 0;
  final left = cooldown - now.difference(sentAt);
  if (left <= Duration.zero) return 0;
  return (left.inMilliseconds / 1000).ceil();
}

/// A "Resend email" button that waits out the per-user email interval.
///
/// While the wait runs it shows the seconds left instead, so people do not
/// tap and get a rate-limit error. After a resend it shows a short note.
class ResendEmailButton extends StatefulWidget {
  const ResendEmailButton({
    super.key,
    required this.onResend,
    required this.errorText,
    this.justSent = false,
    this.now = DateTime.now,
  });

  /// Sends the email again. Returns null on success.
  final Future<AuthErrorResult?> Function() onResend;

  /// Turns an error key from [onResend] into text for the user.
  final String Function(String key) errorText;

  /// True when an email went out just before this button appeared, so the
  /// wait starts at once.
  final bool justSent;

  /// The clock; tests pass their own.
  final DateTime Function() now;

  @override
  State<ResendEmailButton> createState() => _ResendEmailButtonState();
}

class _ResendEmailButtonState extends State<ResendEmailButton> {
  DateTime? _sentAt;
  Timer? _ticker;
  bool _sending = false;
  bool _sentAgain = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.justSent) _startWait();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _secondsLeft => resendSecondsLeft(sentAt: _sentAt, now: widget.now());

  void _startWait() {
    _sentAt = widget.now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsLeft == 0) timer.cancel();
      setState(() {});
    });
  }

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _error = null;
      _sentAgain = false;
    });
    final result = await widget.onResend();
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (result == null) {
        _sentAgain = true;
        _startWait();
      } else {
        _error = result.key;
        // Supabase refused because the wait is not over; wait again.
        if (result.reason == AuthFailureReason.tooManyRequests) _startWait();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final secondsLeft = _secondsLeft;
    final waiting = secondsLeft > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: (waiting || _sending) ? null : _resend,
          style: TextButton.styleFrom(
            foregroundColor: tokens.primaryAccent,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          icon: _sending
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.primaryAccent,
                  ),
                )
              : Icon(
                  waiting ? Icons.timer_outlined : Icons.refresh_rounded,
                  size: 18,
                ),
          label: Text(
            waiting
                ? l10n.authResendIn(
                    AppNumberFormatter.localizeDigits('$secondsLeft', locale),
                  )
                : l10n.authResendEmail,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (_sentAgain)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              l10n.authResendSent,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              widget.errorText(_error!),
              style: textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
