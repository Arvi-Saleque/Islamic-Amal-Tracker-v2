import 'package:flutter/material.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import 'timeline_amal_content.dart';

class TimelineAmalItem extends StatefulWidget {
  const TimelineAmalItem({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onReminder,
    required this.onAssignToRoutine,
    required this.onRemove,
    required this.onChanged,
    this.index = 0,
    super.key,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onReminder;
  final VoidCallback onAssignToRoutine;
  final VoidCallback onRemove;
  final Future<void> Function(bool value) onChanged;
  final int index;

  @override
  State<TimelineAmalItem> createState() => _TimelineAmalItemState();
}

class _TimelineAmalItemState extends State<TimelineAmalItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    // Schedule the staggered slide-in
    final delayIndex = widget.index.clamp(0, 6);
    Future.delayed(Duration(milliseconds: delayIndex * 60), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  bool _isToggling = false;

  Future<void> _handleToggle() async {
    setState(() => _isToggling = true);
    try {
      await widget.onChanged(!widget.isCompleted);
    } finally {
      if (mounted) {
        setState(() => _isToggling = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final activeColor = tokens.amal;
    final inactiveColor = tokens.outlineSubtle;

    const double timelineWidth = 28.0;
    const double timelineCenterX = timelineWidth / 2;
    const double markerTopOffset = 24.0;
    const double markerBoxHeight = 48.0;
    const double markerCenterY = markerTopOffset + markerBoxHeight / 2;
    const double lineWidth = 2.0;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Top Line
            Positioned(
              left: timelineCenterX - (lineWidth / 2),
              top: 0,
              height: markerCenterY,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                width: lineWidth,
                color: widget.isFirst
                    ? Colors.transparent
                    : (widget.isCompleted ? activeColor : inactiveColor),
              ),
            ),
            // Bottom Line
            Positioned(
              left: timelineCenterX - (lineWidth / 2),
              top: markerCenterY,
              bottom: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                width: lineWidth,
                color: widget.isLast
                    ? Colors.transparent
                    : (widget.isCompleted ? activeColor : inactiveColor),
              ),
            ),
            // Check Marker
            Positioned(
              left: 0,
              top: markerTopOffset,
              width: timelineWidth,
              height: markerBoxHeight,
              child: Center(
                child: PremiumTimelineCheck(
                  isCompleted: widget.isCompleted,
                  onTap: _isToggling ? null : _handleToggle,
                  accent: tokens.amal,
                  size: 20,
                ),
              ),
            ),
            // Main Content
            Padding(
              padding: const EdgeInsets.only(left: timelineWidth),
              child: Row(
                children: [
                  TimelineAmalContent(
                    item: widget.item,
                    category: widget.category,
                    isCompleted: widget.isCompleted,
                    icon: dailyAmalIconForKey(widget.item.iconKey),
                    onTap: _isToggling ? null : _handleToggle,
                    onLongPress: _isToggling ? null : widget.onEdit,
                    onEdit: _isToggling ? null : widget.onEdit,
                    onReminder: _isToggling ? null : widget.onReminder,
                    onAssignToRoutine: _isToggling
                        ? null
                        : widget.onAssignToRoutine,
                    onRemove: _isToggling ? null : widget.onRemove,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData dailyAmalIconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.repeat_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    'favorite' => Icons.favorite_rounded,
    _ => Icons.checklist_rounded,
  };
}
