import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../navigation/premium_bottom_nav_bar.dart';

class IamFloatingAddButton extends StatelessWidget {
  const IamFloatingAddButton({
    required this.onPressed,
    required this.accentColor,
    super.key,
    this.icon = Icons.add_rounded,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final Color accentColor;
  final IconData icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return FloatingActionButton(
      onPressed: onPressed,
      backgroundColor: accentColor,
      foregroundColor: tokens.textInverse,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.pillRadius),
      ),
      tooltip: tooltip,
      elevation: 4,
      child: Icon(icon, size: 28),
    );
  }
}

class OffsetFabLocation extends FloatingActionButtonLocation {
  const OffsetFabLocation({this.offsetY = kIamBottomNavHeight});

  final double offsetY;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final Offset standardOffset = FloatingActionButtonLocation.endFloat
        .getOffset(scaffoldGeometry);
    final double keyboardHeight =
        scaffoldGeometry.minInsets.bottom -
        scaffoldGeometry.minViewPadding.bottom;
    final double effectiveOffsetY = keyboardHeight > 0 ? 0.0 : offsetY;
    return Offset(standardOffset.dx, standardOffset.dy - effectiveOffsetY);
  }
}
