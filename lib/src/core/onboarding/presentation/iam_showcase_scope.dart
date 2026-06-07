import 'package:flutter/material.dart';
import 'package:showcaseview/showcaseview.dart';

/// Wraps the application shell to provide the [ShowCaseWidget] context.
/// Note: showcaseview 5.x deprecates ShowCaseWidget in favor of ShowcaseView, 
/// but this wrapper keeps the API isolated for future migration.
class IamShowcaseScope extends StatelessWidget {
  const IamShowcaseScope({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return ShowCaseWidget(
      builder: (context) => child,
      blurValue: 2,
      enableAutoScroll: true,
    );
  }
}
