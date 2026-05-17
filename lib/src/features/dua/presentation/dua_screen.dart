import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../../tracker/data/tracker_repository.dart';
import '../data/dua_repository.dart';

part 'providers/dua_providers.dart';
part 'widgets/dua_widgets.dart';
part 'sheets/dua_sheets.dart';

class DuaScreen extends ConsumerStatefulWidget {
  const DuaScreen({super.key});

  @override
  ConsumerState<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends ConsumerState<DuaScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(duaCategoriesProvider);
    final entries = ref.watch(duaEntriesProvider);
    final states = ref.watch(duaStatesProvider);
    final reminders = ref.watch(duaReminderRulesProvider);
    final selectedFilter = ref.watch(selectedDuaFilterProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.dua,
          subtitle: l10n.duaSubtitle,
          icon: Icons.volunteer_activism_rounded,
          accent: tokens.duaAccent,
        ),
        const SizedBox(height: AppSpacing.lg),
        _DuaSearchField(controller: _searchController),
        const SizedBox(height: AppSpacing.lg),
        categories.when(
          data: (categoryList) => entries.when(
            data: (entryList) => states.when(
              data: (stateList) => _DuaLibraryBody(
                categories: categoryList,
                entries: entryList,
                states: stateList,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
                selectedFilter: selectedFilter,
                query: _query,
                onClearSearch: _searchController.clear,
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () => PremiumLoadingCard(accentColor: tokens.dua),
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.dua),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.dua),
        ),
      ],
    );
  }
}
