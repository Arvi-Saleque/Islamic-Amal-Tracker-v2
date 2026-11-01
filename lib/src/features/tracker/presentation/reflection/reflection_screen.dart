import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/tracker_repository.dart';
import 'providers/selected_reflection_date_controller.dart';
import 'widgets/reflection_date_switcher.dart';
import 'widgets/reflection_screen_header.dart';

export 'models/reflection_item_action.dart';
export 'providers/selected_reflection_date_controller.dart';
export 'sheets/add_edit_reflection_sheet.dart';
export 'sheets/log_reflection_sheet.dart';
export 'widgets/reflection_dashboard.dart';
export 'widgets/reflection_date_switcher.dart';
export 'widgets/reflection_item_card.dart';
export 'widgets/reflection_item_menu.dart';
export 'widgets/reflection_list_title.dart';
export 'widgets/reflection_screen_header.dart';
export 'widgets/status_pill.dart';

import '../../../../core/onboarding/presentation/iam_showcase_target.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import 'reflection_showcase.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../focus/presentation/reflection_time_summary.dart';
import '../../../screen_time/presentation/screen_time_section.dart';

class ReflectionScreen extends ConsumerStatefulWidget {
  const ReflectionScreen({super.key});

  @override
  ConsumerState<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends ConsumerState<ReflectionScreen> {
  int _activeTab = 0; // 0 = Daily Reflection, 1 = Self-Correction
  bool _saving = false;

  // Tab 1: Daily Reflection Controllers & State
  String? _selectedMood;
  final _customMoodController = TextEditingController();
  final _shortNoteController = TextEditingController();
  String? _selectedIntention;
  final _customIntentionController = TextEditingController();
  bool _showDeeperReflection = false;

  // Deeper reflection fields
  final _gratitudeController = TextEditingController();
  final _lessonsLearnedController = TextEditingController();
  final _goodDeedsController = TextEditingController();
  final _mistakesNoticedController = TextEditingController();
  final _privateNoteController = TextEditingController();

  // Tab 2: Self-Correction Controllers & State
  String? _selectedMistakePreset;
  final _mistakeTextController = TextEditingController();
  String? _selectedActionPreset;
  final _correctionActionTextController = TextEditingController();
  String _correctionStatus = 'planned'; // planned, done, skipped
  bool _showSelfCorrectionDetails = false;

  // Self-Correction details
  final _whatHappenedController = TextEditingController();
  final _whyHappenedController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _completedAmountController = TextEditingController();
  final _preventionPlanController = TextEditingController();
  final _selfCorrectionNoteController = TextEditingController();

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

  List<Map<String, String>> _getMoodPresets(AppLocalizations l10n) => [
    {'key': 'peaceful', 'label': l10n.moodPeaceful},
    {'key': 'grateful', 'label': l10n.moodGrateful},
    {'key': 'struggling', 'label': l10n.moodStruggling},
    {'key': 'guilty', 'label': l10n.moodGuilty},
    {'key': 'motivated', 'label': l10n.moodMotivated},
    {'key': 'tired', 'label': l10n.moodTired},
    {'key': 'hopeful', 'label': l10n.moodHopeful},
    {'key': 'custom', 'label': l10n.moodCustom},
  ];

  List<String> _getIntentionPresets(AppLocalizations l10n) => [
    l10n.intentionFajr,
    l10n.intentionQuran,
    l10n.intentionAnger,
    l10n.intentionTime,
    l10n.intentionDhikr,
    l10n.intentionPatient,
    l10n.moodCustom,
  ];

  List<String> _getMistakePresets(AppLocalizations l10n) => [
    l10n.mistakeAnger,
    l10n.mistakeBackbiting,
    l10n.mistakeLie,
    l10n.mistakeTime,
    l10n.mistakePrayer,
    l10n.mistakeDelayed,
    l10n.mistakeHabit,
    l10n.mistakeDisrespect,
    l10n.mistakeJealousy,
    l10n.moodCustom,
  ];

  List<String> _getActionPresets(AppLocalizations l10n) => [
    l10n.actionIstighfar,
    l10n.actionNafl,
    l10n.actionCharity,
    l10n.actionQuran,
    l10n.actionDhikr,
    l10n.actionApology,
    l10n.actionHelp,
    l10n.actionFasting,
    l10n.moodCustom,
  ];

  @override
  void dispose() {
    _customMoodController.dispose();
    _shortNoteController.dispose();
    _customIntentionController.dispose();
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

  void _populateDailyReflection(
    GunahLog? log,
    DateTime date,
    AppLocalizations l10n,
  ) {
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
      if (log != null) {
        final moodStr = log.mood ?? '';
        final lowerMood = moodStr.toLowerCase();
        final matchesPreset = _getMoodPresets(
          l10n,
        ).any((m) => m['key'] == lowerMood);
        if (matchesPreset) {
          _selectedMood = lowerMood;
          _customMoodController.text = '';
        } else if (moodStr.isNotEmpty) {
          _selectedMood = 'custom';
          _customMoodController.text = moodStr;
        } else {
          _selectedMood = null;
          _customMoodController.text = '';
        }

        _shortNoteController.text = log.shortNote ?? '';

        final intentionStr = log.tomorrowIntention ?? '';
        final matchesIntention = _getIntentionPresets(
          l10n,
        ).any((i) => i.toLowerCase() == intentionStr.toLowerCase());
        if (matchesIntention) {
          _selectedIntention = _getIntentionPresets(
            l10n,
          ).firstWhere((i) => i.toLowerCase() == intentionStr.toLowerCase());
          _customIntentionController.text = '';
        } else if (intentionStr.isNotEmpty) {
          _selectedIntention = 'Custom';
          _customIntentionController.text = intentionStr;
        } else {
          _selectedIntention = null;
          _customIntentionController.text = '';
        }

        if (log.note != null && log.note!.trim().startsWith('{')) {
          try {
            final parsed = jsonDecode(log.note!);
            _gratitudeController.text = parsed['gratitude'] ?? '';
            _lessonsLearnedController.text = parsed['lessonsLearned'] ?? '';
            _goodDeedsController.text = parsed['goodDeeds'] ?? '';
            _mistakesNoticedController.text = parsed['mistakesNoticed'] ?? '';
            _privateNoteController.text = parsed['privateNote'] ?? '';
          } catch (_) {
            _gratitudeController.text = '';
            _lessonsLearnedController.text = '';
            _goodDeedsController.text = '';
            _mistakesNoticedController.text = '';
            _privateNoteController.text = log.note ?? '';
          }
        } else {
          _gratitudeController.text = '';
          _lessonsLearnedController.text = '';
          _goodDeedsController.text = '';
          _mistakesNoticedController.text = '';
          _privateNoteController.text = log.note ?? '';
        }
      } else {
        _selectedMood = null;
        _customMoodController.text = '';
        _shortNoteController.text = '';
        _selectedIntention = null;
        _customIntentionController.text = '';
        _gratitudeController.text = '';
        _lessonsLearnedController.text = '';
        _goodDeedsController.text = '';
        _mistakesNoticedController.text = '';
        _privateNoteController.text = '';
      }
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

  Future<String> _getOrCreateTrackerItemForMistake(
    WidgetRef ref,
    String mistakeText,
    List<TrackerItem> dayItems,
    List<TrackerCategory> categories,
  ) async {
    final items = await _withActiveItems(ref, dayItems);
    final title = mistakeText.trim();
    TrackerItem? existing;
    for (final item in items) {
      if (item.title.toLowerCase() == title.toLowerCase()) {
        existing = item;
        break;
      }
    }
    if (existing != null) {
      return existing.id;
    }

    final category = categories.firstWhere(
      (c) =>
          title.toLowerCase().contains(c.name.toLowerCase()) ||
          c.name.toLowerCase() == 'custom',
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
          title: title,
          trackerType: TrackerType.reflection,
          iconKey: 'lock',
          colorToken: 'reflection',
        );
  }

  void _onMistakeTextChanged(String text, AppLocalizations l10n) {
    final match = _getMistakePresets(l10n).firstWhere(
      (p) => p.toLowerCase() == text.trim().toLowerCase(),
      orElse: () => '',
    );
    setState(() {
      if (match.isNotEmpty && match != 'Custom') {
        _selectedMistakePreset = match;
      } else if (text.trim().isEmpty) {
        _selectedMistakePreset = null;
      } else {
        _selectedMistakePreset = 'Custom';
      }
    });
  }

  void _onActionTextChanged(String text, AppLocalizations l10n) {
    final match = _getActionPresets(l10n).firstWhere(
      (p) => p.toLowerCase() == text.trim().toLowerCase(),
      orElse: () => '',
    );
    setState(() {
      if (match.isNotEmpty && match != 'Custom') {
        _selectedActionPreset = match;
      } else if (text.trim().isEmpty) {
        _selectedActionPreset = null;
      } else {
        _selectedActionPreset = 'Custom';
      }
    });
  }

  Future<void> _saveDailyReflection(
    DateTime date,
    List<TrackerItem> items,
    List<TrackerCategory> categories,
  ) async {
    final l10n = AppLocalizations.of(context);
    final moodValue = _selectedMood == 'custom'
        ? _customMoodController.text.trim()
        : _selectedMood;
    final intentionValue = _selectedIntention == 'Custom'
        ? _customIntentionController.text.trim()
        : _selectedIntention;

    if (moodValue == null || moodValue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reflectionStatusRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    if (_shortNoteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reflectionNameRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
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
            tomorrowIntention: intentionValue ?? '',
            note: encodedNote,
            isPrivate: true,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.save),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reflectionNameRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final itemId = await _getOrCreateTrackerItemForMistake(
        ref,
        mistakeText,
        items,
        categories,
      );
      final correctionActionText = _correctionActionTextController.text.trim();
      final triggerReason = _whatHappenedController.text.trim();
      final whyNote = _whyHappenedController.text.trim();
      final targetVal = int.tryParse(_targetAmountController.text.trim());
      final completedVal = int.tryParse(_completedAmountController.text.trim());
      final preventionPlan = _preventionPlanController.text.trim();
      final extraNote = _selfCorrectionNoteController.text.trim();

      DateTime? completedAt;
      if (_correctionStatus == 'done') {
        completedAt = DateTime.now();
      }

      await ref
          .read(trackerRepositoryProvider)
          .setGunahReflection(
            trackerItemId: itemId,
            date: date,
            status: GunahStatus.needsReflection,
            reflectionType: 'self_correction',
            mistakeType: _selectedMistakePreset == 'Custom'
                ? null
                : _selectedMistakePreset,
            mistakeText: mistakeText,
            correctionActionType: _selectedActionPreset == 'Custom'
                ? null
                : _selectedActionPreset,
            correctionActionText: correctionActionText.isEmpty
                ? null
                : correctionActionText,
            correctionStatus: _correctionStatus,
            correctionTarget: targetVal,
            correctionCompletedCount: completedVal,
            correctionCompletedAt: completedAt,
            triggerReason: triggerReason.isEmpty ? null : triggerReason,
            note: whyNote.isEmpty ? null : whyNote,
            preventionPlan: preventionPlan.isEmpty ? null : preventionPlan,
            extraPrivateNote: extraNote.isEmpty ? null : extraNote,
            isPrivate: true,
          );

      _resetSelfCorrectionForm();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.save),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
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
    _selectedMistakePreset = null;
    _selectedActionPreset = null;
    _correctionStatus = 'planned';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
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

    // Trigger daily reflection populate when data loads or switches date
    GunahLog? dailyLog;
    if (logsAsync.value != null && logsAsync.value!.isNotEmpty) {
      dailyLog = logsAsync.value!.first;
    }
    _populateDailyReflection(dailyLog, selectedDate, l10n);

    final items = itemsAsync.value ?? const [];
    final categories = categoriesAsync.value ?? const [];

    final moodPresetsList = _getMoodPresets(l10n);
    final mistakePresetsList = _getMistakePresets(l10n);
    final actionPresetsList = _getActionPresets(l10n);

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

        // Custom Premium Tab Bar Selector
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
          // ── TAB 1: Daily Reflection ──────────────────────────────────────────
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 3,
                  tourId: ShowcaseTourId.reflection,
                  child: PremiumDropdownField<Map<String, String>>(
                    labelText: l10n.muhasabahMood,
                    value: moodPresetsList
                        .cast<Map<String, String>?>()
                        .firstWhere(
                          (m) => m?['key'] == _selectedMood,
                          orElse: () => null,
                        ),
                    items: moodPresetsList,
                    itemLabelBuilder: (mood) => mood['label']!,
                    onChanged: (val) {
                      setState(() {
                        _selectedMood = val?['key'];
                      });
                    },
                  ),
                ),
                if (_selectedMood == 'custom') ...[
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _customMoodController,
                    labelText: l10n.customMoodLabel,
                    hintText: l10n.customMoodHint,
                    prefixIcon: Icons.edit_note,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 4,
                  tourId: ShowcaseTourId.reflection,
                  child: PremiumTextField(
                    controller: _shortNoteController,
                    labelText: l10n.muhasabahShortNote,
                    hintText: l10n.shortNoteHint,
                    minLines: 2,
                    maxLines: 5,
                    prefixIcon: Icons.description_outlined,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 5,
                  tourId: ShowcaseTourId.reflection,
                  child: PremiumDropdownField<String>(
                    labelText: l10n.reflectionIntention,
                    value:
                        _getIntentionPresets(l10n).contains(_selectedIntention)
                        ? _selectedIntention
                        : null,
                    items: _getIntentionPresets(l10n),
                    itemLabelBuilder: (intention) => intention,
                    onChanged: (val) {
                      setState(() {
                        _selectedIntention = val;
                        if (val != 'Custom' && val != null) {
                          _customIntentionController.text = val;
                        } else {
                          _customIntentionController.clear();
                        }
                      });
                    },
                  ),
                ),
                if (_selectedIntention == 'Custom' ||
                    _selectedIntention != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _customIntentionController,
                    labelText: l10n.intentionDetailsLabel,
                    hintText: l10n.reflectionIntentionHint,
                    prefixIcon: Icons.flag_outlined,
                    onChanged: (text) {
                      final matches = _getIntentionPresets(l10n).any(
                        (i) => i.toLowerCase() == text.trim().toLowerCase(),
                      );
                      if (!matches && text.trim().isNotEmpty) {
                        setState(() => _selectedIntention = 'Custom');
                      }
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                // Collapsible deeper reflection
                ReflectionShowcase.buildTarget(
                  context,
                  stepIndex: 6,
                  tourId: ShowcaseTourId.reflection,
                  child: InkWell(
                    onTap: () => setState(
                      () => _showDeeperReflection = !_showDeeperReflection,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _showDeeperReflection
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: tokens.reflectionAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            l10n.muhasabahDeeperReflection,
                            style: TextStyle(
                              color: tokens.reflectionAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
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

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.reflectionAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _saveDailyReflection(
                            selectedDate,
                            items,
                            categories,
                          ),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(l10n.muhasabahSaveReflection),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Recent Daily Reflections ─────────────────────────────────────────
          Text(
            l10n.muhasabahRecentHistory,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          dailyHistoryAsync.when(
            data: (dailyLogs) {
              if (dailyLogs.isEmpty) {
                return PremiumCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        l10n.noRecentDailyReflections,
                        style: TextStyle(color: tokens.textSecondary),
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dailyLogs.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final log = dailyLogs[index];
                  final dateStr = DateFormat.yMMMd().format(log.logDate);
                  final mood = log.mood ?? l10n.unknownMood;
                  final shortNote = log.shortNote ?? '';

                  return PremiumCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                shortNote.isNotEmpty ? shortNote : l10n.noNote,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.reflectionAccent.withValues(
                                  alpha: 0.12,
                                ),
                                border: Border.all(
                                  color: tokens.reflectionAccent.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: Text(
                                mood,
                                style: TextStyle(
                                  color: tokens.reflectionAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (log.tomorrowIntention != null &&
                            log.tomorrowIntention!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${l10n.intentionPrefix}${log.tomorrowIntention}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          dateStr,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            error: (err, _) => PremiumErrorCard(message: err.toString()),
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.reflectionAccent),
          ),
        ] else ...[
          // ── TAB 2: Self-Correction ──────────────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 2,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumDropdownField<String>(
                    labelText: l10n.mistakePresetLabel,
                    value: mistakePresetsList.contains(_selectedMistakePreset)
                        ? _selectedMistakePreset
                        : null,
                    items: mistakePresetsList,
                    itemLabelBuilder: (mistake) => mistake,
                    onChanged: (val) {
                      setState(() {
                        _selectedMistakePreset = val;
                        if (val != 'Custom' && val != null) {
                          _mistakeTextController.text = val;
                        } else {
                          _mistakeTextController.clear();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _mistakeTextController,
                    labelText: l10n.muhasabahMistakeOrSin,
                    hintText: l10n.mistakeWhatHappenedHint,
                    prefixIcon: Icons.error_outline,
                    onChanged: (val) => _onMistakeTextChanged(val, l10n),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  PremiumDropdownField<String>(
                    labelText: l10n.correctionActionPresetLabel,
                    value: actionPresetsList.contains(_selectedActionPreset)
                        ? _selectedActionPreset
                        : null,
                    items: actionPresetsList,
                    itemLabelBuilder: (act) => act,
                    onChanged: (val) {
                      setState(() {
                        _selectedActionPreset = val;
                        if (val != 'Custom' && val != null) {
                          _correctionActionTextController.text = val;
                        } else {
                          _correctionActionTextController.clear();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _correctionActionTextController,
                    labelText: l10n.muhasabahCorrectionAction,
                    hintText: l10n.actionPlanHint,
                    prefixIcon: Icons.build_circle_outlined,
                    onChanged: (val) => _onActionTextChanged(val, l10n),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Text(
                    l10n.reflectionStatus,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (final status in ['planned', 'done', 'skipped'])
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: PremiumSelectablePill(
                            label: status == 'planned'
                                ? l10n.muhasabahPlanned
                                : status == 'done'
                                ? l10n.muhasabahDone
                                : l10n.muhasabahSkipped,
                            selected: _correctionStatus == status,
                            accent: status == 'done'
                                ? tokens.success
                                : status == 'skipped'
                                ? tokens.textSecondary.withValues(alpha: 0.5)
                                : tokens.reflectionAccent,
                            dense: true,
                            onTap: () =>
                                setState(() => _correctionStatus = status),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Collapsible Self-Correction Details
                  const SizedBox(
                    height: AppSpacing.md,
                  ), // Spacing to separate sections nicely
                  InkWell(
                    onTap: () => setState(
                      () => _showSelfCorrectionDetails =
                          !_showSelfCorrectionDetails,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _showSelfCorrectionDetails
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: tokens.reflectionAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            l10n.muhasabahMoreDetails,
                            style: TextStyle(
                              color: tokens.reflectionAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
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
                                      labelText: l10n.muhasabahCompletedAmount,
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

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.reflectionAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _saving
                          ? null
                          : () => _saveSelfCorrection(
                              selectedDate,
                              items,
                              categories,
                            ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.security_outlined),
                      label: Text(l10n.muhasabahSavePrivately),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Pending Self-Corrections List ──────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 3,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.muhasabahPendingCorrections,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                pendingAsync.when(
                  data: (pendingLogs) {
                    if (pendingLogs.isEmpty) {
                      return PremiumCard(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Text(
                              l10n.noPendingSelfCorrections,
                              style: TextStyle(color: tokens.textSecondary),
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: pendingLogs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final log = pendingLogs[index];
                        final dateStr = DateFormat.yMMMd().format(log.logDate);
                        return PremiumCard(
                          accent: tokens.reflectionAccent,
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
                                    if (log.correctionActionText != null &&
                                        log
                                            .correctionActionText!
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
                                    Text(
                                      dateStr,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: tokens.textSecondary.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                                    onPressed: () => ref
                                        .read(trackerRepositoryProvider)
                                        .markSelfCorrectionDone(log.id),
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 14,
                                    ),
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
                                      side: BorderSide(
                                        color: tokens.borderColor,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                    onPressed: () => ref
                                        .read(trackerRepositoryProvider)
                                        .markSelfCorrectionSkipped(log.id),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 14,
                                    ),
                                    label: Text(
                                      l10n.muhasabahSkipped,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  error: (err, _) => PremiumErrorCard(message: err.toString()),
                  loading: () =>
                      PremiumLoadingCard(accentColor: tokens.reflectionAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Recent History List ────────────────────────────────────────────
          ReflectionShowcase.buildTarget(
            context,
            stepIndex: 4,
            tourId: ShowcaseTourId.reflectionSelfCorrection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.muhasabahRecentHistory,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                historyAsync.when(
                  data: (historyLogs) {
                    if (historyLogs.isEmpty) {
                      return PremiumCard(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Text(
                              l10n.noRecentSelfCorrections,
                              style: TextStyle(color: tokens.textSecondary),
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: historyLogs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final log = historyLogs[index];
                        final dateStr = DateFormat.yMMMd().format(log.logDate);
                        final status = log.correctionStatus ?? 'planned';
                        final statusColor = status == 'done'
                            ? tokens.success
                            : status == 'skipped'
                            ? tokens.textSecondary.withValues(alpha: 0.5)
                            : tokens.reflectionAccent;

                        return PremiumCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(
                                        alpha: 0.12,
                                      ),
                                      border: Border.all(
                                        color: statusColor.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                    ),
                                    child: Text(
                                      status == 'planned'
                                          ? l10n.muhasabahPlanned
                                          : status == 'done'
                                          ? l10n.muhasabahDone
                                          : l10n.muhasabahSkipped,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (log.correctionActionText != null &&
                                  log.correctionActionText!.isNotEmpty) ...[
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
                                dateStr,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                  error: (err, _) => PremiumErrorCard(message: err.toString()),
                  loading: () =>
                      PremiumLoadingCard(accentColor: tokens.reflectionAccent),
                ),
              ],
            ),
          ),
        ],
      ],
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
