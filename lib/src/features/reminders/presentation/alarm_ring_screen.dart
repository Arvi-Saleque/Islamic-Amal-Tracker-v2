import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/native_strong_alarm_session.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audioplayers/audioplayers.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../data/reminder_message_text.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';

import '../data/reminder_notification_service.dart';
import '../data/reminder_reliability_service.dart';
import '../data/reminder_rule_id_utils.dart';
import 'providers/reminders_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';
import 'widgets/typing_mission_widget.dart';
import 'widgets/husna_mission_widget.dart';
import 'widgets/reminder_schedule_helpers.dart';
import '../data/models/active_strong_alarm_ui_state.dart';

class ActiveAlarmOverlayWatcher extends ConsumerWidget {
  const ActiveAlarmOverlayWatcher({required this.accentColor, super.key});

  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<ActiveStrongAlarmUiState?>(
      valueListenable:
          ReminderNotificationService.activeStrongAlarmUiStateNotifier,
      builder: (context, uiState, _) {
        if (uiState == null) {
          return const SizedBox.shrink();
        }

        return Positioned.fill(
          child: Navigator(
            key: ValueKey(uiState.trigger.occurrenceId),
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (context) => AlarmRingScreen(
                ruleId: uiState.trigger.ruleId,
                occurrenceId: uiState.trigger.occurrenceId,
                accentColor: accentColor,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AlarmRingScreen extends ConsumerStatefulWidget {
  const AlarmRingScreen({
    required this.ruleId,
    required this.occurrenceId,
    required this.accentColor,
    this.demoRule,
    super.key,
  });

  final String ruleId;
  final String occurrenceId;
  final Color accentColor;
  final ReminderRule? demoRule;

  @override
  ConsumerState<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends ConsumerState<AlarmRingScreen>
    with TickerProviderStateMixin {
  bool _allowPop = false;
  AnimationController? _pulseController;
  AnimationController? _countdownController;
  Timer? _vibrationTimer;
  String _currentTimeStr = '';
  Timer? _clockTimer;
  Timer? _syncTimer;
  AudioPlayer? _audioPlayer;
  ProviderSubscription<AsyncValue<List<ReminderRule>>>? _rulesSubscription;
  bool _alarmEffectsStarted = false;
  AppLifecycleListener? _lifecycleListener;
  late final ReminderNotificationService _reminderNotificationService;

  int _snoozeCount = 0;
  bool _showMission = false;
  bool _showWakeUpDua = false;
  int _missionProgress = 0;
  bool _isCompletingMission = false;

  bool _isBeginningMission = false;
  bool _isReportingActivity = false;

  void _startVisualCountdown(int deadlineMillis) {
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final remainingMillis = deadlineMillis - now;
    if (remainingMillis > 0) {
      final fraction = remainingMillis / 10000.0;
      _countdownController?.duration = const Duration(seconds: 10);
      _countdownController?.reverse(from: fraction.clamp(0.0, 1.0));
    } else {
      _countdownController!.value = 0.0;
      _countdownController?.stop();
    }
  }

  void _stopVisualCountdown() {
    if (mounted) _countdownController?.stop();
  }

  Future<NativeStrongAlarmSession?> _resolveExactActiveSession() async {
    NativeStrongAlarmSession? checkExact(NativeStrongAlarmSession? s) {
      if (s != null &&
          s.ruleId == widget.ruleId &&
          s.occurrenceId == widget.occurrenceId &&
          s.sessionToken.isNotEmpty) {
        return s;
      }
      return null;
    }

    var session = checkExact(
      ReminderNotificationService
          .activeStrongAlarmUiStateNotifier
          .value
          ?.missionSession,
    );
    if (session != null) return session;

    await ReminderNotificationService.checkActiveNativeAlarm();
    session = checkExact(
      ReminderNotificationService
          .activeStrongAlarmUiStateNotifier
          .value
          ?.missionSession,
    );
    if (session != null) return session;

    final nativeSession =
        await ReminderNotificationService.getActiveStrongAlarmSession();
    return checkExact(nativeSession);
  }

  Future<bool> _recordActivity({int? targetProgress, String? snapshot}) async {
    if (widget.demoRule != null) return true;

    final session = await _resolveExactActiveSession();

    if (session == null) {
      debugPrint(
        '_recordActivity failed: NO_LOCAL_SESSION or IDENTITY_MISMATCH',
      );
      return false;
    }

    final requestedProgress = targetProgress ?? _missionProgress;
    final res = await _reminderNotificationService
        .recordStrongAlarmMissionActivity(
          ruleId: session.ruleId,
          occurrenceId: session.occurrenceId,
          sessionToken: session.sessionToken,
          missionPhase: session.missionPhase,
          missionProgress: requestedProgress,
          missionSnapshot: snapshot ?? session.missionSnapshot,
        );

    if (res['success'] != true) {
      debugPrint(
        '_recordActivity failed: NATIVE_ACTIVITY_FAILED (result: ${res['result']})',
      );
      return false;
    }

    if (res['result'] != 'RECORDED' && res['result'] != 'SUCCESS') {
      debugPrint(
        '_recordActivity failed: MALFORMED_RESPONSE or UNEXPECTED_RESULT (result: ${res['result']})',
      );
      return false;
    }

    if (res['ruleId'] != widget.ruleId ||
        res['occurrenceId'] != widget.occurrenceId) {
      debugPrint('_recordActivity failed: IDENTITY_MISMATCH');
      return false;
    }

    if (res['sessionToken'] != session.sessionToken) {
      debugPrint('_recordActivity failed: TOKEN_MISMATCH');
      return false;
    }

    if (res['missionPhase'] != session.missionPhase) {
      debugPrint('_recordActivity failed: PHASE_MISMATCH');
      return false;
    }

    final state = res['state'];
    if (state == null) {
      debugPrint('_recordActivity failed: MALFORMED_RESPONSE (missing state)');
      return false;
    }

    final deadline = res['muteDeadlineAtMillis'] as int?;
    if (state == 'MISSION_MUTED' || state == 'DUA_MUTED') {
      if (deadline != null) {
        _startVisualCountdown(deadline);
      }
    } else if (state == 'MISSION_RINGING' || state == 'DUA_RINGING') {
      _stopVisualCountdown();
    }

    if (state != 'MISSION_MUTED' && state != 'DUA_MUTED') {
      debugPrint('_recordActivity failed: STATE_MISMATCH ($state)');
      return false;
    }

    final progress = res['missionProgress'];
    if (progress == null || progress != requestedProgress) {
      debugPrint('_recordActivity failed: PROGRESS_MISMATCH');
      return false;
    }

    _stopAlarmEffects();
    // Refresh the local session so subsequent actions use the updated state
    await ReminderNotificationService.checkActiveNativeAlarm();
    return true;
  }

  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _reminderNotificationService = ref.read(
      reminderNotificationServiceProvider,
    );
    _initializeAlarmScreen();
    ReminderNotificationService.activeStrongAlarmUiStateNotifier.addListener(
      _onUiStateChanged,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_currentTimeStr.isEmpty) {
      _currentTimeStr = _formatTime(DateTime.now());
    }
  }

  void _onUiStateChanged() {
    if (!mounted) return;
    final uiState =
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value;
    final session = uiState?.missionSession;
    if (session != null &&
        session.ruleId == widget.ruleId &&
        session.occurrenceId == widget.occurrenceId) {
      setState(() {
        if (_showMission && session.missionPhase == 'CHALLENGE') {
          _missionProgress = session.missionProgress;
        }
      });

      if (session.state == 'MISSION_MUTED' || session.state == 'DUA_MUTED') {
        if (session.muteDeadlineAtMillis != null) {
          _startVisualCountdown(session.muteDeadlineAtMillis!);
        }
      } else if (session.state == 'MISSION_RINGING' ||
          session.state == 'DUA_RINGING') {
        _stopVisualCountdown();
      }
    }
  }

  Future<void> _initializeAlarmScreen() async {
    _audioPlayer = AudioPlayer();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _countdownController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final formatted = _formatTime(DateTime.now());
      if (formatted != _currentTimeStr && mounted) {
        setState(() {
          _currentTimeStr = formatted;
        });
      }
    });

    _lifecycleListener = AppLifecycleListener(
      onResume: _onUiVisible,
      onInactive: _onUiHidden,
      onPause: _onUiHidden,
      onHide: _onUiHidden,
      onDetach: _onUiHidden,
    );

    _syncTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      _checkNativeStateSync();
    });

    await _loadSnoozeCount();
    await _restoreInitialMissionState();

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }

    if (widget.demoRule != null) {
      _startAlarmEffects();
    } else {
      _rulesSubscription = ref.listenManual<AsyncValue<List<ReminderRule>>>(
        allRemindersProvider,
        (_, next) {
          if (_isInitialized) {
            _handleRulesChanged(next);
          }
        },
        fireImmediately: true,
      );
    }
  }

  Future<void> _restoreInitialMissionState() async {
    if (widget.demoRule != null) return;
    final uiState =
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value;
    final session = uiState?.missionSession;

    bool effectsAllowed = true;

    if (session != null &&
        session.ruleId == widget.ruleId &&
        session.occurrenceId == widget.occurrenceId) {
      if (session.state == 'MISSION_MUTED' ||
          session.state == 'MISSION_RINGING') {
        if (session.missionPhase == 'CHALLENGE') {
          setState(() {
            _showMission = true;
            _missionProgress = session.missionProgress;
          });
          effectsAllowed = false;
        }
      } else if (session.state == 'DUA_MUTED' ||
          session.state == 'DUA_RINGING') {
        if (session.missionPhase == 'WAKE_UP_DUA') {
          setState(() {
            _showWakeUpDua = true;
          });
          effectsAllowed = false;
        }
      }

      if (session.state == 'MISSION_MUTED' || session.state == 'DUA_MUTED') {
        if (session.muteDeadlineAtMillis != null) {
          _startVisualCountdown(session.muteDeadlineAtMillis!);
        }
      } else if (session.state == 'MISSION_RINGING' ||
          session.state == 'DUA_RINGING') {
        _stopVisualCountdown();
      }
    }

    if (effectsAllowed) {
      _startAlarmEffects();
    }
  }

  Future<void> _loadSnoozeCount() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _snoozeCount =
          prefs.getInt('snooze_count_${baseReminderRuleId(widget.ruleId)}') ??
          0;
    });
  }

  Future<void> _checkNativeStateSync() async {
    final isActive = await _reminderNotificationService.isNativeAlarmActive();
    if (!isActive && mounted) {
      if (_showMission || _showWakeUpDua) {
        return; // Keep screen open during mission and dua
      }
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmSessionNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
    }
  }

  void _onUiVisible() {
    _checkNativeStateSync();
    if (_showMission || _showWakeUpDua) {
      final session = ReminderNotificationService
          .activeStrongAlarmUiStateNotifier
          .value
          ?.missionSession;
      if (session != null) {
        unawaited(
          _reminderNotificationService.strongAlarmMissionUiVisible(
            ruleId: session.ruleId,
            occurrenceId: session.occurrenceId,
            sessionToken: session.sessionToken,
            missionPhase: session.missionPhase,
          ),
        );
      }
    }
  }

  void _onUiHidden() {
    if (_showMission || _showWakeUpDua) {
      final session = ReminderNotificationService
          .activeStrongAlarmUiStateNotifier
          .value
          ?.missionSession;
      if (session != null) {
        unawaited(
          _reminderNotificationService.strongAlarmMissionUiHidden(
            ruleId: session.ruleId,
            occurrenceId: session.occurrenceId,
            sessionToken: session.sessionToken,
            missionPhase: session.missionPhase,
          ),
        );
      }
    }
  }

  void _handleRulesChanged(AsyncValue<List<ReminderRule>> rulesAsync) {
    final rules = rulesAsync.asData?.value ?? const <ReminderRule>[];
    final baseRuleId = baseReminderRuleId(widget.ruleId);

    ReminderRule? rule;
    for (final r in rules) {
      if (r.id == baseRuleId) {
        rule = r;
        break;
      }
    }

    if (rule?.deliveryMode == DeliveryMode.strongAlarm.value ||
        widget.ruleId == ReminderReliabilityService.testAlarmRuleId) {
      if (_showMission || _showWakeUpDua) {
        return; // Prevent alarm effects if already in a muted mission phase
      }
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
      // Determine tone
      String tone = 'default';
      if (widget.demoRule != null) {
        tone = widget.demoRule!.tone;
      } else {
        final rulesAsync = ref.read(allRemindersProvider);
        final rules = rulesAsync.value ?? [];
        final baseRuleId = baseReminderRuleId(widget.ruleId);
        for (final r in rules) {
          if (r.id == baseRuleId) {
            tone = r.tone;
            break;
          }
        }
      }

      final fileName = switch (tone) {
        'azan' => 'azan.wav',
        'beep' => 'beep.wav',
        _ => 'alarm.wav',
      };

      debugPrint(
        'Native alarm not active, playing fallback audio player: $fileName',
      );
      await _audioPlayer?.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer?.play(AssetSource('sounds/$fileName'));
    } catch (e, stack) {
      debugPrint('Error playing fallback alarm: $e\n$stack');
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return AppTimeFormatter.localizeDigits(
      '$hour:$minute $period',
      AppLocalizations.of(context).localeName,
    );
  }

  Future<void> _stopAlarmEffects() async {
    _alarmEffectsStarted = false;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      await _audioPlayer?.stop();
    } catch (e, stack) {
      debugPrint('Error stopping alarm audio: $e\n$stack');
    }
  }

  Future<void> _enterWakeUpDua(int targetProgress) async {
    if (widget.demoRule == null) {
      final session = await _resolveExactActiveSession();
      if (session != null) {
        final res = await _reminderNotificationService.enterStrongAlarmWakeDua(
          ruleId: session.ruleId,
          occurrenceId: session.occurrenceId,
          sessionToken: session.sessionToken,
          missionProgress: targetProgress,
        );
        if (res['success'] != true) {
          debugPrint("Failed to enter wake dua: ${res['result']}");
          return;
        }
      } else {
        debugPrint(
          "Failed to enter wake dua: NO_LOCAL_SESSION or IDENTITY_MISMATCH",
        );
        return;
      }
    }
    if (mounted) {
      setState(() {
        _showMission = false;
        _showWakeUpDua = true;
        _missionProgress = targetProgress;
      });
    }
  }

  @override
  void dispose() {
    ReminderNotificationService.activeStrongAlarmUiStateNotifier.removeListener(
      _onUiStateChanged,
    );
    _lifecycleListener?.dispose();
    _onUiHidden();
    _rulesSubscription?.close();
    _pulseController?.dispose();
    _vibrationTimer?.cancel();
    _clockTimer?.cancel();
    _syncTimer?.cancel();
    _countdownController?.dispose();
    _audioPlayer?.stop();
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _beginMission(ReminderRule? rule) async {
    if (_isBeginningMission) return;
    _isBeginningMission = true;
    try {
      if (widget.demoRule == null) {
        final service = _reminderNotificationService;

        // Always do a fresh native sync before attempting beginMission.
        // This resolves the race condition on first alarm ring where the Dart
        // notifier may not yet have the session loaded when the user taps.
        await ReminderNotificationService.checkActiveNativeAlarm();

        var uiState =
            ReminderNotificationService.activeStrongAlarmUiStateNotifier.value;
        var session = uiState?.missionSession;

        // If session is still null but the trigger matches this screen, try
        // fetching the session directly from native (bypasses the trigger check).
        if (session == null) {
          debugPrint(
            '_beginMission: session null after refresh, fetching session directly...',
          );
          final nativeSession =
              await ReminderNotificationService.getActiveStrongAlarmSession();
          if (nativeSession != null &&
              nativeSession.ruleId == widget.ruleId &&
              nativeSession.occurrenceId == widget.occurrenceId) {
            session = nativeSession;
          }
        }

        if (session != null &&
            session.ruleId == widget.ruleId &&
            session.occurrenceId == widget.occurrenceId) {
          debugPrint(
            '_beginMission: calling beginStrongAlarmMission for ${widget.ruleId}/${widget.occurrenceId}',
          );
          final result = await service.beginStrongAlarmMission(
            ruleId: session.ruleId,
            occurrenceId: session.occurrenceId,
            sessionToken: session.sessionToken,
          );
          if (result['success'] == true) {
            // Native session transitioned to MISSION_MUTED/CHALLENGE.
            // We MUST refresh our local session state immediately so that
            // subsequent _recordActivity calls use the correct expected phase.
            await ReminderNotificationService.checkActiveNativeAlarm();

            _stopAlarmEffects();
            if (mounted) {
              setState(() {
                _showMission = true;
              });
            }
          } else {
            debugPrint("Failed to begin mission: ${result['result']}");
          }
        } else {
          debugPrint(
            '_beginMission: no valid session found for ${widget.ruleId}/${widget.occurrenceId}. uiState=$uiState session=$session',
          );
        }
      } else {
        _stopAlarmEffects();
        if (mounted) {
          setState(() {
            _showMission = true;
          });
        }
      }
    } finally {
      _isBeginningMission = false;
    }
  }

  Future<void> _completeMissionAndDismiss(ReminderRule? rule) async {
    if (_isCompletingMission) return;
    _isCompletingMission = true;
    try {
      if (widget.demoRule != null) {
        _stopAlarmEffects();
        if (mounted) {
          setState(() {
            _allowPop = true;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pop();
          });
        }
        return;
      }

      final session = await _resolveExactActiveSession();
      if (session != null) {
        final service = _reminderNotificationService;
        final result = await service.completeStrongAlarmMissionAndDismiss(
          ruleId: session.ruleId,
          occurrenceId: session.occurrenceId,
          sessionToken: session.sessionToken,
        );
        if (result['success'] == true) {
          // Success: clean up UI and state
          _pulseController?.stop();
          _clockTimer?.cancel();
          _syncTimer?.cancel();

          _stopAlarmEffects();

          if (rule != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(
              'snooze_count_${baseReminderRuleId(widget.ruleId)}',
            );
          }

          ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
          ReminderNotificationService.activeStrongAlarmSessionNotifier.value =
              null;
          ReminderNotificationService.activeStrongAlarmTriggerNotifier.value =
              null;
          ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
              null;

          if (rule != null) {
            try {
              await service.scheduleNextOccurrenceAfterNativeCompletion(rule);
            } catch (e) {
              debugPrint("Failed to schedule next occurrence: $e");
            }
          }

          await service.syncPendingNativeActions();
        } else {
          debugPrint("Failed to complete mission: ${result['result']}");
          return; // Abort dismiss, keep Wake-Up Dua visible
        }
      } else {
        debugPrint("Failed to complete mission: no matching session");
        return;
      }
    } finally {
      _isCompletingMission = false;
    }
  }

  Future<void> _dismiss(ReminderRule? rule, {bool force = false}) async {
    final isTestAlarm =
        widget.ruleId == ReminderReliabilityService.testAlarmRuleId;
    final service = _reminderNotificationService;

    if (!force &&
        (rule?.missionType == 'dhikr' ||
            rule?.missionType == 'typing' ||
            rule?.missionType == 'husna') &&
        !isTestAlarm) {
      await _beginMission(rule);
      return;
    }

    if (force &&
        (rule?.missionType == 'dhikr' ||
            rule?.missionType == 'typing' ||
            rule?.missionType == 'husna')) {
      await _completeMissionAndDismiss(rule);
      return;
    }

    if (widget.demoRule != null) {
      _stopAlarmEffects();
      if (mounted) {
        setState(() {
          _allowPop = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
      return;
    }

    final dismissed = isTestAlarm
        ? await ref
              .read(reminderReliabilityServiceProvider)
              .dismissReliabilityTestAlarm()
        : await service.dismissActiveStrongAlarmOccurrence(
            ruleId: widget.ruleId,
            occurrenceId: widget.occurrenceId,
          );

    if (!dismissed) {
      debugPrint(
        'Dismiss failed for '
        '[${widget.ruleId}/${widget.occurrenceId}]. '
        'Keeping alarm effects active.',
      );
      return;
    }

    _stopAlarmEffects();

    if (rule != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('snooze_count_${baseReminderRuleId(widget.ruleId)}');

      if (!isTestAlarm) {
        await service.scheduleNextOccurrenceAfterNativeCompletion(rule);
      }
    }

    ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmSessionNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
    ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
  }

  Future<void> _snooze(ReminderRule? rule) async {
    if (widget.demoRule != null) {
      _stopAlarmEffects();
      if (mounted) {
        setState(() {
          _allowPop = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
      return;
    }

    if (widget.ruleId == ReminderReliabilityService.testAlarmRuleId) {
      final service = ref.read(reminderReliabilityServiceProvider);
      await service.dismissReliabilityTestAlarm();
      _stopAlarmEffects();
      ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmSessionNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmTriggerNotifier.value = null;
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
    } else if (rule != null) {
      final activeUiState =
          ReminderNotificationService.activeStrongAlarmUiStateNotifier.value;
      final activeTrigger = activeUiState?.trigger;

      if (activeTrigger == null ||
          activeTrigger.ruleId != widget.ruleId ||
          activeTrigger.occurrenceId != widget.occurrenceId) {
        debugPrint('Ignoring _snooze: stale occurrence.');
        return;
      }

      final service = _reminderNotificationService;
      final success = await service.snoozeReminder(rule);

      if (success) {
        _stopAlarmEffects();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          'snooze_count_${baseReminderRuleId(widget.ruleId)}',
          _snoozeCount + 1,
        );
        ReminderNotificationService.activeNativeAlarmIdNotifier.value = null;
        ReminderNotificationService.activeStrongAlarmSessionNotifier.value =
            null;
        ReminderNotificationService.activeStrongAlarmTriggerNotifier.value =
            null;
        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
            null;
      } else {
        debugPrint(
          'Native snooze rejected or failed. Keeping UI state intact.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final rulesAsync = ref.watch(allRemindersProvider);
    final rules = rulesAsync.value ?? [];

    final baseRuleId = baseReminderRuleId(widget.ruleId);

    ReminderRule? rule = widget.demoRule;
    if (rule == null) {
      for (final r in rules) {
        if (r.id == baseRuleId) {
          rule = r;
          break;
        }
      }
    }

    final isTestAlarm =
        widget.ruleId == ReminderReliabilityService.testAlarmRuleId;
    final isFallback = rule == null && !isTestAlarm;

    final displayTitle = rule != null
        ? getLocalizedReminderTitle(context, rule.titleKey, rule.title)
        : (isTestAlarm
              ? l10n.reminderReliabilityTestTitle
              : l10n.reminderAlarmFallbackTitle);

    final displayNote = rule != null
        ? (getLocalizedReminderNote(context, rule.descriptionKey, rule.note) ??
              '')
        : (isTestAlarm
              ? l10n.reminderReliabilityTestBody
              : l10n.reminderAlarmFallbackMessage);

    final scheduledTimeStr = rule != null
        ? formatReminderFullScheduleSummary(context, rule)
        : '';

    final primaryColor = widget.accentColor;

    return PopScope(
      canPop: _allowPop || widget.demoRule != null,
      child: Scaffold(
        backgroundColor: tokens.alarmOverlayBackground,
        resizeToAvoidBottomInset: true,
        body: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: SafeArea(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_showWakeUpDua)
                      Expanded(
                        child: Center(
                          child: PremiumCard(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.alarmWakeUpDuaTitle,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: tokens.textMuted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  'اَلْحَمْدُ لِلّٰهِ الَّذِيْ اَحْيَانَا بَعْدَمَا اَمَاتَنَا وَاِلَيْهِ النُّشُوْرُ',
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontSize: 28,
                                    height: 1.8,
                                    fontWeight: FontWeight.bold,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  'Alhamdulillahilladhi ahyana ba\'dama amatana wa ilayhin-nushur',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontStyle: FontStyle.italic,
                                    color: tokens.textMuted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () {
                                      _dismiss(rule, force: true);
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      l10n.done,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (_showMission)
                      Expanded(
                        child: Center(
                          child: rule?.missionType == 'husna'
                              ? HusnaMissionWidget(
                                  targetCount: rule?.missionTarget ?? 10,
                                  onComplete: () => _enterWakeUpDua(
                                    rule?.missionTarget ?? 10,
                                  ),
                                  onActivity: (progress) =>
                                      _recordActivity(targetProgress: progress),
                                )
                              : rule?.missionType == 'typing'
                              ? TypingMissionWidget(
                                  onComplete: () => _enterWakeUpDua(100),
                                  onActivity: (snapshot, overrideProgress) =>
                                      _recordActivity(
                                        targetProgress: overrideProgress,
                                        snapshot: snapshot,
                                      ),
                                )
                              : DhikrTasbihCounter(
                                  title: l10n.alarmMissionLabel,
                                  subtitle: missionDhikrDisplayText(
                                    l10n,
                                    rule?.missionDhikrText,
                                  ),
                                  completed: _missionProgress,
                                  target: rule?.missionTarget ?? 10,
                                  onAdd: () async {
                                    if (_isReportingActivity) return;
                                    setState(() => _isReportingActivity = true);

                                    final proposed = _missionProgress + 1;
                                    final isComplete =
                                        proposed >= (rule?.missionTarget ?? 10);
                                    final reportValue = proposed;
                                    final success = await _recordActivity(
                                      targetProgress: reportValue,
                                    );

                                    if (mounted) {
                                      setState(
                                        () => _isReportingActivity = false,
                                      );
                                    }

                                    if (success && mounted) {
                                      setState(() {
                                        _missionProgress = proposed;
                                      });
                                      if (isComplete) {
                                        await _enterWakeUpDua(proposed);
                                      }
                                    }
                                  },
                                  onMinus: () {},
                                  onPlusTen: () {},
                                  onReset: () {},
                                  isMissionMode: true,
                                ),
                        ),
                      )
                    else ...[
                      // Top digital clock section
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _currentTimeStr,
                            style: TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.w700,
                              color: tokens.alarmOverlayText,
                              letterSpacing: -1.0,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (scheduledTimeStr.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l10n.nextAtTime(scheduledTimeStr),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: tokens.alarmOverlayText.withValues(
                                  alpha: 0.7,
                                ),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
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
                            animation: _pulseController!,
                            builder: (context, child) {
                              final progress = _pulseController!.value;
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
                                      color: tokens.alarmSecondarySurface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: primaryColor.withValues(
                                          alpha: 0.5,
                                        ),
                                        width: 4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: primaryColor.withValues(
                                            alpha: 0.3,
                                          ),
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
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: tokens.alarmOverlayText,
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
                                  color: tokens.alarmOverlayText.withValues(
                                    alpha: 0.8,
                                  ),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),

                      // Bottom Snooze / Dismiss buttons
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isTestAlarm &&
                              !isFallback &&
                              rule?.snoozePolicy !=
                                  SnoozePolicy.disabled.value &&
                              _snoozeCount < 2) ...[
                            // Large Snooze Button
                            Container(
                              width: double.infinity,
                              height: 60,
                              decoration: BoxDecoration(
                                color: tokens.alarmSecondarySurface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: tokens.borderColor.withValues(
                                    alpha: 0.15,
                                  ),
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _snooze(rule),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Center(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.snooze_rounded,
                                          color: primaryColor,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Text(
                                          l10n.snoozeAction,
                                          style: TextStyle(
                                            color: tokens.alarmOverlayText,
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
                          ],

                          // Large Dismiss Button
                          Container(
                            width: double.infinity,
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  tokens.alarmCriticalAction,
                                  tokens.alarmCriticalAction.withValues(
                                    alpha: 0.85,
                                  ),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: tokens.alarmCriticalAction.withValues(
                                    alpha: 0.35,
                                  ),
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
                                      Icon(
                                        Icons.alarm_off_rounded,
                                        color: tokens.alarmOverlayText,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(
                                        isFallback
                                            ? l10n.reminderAlarmDismiss
                                            : l10n.dismissAlarm,
                                        style: TextStyle(
                                          color: tokens.alarmOverlayText,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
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
                    ], // Close the else ...[ block

                    if (_showMission || _showWakeUpDua)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xl),
                        child: AnimatedBuilder(
                          animation: _countdownController!,
                          builder: (context, _) {
                            final value = _countdownController!.value;
                            return LinearProgressIndicator(
                              key: const Key('alarm-mute-countdown'),
                              value: value,
                              backgroundColor: tokens.borderColor.withValues(
                                alpha: 0.2,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                value < 0.2 ? tokens.dangerColor : primaryColor,
                              ),
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(3),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
