import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';

class SectionPage extends StatelessWidget {
  const SectionPage({required this.section, super.key});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            section.label(l10n),
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            section.subtitle(l10n),
            style: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _FoundationBanner(section: section),
          const SizedBox(height: AppSpacing.lg),
          _PrincipleCard(
            icon: Icons.offline_bolt_outlined,
            color: tokens.success,
            title: l10n.offlineFirst,
            description: l10n.offlineFirstDescription,
          ),
          const SizedBox(height: AppSpacing.md),
          _PrincipleCard(
            icon: Icons.tune_outlined,
            color: section.accentColor(tokens),
            title: l10n.dynamicEngine,
            description: l10n.dynamicEngineDescription,
          ),
          const SizedBox(height: AppSpacing.md),
          _PrincipleCard(
            icon: Icons.lock_outline,
            color: tokens.warning,
            title: l10n.privacyFirst,
            description: l10n.privacyFirstDescription,
          ),
        ],
      ),
    );
  }
}

class _FoundationBanner extends StatelessWidget {
  const _FoundationBanner({required this.section});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final accent = section.accentColor(tokens);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: accent.withValues(alpha: 0.14),
              foregroundColor: accent,
              child: Icon(section.selectedIcon),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.foundationStatus,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.foundationDescription,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrincipleCard extends StatelessWidget {
  const _PrincipleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum AppSection {
  today,
  prayer,
  amal,
  dhikr,
  dua,
  settings;

  IconData get icon {
    return switch (this) {
      AppSection.today => Icons.today_outlined,
      AppSection.prayer => Icons.mosque_outlined,
      AppSection.amal => Icons.checklist_outlined,
      AppSection.dhikr => Icons.repeat_outlined,
      AppSection.dua => Icons.menu_book_outlined,
      AppSection.settings => Icons.settings_outlined,
    };
  }

  IconData get selectedIcon {
    return switch (this) {
      AppSection.today => Icons.today,
      AppSection.prayer => Icons.mosque,
      AppSection.amal => Icons.checklist,
      AppSection.dhikr => Icons.repeat,
      AppSection.dua => Icons.menu_book,
      AppSection.settings => Icons.settings,
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.today,
      AppSection.prayer => l10n.prayer,
      AppSection.amal => l10n.amal,
      AppSection.dhikr => l10n.dhikr,
      AppSection.dua => l10n.dua,
      AppSection.settings => l10n.settings,
    };
  }

  String subtitle(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.todaySubtitle,
      AppSection.prayer => l10n.prayerSubtitle,
      AppSection.amal => l10n.amalSubtitle,
      AppSection.dhikr => l10n.dhikrSubtitle,
      AppSection.dua => l10n.duaSubtitle,
      AppSection.settings => l10n.settingsSubtitle,
    };
  }

  Color accentColor(AppThemeTokens tokens) {
    return switch (this) {
      AppSection.today => tokens.success,
      AppSection.prayer => tokens.prayer,
      AppSection.amal => tokens.amal,
      AppSection.dhikr => tokens.dhikr,
      AppSection.dua => tokens.dua,
      AppSection.settings => tokens.warning,
    };
  }
}
