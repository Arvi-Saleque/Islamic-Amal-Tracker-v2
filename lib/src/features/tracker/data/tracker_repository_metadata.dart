part of 'tracker_repository.dart';

Map<String, Object?> _decodeMetadata(String? metadataJson) {
  if (metadataJson == null || metadataJson.trim().isEmpty) {
    return const {};
  }

  try {
    final decoded = jsonDecode(metadataJson);
    if (decoded is Map<String, Object?>) {
      return decoded;
    }
  } on FormatException {
    return const {};
  }

  return const {};
}
