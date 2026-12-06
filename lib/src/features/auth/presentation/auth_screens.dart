import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_validator.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/premium_widgets.dart';

import 'package:islamic_amal_tracker_v2/core/auth/data/google_auth_config.dart';

import 'sheets/forgot_password_sheet.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/resend_email_button.dart';

/// Screen allowing users to sign in to their Supabase cloud account.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.initialEmail});

  /// Email to fill in, for example after sign-up asked to confirm it.
  final String? initialEmail;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final initialEmail = widget.initialEmail;
    if (initialEmail != null) _emailController.text = initialEmail;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      ref
          .read(authNotifierProvider.notifier)
          .signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    }
  }

  void _signInWithGoogle() {
    FocusScope.of(context).unfocus();
    ref.read(authNotifierProvider.notifier).signInWithGoogle();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final authState = ref.watch(authNotifierProvider);

    // Listen for state transitions to handle navigation or errors
    ref.listen(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        // Prevent race condition with Deep Links: only pop if we are still on the SignIn screen
        if (GoRouterState.of(context).matchedLocation == '/auth/signin') {
          context.pop(); // Go back to settings or original screen
        }
      } else if (next is AuthAccountMismatch) {
        context.pushReplacement('/auth/mismatch');
      }
    });

    final isLoading = authState is AuthLoading;
    final errorMsg = authState is AuthFailure ? authState.message : null;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: tokens.primaryAccent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cloud_sync_rounded,
                      size: 48,
                      color: tokens.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  l10n.signIn,
                  style: textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.cloudBackupAndSync,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (GoogleAuthConfig.isConfigured) ...[
                  GoogleSignInButton(
                    onPressed: isLoading ? null : _signInWithGoogle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AuthOrDivider(),
                  const SizedBox(height: AppSpacing.lg),
                ],
                PremiumCard(
                  child: Column(
                    children: [
                      PremiumTextField(
                        controller: _emailController,
                        labelText: l10n.email,
                        hintText: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        validator: (value) => _getLocalizedValidation(
                          context,
                          AuthValidator.validateEmail(value),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PremiumTextField(
                        controller: _passwordController,
                        labelText: l10n.password,
                        hintText: '••••••••',
                        prefixIcon: Icons.lock_rounded,
                        textInputAction: TextInputAction.done,
                        enabled: !isLoading,
                        maxLines: 1,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: tokens.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        onFieldSubmitted: (_) => _submit(),
                        validator: (value) => _getLocalizedValidation(
                          context,
                          AuthValidator.validatePassword(value),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () {
                                  showForgotPasswordSheet(
                                    context,
                                    initialEmail: _emailController.text,
                                  );
                                },
                          child: Text(
                            l10n.forgotPassword,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.primaryAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _getLocalizedError(context, errorMsg),
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (errorMsg == 'authErrorEmailNotConfirmed') ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.authEmailNotConfirmedResendHint,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    ResendEmailButton(
                      onResend: () => ref
                          .read(authNotifierProvider.notifier)
                          .resendSignUpConfirmation(
                            _emailController.text.trim(),
                          ),
                      errorText: (key) => _getLocalizedError(context, key),
                    ),
                  ],
                  // Supabase gives the same answer for a wrong password and
                  // for no account (it never tells whether an email has an
                  // account), so both ways out are offered here.
                  if (errorMsg == 'authErrorInvalidCredentials') ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.authInvalidCredentialsHint,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        TextButton(
                          onPressed: isLoading
                              ? null
                              : () => context.pushReplacement(
                                  '/auth/signup',
                                  extra: _emailController.text.trim(),
                                ),
                          child: Text(
                            l10n.authCreateAccountWithEmail,
                            style: TextStyle(
                              color: tokens.primaryAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: isLoading
                              ? null
                              : () => showForgotPasswordSheet(
                                  context,
                                  initialEmail: _emailController.text,
                                ),
                          child: Text(
                            l10n.forgotPassword,
                            style: TextStyle(
                              color: tokens.primaryAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.xl),
                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  PremiumPillButton(
                    label: l10n.signIn,
                    onPressed: _submit,
                    accentColor: tokens.primaryAccent,
                  ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.authNoAccountPrompt,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              context.pushReplacement('/auth/signup');
                            },
                      child: Text(
                        l10n.signUp,
                        style: TextStyle(
                          color: tokens.primaryAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen allowing users to sign up for a new Supabase cloud account.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.initialEmail});

  /// Email to fill in, for example from a failed sign-in.
  final String? initialEmail;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  /// The email sent with "Sign up" on this screen. The auth state can still
  /// hold an earlier attempt's result, so the confirmation card and errors
  /// show only for what was submitted here, while the email field still
  /// matches it.
  String? _submittedEmail;

  /// "Continue with Google" was tapped on this screen, so its errors show.
  bool _googleSubmitted = false;

  bool _hasMinLength = false;
  bool _hasUppercase = false;
  bool _hasDigit = false;

  @override
  void initState() {
    super.initState();
    final initialEmail = widget.initialEmail?.trim();
    if (initialEmail != null && initialEmail.isNotEmpty) {
      _emailController.text = initialEmail;
    }
    _passwordController.addListener(_validatePassword);
    _emailController.addListener(_onEmailChanged);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_validatePassword);
    _emailController.removeListener(_onEmailChanged);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onEmailChanged() {
    final submitted = _submittedEmail;
    if (submitted != null && _emailController.text.trim() != submitted) {
      setState(() => _submittedEmail = null);
    }
  }

  void _validatePassword() {
    final value = _passwordController.text;
    setState(() {
      _hasMinLength = value.length >= AuthValidator.minSignUpPasswordLength;
      _hasUppercase = value.contains(RegExp(r'[A-Z]'));
      _hasDigit = value.contains(RegExp(r'[0-9]'));
    });
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _submittedEmail = _emailController.text.trim();
        _googleSubmitted = false;
      });
      ref
          .read(authNotifierProvider.notifier)
          .signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _nameController.text.trim().isEmpty
                ? null
                : _nameController.text.trim(),
          );
    }
  }

  void _signInWithGoogle() {
    FocusScope.of(context).unfocus();
    setState(() {
      _submittedEmail = null;
      _googleSubmitted = true;
    });
    ref.read(authNotifierProvider.notifier).signInWithGoogle();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final authState = ref.watch(authNotifierProvider);

    ref.listen(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        if (GoRouterState.of(context).matchedLocation == '/auth/signup') {
          context.pop();
        }
      } else if (next is AuthAccountMismatch) {
        context.pushReplacement('/auth/mismatch');
      }
    });

    final isLoading = authState is AuthLoading;
    final submitted = _submittedEmail != null || _googleSubmitted;
    final errorMsg = submitted && authState is AuthFailure
        ? authState.message
        : null;
    final awaitingEmail =
        authState is AuthEmailConfirmationRequired &&
            authState.email == _submittedEmail
        ? authState.email
        : null;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: tokens.primaryAccent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cloud_upload_rounded,
                      size: 48,
                      color: tokens.primaryAccent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.signUp,
                  style: textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.cloudBackupAndSync,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (GoogleAuthConfig.isConfigured) ...[
                  GoogleSignInButton(
                    onPressed: isLoading ? null : _signInWithGoogle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AuthOrDivider(),
                  const SizedBox(height: AppSpacing.lg),
                ],
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PremiumTextField(
                        controller: _nameController,
                        labelText: l10n.displayName,
                        hintText: l10n.displayNameHint,
                        prefixIcon: Icons.person_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        validator: (value) => _getLocalizedValidation(
                          context,
                          AuthValidator.validateName(value),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PremiumTextField(
                        controller: _emailController,
                        labelText: l10n.email,
                        hintText: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        validator: (value) => _getLocalizedValidation(
                          context,
                          AuthValidator.validateEmail(value),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PremiumTextField(
                        controller: _passwordController,
                        labelText: l10n.password,
                        hintText: '••••••••',
                        prefixIcon: Icons.lock_rounded,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        maxLines: 1,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: tokens.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        validator: (value) => _getLocalizedValidation(
                          context,
                          AuthValidator.validateSignUpPassword(value),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PremiumTextField(
                        controller: _confirmPasswordController,
                        labelText: l10n.confirmPassword,
                        hintText: '••••••••',
                        prefixIcon: Icons.lock_rounded,
                        textInputAction: TextInputAction.done,
                        enabled: !isLoading,
                        maxLines: 1,
                        obscureText: _obscureConfirmPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: tokens.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                        onFieldSubmitted: (_) => _submit(),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n.validationPasswordEmpty;
                          }
                          if (value != _passwordController.text) {
                            return l10n.authErrorPasswordsDoNotMatch;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PasswordRuleRow(
                              label: l10n.passwordRuleLength,
                              isValid: _hasMinLength,
                            ),
                            _PasswordRuleRow(
                              label: l10n.passwordRuleUppercase,
                              isValid: _hasUppercase,
                            ),
                            _PasswordRuleRow(
                              label: l10n.passwordRuleNumber,
                              isValid: _hasDigit,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (awaitingEmail != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.22,
                      ),
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(
                        color: tokens.primaryAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.mark_email_read_rounded,
                              color: tokens.primaryAccent,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.authConfirmEmailSentTo(awaitingEmail),
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ResendEmailButton(
                          key: ValueKey(awaitingEmail),
                          justSent: true,
                          onResend: () => ref
                              .read(authNotifierProvider.notifier)
                              .resendSignUpConfirmation(awaitingEmail),
                          errorText: (key) => _getLocalizedError(context, key),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PremiumPillButton(
                    label: l10n.authConfirmedSignIn,
                    onPressed: () => context.pushReplacement(
                      '/auth/signin',
                      extra: awaitingEmail,
                    ),
                    accentColor: tokens.primaryAccent,
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _getLocalizedError(context, errorMsg),
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (awaitingEmail == null)
                  PremiumPillButton(
                    label: l10n.signUp,
                    onPressed: _submit,
                    accentColor: tokens.primaryAccent,
                  ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.authHaveAccountPrompt,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              context.pushReplacement('/auth/signin');
                            },
                      child: Text(
                        l10n.signIn,
                        style: TextStyle(
                          color: tokens.primaryAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen displayed when there is a mismatch between the logged-in cloud account
/// and the cloud account already bound to the local SQLite database.
class AccountMismatchScreen extends StatelessWidget {
  const AccountMismatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 64,
                    color: colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                l10n.accountMismatch,
                style: textTheme.headlineMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.deviceAlreadyLinked,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              PremiumPillButton(
                label: l10n.settings,
                onPressed: () {
                  context.go('/settings');
                },
                accentColor: tokens.primaryAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordRuleRow extends StatelessWidget {
  const _PasswordRuleRow({required this.label, required this.isValid});

  final String label;
  final bool isValid;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isValid
                  ? colorScheme.primary.withValues(alpha: 0.15)
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.08),
            ),
            child: Icon(
              isValid
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 14,
              color: isValid
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: isValid
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                fontWeight: isValid ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _getLocalizedError(BuildContext context, String? keyOrMessage) {
  if (keyOrMessage == null) return '';
  final l10n = AppLocalizations.of(context);
  switch (keyOrMessage) {
    case 'authErrorTooManyRequests':
      return l10n.authErrorTooManyRequests;
    case 'authErrorTooManyAttempts':
      return l10n.authErrorTooManyAttempts;
    case 'authErrorEmailNotConfirmed':
      return l10n.authErrorEmailNotConfirmed;
    case 'authErrorOtpExpired':
      return l10n.authErrorOtpExpired;
    case 'authErrorInvalidCredentials':
      return l10n.authErrorInvalidCredentials;
    case 'authErrorUserAlreadyExists':
      return l10n.authErrorUserAlreadyExists;
    case 'authErrorNetworkFailure':
      return l10n.authErrorNetworkFailure;
    case 'authErrorCloudUnavailable':
      return l10n.authErrorCloudUnavailable;
    case 'authErrorTimeout':
      return l10n.authErrorTimeout;
    case 'authErrorWeakPassword':
      return l10n.authErrorWeakPassword;
    case 'authErrorMissingConfig':
      return l10n.authErrorMissingConfig;
    case 'authErrorGoogleUnavailable':
      return l10n.authErrorGoogleUnavailable;
    case 'authErrorGoogleFailed':
      return l10n.authErrorGoogleFailed;
    case 'authErrorInvalidConfig':
      return l10n.authErrorInvalidConfig;
    case 'authErrorLocalSetupFailure':
      return l10n.authErrorLocalSetupFailure;
    case 'authErrorUnknown':
      return l10n.authErrorUnknown;
    default:
      return keyOrMessage;
  }
}

String? _getLocalizedValidation(BuildContext context, String? key) {
  if (key == null) return null;
  final l10n = AppLocalizations.of(context);
  switch (key) {
    case 'validationNameEmpty':
      return l10n.validationNameEmpty;
    case 'validationEmailEmpty':
      return l10n.validationEmailEmpty;
    case 'validationEmailInvalid':
      return l10n.validationEmailInvalid;
    case 'validationPasswordEmpty':
      return l10n.validationPasswordEmpty;
    case 'validationPasswordLength':
      return l10n.validationPasswordLength;
    case 'validationPasswordLetter':
      return l10n.validationPasswordLetter;
    case 'validationPasswordLowercase':
      return l10n.validationPasswordLowercase;
    case 'validationPasswordUppercase':
      return l10n.validationPasswordUppercase;
    case 'validationPasswordDigit':
      return l10n.validationPasswordDigit;
    case 'validationPasswordSymbol':
      return l10n.validationPasswordSymbol;
    default:
      return null;
  }
}
