import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

/// The top of "আমার নোট" and "আমার হাইলাইট": back, an icon tile, the
/// title with a count under it, and a lock (these are the user's own).
class QuranListHeader extends StatelessWidget {
  const QuranListHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.quranBack,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, color: tokens.quranInk, size: 28),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: l10n.quranNotePrivate,
            child: Icon(
              Icons.lock_outline_rounded,
              color: tokens.quranInk,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }
}

/// A round search field in the Quran's look, with a clear button.
class QuranSearchField extends StatelessWidget {
  const QuranSearchField({
    required this.controller,
    required this.hint,
    super.key,
  });

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(Icons.search_rounded, color: tokens.quranInk),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.quranClearText,
                  onPressed: controller.clear,
                  icon: const Icon(Icons.close_rounded),
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide(color: tokens.borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide(
              color: tokens.quranAccent.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

/// "আজ", "গতকাল" or the day ("১৮ ডিসেম্বর"; with the year when it is
/// not this year).
String quranDayLabel(BuildContext context, DateTime at, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final local = at.toLocal();
  final today = now ?? DateTime.now();
  final day = DateTime(local.year, local.month, local.day);
  final start = DateTime(today.year, today.month, today.day);
  final diff = start.difference(day).inDays;
  if (diff == 0) return l10n.quranToday;
  if (diff == 1) return l10n.quranYesterday;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final format = local.year == today.year
      ? DateFormat.MMMMd(locale)
      : DateFormat.yMMMMd(locale);
  return context.qn(format.format(local));
}
