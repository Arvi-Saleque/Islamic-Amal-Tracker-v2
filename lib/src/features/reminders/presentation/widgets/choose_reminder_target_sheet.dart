import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/reminders_providers.dart';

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

  Widget _buildTypeSelection(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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

  ChooseReminderTargetResult({
    this.targetType,
    this.targetId,
    this.title,
    this.accentColor,
    this.icon,
    this.openComposer = false,
  });
}
