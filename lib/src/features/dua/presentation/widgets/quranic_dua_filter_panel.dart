import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/quranic_dua_filter_helper.dart';
import 'dua_book_index_showcase.dart';

class QuranicDuaFilterPanel extends StatelessWidget {
  const QuranicDuaFilterPanel({
    required this.contentStyle,
    required this.surahOptions,
    required this.categoryOptions,
    required this.selectedSurahNo,
    required this.selectedCategoryKey,
    required this.ayahStartController,
    required this.ayahEndController,
    required this.resultCount,
    required this.totalCount,
    required this.accentColor,
    required this.onContentStyleChanged,
    required this.onSurahChanged,
    required this.onCategoryChanged,
    required this.onClearFilters,
    super.key,
  });

  final QuranicDuaContentStyle contentStyle;
  final List<QuranicDuaSurahOption> surahOptions;
  final List<QuranicDuaCategoryOption> categoryOptions;
  final int? selectedSurahNo;
  final String? selectedCategoryKey;
  final TextEditingController ayahStartController;
  final TextEditingController ayahEndController;
  final int resultCount;
  final int totalCount;
  final Color accentColor;
  final ValueChanged<QuranicDuaContentStyle> onContentStyleChanged;
  final ValueChanged<int?> onSurahChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isBn = DuaL10nHelper.isBangla(context);
    final hasFilters =
        selectedSurahNo != null ||
        selectedCategoryKey != null ||
        ayahStartController.text.trim().isNotEmpty ||
        ayahEndController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: accentColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBn ? 'কুরআনিক ফিল্টার' : 'Quranic Filters',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              if (hasFilters)
                TextButton(
                  onPressed: onClearFilters,
                  style: TextButton.styleFrom(
                    foregroundColor: accentColor,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isBn ? 'রিসেট' : 'Reset',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _FilterDropdown<QuranicDuaContentStyle>(
            label: isBn ? 'সূচি দেখানোর ধরন' : 'Content style',
            value: contentStyle,
            icon: Icons.view_agenda_outlined,
            accentColor: accentColor,
            items: [
              DropdownMenuItem(
                value: QuranicDuaContentStyle.category,
                child: Text(isBn ? 'ক্যাটাগরি অনুযায়ী' : 'By category'),
              ),
              DropdownMenuItem(
                value: QuranicDuaContentStyle.surah,
                child: Text(isBn ? 'সূরা সিরিয়াল অনুযায়ী' : 'By surah order'),
              ),
            ],
            onChanged: (value) {
              if (value != null) onContentStyleChanged(value);
            },
          ),
          const SizedBox(height: 10),
          DuaBookIndexShowcase.buildSurahFilterTarget(
            context: context,
            isQuranicBook: true,
            child: Column(
              children: [
                _FilterDropdown<int?>(
                  label: isBn ? 'সূরা' : 'Surah',
                  value: selectedSurahNo,
                  icon: Icons.menu_book_rounded,
                  accentColor: accentColor,
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(isBn ? 'সব সূরা' : 'All surahs'),
                    ),
                    ...surahOptions.map(
                      (surah) => DropdownMenuItem<int?>(
                        value: surah.surahNo,
                        child: Text(
                          surah.label(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: onSurahChanged,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _AyahField(
                        controller: ayahStartController,
                        enabled: selectedSurahNo != null,
                        label: isBn ? 'আয়াত শুরু' : 'Ayah from',
                        accentColor: accentColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AyahField(
                        controller: ayahEndController,
                        enabled: selectedSurahNo != null,
                        label: isBn ? 'আয়াত শেষ' : 'Ayah to',
                        accentColor: accentColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          DuaBookIndexShowcase.buildCategoryFilterTarget(
            context: context,
            isQuranicBook: true,
            child: _FilterDropdown<String?>(
              label: isBn ? 'ক্যাটাগরি' : 'Category',
              value: selectedCategoryKey,
              icon: Icons.category_outlined,
              accentColor: accentColor,
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(isBn ? 'সব ক্যাটাগরি' : 'All categories'),
                ),
                ...categoryOptions.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category.key,
                    child: Text(
                      category.label(context),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: onCategoryChanged,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isBn
                  ? '${AppTimeFormatter.localizeDigits(totalCount.toString(), 'bn')}টির মধ্যে ${AppTimeFormatter.localizeDigits(resultCount.toString(), 'bn')}টি দোয়া দেখানো হচ্ছে'
                  : 'Showing $resultCount of $totalCount duas',
              style: TextStyle(
                color: accentColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final IconData icon;
  final Color accentColor;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: accentColor),
        filled: true,
        fillColor: tokens.cardBackgroundSoft,
        border: _border(tokens.borderColor),
        enabledBorder: _border(tokens.borderColor),
        focusedBorder: _border(accentColor),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      dropdownColor: tokens.cardBackground,
      style: TextStyle(
        color: tokens.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

class _AyahField extends StatelessWidget {
  const _AyahField({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.accentColor,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: TextStyle(
        color: tokens.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: enabled
            ? tokens.cardBackgroundSoft
            : tokens.cardBackgroundSoft.withValues(alpha: 0.5),
        border: _border(tokens.borderColor),
        enabledBorder: _border(tokens.borderColor),
        disabledBorder: _border(tokens.borderColor.withValues(alpha: 0.6)),
        focusedBorder: _border(accentColor),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}

OutlineInputBorder _border(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
}
