import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_reliability_service.dart';

class ReminderTestTimingCard extends ConsumerStatefulWidget {
  const ReminderTestTimingCard({super.key});

  @override
  ConsumerState<ReminderTestTimingCard> createState() =>
      _ReminderTestTimingCardState();
}

class _ReminderTestTimingCardState
    extends ConsumerState<ReminderTestTimingCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant ReminderTestTimingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_timer?.isActive == true) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final status = ref
          .read(reminderReliabilityStatusProvider)
          .whenOrNull(data: (d) => d);
      if (status?.timingDiagnostic?.isWaiting == true) {
        ref
            .read(reminderReliabilityStatusProvider.notifier)
            .pollTimingDiagnostic();
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reminderReliabilityStatusProvider, (previous, next) {
      final prevDiag = previous?.whenOrNull(data: (d) => d)?.timingDiagnostic;
      final nextDiag = next.whenOrNull(data: (d) => d)?.timingDiagnostic;
      if (nextDiag?.isWaiting == true &&
          prevDiag?.requestedAt != nextDiag?.requestedAt) {
        _startTimer();
      }
    });

    final statusAsync = ref.watch(reminderReliabilityStatusProvider);
    final status = statusAsync.whenOrNull(data: (d) => d);
    if (status == null || status.timingDiagnostic == null) {
      return const SizedBox.shrink();
    }

    final diagnostic = status.timingDiagnostic!;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final hasFailed = diagnostic.hasFailed;
    final hasFired = diagnostic.actualTriggerAt != null;

    final Color accentColor;
    final IconData icon;
    final String statusText;

    if (hasFired) {
      accentColor = tokens.successColor;
      icon = Icons.check_circle_outline_rounded;
      statusText = l10n.reminderReliabilityLastTestPassed;
    } else if (hasFailed) {
      accentColor = tokens.dangerColor;
      icon = Icons.error_outline_rounded;
      statusText = l10n.reminderReliabilityTestFailed;
    } else {
      accentColor = tokens.infoColor;
      icon = Icons.hourglass_empty_rounded;
      statusText = "Waiting...";
    }

    final String testName = switch (diagnostic.testType) {
      ReminderTestType.silent => l10n.testSilentReminder,
      ReminderTestType.gentle => l10n.testGentleReminder,
      ReminderTestType.strong => l10n.reminderReliabilityTestAlarm,
      _ => "Test",
    };

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: PremiumNoorCard(
        accent: accentColor,
        backgroundIcon: icon,
        showAccentRail: true,
        compact: true,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    "QA Timing Diagnostic",
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  statusText,
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _TimingRow(label: "Test Type", value: testName, tokens: tokens),
            _TimingRow(
              label: "Requested At",
              value: _formatTime(diagnostic.requestedAt),
              tokens: tokens,
            ),
            if (diagnostic.notificationScheduled != null)
              _TimingRow(
                label: "Flutter Schedule",
                value: diagnostic.notificationScheduled! ? "Success" : "Failed",
                tokens: tokens,
                valueColor: diagnostic.notificationScheduled!
                    ? tokens.successColor
                    : tokens.dangerColor,
              ),
            if (diagnostic.standardWakeScheduled != null)
              _TimingRow(
                label: "Native Wake",
                value: diagnostic.standardWakeScheduled! ? "Success" : "Failed",
                tokens: tokens,
                valueColor: diagnostic.standardWakeScheduled!
                    ? tokens.successColor
                    : tokens.dangerColor,
              ),
            _TimingRow(
              label: "Expected Trigger",
              value: _formatTime(diagnostic.expectedTriggerAt),
              tokens: tokens,
            ),
            if (hasFired) ...[
              _TimingRow(
                label: "Actual Trigger",
                value: _formatTime(diagnostic.actualTriggerAt!),
                tokens: tokens,
                valueColor: tokens.successColor,
              ),
              _TimingRow(
                label: "Drift",
                value: _formatDrift(diagnostic.drift!),
                tokens: tokens,
                valueColor: diagnostic.drift!.inSeconds.abs() > 5
                    ? tokens.warningColor
                    : tokens.textPrimary,
              ),
            ] else if (hasFailed) ...[
              _TimingRow(
                label: "Actual Trigger",
                value: "Failed / Not Triggered",
                tokens: tokens,
                valueColor: tokens.dangerColor,
              ),
              if (diagnostic.failureReason?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: _TimingRow(
                    label: "Failure Reason",
                    value: diagnostic.failureReason!,
                    tokens: tokens,
                    valueColor: tokens.dangerColor,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final h = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    final p = time.hour >= 12 ? 'PM' : 'AM';
    return "$h:$m:$s $p";
  }

  String _formatDrift(Duration drift) {
    final secs = drift.inSeconds;
    if (secs == 0) return "Exact";
    if (secs > 0) return "+$secs seconds late";
    return "${secs.abs()} seconds early";
  }
}

class _TimingRow extends StatelessWidget {
  const _TimingRow({
    required this.label,
    required this.value,
    required this.tokens,
    this.valueColor,
  });

  final String label;
  final String value;
  final AppThemeTokens tokens;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: tokens.textSecondary, fontSize: 12),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? tokens.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
