import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../navigation/premium_bottom_nav_bar.dart';

class PremiumPageScaffold extends StatelessWidget {
  const PremiumPageScaffold({
    super.key,
    this.header,
    this.children,
    this.child,
    this.padding,
    this.bottomPadding = kIamBottomNavHeight + kIamFabNavGap + 56.0 + 16.0,
    this.safeArea = true,
    this.background,
    this.onRefresh,
    this.scrollableChild = false,
    this.scrollController,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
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
  final Future<void> Function()? onRefresh;
  final bool scrollableChild;
  final ScrollController? scrollController;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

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

    Widget body;
    if (child != null) {
      body = Padding(padding: contentPadding, child: child);
      if (onRefresh != null || scrollableChild) {
        body = SingleChildScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: body,
        );
      }
    } else {
      body = ListView(
        controller: scrollController,
        physics: onRefresh != null
            ? const AlwaysScrollableScrollPhysics()
            : null,
        padding: contentPadding,
        children: [
          if (header != null) ...[
            header!,
            const SizedBox(height: AppSpacing.xl),
          ],
          ...children!,
        ],
      );
    }

    if (onRefresh != null) {
      body = RefreshIndicator(onRefresh: onRefresh!, child: body);
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      body: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          safeArea ? SafeArea(child: body) : body,
        ],
      ),
    );
  }
}
