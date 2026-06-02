import 'package:connectivity_plus/connectivity_plus.dart';

import '../application/sync_connectivity_checker.dart';

final class ConnectivitySyncChecker implements SyncConnectivityChecker {
  ConnectivitySyncChecker({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}
