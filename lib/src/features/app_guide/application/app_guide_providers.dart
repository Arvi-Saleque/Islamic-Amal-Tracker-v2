import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_guide_repository.dart';
import '../domain/feature_guide.dart';

final featureCategoriesProvider = Provider<List<FeatureCategory>>((ref) {
  final repo = ref.watch(appGuideRepositoryProvider);
  return repo.getFeatureCategories();
});

final featureDetailProvider = Provider.family<FeatureCategoryDetail?, String>((ref, id) {
  final repo = ref.watch(appGuideRepositoryProvider);
  return repo.getFeatureDetail(id);
});

final tutorialVideosProvider = Provider<List<TutorialVideo>>((ref) {
  final repo = ref.watch(appGuideRepositoryProvider);
  return repo.getTutorials();
});

final viewedFeaturesProvider = StreamProvider<Set<String>>((ref) {
  final repo = ref.watch(appGuideRepositoryProvider);
  return repo.watchViewedFeatures();
});

final featureProgressProvider = Provider<double>((ref) {
  final total = ref.watch(featureCategoriesProvider).length;
  if (total == 0) return 0;
  
  final viewed = ref.watch(viewedFeaturesProvider).valueOrNull?.length ?? 0;
  return viewed / total;
});
