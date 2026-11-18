import 'dart:convert';

import 'sync_table_names.dart';

/// An item's metadata as a server row (or a pull / restore payload) carries
/// it. See [ItemMetadataSync.fromRemote].
final class RemoteItemMetadata {
  const RemoteItemMetadata(this.values, {required this.complete});

  final Map<String, dynamic> values;

  /// True when [values] is the item's whole metadata (it may replace the
  /// phone's); false when it is only a few keys copied into their own
  /// columns by older builds (they are laid over the phone's metadata).
  final bool complete;
}

/// Tracker item metadata (`tracker_items.metadata_json` on the phone: dua
/// links, per-time dhikr targets, routine order, preset keys, ...) on the
/// sync wire. Fix of 2026-11-17 (CLAUDE.md section 82).
///
/// Before the fix builds sent the metadata of a daily amal item as
/// `schedule_json` only (the server's `metadata_json` stayed `{}`), and
/// dhikr and reading items did not send it at all (only a few keys in their
/// own columns). Pull and restore read only `metadata_json`, so every sync
/// wrote `{}` over the phone's metadata. Now:
/// - push sends the whole metadata as `metadata_json` too ([forPush]);
/// - pull, restore and conflicts read it with [fromRemote] (`metadata_json`,
///   else what older builds sent) and store [merge]: a row without
///   metadata never clears the phone's, and the keys that say what an item
///   is ([identityKeys]) are never dropped.
abstract final class ItemMetadataSync {
  /// Keys that say what an item is. They are set when the item is made and
  /// never change, so a sync never removes them (an older build may push
  /// metadata without them after it lost them).
  static const Set<String> identityKeys = {
    'source',
    'duaId',
    'sourceReference',
    'preset',
    'key',
  };

  /// Keys older builds copied out of the metadata into their own columns.
  static const Map<String, List<String>> copiedColumns = {
    SyncTableNames.dhikrItems: [
      'arabic_text',
      'translation',
      'transliteration',
    ],
    SyncTableNames.readingItems: ['source_type'],
  };

  /// The item tables whose rows carry this metadata.
  static const Set<String> itemTables = {
    SyncTableNames.trackerItems,
    SyncTableNames.dhikrItems,
    SyncTableNames.readingItems,
  };

  /// [value] (a JSON string, a map or null) as a map; `{}` when it is empty
  /// or not a JSON object.
  static Map<String, dynamic> decode(Object? value) {
    Object? raw = value;
    if (raw is String) {
      final text = raw.trim();
      if (text.isEmpty) return <String, dynamic>{};
      try {
        raw = jsonDecode(text);
      } catch (_) {
        return <String, dynamic>{};
      }
    }
    if (raw is Map) {
      return {for (final entry in raw.entries) '${entry.key}': entry.value};
    }
    return <String, dynamic>{};
  }

  /// [metadata] as the phone stores it (null when empty).
  static String? encode(Map<String, dynamic> metadata) =>
      metadata.isEmpty ? null : jsonEncode(metadata);

  /// What push sends as `metadata_json`: the phone's whole metadata.
  static Map<String, dynamic> forPush(String? localMetadataJson) =>
      decode(localMetadataJson);

  /// The metadata a server row of [tableName] carries, or null when it
  /// carries none:
  /// - `metadata_json` when it holds anything (builds from 2026-11-17 on);
  /// - else, for daily amal items, `schedule_json` (where older builds put
  ///   the whole metadata);
  /// - else, for dhikr and reading items, the keys older builds copied into
  ///   their own columns ([copiedColumns]; not complete).
  static RemoteItemMetadata? fromRemote(
    Map<String, dynamic> row, {
    required String tableName,
  }) {
    final direct = decode(row['metadata_json']);
    if (direct.isNotEmpty) return RemoteItemMetadata(direct, complete: true);

    final schedule = decode(row['schedule_json']);
    if (tableName == SyncTableNames.trackerItems) {
      return schedule.isEmpty
          ? null
          : RemoteItemMetadata(schedule, complete: true);
    }

    final copied = <String, dynamic>{};
    for (final key in copiedColumns[tableName] ?? const <String>[]) {
      final value = row[key];
      if (value is String && value.trim().isNotEmpty) copied[key] = value;
    }
    if (schedule.isNotEmpty) copied['schedule_json'] = schedule;
    return copied.isEmpty ? null : RemoteItemMetadata(copied, complete: false);
  }

  /// The metadata to store on the phone after [remote] arrives for an item
  /// whose metadata is [localMetadataJson] (null for a new item):
  /// - no remote metadata: the phone's stays as it is;
  /// - complete remote metadata: it wins, but identity keys the phone has
  ///   and the remote lacks are kept;
  /// - partial remote metadata: its keys are laid over the phone's.
  static String? merge(String? localMetadataJson, RemoteItemMetadata? remote) {
    if (remote == null) {
      final local = decode(localMetadataJson);
      return local.isEmpty ? null : localMetadataJson;
    }
    final local = decode(localMetadataJson);
    if (!remote.complete) {
      return encode({...local, ...remote.values});
    }
    final merged = Map<String, dynamic>.from(remote.values);
    for (final key in identityKeys) {
      if (!merged.containsKey(key) && local.containsKey(key)) {
        merged[key] = local[key];
      }
    }
    return encode(merged);
  }

  /// [localMetadataJson] with the keys of [remote] it lacks added (the
  /// one-time repair of metadata older builds lost; the phone's keys win,
  /// as they may be newer than the server's).
  static String? fill(String? localMetadataJson, RemoteItemMetadata? remote) {
    final local = decode(localMetadataJson);
    if (remote == null) return encode(local);
    return encode({...remote.values, ...local});
  }

  /// Whether two stored metadata values hold the same keys and values.
  static bool sameMetadata(String? a, String? b) =>
      jsonEncode(_sorted(decode(a))) == jsonEncode(_sorted(decode(b)));

  static Object? _sorted(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => '$key').toList()..sort();
      return {for (final key in keys) key: _sorted(value[key])};
    }
    if (value is List) return [for (final item in value) _sorted(item)];
    return value;
  }
}
