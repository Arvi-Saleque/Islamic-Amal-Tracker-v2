import 'package:sqlite3/sqlite3.dart';

void main() {
  print('Opening db...');
  try {
    final db = sqlite3.open('amal_tracker.sqlite');
    print('Opened. Querying...');
    final result = db.select(
      'SELECT * FROM sync_outbox WHERE status = "failed" OR error_message IS NOT NULL LIMIT 5;',
    );
    if (result.isEmpty) {
      print('No failed sync_outbox operations found.');
      final allResult = db.select(
        'SELECT id, record_table_name, operation_type, status, error_message, payload_json FROM sync_outbox WHERE record_table_name = "daily_amal_logs";',
      );
      for (final row in allResult) {
        print(row);
      }
    }
    for (final row in result) {
      print(row);
    }
  } catch (e) {
    print('Error: $e');
  }
}
