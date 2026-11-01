import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import 'daily_amal_category_selector.dart';
import 'daily_amal_routine_selector.dart';
import 'daily_amal_title_field.dart';

class DailyAmalTargetFields extends StatelessWidget {
  const DailyAmalTargetFields({
    required this.titleController,
    required this.categories,
    required this.selectedCategoryId,
    required this.selectedRoutineSlot,
    required this.onCategoryChanged,
    required this.onRoutineSlotChanged,
    super.key,
  });

  final TextEditingController titleController;
  final AsyncValue<List<TrackerCategory>> categories;
  final String? selectedCategoryId;
  final RoutineTimeKey? selectedRoutineSlot;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<RoutineTimeKey?> onRoutineSlotChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DailyAmalTitleField(controller: titleController),
        const SizedBox(height: AppSpacing.md),
        DailyAmalCategorySelector(
          categories: categories,
          selectedCategoryId: selectedCategoryId,
          onChanged: onCategoryChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        DailyAmalRoutineSelector(
          slot: selectedRoutineSlot,
          onChanged: onRoutineSlotChanged,
        ),
      ],
    );
  }
}
