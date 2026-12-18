import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../dua/presentation/dua_screen.dart';
import 'quran_tab.dart';

/// Which tab "কুরআন ও দোয়া" shows; remembered on this phone.
enum QuranDuaTab { quran, dua }

const _lastTabKey = 'quran_dua.last_tab';

/// "কুরআন ও দোয়া" (quran.md, part 1, 2): the dua section with two tabs,
/// কুরআন and দোয়া (the dua books as before). The dua tab is built the
/// first time it is shown, so its notice and tour wait for it.
class QuranDuaScreen extends ConsumerStatefulWidget {
  const QuranDuaScreen({super.key});

  @override
  ConsumerState<QuranDuaScreen> createState() => _QuranDuaScreenState();
}

class _QuranDuaScreenState extends ConsumerState<QuranDuaScreen> {
  late QuranDuaTab _tab;
  bool _duaBuilt = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(sharedPreferencesProvider).getString(_lastTabKey);
    _tab = QuranDuaTab.values.firstWhere(
      (t) => t.name == saved,
      orElse: () => QuranDuaTab.quran,
    );
    if (_duaTourPending(ref.read(pendingShowcaseReplayProvider))) {
      _tab = QuranDuaTab.dua;
    }
    _duaBuilt = _tab == QuranDuaTab.dua;
  }

  static bool _duaTourPending(ShowcaseTourId? id) =>
      id == ShowcaseTourId.dua || id == ShowcaseTourId.duaBookIndex;

  void _select(QuranDuaTab tab) {
    if (tab == _tab) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tab = tab;
      if (tab == QuranDuaTab.dua) _duaBuilt = true;
    });
    ref.read(sharedPreferencesProvider).setString(_lastTabKey, tab.name);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (_duaTourPending(next)) _select(QuranDuaTab.dua);
    });

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                AppSpacing.md,
                tokens.pagePadding,
                0,
              ),
              child: _TabSwitch(
                tab: _tab,
                quranLabel: l10n.quranTab,
                duaLabel: l10n.dua,
                onSelect: _select,
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _tab.index,
                children: [
                  const QuranTab(),
                  if (_duaBuilt) const DuaScreen() else const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two large pills: কুরআন | দোয়া.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({
    required this.tab,
    required this.quranLabel,
    required this.duaLabel,
    required this.onSelect,
  });

  final QuranDuaTab tab;
  final String quranLabel;
  final String duaLabel;
  final ValueChanged<QuranDuaTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Widget pill(QuranDuaTab value, String label, IconData icon) {
      final selected = value == tab;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: Material(
            color: selected ? tokens.dua : Colors.transparent,
            borderRadius: BorderRadius.circular(tokens.pillRadius),
            child: InkWell(
              borderRadius: BorderRadius.circular(tokens.pillRadius),
              onTap: () => onSelect(value),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected
                          ? tokens.textInverse
                          : tokens.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: selected
                            ? tokens.textInverse
                            : tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          pill(QuranDuaTab.quran, quranLabel, Icons.auto_stories_rounded),
          pill(QuranDuaTab.dua, duaLabel, Icons.menu_book_rounded),
        ],
      ),
    );
  }
}
