import 'dart:async';
import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../utils/dua_l10n_helper.dart';

/// A premium search field widget featuring a dynamic sliding placeholder carousel.
/// Cycles through helper search phrases in Bangla and English every 3.5 seconds.
class DuaSearchField extends StatefulWidget {
  const DuaSearchField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  State<DuaSearchField> createState() => _DuaSearchFieldState();
}

class _DuaSearchFieldState extends State<DuaSearchField> {
  Timer? _carouselTimer;
  int _currentHintIndex = 0;

  @override
  void initState() {
    super.initState();
    _startPlaceholderCarousel();
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    super.dispose();
  }

  void _startPlaceholderCarousel() {
    _carouselTimer = Timer.periodic(const Duration(milliseconds: 3500), (
      timer,
    ) {
      if (mounted) {
        setState(() {
          _currentHintIndex++;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hints = DuaL10nHelper.searchHints(context);

    // Safety check in case hints list is empty
    final displayHint = hints.isNotEmpty
        ? hints[_currentHintIndex % hints.length]
        : l10n.duaSearchHint;

    return PremiumSearchField(
      controller: widget.controller,
      hintText: displayHint,
      clearTooltip: l10n.clearSearch,
    );
  }
}
