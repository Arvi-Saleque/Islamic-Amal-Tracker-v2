import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../settings/presentation/widgets/settings_detail_scaffold.dart';
import 'jamaah_settings_panel.dart';

/// Opens [JamaahTimesScreen] on top of whatever is showing (a page or a
/// sheet).
Future<void> openJamaahTimes(BuildContext context) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const JamaahTimesScreen()));
}

/// "জামাতের সময়": the mosque's jamaat time for each prayer (and Jumu'ah),
/// a today-only change, and a reminder before the jamaat. Reminders
/// "before/after jamaat", the salah lock "from jamaat" and the jamaat time
/// in prayer reminder texts all read these times. Reached from Settings →
/// ইবাদত ও ডিভাইস and from the places that need a jamaat time.
class JamaahTimesScreen extends StatelessWidget {
  const JamaahTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    Widget use(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tokens.prayerAccent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );

    return SettingsDetailScaffold(
      title: l10n.jamaahTimesTitle,
      subtitle: l10n.jamaahTimesSubtitle,
      icon: Icons.groups_rounded,
      accent: tokens.prayerAccent,
      children: [
        PremiumCard(
          accent: tokens.prayerAccent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.jamaahTimesIntro,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              use(
                Icons.notifications_active_rounded,
                l10n.jamaahTimesUseReminder,
              ),
              use(Icons.lock_clock_rounded, l10n.jamaahTimesUseLock),
              use(Icons.short_text_rounded, l10n.jamaahTimesUseText),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.jamaahTimesHowTo,
                style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const JamaahSettingsPanel(showHeader: false),
      ],
    );
  }
}

/// A small "set jamaat times" button for places that offer a jamaat-based
/// choice but have no jamaat time yet.
class JamaahTimesLink extends StatelessWidget {
  const JamaahTimesLink({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = color ?? context.tokens.prayerAccent;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.groups_rounded, size: 18),
        label: Text(l10n.jamaahTimesSetButton),
        onPressed: () => openJamaahTimes(context),
      ),
    );
  }
}
