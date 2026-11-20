import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';

/// Under a time picker's worship times: the user's own times (a day
/// template's ক্লাস, ঘুম ...) behind "আরও সময় (N)", so the list reads as
/// worship times first (the user's request, 2026-11-20). Open from the
/// start when one of them is picked; nothing when there are none.
class MoreRoutineTimes extends StatefulWidget {
  const MoreRoutineTimes({
    required this.count,
    required this.anyPicked,
    required this.builder,
    this.accent,
    super.key,
  });

  final int count;
  final bool anyPicked;
  final WidgetBuilder builder;
  final Color? accent;

  @override
  State<MoreRoutineTimes> createState() => _MoreRoutineTimesState();
}

class _MoreRoutineTimesState extends State<MoreRoutineTimes> {
  late bool _open = widget.anyPicked;

  @override
  Widget build(BuildContext context) {
    if (widget.count == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final color = widget.accent ?? context.tokens.primaryAccent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _open = !_open),
          style: TextButton.styleFrom(
            foregroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          icon: Icon(
            _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          ),
          label: Text(
            _open
                ? l10n.routineFewerTimes
                : l10n.routineMoreTimes(
                    AppTimeFormatter.localizeDigits(
                      '${widget.count}',
                      l10n.localeName,
                    ),
                  ),
          ),
        ),
        if (_open) widget.builder(context),
      ],
    );
  }
}
