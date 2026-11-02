import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A routine time (planner rule id) the routine page should scroll to once,
/// e.g. after Home's "routine now" card was tapped.
final routineFocusRequestProvider =
    NotifierProvider<RoutineFocusRequestController, String?>(
      RoutineFocusRequestController.new,
    );

class RoutineFocusRequestController extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String ruleId) => state = ruleId;

  void clear() => state = null;
}

/// Scrolls its child into view when [focus] turns true, then clears the
/// request so it happens once.
class RoutineFocusTarget extends ConsumerStatefulWidget {
  const RoutineFocusTarget({
    required this.focus,
    required this.child,
    super.key,
  });

  final bool focus;
  final Widget child;

  @override
  ConsumerState<RoutineFocusTarget> createState() => _RoutineFocusTargetState();
}

class _RoutineFocusTargetState extends ConsumerState<RoutineFocusTarget> {
  @override
  void initState() {
    super.initState();
    if (widget.focus) _scrollSoon();
  }

  @override
  void didUpdateWidget(RoutineFocusTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focus && !oldWidget.focus) _scrollSoon();
  }

  void _scrollSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.05,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      ref.read(routineFocusRequestProvider.notifier).clear();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
