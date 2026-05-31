import 'auth_user.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthStateUnknown extends AuthState {
  const AuthStateUnknown();
}

final class AuthStateSignedOut extends AuthState {
  const AuthStateSignedOut();
}

final class AuthStateSignedIn extends AuthState {
  const AuthStateSignedIn(this.user);

  final AppAuthUser user;
}

final class AuthStateLoading extends AuthState {
  const AuthStateLoading();
}

final class AuthStateError extends AuthState {
  const AuthStateError(this.message);

  final String message;
}
