import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/application/auth_notifier.dart';
import '../../../../../core/auth/application/auth_state.dart';

final profileDisplayNameProvider = Provider<String?>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState is AuthAuthenticated) {
    return authState.user.displayName;
  }
  return null;
});
