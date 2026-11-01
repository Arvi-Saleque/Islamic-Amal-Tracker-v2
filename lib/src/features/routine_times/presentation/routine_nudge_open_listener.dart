import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../reminders/data/routine_nudge_notifications.dart';

/// Opens the routine page when a routine reminder is tapped (also one that
/// launched the app, seen when this first builds).
class RoutineNudgeOpenListener extends StatefulWidget {
  const RoutineNudgeOpenListener({required this.child, super.key});

  final Widget child;

  @override
  State<RoutineNudgeOpenListener> createState() =>
      _RoutineNudgeOpenListenerState();
}

class _RoutineNudgeOpenListenerState extends State<RoutineNudgeOpenListener> {
  static int _handled = 0;

  @override
  void initState() {
    super.initState();
    routineNudgeOpenRequests.addListener(_open);
    if (routineNudgeOpenRequests.value != _handled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    routineNudgeOpenRequests.removeListener(_open);
    super.dispose();
  }

  void _open() {
    final requested = routineNudgeOpenRequests.value;
    if (!mounted || requested == _handled) return;
    _handled = requested;
    GoRouter.of(context).go('/routines');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
