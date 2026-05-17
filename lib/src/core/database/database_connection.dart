part of 'app_database.dart';

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'amal_tracker.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
