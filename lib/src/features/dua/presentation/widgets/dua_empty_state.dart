import 'package:flutter/material.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../utils/dua_l10n_helper.dart';

class DuaEmptyState extends StatelessWidget {
  const DuaEmptyState({required this.onClearSearch, super.key});

  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: PremiumEmptyState(
        icon: Icons.search_off_rounded,
        title: AppLocalizations.of(context).noDuasFound,
        body: DuaL10nHelper.emptyStateBody(context),
        accentColor: context.tokens.dua,
        action: OutlinedButton.icon(
          onPressed: onClearSearch,
          icon: const Icon(Icons.close_rounded),
          label: Text(AppLocalizations.of(context).clearSearch),
        ),
      ),
    );
  }
}
