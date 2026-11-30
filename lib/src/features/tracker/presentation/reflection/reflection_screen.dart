import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../focus/presentation/reflection_time_summary.dart';
import '../../../screen_time/presentation/screen_time_section.dart';
import '../../data/tracker_repository.dart';
import 'providers/selected_reflection_date_controller.dart';
import 'reflection_showcase.dart';
import 'widgets/reflection_date_switcher.dart';
import 'widgets/reflection_screen_header.dart';

export 'providers/selected_reflection_date_controller.dart';
export 'sheets/log_reflection_sheet.dart';
export 'widgets/reflection_date_switcher.dart';
export 'widgets/reflection_screen_header.dart';
export 'widgets/status_pill.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// A preset shown as a chip. [key] is stored where a stable value is needed
/// (the mood, the mistake and correction types); the label is what the user
/// sees and what fills the text field.
typedef _Preset = ({String key, String label, IconData? icon});

const _customMoodKey = 'custom';
const _moodKeys = {
  'peaceful',
  'grateful',
  'struggling',
  'guilty',
  'motivated',
  'tired',
  'hopeful',
};
const _selfCorrectionType = 'self_correction';
const _historyPageSize = 5;
const _historyPageStep = 10;

class ReflectionScreen extends ConsumerStatefulWidget {
  const ReflectionScreen({super.key});

  @override
  ConsumerState<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends ConsumerState<ReflectionScreen> {
  int _activeTab = 0; // 0 = Daily Reflection, 1 = Self-Correction
  bool _saving = false;

  final _dailyFormKey = GlobalKey();
  final _correctionFormKey = GlobalKey();

  // Tab 1: Daily Reflection
  String? _selectedMood;
  final _customMoodController = TextEditingController();
  final _shortNoteController = TextEditingController();
  final _intentionController = TextEditingController();
  bool _showDeeperReflection = false;

  // Deeper reflection fields
  final _gratitudeController = TextEditingController();
  final _lessonsLearnedController = TextEditingController();
  final _goodDeedsController = TextEditingController();
  final _mistakesNoticedController = TextEditingController();
  final _privateNoteController = TextEditingController();

  // Tab 2: Self-Correction
  final _mistakeTextController = TextEditingController();
  final _correctionActionTextController = TextEditingController();
  String _correctionStatus = 'planned'; // planned, done, skipped
  bool _showSelfCorrectionDetails = false;

  /// The saved self-correction the form is changing, if any.
  String? _editingCorrectionId;

  // Self-Correction details
  final _whatHappenedController = TextEditingController();
  final _whyHappenedController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _completedAmountController = TextEditingController();
  final _preventionPlanController = TextEditingController();
  final _selfCorrectionNoteController = TextEditingController();

  // History: how many are shown, and entries deleted but still undoable.
  int _dailyHistoryShown = _historyPageSize;
  int _correctionHistoryShown = _historyPageSize;
  final _hiddenLogIds = <String>{};

  // Track currently loaded daily reflection to avoid cursor jumps
  DateTime? _lastLoadedDate;
  String? _lastLoadedLogId;
  int? _lastLoadedLogVersion;

  @override
  void initState() {
    super.initState();

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);

    _activeTab = pendingReplay == ShowcaseTourId.reflectionSelfCorrection
        ? 1
        : 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_activeTab == 1) {
        _checkAndStartSelfCorrectionShowcase();
      } else {
        _checkAndStartDailyShowcase();
      }
    });
  }

  void _switchTab(int index) {
    setState(() => _activeTab = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (index == 0) {
        _checkAndStartDailyShowcase();
      } else {
        _checkAndStartSelfCorrectionShowcase();
      }
    });
  }

  /// A replay asked for from the app guide while this page is already
  /// open (its tab stays alive): show the tour's tab and start it.
  void _startPendingReplay() {
    final pending = ref.read(pendingShowcaseReplayProvider);
    final tab = switch (pending) {
      ShowcaseTourId.reflection => 0,
      ShowcaseTourId.reflectionSelfCorrection => 1,
      _ => null,
    };
    if (tab == null) return;
    if (_activeTab != tab) setState(() => _activeTab = tab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (tab == 0) {
        _checkAndStartDailyShowcase();
      } else {
        _checkAndStartSelfCorrectionShowcase();
      }
    });
  }

  void _checkAndStartDailyShowcase() {
    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = ReflectionShowcase.configDailyReflection(context);

    if (pendingReplay == ShowcaseTourId.reflection) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  /// The daily tour's last step goes on to the self-correction tour, so one
  /// tour covers the whole page (QA 2026-11-27).
  void _continueToSelfCorrectionTour() {
    if (!mounted) return;
    setState(() => _activeTab = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(showcaseTourControllerProvider)
            .startTour(
              context,
              ReflectionShowcase.configSelfCorrection(context),
              force: true,
            );
      });
    });
  }

  void _checkAndStartSelfCorrectionShowcase() {
    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = ReflectionShowcase.configSelfCorrection(context);

    if (pendingReplay == ShowcaseTourId.reflectionSelfCorrection) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  List<_Preset> _moodPresets(AppLocalizations l10n) => [
    (key: 'peaceful', label: l10n.moodPeaceful, icon: Icons.spa_outlined),
    (
      key: 'grateful',
      label: l10n.moodGrateful,
      icon: Icons.volunteer_activism_outlined,
    ),
    (key: 'hopeful', label: l10n.moodHopeful, icon: Icons.wb_sunny_outlined),
    (
      key: 'motivated',
      label: l10n.moodMotivated,
      icon: Icons.local_fire_department_outlined,
    ),
    (key: 'struggling', label: l10n.moodStruggling, icon: Icons.cloud_outlined),
    (key: 'tired', label: l10n.moodTired, icon: Icons.bedtime_outlined),
    (
      key: 'guilty',
      label: l10n.moodGuilty,
      icon: Icons.sentiment_dissatisfied_outlined,
    ),
    (key: _customMoodKey, label: l10n.moodCustom, icon: Icons.edit_outlined),
  ];

  List<_Preset> _intentionPresets(AppLocalizations l10n) => [
    (key: 'fajr', label: l10n.intentionFajr, icon: null),
    (key: 'quran', label: l10n.intentionQuran, icon: null),
    (key: 'anger', label: l10n.intentionAnger, icon: null),
    (key: 'time', label: l10n.intentionTime, icon: null),
    (key: 'dhikr', label: l10n.intentionDhikr, icon: null),
    (key: 'patient', label: l10n.intentionPatient, icon: null),
  ];

  List<_Preset> _mistakePresets(AppLocalizations l10n) => [
    (key: 'anger', label: l10n.mistakeAnger, icon: null),
    (key: 'backbiting', label: l10n.mistakeBackbiting, icon: null),
    (key: 'lie', label: l10n.mistakeLie, icon: null),
    (key: 'time', label: l10n.mistakeTime, icon: null),
    (key: 'prayer', label: l10n.mistakePrayer, icon: null),
    (key: 'delayed', label: l10n.mistakeDelayed, icon: null),
    (key: 'habit', label: l10n.mistakeHabit, icon: null),
    (key: 'disrespect', label: l10n.mistakeDisrespect, icon: null),
    (key: 'jealousy', label: l10n.mistakeJealousy, icon: null),
  ];

  List<_Preset> _actionPresets(AppLocalizations l10n) => [
    (key: 'istighfar', label: l10n.actionIstighfar, icon: null),
    (key: 'nafl', label: l10n.actionNafl, icon: null),
    (key: 'charity', label: l10n.actionCharity, icon: null),
    (key: 'quran', label: l10n.actionQuran, icon: null),
    (key: 'dhikr', label: l10n.actionDhikr, icon: null),
    (key: 'apology', label: l10n.actionApology, icon: null),
    (key: 'help', label: l10n.actionHelp, icon: null),
    (key: 'fasting', label: l10n.actionFasting, icon: null),
  ];

  /// The key of the preset whose label is [text], if any.
  String? _presetKeyFor(String text, List<_Preset> presets) {
    final trimmed = text.trim();
    for (final preset in presets) {
      if (preset.label == trimmed) return preset.key;
    }
    return null;
  }

  /// A chip fills its text field; tapping the chip again clears it.
  void _toggleTextPreset(TextEditingController controller, _Preset preset) {
    setState(() {
      controller.text = controller.text.trim() == preset.label
          ? ''
          : preset.label;
    });
  }

  String _moodLabel(String? mood, AppLocalizations l10n) {
    final value = mood?.trim() ?? '';
    if (value.isEmpty) return l10n.unknownMood;
    for (final preset in _moodPresets(l10n)) {
      if (preset.key == value.toLowerCase()) return preset.label;
    }
    return value;
  }

  String _statusLabel(String? status, AppLocalizations l10n) {
    return switch (status) {
      'done' => l10n.muhasabahDone,
      'skipped' => l10n.muhasabahSkipped,
      _ => l10n.muhasabahPlanned,
    };
  }

  @override
  void dispose() {
    _customMoodController.dispose();
    _shortNoteController.dispose();
    _intentionController.dispose();
    _gratitudeController.dispose();
    _lessonsLearnedController.dispose();
    _goodDeedsController.dispose();
    _mistakesNoticedController.dispose();
    _privateNoteController.dispose();

    _mistakeTextController.dispose();
    _correctionActionTextController.dispose();
    _whatHappenedController.dispose();
    _whyHappenedController.dispose();
    _targetAmountController.dispose();
    _completedAmountController.dispose();
    _preventionPlanController.dispose();
    _selfCorrectionNoteController.dispose();
    super.dispose();
  }

  void _populateDailyReflection(GunahLog? log, DateTime date) {
    if (_lastLoadedDate == date &&
        log?.id == _lastLoadedLogId &&
        log?.version == _lastLoadedLogVersion) {
      return;
    }
    _lastLoadedDate = date;
    _lastLoadedLogId = log?.id;
    _lastLoadedLogVersion = log?.version;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mood = log?.mood?.trim() ?? '';
      if (mood.isEmpty) {
        _selectedMood = null;
        _customMoodController.text = '';
      } else if (_moodKeys.contains(mood.toLowerCase())) {
        _selectedMood = mood.toLowerCase();
        _customMoodController.text = '';
      } else {
        _selectedMood = _customMoodKey;
        _customMoodController.text = mood;
      }

      _shortNoteController.text = log?.shortNote ?? '';
      _intentionController.text = log?.tomorrowIntention ?? '';

      final deeper = _parseDeeperNote(log?.note);
      _gratitudeController.text = deeper.gratitude;
      _lessonsLearnedController.text = deeper.lessons;
      _goodDeedsController.text = deeper.goodDeeds;
      _mistakesNoticedController.text = deeper.mistakes;
      _privateNoteController.text = deeper.privateNote;
      if (deeper.hasAny) _showDeeperReflection = true;
      setState(() {});
    });
  }

  /// [items] are the ones of the selected day; an item made after that day
  /// (e.g. today, when writing yesterday's reflection) is not among them, so
  /// the active items are searched too instead of creating a second one.
  Future<List<TrackerItem>> _withActiveItems(
    WidgetRef ref,
    List<TrackerItem> items,
  ) async {
    final active = await ref
        .read(trackerRepositoryProvider)
        .getItems(TrackerSection.gunah);
    return [
      ...items,
      for (final item in active)
        if (!items.any((known) => known.id == item.id)) item,
    ];
  }

  /// The one item every muhasabah entry is saved on, daily reflections and
  /// self-corrections alike (their logs are kept apart by type). Each
  /// self-correction used to make an item of its own (2026-11).
  Future<String> _getOrCreateDailyReflectionItemId(
    WidgetRef ref,
    List<TrackerItem> dayItems,
    List<TrackerCategory> categories,
  ) async {
    final items = await _withActiveItems(ref, dayItems);
    TrackerItem? dailyReflectionItem;
    for (final item in items) {
      if (item.title == 'Daily Reflection') {
        dailyReflectionItem = item;
        break;
      }
    }
    if (dailyReflectionItem == null) {
      for (final item in items) {
        if (item.title.toLowerCase().contains('reflection')) {
          dailyReflectionItem = item;
          break;
        }
      }
    }
    if (dailyReflectionItem != null) {
      return dailyReflectionItem.id;
    }

    final category = categories.firstWhere(
      (c) => c.name.toLowerCase() == 'custom',
      orElse: () => categories.firstWhere(
        (c) => c.section == TrackerSection.gunah.value,
        orElse: () => categories.first,
      ),
    );

    return ref
        .read(trackerRepositoryProvider)
        .createTrackerItem(
          section: TrackerSection.gunah,
          categoryId: category.id,
          title: 'Daily Reflection',
          trackerType: TrackerType.reflection,
          iconKey: 'lock',
          colorToken: 'reflection',
        );
  }

  void _showMessage(String text, {bool error = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? colorScheme.error : colorScheme.primary,
      ),
    );
  }

  String _errorText(Object error, AppLocalizations l10n) {
    return error is ArgumentError
        ? l10n.reflectionChangeFailed
        : error.toString();
  }

  Future<void> _saveDailyReflection(
    DateTime date,
    List<TrackerItem> items,
    List<TrackerCategory> categories,
  ) async {
    final l10n = AppLocalizations.of(context);
    final moodValue = _selectedMood == _customMoodKey
        ? _customMoodController.text.trim()
        : _selectedMood;

    if (moodValue == null || moodValue.isEmpty) {
      _showMessage(l10n.reflectionMoodRequired, error: true);
      return;
    }

    setState(() => _saving = true);

    try {
      final itemId = await _getOrCreateDailyReflectionItemId(
        ref,
        items,
        categories,
      );
      final encodedNote = jsonEncode({
        'gratitude': _gratitudeController.text.trim(),
        'lessonsLearned': _lessonsLearnedController.text.trim(),
        'goodDeeds': _goodDeedsController.text.trim(),
        'mistakesNoticed': _mistakesNoticedController.text.trim(),
        'privateNote': _privateNoteController.text.trim(),
      });

      await ref
          .read(trackerRepositoryProvider)
          .setGunahReflection(
            trackerItemId: itemId,
            date: date,
            status: GunahStatus.cleanDay,
            reflectionType: 'daily_reflection',
            mood: moodValue,
            shortNote: _shortNoteController.text.trim(),
            tomorrowIntention: _intentionController.text.trim(),
            note: encodedNote,
            isPrivate: true,
          );

      _showMessage(l10n.reflectionSaved);
    } catch (e) {
      _showMessage(_errorText(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveSelfCorrection(
    DateTime date,
    List<TrackerItem> items,
    List<TrackerCategory> categories,
  ) async {
    final l10n = AppLocalizations.of(context);
    final mistakeText = _mistakeTextController.text.trim();
    if (mistakeText.isEmpty) {
      _showMessage(l10n.reflectionMistakeRequired, error: true);
      return;
    }

    setState(() => _saving = true);

    try {
      final repository = ref.read(trackerRepositoryProvider);
      final correctionActionText = _correctionActionTextController.text.trim();
      final mistakeType = _presetKeyFor(mistakeText, _mistakePresets(l10n));
      final actionType = _presetKeyFor(
        correctionActionText,
        _actionPresets(l10n),
      );
      final triggerReason = _whatHappenedController.text.trim();
      final whyNote = _whyHappenedController.text.trim();
      final targetVal = int.tryParse(_targetAmountController.text.trim());
      final completedVal = int.tryParse(_completedAmountController.text.trim());
      final preventionPlan = _preventionPlanController.text.trim();
      final extraNote = _selfCorrectionNoteController.text.trim();

      final editingId = _editingCorrectionId;
      if (editingId != null) {
        await repository.updateSelfCorrection(
          logId: editingId,
          mistakeText: mistakeText,
          correctionStatus: _correctionStatus,
          mistakeType: mistakeType,
          correctionActionType: actionType,
          correctionActionText: correctionActionText,
          correctionTarget: targetVal,
          correctionCompletedCount: completedVal,
          triggerReason: triggerReason,
          note: whyNote,
          preventionPlan: preventionPlan,
          extraPrivateNote: extraNote,
        );
      } else {
        final itemId = await _getOrCreateDailyReflectionItemId(
          ref,
          items,
          categories,
        );
        await repository.setGunahReflection(
          trackerItemId: itemId,
          date: date,
          status: GunahStatus.needsReflection,
          reflectionType: _selfCorrectionType,
          mistakeType: mistakeType,
          mistakeText: mistakeText,
          correctionActionType: actionType,
          correctionActionText: correctionActionText.isEmpty
              ? null
              : correctionActionText,
          correctionStatus: _correctionStatus,
          correctionTarget: targetVal,
          correctionCompletedCount: completedVal,
          correctionCompletedAt: _correctionStatus == 'done'
              ? DateTime.now()
              : null,
          triggerReason: triggerReason.isEmpty ? null : triggerReason,
          note: whyNote.isEmpty ? null : whyNote,
          preventionPlan: preventionPlan.isEmpty ? null : preventionPlan,
          extraPrivateNote: extraNote.isEmpty ? null : extraNote,
          isPrivate: true,
        );
      }

      _resetSelfCorrectionForm();
      _showMessage(l10n.reflectionSaved);
    } catch (e) {
      _showMessage(_errorText(e, l10n), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetSelfCorrectionForm() {
    _mistakeTextController.clear();
    _correctionActionTextController.clear();
    _whatHappenedController.clear();
    _whyHappenedController.clear();
    _targetAmountController.clear();
    _completedAmountController.clear();
    _preventionPlanController.clear();
    _selfCorrectionNoteController.clear();
    _correctionStatus = 'planned';
    _editingCorrectionId = null;
    if (mounted) setState(() {});
  }

  void _scrollTo(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = key.currentContext;
      if (targetContext == null) return;
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// Opens that day's reflection in the form above.
  void _editDailyReflection(GunahLog log) {
    ref.read(selectedReflectionDateProvider.notifier).selectDate(log.logDate);
    setState(() => _activeTab = 0);
    _scrollTo(_dailyFormKey);
  }

  /// Loads a saved self-correction into the form above to change it.
  void _editSelfCorrection(GunahLog log) {
    setState(() {
      _activeTab = 1;
      _editingCorrectionId = log.id;
      _mistakeTextController.text = log.mistakeText ?? '';
      _correctionActionTextController.text = log.correctionActionText ?? '';
      _correctionStatus = log.correctionStatus ?? 'planned';
      _whatHappenedController.text = log.triggerReason ?? '';
      _whyHappenedController.text = log.note ?? '';
      _targetAmountController.text = log.correctionTarget?.toString() ?? '';
      _completedAmountController.text =
          log.correctionCompletedCount?.toString() ?? '';
      _preventionPlanController.text = log.preventionPlan ?? '';
      _selfCorrectionNoteController.text = log.extraPrivateNote ?? '';
      _showSelfCorrectionDetails =
          [
            log.triggerReason,
            log.note,
            log.preventionPlan,
            log.extraPrivateNote,
          ].any((value) => value != null && value.trim().isNotEmpty) ||
          log.correctionTarget != null ||
          log.correctionCompletedCount != null;
    });
    _scrollTo(_correctionFormKey);
  }

  /// Hides the entry at once and deletes it when the undo snackbar closes
  /// without "undo".
  Future<void> _deleteWithUndo(String logId) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _hiddenLogIds.add(logId));
    if (_editingCorrectionId == logId) _resetSelfCorrectionForm();

    messenger.hideCurrentSnackBar();
    final reason = await messenger
        .showSnackBar(
          SnackBar(
            content: Text(l10n.reflectionDeleted),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(label: l10n.undo, onPressed: () {}),
          ),
        )
        .closed;

    if (reason == SnackBarClosedReason.action) {
      if (mounted) setState(() => _hiddenLogIds.remove(logId));
      return;
    }
    try {
      await repository.deleteReflectionLog(logId);
    } catch (e) {
      _showMessage(e.toString(), error: true);
    } finally {
      // Gone from the lists now; the id must not stay hidden: saving that
      // day's reflection again brings the same row back (QA 2026-11-27).
      if (mounted) setState(() => _hiddenLogIds.remove(logId));
    }
  }

  Future<void> _setCorrectionStatus(String logId, {required bool done}) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    try {
      if (done) {
        await repository.markSelfCorrectionDone(logId);
      } else {
        await repository.markSelfCorrectionSkipped(logId);
      }
    } catch (e) {
      _showMessage(_errorText(e, l10n), error: true);
    }
  }

  bool _canChange(GunahLog log) =>
      TrackerEditDatePolicy.canEdit(log.logDate, now: DateTime.now());

  Future<void> _showEntryDetails(GunahLog log) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isCorrection = log.reflectionType == _selfCorrectionType;
    final canChange = _canChange(log);

    final rows = <(String, String)>[];
    void addRow(String label, String? value) {
      final text = value?.trim() ?? '';
      if (text.isNotEmpty) rows.add((label, text));
    }

    if (isCorrection) {
      addRow(l10n.muhasabahMistakeOrSin, log.mistakeText);
      addRow(l10n.muhasabahCorrectionAction, log.correctionActionText);
      addRow(l10n.reflectionStatus, _statusLabel(log.correctionStatus, l10n));
      addRow(l10n.muhasabahWhatHappened, log.triggerReason);
      addRow(l10n.muhasabahWhyHappened, log.note);
      addRow(
        l10n.muhasabahTargetAmount,
        _localizedNumber(log.correctionTarget, l10n),
      );
      addRow(
        l10n.muhasabahCompletedAmount,
        _localizedNumber(log.correctionCompletedCount, l10n),
      );
      addRow(l10n.muhasabahPreventionPlan, log.preventionPlan);
      addRow(l10n.muhasabahPrivateNote, log.extraPrivateNote);
    } else {
      final deeper = _parseDeeperNote(log.note);
      addRow(l10n.muhasabahMood, _moodLabel(log.mood, l10n));
      addRow(l10n.muhasabahShortNote, log.shortNote);
      addRow(l10n.reflectionIntention, log.tomorrowIntention);
      addRow(l10n.gratitudeLabel, deeper.gratitude);
      addRow(l10n.muhasabahLessonsLearned, deeper.lessons);
      addRow(l10n.muhasabahGoodDeeds, deeper.goodDeeds);
      addRow(l10n.muhasabahMistakesNoticed, deeper.mistakes);
      addRow(l10n.muhasabahPrivateNote, deeper.privateNote);
    }

    final action = await showAppBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: tokens.cardBackground,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(log.logDate, l10n),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (label, value) in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: textTheme.labelMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: textTheme.bodyLarge?.copyWith(
                            color: tokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!canChange)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      l10n.reflectionTooOldToChange,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    if (canChange) ...[
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.reflectionAccent,
                          ),
                          onPressed: () =>
                              Navigator.of(sheetContext).pop('edit'),
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(l10n.edit),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: () =>
                            Navigator.of(sheetContext).pop('delete'),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.delete),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'edit') {
      if (isCorrection) {
        _editSelfCorrection(log);
      } else {
        _editDailyReflection(log);
      }
    } else if (action == 'delete') {
      await _deleteWithUndo(log.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.reflection ||
          next == ShowcaseTourId.reflectionSelfCorrection) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startPendingReplay();
        });
      }
    });

    final selectedDate = ref.watch(selectedReflectionDateProvider);
    final itemsAsync = ref.watch(reflectionItemsProvider);
    final categoriesAsync = ref.watch(reflectionCategoriesProvider);
    final logsAsync = ref.watch(reflectionLogsProvider(selectedDate));
    final pendingAsync = ref.watch(pendingSelfCorrectionsProvider);
    final historyAsync = ref.watch(selfCorrectionHistoryProvider);
    final dailyHistoryAsync = ref.watch(dailyReflectionHistoryProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.reflectionAccent;

    // Trigger daily reflection populate when data loads or switches date
    GunahLog? dailyLog;
    if (logsAsync.value != null && logsAsync.value!.isNotEmpty) {
      dailyLog = logsAsync.value!.first;
    }
    _populateDailyReflection(dailyLog, selectedDate);
    // One muhasabah a day: saving again updates it, and the page says so.
    final daySaved = dailyLog != null && !_hiddenLogIds.contains(dailyLog.id);

    final items = itemsAsync.value ?? const [];
    final categories = categoriesAsync.value ?? const [];

    Widget sectionTitle(String text) => Text(
      text,
      style: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: tokens.textPrimary,
      ),
    );

    Widget fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
      ),
    );

    Widget emptyCard(String text) => PremiumCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(text, style: TextStyle(color: tokens.textSecondary)),
        ),
      ),
    );

    Widget showMoreButton(VoidCallback onPressed) => Center(
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          l10n.reflectionShowMore,
          style: TextStyle(color: accent, fontWeight: FontWeight.w700),
        ),
      ),
    );

    Widget expandToggle({
      required bool expanded,
      required String label,
      required VoidCallback onTap,
    }) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(
              expanded ? Icons.expand_less : Icons.expand_more,
              color: accent,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: TextStyle(color: accent, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );

    Widget saveButton({
      required String label,
      required IconData icon,
      required VoidCallback onPressed,
    }) => SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: _saving ? null : onPressed,
        icon: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon),
        label: Text(label),
      ),
    );

    Widget dateLine(DateTime date) => Text(
      _formatDate(date, l10n),
      style: textTheme.bodySmall?.copyWith(
        color: tokens.textSecondary.withValues(alpha: 0.7),
      ),
    );

    Widget statusBadge(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    Color statusColor(String? status) => switch (status) {
      'done' => tokens.success,
      'skipped' => tokens.textSecondary.withValues(alpha: 0.5),
      _ => accent,
    };

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(reflectionItemsProvider);
        ref.invalidate(reflectionLogsProvider);
        ref.invalidate(reflectionCategoriesProvider);
        ref.invalidate(reflectionReminderRulesProvider);
      },
      children: [
        const ReflectionScreenHeader(),
        const SizedBox(height: AppSpacing.lg),

        ReflectionDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        // Phase 3b: the day's focus against its plan, in one line.
        ReflectionTimeSummary(date: selectedDate),
        // Phase 4: phone time of the day, when usage access is on.
        ReflectionScreenTimeLine(date: selectedDate),

        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 2,
                  tourId: ShowcaseTourId.reflection,
                  child: _TabButton(
                    label: l10n.muhasabahDailyReflectionTab,
                    isSelected: _activeTab == 0,
                    onTap: () => _switchTab(0),
                  ),
                ),
              ),
              Expanded(
                child: ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 1,
                  tourId: ShowcaseTourId.reflectionSelfCorrection,
                  child: _TabButton(
                    label: l10n.muhasabahSelfCorrectionTab,
                    isSelected: _activeTab == 1,
                    onTap: () => _switchTab(1),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        if (_activeTab == 0) ...[
          // ── TAB 1: Daily Reflection ──────────────────────────────────────
          KeyedSubtree(
            key: _dailyFormKey,
            child: PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (daySaved) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: accent, size: 18),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              l10n.reflectionDaySavedNote,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  ReflectionShowcase.buildTarget(
                    context,
                    stepIndex: 3,
                    tourId: ShowcaseTourId.reflection,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(l10n.muhasabahMood),
                        _PresetChips(
                          presets: _moodPresets(l10n),
                          isSelected: (preset) => preset.key == _selectedMood,
                          onTap: (preset) => setState(() {
                            _selectedMood = _selectedMood == preset.key
                                ? null
                                : preset.key;
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedMood == _customMoodKey) ...[
                    const SizedBox(height: AppSpacing.sm),
                    PremiumTextField(
                      controller: _customMoodController,
                      labelText: l10n.customMoodLabel,
                      hintText: l10n.customMoodHint,
                      prefixIcon: Icons.edit_note,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),

                  ReflectionShowcase.buildTarget(
                    context,
                    stepIndex: 4,
                    tourId: ShowcaseTourId.reflection,
                    child: PremiumTextField(
                      controller: _shortNoteController,
                      labelText: l10n.reflectionShortNoteOptional,
                      hintText: l10n.shortNoteHint,
                      minLines: 2,
                      maxLines: 5,
                      prefixIcon: Icons.description_outlined,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  ReflectionShowcase.buildTarget(
                    context,
                    stepIndex: 5,
                    tourId: ShowcaseTourId.reflection,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(l10n.reflectionIntention),
                        _PresetChips(
                          presets: _intentionPresets(l10n),
                          isSelected: (preset) =>
                              _intentionController.text.trim() == preset.label,
                          onTap: (preset) =>
                              _toggleTextPreset(_intentionController, preset),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        PremiumTextField(
                          controller: _intentionController,
                          labelText: l10n.intentionDetailsLabel,
                          hintText: l10n.reflectionIntentionHint,
                          prefixIcon: Icons.flag_outlined,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Collapsible deeper reflection
                  ReflectionShowcase.buildTarget(
                    context,
                    stepIndex: 6,
                    tourId: ShowcaseTourId.reflection,
                    onFinish: _continueToSelfCorrectionTour,
                    child: expandToggle(
                      expanded: _showDeeperReflection,
                      label: l10n.muhasabahDeeperReflection,
                      onTap: () => setState(
                        () => _showDeeperReflection = !_showDeeperReflection,
                      ),
                    ),
                  ),

                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: _showDeeperReflection
                        ? Column(
                            children: [
                              const SizedBox(height: AppSpacing.sm),
                              PremiumTextField(
                                controller: _gratitudeController,
                                labelText: l10n.gratitudeLabel,
                                hintText: l10n.gratitudeHint,
                                minLines: 1,
                                maxLines: 3,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              PremiumTextField(
                                controller: _lessonsLearnedController,
                                labelText: l10n.muhasabahLessonsLearned,
                                hintText: l10n.lessonsHint,
                                minLines: 1,
                                maxLines: 3,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              PremiumTextField(
                                controller: _goodDeedsController,
                                labelText: l10n.muhasabahGoodDeeds,
                                hintText: l10n.goodDeedsHint,
                                minLines: 1,
                                maxLines: 3,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              PremiumTextField(
                                controller: _mistakesNoticedController,
                                labelText: l10n.muhasabahMistakesNoticed,
                                hintText: l10n.mistakesHint,
                                minLines: 1,
                                maxLines: 3,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              PremiumTextField(
                                controller: _privateNoteController,
                                labelText: l10n.muhasabahPrivateNote,
                                hintText: l10n.privateNoteHint,
                                minLines: 2,
                                maxLines: 5,
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  saveButton(
                    label: daySaved
                        ? l10n.reflectionUpdateMuhasabah
                        : l10n.muhasabahSaveReflection,
                    icon: Icons.check_circle_outline,
                    onPressed: () =>
                        _saveDailyReflection(selectedDate, items, categories),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Recent Daily Reflections ───────────────────────────────────────
          sectionTitle(l10n.muhasabahRecentHistory),
          const SizedBox(height: AppSpacing.md),
          dailyHistoryAsync.when(
            data: (allLogs) {
              final dailyLogs = [
                for (final log in allLogs)
                  if (!_hiddenLogIds.contains(log.id)) log,
              ];
              if (dailyLogs.isEmpty) {
                return emptyCard(l10n.noRecentDailyReflections);
              }
              final shown = dailyLogs.take(_dailyHistoryShown).toList();

              return Column(
                children: [
                  for (final log in shown) ...[
                    PremiumCard(
                      onTap: () => _showEntryDetails(log),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  (log.shortNote ?? '').trim().isNotEmpty
                                      ? log.shortNote!.trim()
                                      : _moodLabel(log.mood, l10n),
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              statusBadge(_moodLabel(log.mood, l10n), accent),
                            ],
                          ),
                          if ((log.tomorrowIntention ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${l10n.intentionPrefix}${log.tomorrowIntention}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          dateLine(log.logDate),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (dailyLogs.length > shown.length)
                    showMoreButton(
                      () => setState(
                        () => _dailyHistoryShown += _historyPageStep,
                      ),
                    ),
                ],
              );
            },
            error: (err, _) => PremiumErrorCard(message: err.toString()),
            loading: () => PremiumLoadingCard(accentColor: accent),
          ),
        ] else ...[
          // ── TAB 2: Self-Correction ───────────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 2,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: KeyedSubtree(
              key: _correctionFormKey,
              child: PremiumCard(
                accent: _editingCorrectionId != null ? accent : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_editingCorrectionId != null) ...[
                      Row(
                        children: [
                          Icon(Icons.edit_note, color: accent),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              l10n.reflectionEditingEntry,
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _resetSelfCorrectionForm,
                            child: Text(l10n.cancel),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    fieldLabel(l10n.muhasabahMistakeOrSin),
                    _PresetChips(
                      presets: _mistakePresets(l10n),
                      isSelected: (preset) =>
                          _mistakeTextController.text.trim() == preset.label,
                      onTap: (preset) =>
                          _toggleTextPreset(_mistakeTextController, preset),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PremiumTextField(
                      controller: _mistakeTextController,
                      hintText: l10n.mistakeWhatHappenedHint,
                      prefixIcon: Icons.error_outline,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    fieldLabel(l10n.muhasabahCorrectionAction),
                    _PresetChips(
                      presets: _actionPresets(l10n),
                      isSelected: (preset) =>
                          _correctionActionTextController.text.trim() ==
                          preset.label,
                      onTap: (preset) => _toggleTextPreset(
                        _correctionActionTextController,
                        preset,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PremiumTextField(
                      controller: _correctionActionTextController,
                      hintText: l10n.actionPlanHint,
                      prefixIcon: Icons.build_circle_outlined,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    fieldLabel(l10n.reflectionStatus),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final status in ['planned', 'done', 'skipped'])
                          PremiumSelectablePill(
                            label: _statusLabel(status, l10n),
                            selected: _correctionStatus == status,
                            accent: statusColor(status),
                            dense: true,
                            onTap: () =>
                                setState(() => _correctionStatus = status),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Collapsible Self-Correction Details
                    expandToggle(
                      expanded: _showSelfCorrectionDetails,
                      label: l10n.muhasabahMoreDetails,
                      onTap: () => setState(
                        () => _showSelfCorrectionDetails =
                            !_showSelfCorrectionDetails,
                      ),
                    ),

                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: _showSelfCorrectionDetails
                          ? Column(
                              children: [
                                const SizedBox(height: AppSpacing.sm),
                                PremiumTextField(
                                  controller: _whatHappenedController,
                                  labelText: l10n.muhasabahWhatHappened,
                                  hintText: l10n.triggerContextHint,
                                  minLines: 1,
                                  maxLines: 3,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                PremiumTextField(
                                  controller: _whyHappenedController,
                                  labelText: l10n.muhasabahWhyHappened,
                                  hintText: l10n.whyHappenedHint,
                                  minLines: 1,
                                  maxLines: 3,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PremiumNumberField(
                                        controller: _targetAmountController,
                                        labelText: l10n.muhasabahTargetAmount,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: PremiumNumberField(
                                        controller: _completedAmountController,
                                        labelText:
                                            l10n.muhasabahCompletedAmount,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                PremiumTextField(
                                  controller: _preventionPlanController,
                                  labelText: l10n.muhasabahPreventionPlan,
                                  hintText: l10n.preventionPlanHint,
                                  minLines: 1,
                                  maxLines: 3,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                PremiumTextField(
                                  controller: _selfCorrectionNoteController,
                                  labelText: l10n.muhasabahPrivateNote,
                                  hintText: l10n.privateNoteHint,
                                  minLines: 2,
                                  maxLines: 5,
                                ),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    saveButton(
                      label: _editingCorrectionId != null
                          ? l10n.reflectionSaveChanges
                          : l10n.muhasabahSavePrivately,
                      icon: _editingCorrectionId != null
                          ? Icons.check_circle_outline
                          : Icons.security_outlined,
                      onPressed: () =>
                          _saveSelfCorrection(selectedDate, items, categories),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Pending Self-Corrections List ────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 3,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionTitle(l10n.muhasabahPendingCorrections),
                const SizedBox(height: AppSpacing.md),
                pendingAsync.when(
                  data: (allPending) {
                    final pendingLogs = [
                      for (final log in allPending)
                        if (!_hiddenLogIds.contains(log.id)) log,
                    ];
                    if (pendingLogs.isEmpty) {
                      return emptyCard(l10n.noPendingSelfCorrections);
                    }

                    return Column(
                      children: [
                        for (final log in pendingLogs) ...[
                          _PendingCorrectionCard(
                            log: log,
                            dateText: _formatDate(log.logDate, l10n),
                            canChange: _canChange(log),
                            onTap: () => _showEntryDetails(log),
                            onDone: () =>
                                _setCorrectionStatus(log.id, done: true),
                            onSkip: () =>
                                _setCorrectionStatus(log.id, done: false),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    );
                  },
                  error: (err, _) => PremiumErrorCard(message: err.toString()),
                  loading: () => PremiumLoadingCard(accentColor: accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Recent History List ──────────────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 4,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionTitle(l10n.muhasabahRecentHistory),
                const SizedBox(height: AppSpacing.md),
                historyAsync.when(
                  data: (allHistory) {
                    final historyLogs = [
                      for (final log in allHistory)
                        if (!_hiddenLogIds.contains(log.id)) log,
                    ];
                    if (historyLogs.isEmpty) {
                      return emptyCard(l10n.noRecentSelfCorrections);
                    }
                    final shown = historyLogs
                        .take(_correctionHistoryShown)
                        .toList();

                    return Column(
                      children: [
                        for (final log in shown) ...[
                          PremiumCard(
                            onTap: () => _showEntryDetails(log),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        log.mistakeText ?? l10n.unknownMistake,
                                        style: textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    statusBadge(
                                      _statusLabel(log.correctionStatus, l10n),
                                      statusColor(log.correctionStatus),
                                    ),
                                  ],
                                ),
                                if ((log.correctionActionText ?? '')
                                    .trim()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '${l10n.actionPrefix}${log.correctionActionText}',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.xs),
                                dateLine(log.logDate),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (historyLogs.length > shown.length)
                          showMoreButton(
                            () => setState(
                              () => _correctionHistoryShown += _historyPageStep,
                            ),
                          ),
                      ],
                    );
                  },
                  error: (err, _) => PremiumErrorCard(message: err.toString()),
                  loading: () => PremiumLoadingCard(accentColor: accent),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _formatDate(DateTime date, AppLocalizations l10n) {
  return AppTimeFormatter.localizeDigits(
    DateFormat.yMMMd(l10n.localeName).format(date),
    l10n.localeName,
  );
}

String? _localizedNumber(int? value, AppLocalizations l10n) {
  if (value == null) return null;
  return AppTimeFormatter.localizeDigits('$value', l10n.localeName);
}

/// The "deeper reflection" fields, kept as JSON in the log's note (an older
/// plain note is the private note).
typedef _DeeperNote = ({
  String gratitude,
  String lessons,
  String goodDeeds,
  String mistakes,
  String privateNote,
  bool hasAny,
});

_DeeperNote _parseDeeperNote(String? note) {
  String gratitude = '';
  String lessons = '';
  String goodDeeds = '';
  String mistakes = '';
  String privateNote = '';
  final raw = note?.trim() ?? '';
  if (raw.startsWith('{')) {
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        String field(String key) => (parsed[key] as String?)?.trim() ?? '';
        gratitude = field('gratitude');
        lessons = field('lessonsLearned');
        goodDeeds = field('goodDeeds');
        mistakes = field('mistakesNoticed');
        privateNote = field('privateNote');
      }
    } catch (_) {
      privateNote = raw;
    }
  } else {
    privateNote = raw;
  }
  return (
    gratitude: gratitude,
    lessons: lessons,
    goodDeeds: goodDeeds,
    mistakes: mistakes,
    privateNote: privateNote,
    hasAny: [
      gratitude,
      lessons,
      goodDeeds,
      mistakes,
      privateNote,
    ].any((value) => value.isNotEmpty),
  );
}

class _PresetChips extends StatelessWidget {
  const _PresetChips({
    required this.presets,
    required this.isSelected,
    required this.onTap,
  });

  final List<_Preset> presets;
  final bool Function(_Preset preset) isSelected;
  final void Function(_Preset preset) onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.tokens.reflectionAccent;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final preset in presets)
          PremiumSelectablePill(
            label: preset.label,
            icon: preset.icon,
            selected: isSelected(preset),
            accent: accent,
            dense: true,
            onTap: () => onTap(preset),
          ),
      ],
    );
  }
}

class _PendingCorrectionCard extends StatelessWidget {
  const _PendingCorrectionCard({
    required this.log,
    required this.dateText,
    required this.canChange,
    required this.onTap,
    required this.onDone,
    required this.onSkip,
  });

  final GunahLog log;
  final String dateText;
  final bool canChange;
  final VoidCallback onTap;
  final VoidCallback onDone;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.reflectionAccent,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.mistakeText ?? l10n.unknownMistake,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
                if ((log.correctionActionText ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${l10n.actionPrefix}${log.correctionActionText}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  dateText,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          if (canChange) ...[
            const SizedBox(width: AppSpacing.sm),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.success,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: onDone,
                  icon: const Icon(Icons.check_circle_outline, size: 14),
                  label: Text(
                    l10n.muhasabahDone,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.textSecondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    side: BorderSide(color: tokens.borderColor),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: onSkip,
                  icon: const Icon(Icons.cancel_outlined, size: 14),
                  label: Text(
                    l10n.muhasabahSkipped,
                    style: const TextStyle(fontSize: 12),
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

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? tokens.reflectionAccent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md - 2),
        ),
        child: Text(
          label,
          style: textTheme.labelLarge?.copyWith(
            color: isSelected ? tokens.reflectionAccent : tokens.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
