import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'id_generator.dart';

final idGeneratorProvider = Provider<IdGenerator>((ref) {
  return IdGenerator();
});
