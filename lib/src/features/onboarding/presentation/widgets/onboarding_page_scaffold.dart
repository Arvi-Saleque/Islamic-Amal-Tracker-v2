import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

class OnboardingPageScaffold extends StatelessWidget {
  const OnboardingPageScaffold({
    required this.header,
    required this.body,
    required this.actions,
    super.key,
  });

  final Widget header;
  final Widget body;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            tokens.pagePadding,
            tokens.pagePadding,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              header,
              const SizedBox(height: AppSpacing.xl),
              Expanded(child: body),
              const SizedBox(height: AppSpacing.lg),
              actions,
            ],
          ),
        ),
      ),
    );
  }
}
