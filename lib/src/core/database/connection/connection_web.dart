import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:flutter/foundation.dart';

/// The browser's database: SQLite compiled to WebAssembly
/// (`web/sqlite3.wasm`) behind drift's worker (`web/drift_worker.js`).
/// Drift picks the best storage the browser offers (OPFS, else IndexedDB).
QueryExecutor openAppDatabaseConnection() {
  return DatabaseConnection.delayed(
    Future(() async {
      final result = await WasmDatabase.open(
        databaseName: 'amal_tracker',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
      );
      if (result.missingFeatures.isNotEmpty) {
        debugPrint(
          'Web database: ${result.chosenImplementation}, '
          'missing ${result.missingFeatures}',
        );
      }
      return result.resolvedExecutor;
    }),
  );
}
