import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import 'home_date_panel.dart';
import 'home_greeting_banner.dart';

/// The top hero banner of the Today screen.
/// Combines the Islamic greeting and the tri-date panel in a premium card.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(
          color: Color.alphaBlend(
            tokens.prayerAccent.withValues(alpha: 0.2),
            tokens.borderColor,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeGreetingBanner(),
            SizedBox(height: AppSpacing.md),
            Divider(height: 1),
            SizedBox(height: AppSpacing.md),
            HomeDatePanel(),
          ],
        ),
      ),
    );
  }
}
