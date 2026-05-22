import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/database/app_database.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/dua_search_helper.dart';
import 'dua_collection_card.dart';

class DuaCollectionSection extends StatelessWidget {
  const DuaCollectionSection({
    required this.selectedCollectionId,
    required this.onCollectionSelected,
    this.entries = const [],
    this.states = const [],
    this.reminders = const [],
    this.categories = const [],
    super.key,
  });

  final String? selectedCollectionId;
  final ValueChanged<String?> onCollectionSelected;
  final List<DuaEntry> entries;
  final List<DuaUserState> states;
  final List<ReminderRule> reminders;
  final List<DuaCategory> categories;

  int? _getCollectionCount(String id) {
    if (entries.isEmpty) return null;

    final statesByDuaId = {for (final s in states) s.duaId: s};
    final remindersByDuaId = {for (final r in reminders) r.targetId: r};

    int count = 0;
    for (final entry in entries) {
      bool matches = false;
      String categoryName = '';
      for (final c in categories) {
        if (c.id == entry.categoryId) {
          categoryName = c.name;
          break;
        }
      }

      if (id == '__collection_saved__') {
        matches = statesByDuaId[entry.id]?.isFavorite ?? false;
      } else if (id == '__collection_reminders__') {
        matches = remindersByDuaId[entry.id]?.isEnabled ?? false;
      } else if (id == '__collection_quranic__') {
        matches = DuaSearchHelper.matchesQuranicCollection(entry, categoryName);
      } else if (id == '__collection_prophetic__') {
        matches = DuaSearchHelper.matchesPropheticCollection(
          entry,
          categoryName,
        );
      } else {
        matches = DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: categoryName,
          virtualFilterId: id,
        );
      }
      if (matches) count++;
    }
    if (count == 0 &&
        id != '__collection_saved__' &&
        id != '__collection_reminders__') {
      return null;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final collections = [
      (
        '__collection_morning_evening__',
        DuaL10nHelper.collectionMorningEvening(context),
        DuaL10nHelper.collectionMorningEveningDesc(context),
        Icons.brightness_4_rounded,
      ),
      (
        '__collection_quranic__',
        DuaL10nHelper.collectionQuranic(context),
        DuaL10nHelper.collectionQuranicDesc(context),
        Icons.auto_stories_rounded,
      ),
      (
        '__collection_prophetic__',
        DuaL10nHelper.collectionProphetic(context),
        DuaL10nHelper.collectionPropheticDesc(context),
        Icons.volunteer_activism_rounded,
      ),
      (
        '__collection_hard_times__',
        DuaL10nHelper.collectionHardTimes(context),
        DuaL10nHelper.collectionHardTimesDesc(context),
        Icons.shield_moon_rounded,
      ),
      (
        '__collection_life_moments__',
        DuaL10nHelper.collectionLifeMoments(context),
        DuaL10nHelper.collectionLifeMomentsDesc(context),
        Icons.route_rounded,
      ),
      (
        '__collection_saved__',
        DuaL10nHelper.collectionSaved(context),
        DuaL10nHelper.collectionSavedDesc(context),
        Icons.favorite_rounded,
      ),
      (
        '__collection_reminders__',
        DuaL10nHelper.collectionReminders(context),
        DuaL10nHelper.collectionRemindersDesc(context),
        Icons.notifications_active_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            DuaL10nHelper.collections(context),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 160,
          child: ListView.builder(
            padding: const EdgeInsets.only(left: AppSpacing.lg),
            scrollDirection: Axis.horizontal,
            itemCount: collections.length,
            itemBuilder: (context, index) {
              final collection = collections[index];
              return DuaCollectionCard(
                id: collection.$1,
                title: collection.$2,
                subtitle: collection.$3,
                icon: collection.$4,
                count: _getCollectionCount(collection.$1),
                isSelected: selectedCollectionId == collection.$1,
                onTap: () {
                  if (selectedCollectionId == collection.$1) {
                    onCollectionSelected(null);
                  } else {
                    onCollectionSelected(collection.$1);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
