import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';
import '../../../../core/platform/app_platform.dart';

class SettingsShowcase {
  static final GlobalKey appearanceKey = GlobalKey();
  static final GlobalKey widgetKey = GlobalKey();
  static final GlobalKey profileKey = GlobalKey();
  static final GlobalKey appGuideKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isBn = l10n.localeName == 'bn';

    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.settings,
      steps: [
        ShowcaseTourStep(
          key: appearanceKey,
          title: isBn ? 'অ্যাপ থিম ও ভাষা' : 'Appearance & Language',
          description: isBn
              ? 'পছন্দের কালার থিম, ডার্ক মোড এবং বাংলা/ইংরেজি ভাষা পরিবর্তন করুন।'
              : 'Customize app color theme, dark mode, and language options.',
        ),
        // The widget tile is only there on Android.
        if (hasAndroidNativeFeatures)
          ShowcaseTourStep(
            key: widgetKey,
            title: isBn
                ? 'হোম উইজেট ও ডিভাইস পারমিশন'
                : 'Widgets & Device Permissions',
            description: isBn
                ? 'সালাত, আমল ও জিকির উইজেট হোম স্ক্রিনে যোগ করুন এবং ডিভাইস পারমিশন সেটআপ করুন।'
                : 'Add Prayer, Amal and Dhikr widgets to home screen and check device permissions.',
          ),
        ShowcaseTourStep(
          key: profileKey,
          title: l10n.settingsShowcaseProfileTitle,
          description: l10n.settingsShowcaseProfileDesc,
        ),
        ShowcaseTourStep(
          key: appGuideKey,
          title: l10n.settingsShowcaseAppGuideTitle,
          description: l10n.settingsShowcaseAppGuideDesc,
        ),
      ],
    );
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context);
    final index = tourConfig.steps.indexWhere((s) => s.key == key);
    if (index == -1) return child;

    final step = tourConfig.steps[index];
    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: tourConfig.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: tourConfig.steps.length,
      targetBorderRadius: borderRadius,
      child: child,
    );
  }

  static Widget buildAppearanceTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: appearanceKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildWidgetTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: widgetKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildProfileTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: profileKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildAppGuideTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: appGuideKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
