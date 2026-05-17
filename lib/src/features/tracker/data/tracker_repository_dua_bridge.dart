part of 'tracker_repository.dart';

extension TrackerRepositoryDuaBridgeExtension on TrackerRepository {
  Future<AddDuaToDailyAmalResult> addDuaToDailyAmal(DuaEntry dua) async {
    final existingItems = await getItems(TrackerSection.dailyAmal);
    TrackerItem? existingItem;
    for (final item in existingItems) {
      final metadata = _decodeMetadata(item.metadataJson);
      if (metadata['source'] == 'dua' && metadata['duaId'] == dua.id) {
        existingItem = item;
        break;
      }
    }

    if (existingItem != null) {
      return AddDuaToDailyAmalResult(
        trackerItemId: existingItem.id,
        wasCreated: false,
      );
    }

    final categoryId = await _ensureDailyAmalDuaCategory(this);
    final trackerItemId = await createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: dua.title,
      trackerType: TrackerType.boolean,
      description: dua.englishMeaning,
      iconKey: 'menu_book',
      colorToken: 'amal',
      metadataJson: jsonEncode({
        'source': 'dua',
        'duaId': dua.id,
        'sourceReference': dua.sourceReference,
      }),
    );

    return AddDuaToDailyAmalResult(
      trackerItemId: trackerItemId,
      wasCreated: true,
    );
  }
}

Future<String> _ensureDailyAmalDuaCategory(TrackerRepository repository) async {
  final categories = await repository.getCategories(TrackerSection.dailyAmal);
  final existing = categories.where(
    (category) => category.name.trim().toLowerCase() == 'dua',
  );

  if (existing.isNotEmpty) {
    return existing.first.id;
  }

  return repository.createCategory(
    section: TrackerSection.dailyAmal,
    name: 'Dua',
    iconKey: 'checklist',
    colorToken: 'amal',
  );
}
