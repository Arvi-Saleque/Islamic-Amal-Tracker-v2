import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

/// A reusable field and save button for writing/updating a personal note.
class DuaPersonalNoteField extends StatelessWidget {
  const DuaPersonalNoteField({
    required this.controller,
    required this.titleLabel,
    required this.hintText,
    required this.saveLabel,
    required this.onSave,
    required this.isSaving,
    required this.accentColor,
    super.key,
  });

  final TextEditingController controller;
  final String titleLabel;
  final String hintText;
  final String saveLabel;
  final VoidCallback onSave;
  final bool isSaving;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titleLabel,
          style: textTheme.titleSmall?.copyWith(
            color: accentColor,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumTextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          hintText: hintText,
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.tonal(
            onPressed: isSaving ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: accentColor.withValues(alpha: 0.1),
              foregroundColor: accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    saveLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
