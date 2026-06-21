import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_guide_repository.dart';

final viewedFeaturesProvider = StreamProvider<Set<String>>((ref) {
  final repo = ref.watch(appGuideRepositoryProvider);
  return repo.watchViewedFeatures();
});

final featureProgressProvider = Provider<double>((ref) {
  final total = 10; // 10 categories
  if (total == 0) return 0;
  
  final viewed = ref.watch(viewedFeaturesProvider).value?.length ?? 0;
  return viewed / total;
});
