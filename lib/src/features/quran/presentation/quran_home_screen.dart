import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'quran_tab.dart';

/// The Quran feature's own page: continue reading, search, surahs, juz
/// and bookmarks. Opened from the More page for now; where it lives in
/// the app is decided later.
class QuranHomeScreen extends StatelessWidget {
  const QuranHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.quran),
      ),
      body: const QuranTab(),
    );
  }
}

/// Opens [QuranHomeScreen] inside the current tab (the bottom bar stays).
Future<void> openQuranHome(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranHomeScreen()));
