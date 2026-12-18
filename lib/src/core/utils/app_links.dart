import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localization/generated/app_localizations.dart';

/// Every outside link the app opens: the web guide, the app's page, the
/// privacy policy and the support channels. Change a link here only.
abstract final class AppLinks {
  /// The full user guide on effytechbd.com (pictures, PDF), in Bangla.
  static const webGuideBn =
      'https://effytechbd.com/projects/islamic-amal-tracker/guide/index.html';

  /// The same guide, opened at its English part.
  static const webGuideEn = '$webGuideBn#/en/';

  /// The app's page on the Effy Tech website.
  static const website = 'https://effytechbd.com/projects/islamic-amal-tracker';

  /// On the Effy Tech website since 2.3.3 (the old Firebase page was out
  /// of date, 2026-11-27).
  static const privacyPolicy =
      'https://effytechbd.com/projects/islamic-amal-tracker/privacy-policy/index.html';

  static const facebookPage = 'https://www.facebook.com/islamicamaltracker';
  static const instagram = 'https://www.instagram.com/islamicamaltracker/';
  static const facebookGroup = 'https://www.facebook.com/groups/amaltracker';
  static const whatsApp = 'https://wa.me/8801730814853';
  static const supportEmail = 'alifsalek.as@gmail.com';

  /// The Tanzil Project, source of the Quran text (its terms ask for a
  /// link so users can follow changes to the text).
  static const tanzil = 'https://tanzil.net';

  /// The web guide in the app's language: Bangla, else English.
  static String webGuideFor(String localeName) =>
      localeName.startsWith('bn') ? webGuideBn : webGuideEn;
}

/// Opens [url] outside the app (browser, WhatsApp, Facebook...). When
/// nothing can open it, copies it and says so.
Future<void> openAppLink(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    if (!context.mounted) return;
    var copied = url;
    if (url.startsWith('mailto:')) {
      copied = url.replaceFirst('mailto:', '').split('?').first;
    }
    await Clipboard.setData(ClipboardData(text: copied));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).contactOpenFailedCopied(copied),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Opens the web guide in the app's language.
Future<void> openWebGuide(BuildContext context) => openAppLink(
  context,
  AppLinks.webGuideFor(AppLocalizations.of(context).localeName),
);
