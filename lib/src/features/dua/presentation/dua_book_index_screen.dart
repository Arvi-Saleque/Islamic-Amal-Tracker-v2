import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'sheets/dua_detail_sheet.dart';
import '../utils/dua_search_helper.dart';
import '../utils/dua_l10n_helper.dart';
import '../utils/dua_icon_helper.dart';

import '../domain/models/dua_book_hierarchy.dart';

class DuaBookIndexScreen extends ConsumerWidget {
  const DuaBookIndexScreen({
    required this.book,
    super.key,
  });

  final DuaBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only need states and reminders for detail sheet
    final statesAsync = ref.watch(duaStatesProvider);
    final remindersAsync = ref.watch(duaReminderRulesProvider);

    final tokens = context.tokens;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final bookTitle = book.getTitle(context);
    final bookSubtitle = book.getSubtitle(context);
    final accentColor = _getAccentColor(context, book.id);

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: tokens.textPrimary,
            size: 20,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          isBn ? 'সূচিপত্র' : 'Book Index',
          style: TextStyle(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: statesAsync.when(
        data: (states) => remindersAsync.when(
          data: (reminders) {
            final statesByDuaId = {for (final s in states) s.duaId: s};
            final remindersByDuaId = {for (final r in reminders) r.targetId: r};

            if (book.totalDuas == 0) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        color: tokens.textSecondary.withOpacity(0.3),
                        size: 64,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isBn ? 'এই বইয়ে কোনো দুআ পাওয়া যায়নি' : 'No Duas found in this book',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Book Title Header
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(tokens.pagePadding),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                tokens.cardBackground,
                                Color.lerp(tokens.cardBackground, accentColor, 0.04)!,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: tokens.borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: tokens.shadowColor.withOpacity(0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_stories_rounded,
                                    color: accentColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      bookTitle,
                                      style: TextStyle(
                                        color: tokens.textPrimary,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                bookSubtitle,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accentColor.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isBn
                                      ? '$bookTitle — মোট ${book.totalDuas} টি দুআ'
                                      : '$bookTitle — ${book.totalDuas} Duas Total',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Expandable Index Groups list
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                      sliver: SliverList.builder(
                        itemCount: book.groups.length,
                        itemBuilder: (context, index) {
                          final group = book.groups[index];
                          // Sort entries by sort order
                          final categoryEntries = List<DuaEntry>.from(group.entries)
                            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

                          final categoryTitle = DuaL10nHelper.categoryNameById(
                            context,
                            group.id,
                            group.title,
                          );

                          return Card(
                            color: tokens.cardBackground,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: tokens.borderColor),
                            ),
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 12),
                            clipBehavior: Clip.antiAlias,
                            child: Theme(
                              data: Theme.of(context).copyWith(
                                dividerColor: Colors.transparent,
                              ),
                              child: ExpansionTile(
                                leading: Icon(
                                  // Fallback to library icon if group icon logic requires it
                                  duaIconForKey(group.category?.iconKey ?? 'menu_book'),
                                  color: accentColor,
                                  size: 20,
                                ),
                                title: Text(
                                  categoryTitle,
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                subtitle: Text(
                                  isBn
                                      ? '${categoryEntries.length} টি দুআ সংকলিত'
                                      : '${categoryEntries.length} Duas compiled',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                children: [
                                  const Divider(height: 1, indent: 16, endIndent: 16),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: categoryEntries.length,
                                    separatorBuilder: (context, index) => const Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                    ),
                                    itemBuilder: (context, index) {
                                      final entry = categoryEntries[index];
                                      return ListTile(
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 6,
                                        ),
                                        leading: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: accentColor.withOpacity(0.08),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${index + 1}',
                                              style: TextStyle(
                                                color: accentColor,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          entry.title,
                                          style: TextStyle(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: entry.sourceReference.isNotEmpty
                                            ? Text(
                                                entry.sourceReference,
                                                style: TextStyle(
                                                  color: tokens.textSecondary,
                                                  fontSize: 11.5,
                                                ),
                                              )
                                            : null,
                                        trailing: Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 13,
                                          color: tokens.textSecondary.withOpacity(0.7),
                                        ),
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          final state = statesByDuaId[entry.id];
                                          final reminder = remindersByDuaId[entry.id];
                                          showDuaDetailSheet(
                                            context,
                                            entry,
                                            group.category,
                                            state,
                                            reminder,
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                );
              },
              loading: () => Center(child: PremiumLoadingCard(accentColor: tokens.dua)),
              error: (err, stack) => Center(child: PremiumErrorCard(message: err.toString())),
            ),
          loading: () => Center(child: PremiumLoadingCard(accentColor: tokens.dua)),
          error: (err, stack) => Center(child: PremiumErrorCard(message: err.toString())),
        ),
    );
  }
}

/// Accent color mapping for the bookshelf cards
Color _getAccentColor(BuildContext context, String id) {
  final tokens = context.tokens;
  switch (id) {
    case '__collection_morning_evening__':
      return tokens.warning;
    case '__collection_ahmadullah__':
      return tokens.primaryAccent;
    case '__collection_other_authors__':
      return tokens.mutedAccent;
    case '__collection_life_moments__':
      return tokens.dhikr;
    case '__collection_quranic__':
      return tokens.dua;
    case '__collection_hisnul_muslim__':
      return tokens.primaryAccent;
    case '__collection_protection__':
      return tokens.successColor;
    case '__collection_forgiveness__':
      return tokens.warning;
    case '__collection_saved__':
      return tokens.dangerColor;
    default:
      return tokens.dua;
  }
}
