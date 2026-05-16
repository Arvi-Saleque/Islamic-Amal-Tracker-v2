import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/tracker_repository.dart';

final dailyAmalBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dailyAmalItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal);
});

final dailyAmalLogsProvider = StreamProvider<List<DailyAmalLog>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchDailyAmalLogsForDate(DateTime.now());
});

final dailyAmalScreenCategoriesProvider = StreamProvider<List<TrackerCategory>>(
  (ref) {
    ref.watch(dailyAmalBootstrapProvider);
    return ref
        .watch(trackerRepositoryProvider)
        .watchCategories(TrackerSection.dailyAmal);
  },
);

class DailyAmalScreen extends ConsumerWidget {
  const DailyAmalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final items = ref.watch(dailyAmalItemsProvider);
    final logs = ref.watch(dailyAmalLogsProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDailyAmalSheet(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addDailyAmal),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              l10n.amal,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.amalSubtitle,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            items.when(
              data: (dailyItems) {
                if (dailyItems.isEmpty) {
                  return _DailyAmalEmptyState(
                    onAddPressed: () => _showAddDailyAmalSheet(context),
                  );
                }

                return logs.when(
                  data: (dailyLogs) =>
                      _DailyAmalList(items: dailyItems, logs: dailyLogs),
                  error: (error, _) => _ErrorCard(message: error.toString()),
                  loading: () => const _LoadingCard(),
                );
              },
              error: (error, _) => _ErrorCard(message: error.toString()),
              loading: () => const _LoadingCard(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddDailyAmalSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const AddDailyAmalSheet(),
    );
  }
}

class _DailyAmalList extends ConsumerWidget {
  const _DailyAmalList({required this.items, required this.logs});

  final List<TrackerItem> items;
  final List<DailyAmalLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};

    return Column(
      children: [
        for (final item in items) ...[
          _DailyAmalItemCard(
            item: item,
            isCompleted: logsByItemId[item.id]?.isCompleted ?? false,
            onChanged: (value) {
              ref
                  .read(trackerRepositoryProvider)
                  .setDailyAmalCompletion(
                    trackerItemId: item.id,
                    date: DateTime.now(),
                    isCompleted: value ?? false,
                  );
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: 72),
      ],
    );
  }
}

class _DailyAmalItemCard extends StatelessWidget {
  const _DailyAmalItemCard({
    required this.item,
    required this.isCompleted,
    required this.onChanged,
  });

  final TrackerItem item;
  final bool isCompleted;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: CheckboxListTile(
        value: isCompleted,
        onChanged: onChanged,
        activeColor: tokens.amal,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        title: Text(
          item.title,
          style: textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: item.description == null
            ? null
            : Text(
                item.description!,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }
}

class _DailyAmalEmptyState extends StatelessWidget {
  const _DailyAmalEmptyState({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.checklist_outlined, color: tokens.amal),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noDailyAmalItems,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.addFirstAmal,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add),
              label: Text(l10n.addDailyAmal),
            ),
          ],
        ),
      ),
    );
  }
}

class AddDailyAmalSheet extends ConsumerStatefulWidget {
  const AddDailyAmalSheet({super.key});

  @override
  ConsumerState<AddDailyAmalSheet> createState() => _AddDailyAmalSheetState();
}

class _AddDailyAmalSheetState extends ConsumerState<AddDailyAmalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String? _selectedCategoryId;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.addDailyAmal,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.itemName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.itemNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              categories.when(
                data: (categoryList) {
                  final selectedValue =
                      _selectedCategoryId ??
                      (categoryList.isEmpty ? null : categoryList.first.id);

                  return DropdownButtonFormField<String>(
                    initialValue: selectedValue,
                    decoration: InputDecoration(
                      labelText: l10n.category,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final category in categoryList)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  );
                },
                error: (error, _) => _ErrorCard(message: error.toString()),
                loading: () => const _LoadingCard(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _saveItem,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categories =
        ref
            .read(dailyAmalScreenCategoriesProvider)
            .whenOrNull(data: (categories) => categories) ??
        [];
    final categoryId =
        _selectedCategoryId ??
        (categories.isEmpty ? null : categories.first.id);

    if (categoryId == null) {
      return;
    }

    setState(() => _saving = true);

    await ref
        .read(trackerRepositoryProvider)
        .createTrackerItem(
          section: TrackerSection.dailyAmal,
          categoryId: categoryId,
          title: _titleController.text.trim(),
          trackerType: TrackerType.boolean,
          iconKey: 'checklist',
          colorToken: 'amal',
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
