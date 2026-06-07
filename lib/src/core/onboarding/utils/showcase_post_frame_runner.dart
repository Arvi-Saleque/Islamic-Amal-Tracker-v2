import 'package:flutter/widgets.dart';

/// Safely runs a showcase action after the current frame is rendered.
/// Prevents issues where ShowCaseWidget is accessed before it's fully built.
void runShowcasePostFrame(BuildContext context, VoidCallback action) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) {
      action();
    }
  });
}
