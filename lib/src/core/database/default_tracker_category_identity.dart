import 'database_enums.dart';

String defaultTrackerCategoryId({
  required TrackerSection section,
  required String canonicalName,
}) {
  return 'category_${section.value}_${_defaultCategorySlug(canonicalName)}';
}

String _defaultCategorySlug(String value) {
  return value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
}
