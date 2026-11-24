import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';

/// The tour of the Durood/Istighfar reminders (Settings → Reminders, 2.3.1),
/// shown on the Durood part. [enabled]: Durood is on, so its rows show;
/// [android]: the preview buttons show.
abstract final class DhikrRemindersShowcase {
  static final previewBothKey = GlobalKey();
  static final switchKey = GlobalKey();
  static final everyKey = GlobalKey();
  static final untilKey = GlobalKey();
  static final quietKey = GlobalKey();
  static final countKey = GlobalKey();
  static final previewKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    required bool enabled,
    required bool android,
  }) {
    final l10n = AppLocalizations.of(context);
    ShowcaseTourStep step(GlobalKey key, String title, String description) =>
        ShowcaseTourStep(key: key, title: title, description: description);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.dhikrReminders,
      steps: [
        step(
          switchKey,
          l10n.showcaseDhikrRemSwitchTitle,
          l10n.showcaseDhikrRemSwitchDesc,
        ),
        if (android)
          step(
            previewBothKey,
            l10n.showcaseDhikrRemBothTitle,
            l10n.showcaseDhikrRemBothDesc,
          ),
        if (enabled) ...[
          step(
            everyKey,
            l10n.showcaseDhikrRemEveryTitle,
            l10n.showcaseDhikrRemEveryDesc,
          ),
          step(
            untilKey,
            l10n.showcaseDhikrRemUntilTitle,
            l10n.showcaseDhikrRemUntilDesc,
          ),
          step(
            quietKey,
            l10n.showcaseDhikrRemQuietTitle,
            l10n.showcaseDhikrRemQuietDesc,
          ),
          step(
            countKey,
            l10n.showcaseDhikrRemCountTitle,
            l10n.showcaseDhikrRemCountDesc,
          ),
          if (android)
            step(
              previewKey,
              l10n.showcaseDhikrRemPreviewTitle,
              l10n.showcaseDhikrRemPreviewDesc,
            ),
        ],
      ],
    );
  }
}
