import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

Future<bool?> showPremiumConfirmDialog({
  required BuildContext context,
  required String title,
  required String content,
  required String cancelText,
  required String confirmText,
  bool isDanger = true,
}) {
  final tokens = context.tokens;

  return showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: tokens.elevatedCardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: tokens.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          content,
          style: TextStyle(color: tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              cancelText,
              style: TextStyle(color: tokens.primaryAccent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              confirmText,
              style: TextStyle(
                color: isDanger ? tokens.dangerColor : tokens.primaryAccent,
                fontWeight: isDanger ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      );
    },
  );
}
