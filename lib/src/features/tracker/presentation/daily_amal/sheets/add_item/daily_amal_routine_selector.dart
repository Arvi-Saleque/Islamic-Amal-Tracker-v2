import 'package:flutter/material.dart';

import '../../../../../../core/database/database_enums.dart';
import '../../../../../routines/presentation/routines_screen.dart';
import '../../widgets/routine_slot_row.dart';

class DailyAmalRoutineSelector extends StatelessWidget {
  const DailyAmalRoutineSelector({
    required this.slot,
    required this.onChanged,
    super.key,
  });

  final RoutineSlot? slot;
  final ValueChanged<RoutineSlot?> onChanged;

  @override
  Widget build(BuildContext context) {
    return RoutineSlotRow(
      slot: slot,
      onTap: () async {
        final result = await showRoutineSlotPickerDialog(
          context: context,
          currentSlot: slot,
        );
        if (result != null) {
          onChanged(result.slot);
        }
      },
    );
  }
}
