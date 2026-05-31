import 'package:uuid/uuid.dart';

class SyncIdGenerator {
  const SyncIdGenerator();

  String newRemoteId() => const Uuid().v4();

  String newOperationId() => const Uuid().v4();
}

