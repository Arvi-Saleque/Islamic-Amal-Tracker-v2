import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumPageScaffold extends StatelessWidget {
  const PremiumPageScaffold({
    super.key,
    this.header,
    this.children,
    this.child,
    this.padding,
    this.bottomPadding = 96,
    this.safeArea = true,
    this.background,
  }) : assert(
         children != null || child != null,
         'PremiumPageScaffold needs children or child.',
       );

  final Widget? header;
  final List<Widget>? children;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final double bottomPadding;
  final bool safeArea;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final contentPadding =
        padding ??
        EdgeInsets.fromLTRB(
          tokens.pagePadding,
          tokens.pagePadding,
          tokens.pagePadding,
          bottomPadding,
        );
    final body = child != null
        ? Padding(padding: contentPadding, child: child)
        : ListView(
            padding: contentPadding,
            children: [
              if (header != null) ...[
                header!,
                const SizedBox(height: AppSpacing.xl),
              ],
              ...children!,
            ],
          );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          safeArea ? SafeArea(child: body) : body,
        ],
      ),
    );
  }
}
