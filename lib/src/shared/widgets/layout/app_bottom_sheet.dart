import 'package:flutter/material.dart';

/// Every bottom sheet of the app opens through this (an architecture test
/// checks it). The app draws edge to edge (`main.dart`), so on a phone with
/// the 3-button navigation bar a sheet's last rows and its save button sat
/// behind that bar (customer report, 2.3.6, Galaxy A30). This keeps the
/// sheet's content above the bar; the sheet's own colour still runs under it.
///
/// A sheet with a fully transparent [backgroundColor] draws its own panel,
/// so it gets no padding here: such a panel keeps the bar's room itself
/// (`PremiumBottomSheet`, `navBarBottomInset`).
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = false,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
}) {
  final ownPanel = backgroundColor != null && backgroundColor.a == 0;
  return showModalBottomSheet<T>(
    context: context,
    builder: ownPanel
        ? builder
        : (sheetContext) => NavBarInset(child: builder(sheetContext)),
    backgroundColor: backgroundColor,
    barrierLabel: barrierLabel,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    barrierColor: barrierColor,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
  );
}

/// The navigation bar's height under a sheet, or 0 while the keyboard is
/// open (the keyboard already covers the bar; sheets move up for the
/// keyboard by themselves).
double navBarBottomInset(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom;

/// Keeps [child] above the navigation bar. Inside, the bottom padding is
/// taken out of the [MediaQuery], so a sheet that already kept the room
/// itself does not get it twice.
///
/// The widget tree here must keep the same shape whatever the padding is.
/// Opening the keyboard sets the bottom padding to 0; in 2.3.7 that swapped
/// `Padding(MediaQuery(child))` for a bare `child`, so the sheet's content
/// was built again, the text field lost its focus and the keyboard closed
/// right after it opened (customer reports, 2026-12-01).
class NavBarInset extends StatelessWidget {
  const NavBarInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = navBarBottomInset(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: MediaQuery.removePadding(
        context: context,
        removeBottom: true,
        child: child,
      ),
    );
  }
}
