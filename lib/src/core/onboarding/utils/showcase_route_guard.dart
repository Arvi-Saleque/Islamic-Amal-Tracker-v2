import 'package:flutter/widgets.dart';

/// Checks if the current route is active and visible.
/// This prevents starting a showcase tour when the app is backgrounded
/// or the user has quickly navigated away.
bool isRouteActive(BuildContext context) {
  if (!context.mounted) return false;
  final route = ModalRoute.of(context);
  return route != null && route.isCurrent;
}
