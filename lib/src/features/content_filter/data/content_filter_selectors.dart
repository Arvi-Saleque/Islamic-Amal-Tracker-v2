import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/supabase/supabase_client_provider.dart';

/// A short-video screen inside an app (YouTube Shorts, Reels) by view id.
@immutable
class ShortsSelector {
  const ShortsSelector(this.packageName, this.viewId);

  final String packageName;
  final String viewId;

  Map<String, String> toJson() => {'package': packageName, 'viewId': viewId};

  static ShortsSelector? fromJson(Object? json) {
    if (json is! Map) return null;
    final pkg = json['package'] ?? json['package_name'];
    final id = json['viewId'] ?? json['view_id'];
    if (pkg is! String || id is! String) return null;
    if (pkg.isEmpty || id.isEmpty || !id.startsWith('$pkg:id/')) return null;
    return ShortsSelector(pkg, id);
  }

  @override
  bool operator ==(Object other) =>
      other is ShortsSelector &&
      other.packageName == packageName &&
      other.viewId == viewId;

  @override
  int get hashCode => Object.hash(packageName, viewId);
}

List<ShortsSelector> parseShortsSelectors(Object? json) => [
  if (json is List)
    for (final item in json) ?ShortsSelector.fromJson(item),
];

const _cacheKey = 'content_filter_selectors';
const _cacheAtKey = 'content_filter_selectors_at';
const _refreshEvery = Duration(days: 1);

/// Extra Shorts/Reels screens from the server (table
/// `content_filter_selectors`, migration 0083), so a renamed screen in
/// YouTube or Instagram is caught without an app update. Kept on the phone;
/// read again once a day. The phone's built-in list works without it.
final shortsSelectorsProvider = FutureProvider<List<ShortsSelector>>((
  ref,
) async {
  final prefs = await SharedPreferences.getInstance();
  final cached = parseShortsSelectors(
    _decode(prefs.getString(_cacheKey)),
  );
  final at = prefs.getInt(_cacheAtKey) ?? 0;
  final fresh =
      DateTime.now().millisecondsSinceEpoch - at < _refreshEvery.inMilliseconds;
  final client = ref.watch(supabaseClientProvider);
  if (fresh || client == null) return cached;
  try {
    final rows = await client.rpc<Object?>('get_content_filter_selectors');
    final list = parseShortsSelectors(rows);
    await prefs.setString(
      _cacheKey,
      jsonEncode([for (final s in list) s.toJson()]),
    );
    await prefs.setInt(_cacheAtKey, DateTime.now().millisecondsSinceEpoch);
    return list;
  } catch (error) {
    // Offline, or the server has no 0083 yet: the built-in list is enough.
    debugPrint('Content filter selectors not read: $error');
    return cached;
  }
});

Object? _decode(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return jsonDecode(raw);
  } catch (_) {
    return null;
  }
}
