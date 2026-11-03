/// Validation utility for authentication forms (sign in, sign up),
/// ensuring consistent, testable rules and clean localized error key returns.
class AuthValidator {
  const AuthValidator._();

  /// Validates the display name.
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validationNameEmpty';
    }
    return null;
  }

  /// Validates the email format.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validationEmailEmpty';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'validationEmailInvalid';
    }
    return null;
  }

  /// Validates the login password.
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'validationPasswordEmpty';
    }
    return null;
  }

  /// Shortest new password (sign up, reset). Keep Supabase Auth's
  /// "Minimum password length" at or below this.
  static const int minSignUpPasswordLength = 12;

  /// Validates a new password (sign up, reset): at least
  /// [minSignUpPasswordLength] characters, one capital letter and one digit
  /// (the user's rule; no lowercase or symbol needed). Supabase Auth's
  /// "Password requirements" must not ask for more, or it refuses the
  /// password after this check passed.
  static String? validateSignUpPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'validationPasswordEmpty';
    }
    if (value.length < minSignUpPasswordLength) {
      return 'validationPasswordLength';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'validationPasswordUppercase';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'validationPasswordDigit';
    }
    return null;
  }
}
