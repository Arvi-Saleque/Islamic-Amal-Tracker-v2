import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../tracker/data/tracker_repository.dart';

final routineItemsProvider =
    StreamProvider<Map<RoutineSlot, List<TrackerItem>>>((ref) {
      return ref.watch(trackerRepositoryProvider).watchItemsByRoutineSlot();
    });
