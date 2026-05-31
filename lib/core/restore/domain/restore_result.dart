final class RestoreResult {
  RestoreResult({
    required this.success,
    required this.serverCursor,
    required this.restoredTableCount,
    required this.restoredRecordCount,
    required List<String> restoredTables,
    required List<String> warnings,
    required this.errorMessage,
  }) : restoredTables = List<String>.unmodifiable(restoredTables),
       warnings = List<String>.unmodifiable(warnings);

  final bool success;
  final String? serverCursor;
  final int restoredTableCount;
  final int restoredRecordCount;
  final List<String> restoredTables;
  final List<String> warnings;
  final String? errorMessage;
}
