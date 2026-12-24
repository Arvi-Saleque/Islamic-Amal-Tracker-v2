import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';

/// The one account that may change its board (brother / sister) at any
/// time and start the challenge over: the owner's own, for testing (the
/// owner, 2026-12-25). The server checks the same email (0093); this only
/// decides whether the Home card shows the tester buttons.
const challengeTesterEmail = 'alifsalek.as@gmail.com';

/// Whether [user] is the tester account.
bool isChallengeTester(AuthUser? user) =>
    user != null && user.email.trim().toLowerCase() == challengeTesterEmail;
