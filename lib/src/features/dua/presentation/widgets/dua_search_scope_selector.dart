import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/dua_search_helper.dart';

/// A horizontal selector for DuaSearchScope with localized chips.
class DuaSearchScopeSelector extends StatelessWidget {
  const DuaSearchScopeSelector({
    required this.selectedScope,
    required this.onScopeChanged,
    super.key,
  });

  final DuaSearchScope selectedScope;
  final ValueChanged<DuaSearchScope> onScopeChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: DuaSearchScope.values.map((scope) {
          final isSelected = scope == selectedScope;
          
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(_getScopeLabel(context, scope)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected && !isSelected) {
                  HapticFeedback.selectionClick();
                  onScopeChanged(scope);
                }
              },
              showCheckmark: false,
              labelStyle: textTheme.labelMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? tokens.textInverse : tokens.textSecondary,
              ),
              backgroundColor: tokens.cardBackground,
              selectedColor: tokens.primaryAccent,
              side: BorderSide(
                color: isSelected ? tokens.primaryAccent : tokens.borderColor,
                width: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getScopeLabel(BuildContext context, DuaSearchScope scope) {
    switch (scope) {
      case DuaSearchScope.smart:
        return DuaL10nHelper.searchScopeSmart(context);
      case DuaSearchScope.meaning:
        return DuaL10nHelper.searchScopeMeaning(context);
      case DuaSearchScope.arabic:
        return DuaL10nHelper.searchScopeArabic(context);
      case DuaSearchScope.transliteration:
        return DuaL10nHelper.searchScopeTransliteration(context);
      case DuaSearchScope.reference:
        return DuaL10nHelper.searchScopeReference(context);
    }
  }
}
