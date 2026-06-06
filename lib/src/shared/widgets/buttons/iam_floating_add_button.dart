import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../navigation/premium_bottom_nav_bar.dart';

import '../../../features/home/presentation/models/app_section.dart';

class IamFloatingAddButton extends StatelessWidget {
  const IamFloatingAddButton({
    required this.onPressed,
    required this.section,
    super.key,
    this.icon = Icons.add_rounded,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final AppSection section;
  final IconData icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = section.accentColor(tokens);

    return SizedBox(
      width: 48,
      height: 48,
      child: FloatingActionButton(
        onPressed: onPressed,
        backgroundColor: color,
        foregroundColor: tokens.textInverse,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        tooltip: tooltip,
        elevation: 4,
        child: Icon(icon, size: 24, color: tokens.textInverse),
      ),
    );
  }
}

class OffsetFabLocation extends FloatingActionButtonLocation {
  const OffsetFabLocation({
    this.navBarHeight = kIamBottomNavHeight,
    this.gap = kIamFabNavGap,
    this.rightInset = kIamFabRightInset,
  });

  final double navBarHeight;
  final double gap;
  final double rightInset;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabWidth = scaffoldGeometry.floatingActionButtonSize.width;
    final double fabHeight = scaffoldGeometry.floatingActionButtonSize.height;

    // Horizontal position (X):
    // Align to the right side of the screen, taking into account safe area right padding and custom rightInset
    final double dx =
        scaffoldGeometry.scaffoldSize.width -
        scaffoldGeometry.minInsets.right -
        fabWidth -
        rightInset;

    // Vertical position (Y):
    final double keyboardHeight =
        scaffoldGeometry.minInsets.bottom -
        scaffoldGeometry.minViewPadding.bottom;

    final double dy;
    if (keyboardHeight > 10.0) {
      // Keyboard is open, place FAB above the keyboard with standard 16px gap
      dy =
          scaffoldGeometry.scaffoldSize.height -
          scaffoldGeometry.minInsets.bottom -
          fabHeight -
          16.0;
    } else {
      // Keyboard is closed, place FAB above bottom navigation bar
      dy =
          scaffoldGeometry.scaffoldSize.height -
          scaffoldGeometry.minViewPadding.bottom -
          navBarHeight -
          gap -
          fabHeight;
    }

    return Offset(dx, dy);
  }
}
