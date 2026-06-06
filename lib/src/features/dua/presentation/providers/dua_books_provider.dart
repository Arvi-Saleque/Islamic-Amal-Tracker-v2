import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'selected_dua_filter_controller.dart';
import '../../domain/models/dua_book_hierarchy.dart';
import '../../domain/adapters/dua_hierarchy_adapter.dart';

final duaBooksProvider = Provider<AsyncValue<List<DuaBook>>>((ref) {
  final entriesAsync = ref.watch(duaEntriesProvider);
  final categoriesAsync = ref.watch(duaCategoriesProvider);

  if (entriesAsync.isLoading || categoriesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (entriesAsync.hasError) {
    return AsyncValue.error(entriesAsync.error!, entriesAsync.stackTrace!);
  }

  if (categoriesAsync.hasError) {
    return AsyncValue.error(
      categoriesAsync.error!,
      categoriesAsync.stackTrace!,
    );
  }

  final entries = entriesAsync.value ?? [];
  final categories = categoriesAsync.value ?? [];

  final books = DuaHierarchyAdapter.buildBookshelf(
    allEntries: entries,
    allCategories: categories,
  );

  return AsyncValue.data(books);
});
