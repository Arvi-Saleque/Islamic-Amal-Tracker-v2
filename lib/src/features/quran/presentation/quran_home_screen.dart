import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import 'quran_tab.dart';

/// The Quran feature's own page: where the user stopped, daily surahs,
/// and the surah / juz / page / bookmark lists. Opened from the More page
/// for now; where it lives in the app is decided later.
class QuranHomeScreen extends StatelessWidget {
  const QuranHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.tokens.pageBackground,
      body: const SafeArea(bottom: false, child: QuranTab()),
    );
  }
}

/// Opens [QuranHomeScreen] inside the current tab (the bottom bar stays).
Future<void> openQuranHome(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranHomeScreen()));
