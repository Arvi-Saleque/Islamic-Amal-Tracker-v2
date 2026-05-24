import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audioplayers/audioplayers.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/reminder_notification_service.dart';
import 'providers/reminders_providers.dart';
import 'widgets/reminder_schedule_helpers.dart';

class ActiveAlarmOverlayWatcher extends ConsumerWidget {
  const ActiveAlarmOverlayWatcher({required this.accentColor, super.key});

  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<String?>(
      valueListenable: ReminderNotificationService.activeAlarmRuleIdNotifier,
      builder: (context, activeRuleId, _) {
        if (activeRuleId == null) {
          return const SizedBox.shrink();
        }

        return Positioned.fill(
          child: AlarmRingScreen(
            ruleId: activeRuleId,
            accentColor: accentColor,
          ),
        );
      },
    );
  }
}

class AlarmRingScreen extends ConsumerStatefulWidget {
  const AlarmRingScreen({
    required this.ruleId,
    required this.accentColor,
    super.key,
  });

  final String ruleId;
  final Color accentColor;

  @override
  ConsumerState<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends ConsumerState<AlarmRingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  Timer? _vibrationTimer;
  late String _currentTimeStr;
  late Timer _clockTimer;
  late AudioPlayer _audioPlayer;
  ProviderSubscription<AsyncValue<List<ReminderRule>>>? _rulesSubscription;
  bool _alarmEffectsStarted = false;

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Real-time clock update
    _currentTimeStr = _formatTime(DateTime.now());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final formatted = _formatTime(DateTime.now());
      if (formatted != _currentTimeStr) {
        setState(() {
          _currentTimeStr = formatted;
        });
      }
    });

    _rulesSubscription = ref.listenManual<AsyncValue<List<ReminderRule>>>(
      allRemindersProvider,
      (_, next) => _handleRulesChanged(next),
      fireImmediately: true,
    );
  }

  void _handleRulesChanged(AsyncValue<List<ReminderRule>> rulesAsync) {
    final rules = rulesAsync.asData?.value ?? const <ReminderRule>[];
    var baseRuleId = widget.ruleId;
    if (widget.ruleId.contains('_')) {
      final parts = widget.ruleId.split('_');
      final lastPart = parts.last;
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(lastPart)) {
        baseRuleId = parts.sublist(0, parts.length - 1).join('_');
      }
    }

    ReminderRule? rule;
    for (final r in rules) {
      if (r.id == baseRuleId) {
        rule = r;
        break;
      }
    }

    if (rule?.deliveryMode == DeliveryMode.strongAlarm.value) {
      _startAlarmEffects();
    }
  }

  void _startAlarmEffects() {
    if (_alarmEffectsStarted) return;
    _alarmEffectsStarted = true;

    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      HapticFeedback.vibrate();
    });
    HapticFeedback.vibrate();
    unawaited(_playAlarm());
  }

  Future<void> _playAlarm() async {
    try {
      final isNativeRunning =
          await const MethodChannel(
            'iam/native_alarm',
          ).invokeMethod<bool>('isNativeAlarmRunning') ??
          false;
      if (isNativeRunning) {
        debugPrint(
          'Native alarm is already running, skipping fallback audio player.',
        );
        return;
      }
      debugPrint('Native alarm not active, playing fallback audio player.');
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('sounds/alarm.wav'));
    } catch (e, stack) {
      debugPrint('Error playing fallback alarm: $e\n$stack');
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _stopAlarmEffects() async {
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      await _audioPlayer.stop();
    } catch (e, stack) {
      debugPrint('Error stopping alarm audio: $e\n$stack');
    }
  }

  @override
  void dispose() {
    _rulesSubscription?.close();
    _pulseController.dispose();
    _vibrationTimer?.cancel();
    _clockTimer.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _dismiss(ReminderRule? rule) async {
    await _stopAlarmEffects();
    if (rule != null) {
      final service = ref.read(reminderNotificationServiceProvider);
      await service.dismissReminder(rule);
    }
    ReminderNotificationService.activeAlarmRuleIdNotifier.value = null;
  }

  Future<void> _snooze(ReminderRule? rule) async {
    await _stopAlarmEffects();
    if (rule != null) {
      final service = ref.read(reminderNotificationServiceProvider);
      await service.snoozeReminder(rule);
    }
    ReminderNotificationService.activeAlarmRuleIdNotifier.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final rulesAsync = ref.watch(allRemindersProvider);
    final rules = rulesAsync.value ?? [];

    var baseRuleId = widget.ruleId;
    if (widget.ruleId.contains('_')) {
      final parts = widget.ruleId.split('_');
      final lastPart = parts.last;
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(lastPart)) {
        baseRuleId = parts.sublist(0, parts.length - 1).join('_');
      }
    }

    ReminderRule? rule;
    for (final r in rules) {
      if (r.id == baseRuleId) {
        rule = r;
        break;
      }
    }

    final displayTitle = rule != null
        ? getLocalizedReminderTitle(context, rule.titleKey, rule.title)
        : l10n.reminder;
    final displayNote = rule != null
        ? (getLocalizedReminderNote(context, rule.descriptionKey, rule.note) ??
              '')
        : '';

    final scheduledTimeStr = rule != null
        ? formatReminderFullScheduleSummary(context, rule)
        : '';

    final primaryColor = widget.accentColor;
    final dangerColor = tokens.dangerColor;

    return Material(
      color: Colors.black.withValues(alpha: 0.8),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.xxl,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top digital clock section
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _currentTimeStr,
                      style: const TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -1.0,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (scheduledTimeStr.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.nextAtTime(scheduledTimeStr),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),

                // Center Alarm Pulsing graphics & reminder details
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final progress = _pulseController.value;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Ripple 2
                            Transform.scale(
                              scale: 1.0 + (progress * 0.8),
                              child: Opacity(
                                opacity: (1.0 - progress) * 0.15,
                                child: Container(
                                  width: 130,
                                  height: 130,
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            // Ripple 1
                            Transform.scale(
                              scale: 1.0 + (progress * 0.4),
                              child: Opacity(
                                opacity: (1.0 - progress) * 0.3,
                                child: Container(
                                  width: 130,
                                  height: 130,
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            // Centered Glowing Badge
                            Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                color: tokens.elevatedCardBackground,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.5),
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withValues(alpha: 0.3),
                                    blurRadius: 30,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.alarm_rounded,
                                size: 56,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Localized Reminder Title
                    Text(
                      displayTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Localized Reminder Note (if any)
                    if (displayNote.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Text(
                          displayNote,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),

                // Bottom Snooze / Dismiss buttons
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Large Snooze Button
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        color: tokens.elevatedCardBackground,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: tokens.borderColor.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _snooze(rule),
                          borderRadius: BorderRadius.circular(20),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.snooze_rounded, color: primaryColor),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  rule?.snoozePolicy == 'ten_minutes'
                                      ? l10n.snoozeTenMins
                                      : l10n.snoozeFiveMins,
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Large Dismiss Button
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            dangerColor,
                            dangerColor.withValues(alpha: 0.85),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: dangerColor.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _dismiss(rule),
                          borderRadius: BorderRadius.circular(20),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.alarm_off_rounded,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  l10n.dismissAlarm,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
