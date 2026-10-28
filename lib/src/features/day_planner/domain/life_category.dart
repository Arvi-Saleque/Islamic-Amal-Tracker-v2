/// The built-in life categories. They are not stored in the database; user
/// categories are `LifeCategories` rows and are referenced by their id.
enum LifeCategoryDefault {
  ibadah('ibadah', 'mosque', 'accent'),
  study('study', 'school', 'accent'),
  skill('skill', 'build', 'accent'),
  work('work', 'work', 'accent'),
  health('health', 'fitness', 'soft'),
  family('family', 'family', 'soft'),
  rest('rest', 'coffee', 'muted'),
  sleep('sleep', 'bedtime', 'muted');

  const LifeCategoryDefault(this.key, this.iconKey, this.colorKey);

  final String key;
  final String iconKey;
  final String colorKey;

  static LifeCategoryDefault? fromKey(String? key) {
    for (final category in LifeCategoryDefault.values) {
      if (category.key == key) return category;
    }
    return null;
  }
}

/// Icons and colour tones a user category can pick from (resolved in the
/// presentation layer). Tones come from the active theme (accent, soft
/// accent, muted), so every theme preset keeps its own look.
const lifeCategoryIconKeys = [
  'mosque',
  'school',
  'build',
  'work',
  'fitness',
  'family',
  'coffee',
  'bedtime',
  'book',
  'code',
  'brush',
  'music',
  'travel',
  'shopping',
  'volunteer',
  'star',
];

const lifeCategoryColorKeys = ['accent', 'soft', 'muted'];
