import 'package:flutter/material.dart';

import '../core/platform/app_platform.dart';
import '../core/theme/app_theme_tokens.dart';

/// The browser build on a wide screen (a computer, a tablet): the app keeps
/// a phone's width in the middle, so it looks and works as it does on the
/// phone (the owner, 2026-12-26). Every screen below sees that width in its
/// MediaQuery, sheets and dialogs too. On a phone, or in the phone app,
/// nothing changes.
class WebPhoneFrame extends StatelessWidget {
  const WebPhoneFrame({super.key, required this.child});

  /// About a large phone's width.
  static const double maxWidth = 480;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isWebApp) return child;
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;
    final tokens = Theme.of(context).extension<AppThemeTokens>();
    final outside =
        tokens?.borderColor ??
        Theme.of(context).colorScheme.surfaceContainerHighest;
    return ColoredBox(
      color: outside,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: ClipRect(
            child: MediaQuery(
              data: media.copyWith(size: Size(maxWidth, media.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
