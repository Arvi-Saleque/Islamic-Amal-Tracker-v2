import 'package:flutter/material.dart';

import 'dua_add_to_amal_button.dart';
import 'dua_favorite_button.dart';
import 'dua_reminder_button.dart';

class DuaDetailActions extends StatelessWidget {
  const DuaDetailActions({
    required this.isFavorite,
    required this.reminderEnabled,
    required this.onAddToAmal,
    required this.onReminder,
    required this.onFavorite,
    super.key,
  });

  final bool isFavorite;
  final bool reminderEnabled;
  final VoidCallback onAddToAmal;
  final VoidCallback onReminder;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DuaAddToAmalButton(onPressed: onAddToAmal),
        DuaReminderButton(
          reminderEnabled: reminderEnabled,
          onPressed: onReminder,
        ),
        DuaFavoriteButton(isFavorite: isFavorite, onPressed: onFavorite),
      ],
    );
  }
}
