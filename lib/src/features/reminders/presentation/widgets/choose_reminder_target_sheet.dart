import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/id_generator_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_category_repository.dart';
import '../../data/reminder_presets.dart';
import '../controllers/reminder_sheet_submit_controller.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';
import '../providers/reminders_providers.dart';
import 'more_presets_sheet.dart';
import 'preset_reminder_preview_sheet.dart';

class ChooseReminderTargetSheet extends ConsumerStatefulWidget {
  const ChooseReminderTargetSheet({
    this.initialType,
    this.initialSearchQuery,
    super.key,
  });

  final ReminderTargetType? initialType;
  final String? initialSearchQuery;

  @override
  ConsumerState<ChooseReminderTargetSheet> createState() =>
      _ChooseReminderTargetSheetState();
}

class _ChooseReminderTargetSheetState
    extends ConsumerState<ChooseReminderTargetSheet> {
  ReminderTargetType? _selectedType;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    if (widget.initialSearchQuery != null) {
      _searchQuery = widget.initialSearchQuery!.toLowerCase();
      _searchController.text = widget.initialSearchQuery!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.pageBackground,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, tokens, l10n),
            Divider(height: 1, color: tokens.dividerColor),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_selectedType == null)
                      _buildTypeSelection(context, tokens, l10n),
                    if (_selectedType != null) ...[
                      if (_selectedType != ReminderTargetType.prayer) ...[
                        PremiumTextField(
                          controller: _searchController,
                          hintText: l10n.searchTrackerOrDua,
                          prefixIcon: Icons.search_rounded,
                          onChanged: (val) =>
                              setState(() => _searchQuery = val.toLowerCase()),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      _buildItemList(context, tokens, l10n),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
      ),
      child: Row(
        children: [
          if (_selectedType != null) ...[
            IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: tokens.textSecondary),
              onPressed: () {
                setState(() {
                  _selectedType = null;
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              _selectedType == null
                  ? l10n.step1TargetType
                  : l10n.step2SelectTarget,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Color _getColorFromToken(AppThemeTokens tokens, String? colorToken) {
    return switch (colorToken) {
      'settings' => tokens.settingsAccent,
      'prayer' => tokens.prayer,
      'amal' => tokens.amal,
      'dua' => tokens.dua,
      'reading' => tokens.primaryAccent,
      _ => tokens.settingsAccent,
    };
  }

  IconData _getIconFromKey(String? iconKey) {
    return switch (iconKey) {
      'mosque_rounded' => Icons.mosque_rounded,
      'restaurant_rounded' => Icons.restaurant_rounded,
      'wb_sunny_rounded' => Icons.wb_sunny_rounded,
      'brightness_5_rounded' => Icons.brightness_5_rounded,
      'nights_stay_rounded' => Icons.nights_stay_rounded,
      'menu_book_rounded' => Icons.menu_book_rounded,
      'auto_stories_rounded' => Icons.auto_stories_rounded,
      'favorite_rounded' => Icons.favorite_rounded,
      'volunteer_activism_rounded' => Icons.volunteer_activism_rounded,
      _ => Icons.notifications_none_outlined,
    };
  }

  String _getLocalizedPresetTitle(AppLocalizations l10n, String titleKey) {
    return switch (titleKey) {
      'tahajjudReminder' => l10n.tahajjudReminder,
      'suhurReminder' => l10n.suhurReminder,
      'chashtDuhaReminder' => l10n.chashtDuhaReminder,
      'morningAzkarReminder' => l10n.morningAzkarReminder,
      'eveningAzkarReminder' => l10n.eveningAzkarReminder,
      'fridaySurahKahfReminder' => l10n.fridaySurahKahfReminder,
      'dailyQuranReminder' => l10n.dailyQuranReminder,
      'istighfarReminder' => l10n.istighfarReminder,
      'salawatReminder' => l10n.salawatReminder,
      'sadaqahReminder' => l10n.sadaqahReminder,
      _ => titleKey,
    };
  }

  String _getLocalizedPresetNote(AppLocalizations l10n, String noteKey) {
    return switch (noteKey) {
      'tahajjudReminderNote' => l10n.tahajjudReminderNote,
      'suhurReminderNote' => l10n.suhurReminderNote,
      'chashtDuhaReminderNote' => l10n.chashtDuhaReminderNote,
      'morningAzkarReminderNote' => l10n.morningAzkarReminderNote,
      'eveningAzkarReminderNote' => l10n.eveningAzkarReminderNote,
      'fridaySurahKahfReminderNote' => l10n.fridaySurahKahfReminderNote,
      'dailyQuranReminderNote' => l10n.dailyQuranReminderNote,
      'istighfarReminderNote' => l10n.istighfarReminderNote,
      'salawatReminderNote' => l10n.salawatReminderNote,
      'sadaqahReminderNote' => l10n.sadaqahReminderNote,
      _ => noteKey,
    };
  }

  String _getScheduleSummary(
    BuildContext context,
    AppLocalizations l10n,
    ReminderPreset preset,
  ) {
    if (preset.scheduleType == ReminderScheduleType.beforePrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মি: পূর্বে ($localizedPrayer)'
          : '${preset.offsetMinutes}m before $localizedPrayer';
    } else if (preset.scheduleType == ReminderScheduleType.afterPrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মি: পর ($localizedPrayer)'
          : '${preset.offsetMinutes}m after $localizedPrayer';
    } else {
      final hour = preset.defaultHour ?? 9;
      final minute = preset.defaultMinute ?? 0;
      final time = TimeOfDay(hour: hour, minute: minute);
      return time.format(context);
    }
  }

  String _getLocalizedPrayer(
    BuildContext context,
    AppLocalizations l10n,
    String prayerKey,
  ) {
    return switch (prayerKey.toLowerCase()) {
      'fajr' => l10n.prayerFajr,
      'dhuhr' => l10n.prayerDhuhr,
      'asr' => l10n.prayerAsr,
      'maghrib' => l10n.prayerMaghrib,
      'isha' => l10n.prayerIsha,
      _ => prayerKey,
    };
  }

  Future<void> _openMorePresets(BuildContext context) async {
    final result = await showDialog<ChooseReminderTargetResult>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const MorePresetsSheet(),
    );
    if (result != null && context.mounted) {
      Navigator.of(context).pop(result);
    }
  }

  Future<void> _handlePresetTap(
    BuildContext context,
    WidgetRef ref,
    ReminderPreset preset,
  ) async {
    final result = await showDialog<PresetReminderPreviewResult>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PresetReminderPreviewSheet(preset: preset),
    );

    if (!context.mounted || result == null) return;

    if (result.saveDirectly) {
      // 1. Ensure Worship category exists
      final categoryRepo = ref.read(reminderCategoryRepositoryProvider);
      await categoryRepo.ensureDefaultReminderCategories();
      final categories = await categoryRepo.getReminderCategories();
      final worshipCategory = categories.firstWhere(
        (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
        orElse: () => categories.first,
      );

      // 2. Generate targetId
      final targetId = ref.read(idGeneratorProvider).newId();

      // 3. Construct form state
      final defaultHour = preset.defaultHour ?? 9;
      final defaultMinute = preset.defaultMinute ?? 0;
      final form = ReminderFormState(
        selectedTime: TimeOfDay(hour: defaultHour, minute: defaultMinute),
        selectedDays: preset.weekdays?.toSet() ?? <int>{},
        mode: preset.scheduleType == ReminderScheduleType.beforePrayer
            ? ReminderMode.beforePrayer
            : (preset.scheduleType == ReminderScheduleType.afterPrayer
                  ? ReminderMode.afterPrayer
                  : ReminderMode.fixedTime),
        anchorPrayer: preset.prayerAnchor ?? 'fajr',
        offsetMinutes: preset.offsetMinutes ?? 15,
        saving: false,
      );

      final l10n = AppLocalizations.of(context);
      final presetTitle = _getLocalizedPresetTitle(l10n, preset.titleKey);
      final presetNote = _getLocalizedPresetNote(l10n, preset.defaultNoteKey);

      final submitResult = await ReminderSheetSubmitController(ref).save(
        form: form,
        targetType: ReminderTargetType.custom,
        targetId: targetId,
        title: presetTitle,
        note: presetNote,
        categoryId: worshipCategory.id,
      );

      if (context.mounted) {
        if (submitResult == ReminderSubmitResult.saved) {
          Navigator.of(
            context,
          ).pop(ChooseReminderTargetResult(presetSavedDirectly: true));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.notificationsBlocked),
              backgroundColor: context.tokens.dangerColor,
            ),
          );
        }
      }
    } else if (result.editSchedule) {
      final categoryRepo = ref.read(reminderCategoryRepositoryProvider);
      await categoryRepo.ensureDefaultReminderCategories();
      final categories = await categoryRepo.getReminderCategories();
      final worshipCategory = categories.firstWhere(
        (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
        orElse: () => categories.first,
      );

      final l10n = AppLocalizations.of(context);
      final presetTitle = _getLocalizedPresetTitle(l10n, preset.titleKey);
      final presetNote = _getLocalizedPresetNote(l10n, preset.defaultNoteKey);
      final tokens = context.tokens;
      final accent = _getColorFromToken(tokens, preset.colorToken);
      final icon = _getIconFromKey(preset.iconKey);

      Navigator.of(context).pop(
        ChooseReminderTargetResult(
          targetType: ReminderTargetType.custom,
          targetId: ref.read(idGeneratorProvider).newId(),
          title: presetTitle,
          accentColor: accent,
          icon: icon,
          note: presetNote,
          categoryId: worshipCategory.id,
          initialScheduleType: preset.scheduleType.value,
          initialHour: preset.defaultHour,
          initialMinute: preset.defaultMinute,
          initialPrayerAnchor: preset.prayerAnchor,
          initialOffsetMinutes: preset.offsetMinutes,
          initialWeekdays: preset.weekdays,
        ),
      );
    }
  }

  Widget _buildTypeSelection(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    // We take the top 5 presets for quick horizontal scroll list
    final quickPresets = reminderPresets.take(5).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section A: Quick Presets
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.quickPresets,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              GestureDetector(
                onTap: () => _openMorePresets(context),
                child: Text(
                  l10n.morePresets,
                  style: TextStyle(
                    color: tokens.settingsAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 125,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: quickPresets.length + 1,
            itemBuilder: (context, index) {
              if (index == quickPresets.length) {
                // More Presets Card
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: InkWell(
                    onTap: () => _openMorePresets(context),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    child: Container(
                      width: 115,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.cardBackground,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(color: tokens.borderColor),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: tokens.settingsAccent.withValues(
                                alpha: 0.1,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: tokens.settingsAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            l10n.morePresets,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final preset = quickPresets[index];
              final accent = _getColorFromToken(tokens, preset.colorToken);
              final icon = _getIconFromKey(preset.iconKey);
              final title = _getLocalizedPresetTitle(l10n, preset.titleKey);
              final scheduleText = _getScheduleSummary(context, l10n, preset);

              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: InkWell(
                  onTap: () => _handlePresetTap(context, ref, preset),
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  child: Container(
                    width: 125,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: tokens.cardBackground,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(color: tokens.borderColor),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PremiumRoundIconBadge(
                          icon: icon,
                          accent: accent,
                          size: 36,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          scheduleText,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Section B: Create Manually
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 4),
          child: Text(
            l10n.createManually,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
        PremiumActionCard(
          title: l10n.typePrayer,
          subtitle: l10n.chooseReminderTarget,
          icon: Icons.mosque_rounded,
          accent: tokens.prayer,
          onTap: () =>
              setState(() => _selectedType = ReminderTargetType.prayer),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumActionCard(
          title: l10n.typeTracker,
          subtitle: l10n.chooseReminderTarget,
          icon: Icons.checklist_rounded,
          accent: tokens.amal,
          onTap: () =>
              setState(() => _selectedType = ReminderTargetType.trackerItem),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumActionCard(
          title: l10n.typeDua,
          subtitle: l10n.chooseReminderTarget,
          icon: Icons.menu_book_rounded,
          accent: tokens.dua,
          onTap: () =>
              setState(() => _selectedType = ReminderTargetType.duaEntry),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumActionCard(
          title: l10n.customReminder,
          subtitle: l10n.chooseReminderTarget,
          icon: Icons.label_rounded,
          accent: tokens.settingsAccent,
          onTap: () {
            Navigator.of(
              context,
            ).pop(ChooseReminderTargetResult(openComposer: true));
          },
        ),
      ],
    );
  }

  Widget _buildItemList(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    switch (_selectedType!) {
      case ReminderTargetType.prayer:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildItemCard(
              l10n.prayerFajr,
              PrayerName.fajr.value,
              Icons.mosque_rounded,
              tokens.prayer,
              ReminderTargetType.prayer,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildItemCard(
              l10n.prayerDhuhr,
              PrayerName.dhuhr.value,
              Icons.mosque_rounded,
              tokens.prayer,
              ReminderTargetType.prayer,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildItemCard(
              l10n.prayerAsr,
              PrayerName.asr.value,
              Icons.mosque_rounded,
              tokens.prayer,
              ReminderTargetType.prayer,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildItemCard(
              l10n.prayerMaghrib,
              PrayerName.maghrib.value,
              Icons.mosque_rounded,
              tokens.prayer,
              ReminderTargetType.prayer,
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildItemCard(
              l10n.prayerIsha,
              PrayerName.isha.value,
              Icons.mosque_rounded,
              tokens.prayer,
              ReminderTargetType.prayer,
            ),
          ],
        );
      case ReminderTargetType.trackerItem:
        final itemsAsync = ref.watch(activeTrackerItemsProvider);
        return itemsAsync.when(
          data: (items) {
            final filtered = items
                .where((i) => i.title.toLowerCase().contains(_searchQuery))
                .toList();
            if (filtered.isEmpty) return _buildEmptyState(l10n, tokens);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  _buildItemCard(
                    filtered[i].title,
                    filtered[i].id,
                    Icons.checklist_rounded,
                    tokens.amal,
                    ReminderTargetType.trackerItem,
                  ),
                  if (i < filtered.length - 1)
                    const SizedBox(height: AppSpacing.sm),
                ],
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Center(child: Text(e.toString())),
          ),
        );
      case ReminderTargetType.duaEntry:
        final duasAsync = ref.watch(activeDuaEntriesProvider);
        return duasAsync.when(
          data: (duas) {
            final filtered = duas
                .where(
                  (d) =>
                      d.title.toLowerCase().contains(_searchQuery) ||
                      d.arabicText.toLowerCase().contains(_searchQuery) ||
                      d.englishMeaning.toLowerCase().contains(_searchQuery) ||
                      (d.banglaMeaning?.toLowerCase().contains(_searchQuery) ??
                          false),
                )
                .toList();
            if (filtered.isEmpty) return _buildEmptyState(l10n, tokens);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  _buildItemCard(
                    filtered[i].title,
                    filtered[i].id,
                    Icons.menu_book_rounded,
                    tokens.dua,
                    ReminderTargetType.duaEntry,
                  ),
                  if (i < filtered.length - 1)
                    const SizedBox(height: AppSpacing.sm),
                ],
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Center(child: Text(e.toString())),
          ),
        );
      case ReminderTargetType.custom:
        return const SizedBox.shrink();
    }
  }

  Widget _buildEmptyState(AppLocalizations l10n, AppThemeTokens tokens) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: tokens.textMuted),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.noItemsFound,
              style: TextStyle(
                color: tokens.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(
    String title,
    String id,
    IconData icon,
    Color accent,
    ReminderTargetType targetType,
  ) {
    return PremiumListCard(
      leading: PremiumRoundIconBadge(icon: icon, accent: accent),
      title: title,
      accent: accent,
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: context.tokens.textMuted,
      ),
      onTap: () {
        Navigator.of(context).pop(
          ChooseReminderTargetResult(
            targetType: targetType,
            targetId: id,
            title: title,
            accentColor: accent,
            icon: icon,
          ),
        );
      },
    );
  }
}

class ChooseReminderTargetResult {
  final ReminderTargetType? targetType;
  final String? targetId;
  final String? title;
  final Color? accentColor;
  final IconData? icon;
  final bool openComposer;
  final bool presetSavedDirectly;
  final String? note;
  final String? categoryId;
  final String? initialScheduleType;
  final int? initialHour;
  final int? initialMinute;
  final String? initialPrayerAnchor;
  final int? initialOffsetMinutes;
  final List<int>? initialWeekdays;

  ChooseReminderTargetResult({
    this.targetType,
    this.targetId,
    this.title,
    this.accentColor,
    this.icon,
    this.openComposer = false,
    this.presetSavedDirectly = false,
    this.note,
    this.categoryId,
    this.initialScheduleType,
    this.initialHour,
    this.initialMinute,
    this.initialPrayerAnchor,
    this.initialOffsetMinutes,
    this.initialWeekdays,
  });
}
