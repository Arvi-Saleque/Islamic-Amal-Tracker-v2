import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_validator.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/password_recovery_tracker.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/sign_out_flow.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/premium_widgets.dart';

class UpdatePasswordScreen extends ConsumerStatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  ConsumerState<UpdatePasswordScreen> createState() =>
      _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends ConsumerState<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String? _errorMsg;

  bool _hasMinLength = false;
  bool _hasUppercase = false;
  bool _hasDigit = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_validatePassword);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_validatePassword);
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _validatePassword() {
    final value = _passwordController.text;
    setState(() {
      _hasMinLength = value.length >= AuthValidator.minSignUpPasswordLength;
      _hasUppercase = value.contains(RegExp(r'[A-Z]'));
      _hasDigit = value.contains(RegExp(r'[0-9]'));
    });
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_passwordController.text != _confirmPasswordController.text) {
        setState(() {
          _errorMsg =
              'authErrorPasswordsDoNotMatch'; // We will add this key if needed
        });
        return;
      }

      setState(() {
        _isLoading = true;
        _errorMsg = null;
      });

      final newPassword = _passwordController.text;
      final result = await ref
          .read(authNotifierProvider.notifier)
          .updatePassword(newPassword);

      if (mounted) {
        if (result == null) {
          // The new password is saved, so the rest of the app opens again.
          PasswordRecoveryTracker.instance.complete();
          _showSuccessDialog();
        } else {
          setState(() {
            _isLoading = false;
            _errorMsg = result.key;
          });
        }
      }
    }
  }

  Future<void> _signOut() async {
    await runSignOutFlow(context, ref);
    if (!mounted) return;
    if (!PasswordRecoveryTracker.instance.required.value) context.go('/');
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final tokens = context.tokens;
        final l10n = AppLocalizations.of(context);
        final colorScheme = Theme.of(context).colorScheme;

        return AlertDialog(
          backgroundColor: tokens.pageBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.all(AppSpacing.xl),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 64,
                  color: tokens.primaryAccent,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.passwordUpdatedTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${l10n.passwordUpdatedSubtitle} ${l10n.passwordUpdatedSignedIn}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: PremiumPillButton(
                  label: l10n.done,
                  onPressed: () {
                    // The reset link already signed the user in.
                    context.go('/');
                  },
                  accentColor: tokens.primaryAccent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final recovery = PasswordRecoveryTracker.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: recovery.required,
      builder: (context, recoveryRequired, child) => PopScope(
        // A reset link signed the user in: going back would open the app
        // without a new password.
        canPop: !recoveryRequired,
        child: child!,
      ),
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          actions: [
            // The only way out without a new password is to sign out.
            TextButton(
              onPressed: _isLoading ? null : _signOut,
              child: Text(l10n.signOut),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_reset_rounded,
                        size: 48,
                        color: tokens.primaryAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.updatePasswordTitle,
                    style: textTheme.headlineMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.updatePasswordSubtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.7,
                      ),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PremiumCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PremiumTextField(
                          controller: _passwordController,
                          labelText: l10n.newPassword,
                          hintText: '••••••••',
                          prefixIcon: Icons.lock_outline_rounded,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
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
                        const SizedBox(height: AppSpacing.lg),
                        PremiumTextField(
                          controller: _confirmPasswordController,
                          labelText: l10n.confirmPassword,
                          hintText: '••••••••',
                          prefixIcon: Icons.lock_rounded,
                          textInputAction: TextInputAction.done,
                          enabled: !_isLoading,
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
                              return _getLocalizedValidation(
                                context,
                                'validationPasswordEmpty',
                              );
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_errorMsg != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer.withValues(
                          alpha: 0.2,
                        ),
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
                              _getLocalizedError(context, _errorMsg),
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
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    PremiumPillButton(
                      label: l10n.updatePasswordBtn,
                      onPressed: _submit,
                      accentColor: tokens.primaryAccent,
                    ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getLocalizedError(BuildContext context, String? keyOrMessage) {
    if (keyOrMessage == null) return '';
    final l10n = AppLocalizations.of(context);
    switch (keyOrMessage) {
      case 'authErrorWeakPassword':
        return l10n.authErrorWeakPassword;
      case 'authErrorSamePassword':
        return l10n.authErrorSamePassword;
      case 'authErrorNetworkFailure':
        return l10n.authErrorNetworkFailure;
      case 'authErrorCloudUnavailable':
        return l10n.authErrorCloudUnavailable;
      case 'authErrorTimeout':
        return l10n.authErrorTimeout;
      case 'authErrorUnknown':
        return l10n.authErrorUnknown;
      case 'authErrorPasswordsDoNotMatch':
        return l10n.authErrorPasswordsDoNotMatch;
      default:
        // Try falling back to existing mapping from auth_screens.dart if needed,
        // but typically Update Password only encounters weak password or network errors.
        return keyOrMessage;
    }
  }

  String? _getLocalizedValidation(BuildContext context, String? key) {
    if (key == null) return null;
    final l10n = AppLocalizations.of(context);
    switch (key) {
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
