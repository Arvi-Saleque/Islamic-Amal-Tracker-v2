final class AppAuthUser {
  const AppAuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.emailVerified,
  });

  final String id;
  final String? email;
  final String? displayName;
  final bool emailVerified;
}
