import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_validator.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/premium_widgets.dart';

import '../widgets/resend_email_button.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// [initialEmail]: what is already typed on the sign-in screen, so it need
/// not be typed again.
void showForgotPasswordSheet(BuildContext context, {String? initialEmail}) {
  showAppBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _ForgotPasswordSheet(initialEmail: initialEmail),
  );
}

class _ForgotPasswordSheet extends ConsumerStatefulWidget {
  const _ForgotPasswordSheet({this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<_ForgotPasswordSheet> createState() =>
      _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<_ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _isSuccess = false;
  String? _errorMsg;

  /// The address the reset link went to, for "Resend email".
  String? _sentToEmail;

  @override
  void initState() {
    super.initState();
    final initialEmail = widget.initialEmail?.trim();
    if (initialEmail != null && initialEmail.isNotEmpty) {
      _emailController.text = initialEmail;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
        _errorMsg = null;
      });

      final email = _emailController.text.trim();
      final result = await ref
          .read(authNotifierProvider.notifier)
          .resetPassword(email);

      if (mounted) {
        if (result == null) {
          setState(() {
            _isLoading = false;
            _isSuccess = true;
            _sentToEmail = email;
          });
        } else {
          setState(() {
            _isLoading = false;
            _errorMsg = result.key; // Localized key
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 40),
      decoration: BoxDecoration(
        color: tokens.pageBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: tokens.pagePadding,
            right: tokens.pagePadding,
            bottom: bottomPadding + tokens.pagePadding,
            top: AppSpacing.md,
          ),
          child: _isSuccess
              ? _buildSuccessView(context, tokens, l10n, textTheme, colorScheme)
              : _buildFormView(context, tokens, l10n, textTheme, colorScheme),
        ),
      ),
    );
  }

  Widget _buildFormView(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Icon(Icons.lock_reset_rounded, size: 48, color: tokens.primaryAccent),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.resetPasswordTitle,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.resetPasswordSubtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          PremiumTextField(
            controller: _emailController,
            labelText: l10n.email,
            hintText: 'name@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.email_rounded,
            textInputAction: TextInputAction.done,
            enabled: !_isLoading,
            onFieldSubmitted: (_) => _submit(),
            validator: (value) => _getLocalizedValidation(
              context,
              AuthValidator.validateEmail(value),
            ),
          ),
          if (_errorMsg != null) ...[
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
                  Icon(Icons.error_outline_rounded, color: colorScheme.error),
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
              label: l10n.sendResetLink,
              onPressed: _submit,
              accentColor: tokens.primaryAccent,
            ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(
    BuildContext context,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 48,
            height: 4,
            decoration: BoxDecoration(
              color: tokens.borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.mark_email_read_rounded,
            size: 64,
            color: tokens.primaryAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.resetLinkSentTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.resetLinkSentSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
          child: Row(
            children: [
              Icon(
                Icons.phone_android_rounded,
                size: 20,
                color: tokens.primaryAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.resetLinkSameDeviceNote,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_sentToEmail case final email?) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: ResendEmailButton(
              key: ValueKey(email),
              justSent: true,
              onResend: () =>
                  ref.read(authNotifierProvider.notifier).resetPassword(email),
              errorText: (key) => _getLocalizedError(context, key),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PremiumPillButton(
          label: l10n.done,
          onPressed: () => Navigator.of(context).pop(),
          accentColor: tokens.primaryAccent,
        ),
      ],
    );
  }

  String _getLocalizedError(BuildContext context, String? keyOrMessage) {
    if (keyOrMessage == null) return '';
    final l10n = AppLocalizations.of(context);
    switch (keyOrMessage) {
      case 'authErrorTooManyRequests':
        return l10n.authErrorTooManyRequests;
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
      case 'validationEmailEmpty':
        return l10n.validationEmailEmpty;
      case 'validationEmailInvalid':
        return l10n.validationEmailInvalid;
      default:
        return null;
    }
  }
}
