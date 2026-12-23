import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'quran_look.dart';

/// The fields of "তিলাওয়াত শুনুন" (audio UI Scene 02), shared with the
/// playlist screens (Playlist Phase 06): a field that opens a picker,
/// "সম্পূর্ণ সূরা" | "নির্দিষ্ট আয়াত", and an ayah number box.

/// A bold field title.
class QuranFieldLabel extends StatelessWidget {
  const QuranFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: context.tokens.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// A field that opens a sheet or a page: icon, divider, words, arrow.
class QuranFieldButton extends StatelessWidget {
  const QuranFieldButton({
    required this.leading,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing = Icons.keyboard_arrow_down_rounded,
    this.card = false,
    super.key,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final IconData trailing;
  final bool card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(card ? tokens.cardRadius : 16);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: card
              ? tokens.borderColor
              : tokens.quranAccent.withValues(alpha: 0.45),
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                SizedBox(width: 40, child: Center(child: leading)),
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.quranAccent.withValues(alpha: 0.4),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle case final s?)
                        Text(
                          s,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(trailing, color: tokens.quranInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "সম্পূর্ণ সূরা" | "নির্দিষ্ট আয়াত".
class QuranRangeToggle extends StatelessWidget {
  const QuranRangeToggle({
    required this.whole,
    required this.onChanged,
    this.wholeKey = const Key('audio-whole'),
    this.someKey = const Key('audio-some'),
    super.key,
  });

  final bool whole;
  final ValueChanged<bool> onChanged;
  final Key wholeKey;
  final Key someKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleHalf(
              key: wholeKey,
              label: l10n.quranListenWholeSurah,
              selected: whole,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _ToggleHalf(
              key: someKey,
              label: l10n.quranListenAyahRange,
              selected: !whole,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleHalf extends StatelessWidget {
  const _ToggleHalf({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_rounded, size: 20, color: tokens.quranInk),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: selected
                            ? tokens.textPrimary
                            : tokens.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An ayah number box that takes Bangla or English digits.
class QuranAyahInput extends StatelessWidget {
  const QuranAyahInput({
    required this.label,
    required this.controller,
    required this.invalid,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    final edge = invalid
        ? tokens.readableOn(tokens.dangerColor, tokens.cardBackground)
        : tokens.quranAccent.withValues(alpha: 0.45);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')),
            LengthLimitingTextInputFormatter(3),
          ],
          style: theme.textTheme.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            semanticCounterText: label,
            filled: true,
            fillColor: tokens.cardBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            border: border(edge),
            enabledBorder: border(edge),
            focusedBorder: border(invalid ? edge : tokens.quranAccent, 1.6),
          ),
        ),
      ],
    );
  }
}
