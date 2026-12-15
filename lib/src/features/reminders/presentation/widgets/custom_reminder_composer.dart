import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_category_repository.dart';
import '../providers/reminders_providers.dart';
import 'reminders_list.dart'; // For getLocalizedCategoryName helper

class CustomReminderComposer extends ConsumerStatefulWidget {
  const CustomReminderComposer({this.quickMode = false, super.key});

  final bool quickMode;

  @override
  ConsumerState<CustomReminderComposer> createState() =>
      _CustomReminderComposerState();
}

class _CustomReminderComposerState
    extends ConsumerState<CustomReminderComposer> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  String? _selectedCategoryId;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  IconData _getIconFromKey(String? iconKey) {
    return switch (iconKey) {
      'person_rounded' => Icons.person_rounded,
      'mosque_rounded' => Icons.mosque_rounded,
      'school_rounded' => Icons.school_rounded,
      'family_restroom_rounded' => Icons.family_restroom_rounded,
      'account_balance_wallet_rounded' => Icons.account_balance_wallet_rounded,
      'favorite_rounded' => Icons.favorite_rounded,
      'label_rounded' => Icons.label_rounded,
      _ => Icons.notifications_none_outlined,
    };
  }

  void _onContinue(List<ReminderCategory> categories) {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null &&
        categories.isNotEmpty &&
        !widget.quickMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).chooseCategory),
          backgroundColor: context.tokens.dangerColor,
        ),
      );
      return;
    }

    final selectedCategory = categories
        .where((category) => category.id == _selectedCategoryId)
        .firstOrNull;

    final tokens = context.tokens;
    final accentColor = selectedCategory == null
        ? tokens.settingsAccent
        : tokens.trackerAccentForToken(selectedCategory.colorToken);
    final iconData = _getIconFromKey(selectedCategory?.iconKey);

    Navigator.of(context).pop(
      CustomReminderComposerResult(
        title: _titleController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        categoryId: _selectedCategoryId,
        accentColor: accentColor,
        icon: iconData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    ref.watch(reminderCategoriesBootstrapProvider);
    final categoriesAsync = ref.watch(reminderCategoriesProvider);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.pageBackground,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              decoration: BoxDecoration(
                color: tokens.headerBackground,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(tokens.panelRadius),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: tokens.settingsAccent.withValues(alpha: 0.15),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.settingsAccent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: tokens.settingsAccent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(
                      Icons.label_rounded,
                      color: tokens.settingsAccent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.createCustomReminder,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: tokens.textSecondary,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens.dividerColor),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!widget.quickMode)
                        categoriesAsync.when(
                          data: (categories) {
                            if (_selectedCategoryId == null &&
                                categories.isNotEmpty) {
                              _selectedCategoryId = categories.first.id;
                            }
                            final activeCategory = _selectedCategoryId != null
                                ? categories.firstWhere(
                                    (c) => c.id == _selectedCategoryId,
                                    orElse: () => categories.first,
                                  )
                                : null;

                            final previewColor = activeCategory != null
                                ? tokens.trackerAccentForToken(
                                    activeCategory.colorToken,
                                  )
                                : tokens.settingsAccent;
                            final previewIcon = activeCategory != null
                                ? _getIconFromKey(activeCategory.iconKey)
                                : Icons.notifications_none_outlined;

                            return Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: tokens.cardBackground,
                                gradient: LinearGradient(
                                  colors: [
                                    previewColor.withValues(alpha: 0.1),
                                    tokens.cardBackground,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(
                                  tokens.panelRadius,
                                ),
                                border: Border.all(
                                  color: previewColor.withValues(alpha: 0.3),
                                ),
                                boxShadow: context.lightShadows([
                                  BoxShadow(
                                    color: previewColor.withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]),
                              ),
                              child: Row(
                                children: [
                                  PremiumRoundIconBadge(
                                    icon: previewIcon,
                                    accent: previewColor,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _titleController.text.isEmpty
                                              ? l10n.customReminder
                                              : _titleController.text,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.titleMedium
                                              ?.copyWith(
                                                color: tokens.textPrimary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          activeCategory != null
                                              ? getLocalizedCategoryName(
                                                  context,
                                                  activeCategory.name,
                                                )
                                              : '',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: previewColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          loading: () => const SizedBox(height: 70),
                          error: (_, _) => const SizedBox(height: 70),
                        ),
                      if (!widget.quickMode)
                        const SizedBox(height: AppSpacing.lg),

                      // Title Field
                      Text(
                        l10n.reminderTitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      PremiumTextField(
                        controller: _titleController,
                        hintText: l10n.reminderTitleHint,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.reminderTitleRequired;
                          }
                          return null;
                        },
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      if (!widget.quickMode) ...[
                        // Note Field
                        Text(
                          l10n.reminderNoteOptional,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        PremiumTextField(
                          controller: _noteController,
                          hintText: l10n.reminderNoteHint,
                          maxLines: 2,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Category Title + Button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.reminderCategory,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _showNewCategoryDialog(context),
                              icon: Icon(
                                Icons.add_circle_outline_rounded,
                                size: 16,
                                color: tokens.settingsAccent,
                              ),
                              label: Text(
                                l10n.addCategory,
                                style: TextStyle(
                                  color: tokens.settingsAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),

                        // Category Picker Grid
                        categoriesAsync.when(
                          data: (categories) {
                            if (categories.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: Center(
                                  child: Text(
                                    l10n.noCategoriesYet,
                                    style: TextStyle(color: tokens.textMuted),
                                  ),
                                ),
                              );
                            }
                            return Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: categories.map((cat) {
                                final isSelected =
                                    cat.id == _selectedCategoryId;
                                final catColor = tokens.trackerAccentForToken(
                                  cat.colorToken,
                                );
                                final catIcon = _getIconFromKey(cat.iconKey);
                                return InkWell(
                                  onTap: () => setState(
                                    () => _selectedCategoryId = cat.id,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    tokens.pillRadius,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? catColor.withValues(alpha: 0.15)
                                          : tokens.cardBackground,
                                      borderRadius: BorderRadius.circular(
                                        tokens.pillRadius,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? catColor
                                            : tokens.borderColor,
                                        width: isSelected ? 1.5 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isSelected
                                              ? Icons.check_circle_rounded
                                              : catIcon,
                                          size: 16,
                                          color: isSelected
                                              ? catColor
                                              : tokens.textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          getLocalizedCategoryName(
                                            context,
                                            cat.name,
                                          ),
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: isSelected
                                                ? catColor
                                                : tokens.textSecondary,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(
                            child: Text(
                              l10n.commonSomethingWentWrong,
                              style: TextStyle(color: tokens.dangerColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],

                      // Continue Button
                      categoriesAsync.when(
                        data: (categories) => PremiumPillButton(
                          label: l10n.continueToSchedule,
                          leadingIcon: Icons.arrow_forward_rounded,
                          accentColor: tokens.settingsAccent,
                          onPressed: () => _onContinue(categories),
                        ),
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNewCategoryDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const NewCategoryDialog(),
    );
  }
}

class NewCategoryDialog extends ConsumerStatefulWidget {
  const NewCategoryDialog({super.key});

  @override
  ConsumerState<NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends ConsumerState<NewCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedIconKey = 'person_rounded';
  String _selectedColorToken = 'settings';

  final _availableIcons = [
    ('Person', Icons.person_rounded, 'person_rounded'),
    ('Worship', Icons.mosque_rounded, 'mosque_rounded'),
    ('Study', Icons.school_rounded, 'school_rounded'),
    ('Family', Icons.family_restroom_rounded, 'family_restroom_rounded'),
    (
      'Wallet',
      Icons.account_balance_wallet_rounded,
      'account_balance_wallet_rounded',
    ),
    ('Heart', Icons.favorite_rounded, 'favorite_rounded'),
    ('Label', Icons.label_rounded, 'label_rounded'),
  ];

  final _availableTokens = [
    ('Settings', 'settings'),
    ('Prayer', 'prayer'),
    ('Amal', 'amal'),
    ('Dua', 'dua'),
    ('Reading', 'reading'),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final repo = ref.read(reminderCategoryRepositoryProvider);

    // Prevent duplicate category names (case-insensitive)
    final existing = await repo.getReminderCategories();
    final hasDuplicate = existing.any(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
    );

    if (hasDuplicate) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).categoryExists),
          backgroundColor: context.tokens.dangerColor,
        ),
      );
      return;
    }

    await repo.createReminderCategory(
      name: name,
      iconKey: _selectedIconKey,
      colorToken: _selectedColorToken,
      sortOrder: existing.length,
    );

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.pageBackground,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tokens
                        .trackerAccentForToken(_selectedColorToken)
                        .withValues(alpha: 0.12),
                    tokens.headerBackground,
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(tokens.panelRadius),
                ),
              ),
              child: Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: Icons.category_rounded,
                    accent: tokens.trackerAccentForToken(_selectedColorToken),
                    size: 36,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.newCategory,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.categoryName,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    PremiumTextField(
                      controller: _nameController,
                      hintText: l10n.categoryNameHint,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.categoryNameRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Icon Grid Select
                    Text(
                      l10n.selectIcon,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _availableIcons.map((iconTuple) {
                          final isSelected = iconTuple.$3 == _selectedIconKey;
                          final accent = tokens.trackerAccentForToken(
                            _selectedColorToken,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.sm,
                            ),
                            child: InkWell(
                              onTap: () => setState(
                                () => _selectedIconKey = iconTuple.$3,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? accent.withValues(alpha: 0.15)
                                      : tokens.cardBackground,
                                  border: Border.all(
                                    color: isSelected
                                        ? accent
                                        : tokens.borderColor,
                                    width: isSelected ? 2.0 : 1.0,
                                  ),
                                ),
                                child: Icon(
                                  iconTuple.$2,
                                  size: 20,
                                  color: isSelected
                                      ? accent
                                      : tokens.textSecondary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Color Selection
                    Text(
                      l10n.selectColorAccent,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: _availableTokens.map((tokenTuple) {
                        final isSelected = tokenTuple.$2 == _selectedColorToken;
                        final color = tokens.trackerAccentForToken(
                          tokenTuple.$2,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: InkWell(
                            onTap: () => setState(
                              () => _selectedColorToken = tokenTuple.$2,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: color,
                                border: Border.all(
                                  color: isSelected
                                      ? tokens.textPrimary
                                      : Colors.transparent,
                                  width: 2.0,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.4),
                                          blurRadius: 6,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Actions Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            l10n.cancel,
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.trackerAccentForToken(
                              _selectedColorToken,
                            ),
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                tokens.cardRadius,
                              ),
                            ),
                          ),
                          onPressed: _onSave,
                          child: Text(l10n.save),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomReminderComposerResult {
  final String title;
  final String? note;
  final String? categoryId;
  final Color accentColor;
  final IconData icon;

  CustomReminderComposerResult({
    required this.title,
    this.note,
    this.categoryId,
    required this.accentColor,
    required this.icon,
  });
}
