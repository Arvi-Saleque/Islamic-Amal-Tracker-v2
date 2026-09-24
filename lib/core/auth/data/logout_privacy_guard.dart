import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final logoutPrivacyGuardProvider =
    AsyncNotifierProvider<LogoutPrivacyGuard, bool>(LogoutPrivacyGuard.new);

/// A durable gate between remote sign-out and local account cleanup. If the
/// process stops in that interval, the app must finish cleanup before showing
/// any database-backed screen or starting reminder/widget jobs.
class LogoutPrivacyGuard extends AsyncNotifier<bool> {
  static const _key = 'account_logout_cleanup_pending';
  static const _userIdKey = 'account_logout_user_id';

  @override
  Future<bool> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<String?> pendingUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> setPending(bool pending, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    if (pending) {
      if (userId == null || userId.isEmpty) {
        throw ArgumentError('Logout account ID is required.');
      }
      if (!await prefs.setString(_userIdKey, userId)) {
        throw StateError('Could not persist logout account identity.');
      }
    }
    final saved = await prefs.setBool(_key, pending);
    if (!saved) throw StateError('Could not persist logout privacy state.');
    if (!pending) await prefs.remove(_userIdKey);
    state = AsyncData(pending);
  }
}
