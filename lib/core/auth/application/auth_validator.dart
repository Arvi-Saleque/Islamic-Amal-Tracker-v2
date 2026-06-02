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

  static final RegExp _allowedSupabaseSymbolRegex = RegExp(
    r'''[!@#$%^&*()_+\-=\[\]{};':"\\|<>?,./`~]''',
  );

  /// Validates the signup password requirements configured in Supabase Auth.
  static String? validateSignUpPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'validationPasswordEmpty';
    }
    if (value.length < 8) {
      return 'validationPasswordLength';
    }
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'validationPasswordLowercase';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'validationPasswordUppercase';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'validationPasswordDigit';
    }
    if (!_allowedSupabaseSymbolRegex.hasMatch(value)) {
      return 'validationPasswordSymbol';
    }
    return null;
  }
}
