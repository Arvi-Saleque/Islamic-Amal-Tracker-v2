import 'package:flutter/widgets.dart';

import '../../day_planner/presentation/sheets/block_editor_sheet.dart';
import '../domain/routine_time.dart';

/// Opens the editor of a routine time: a built-in one's window and days,
/// or the user's own time (title, category, window, days, reminder).
/// [day] is the day shown (for the preview).
Future<void> showRoutineTimeEditor(
  BuildContext context, {
  required DateTime day,
  required RoutineTime time,
}) => showBlockEditorSheet(
  context,
  day: day,
  initial: time.toEditableRule(),
  builtin: time.builtin,
);
