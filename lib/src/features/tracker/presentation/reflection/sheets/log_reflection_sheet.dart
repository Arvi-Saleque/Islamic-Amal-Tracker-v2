import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../widgets/status_pill.dart';

class LogReflectionSheet extends ConsumerStatefulWidget {
  const LogReflectionSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;

  @override
  ConsumerState<LogReflectionSheet> createState() => _LogReflectionSheetState();
}

class _LogReflectionSheetState extends ConsumerState<LogReflectionSheet> {
  final _resistanceController = TextEditingController();
  final _noteController = TextEditingController();
  late GunahStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _status = reflectionStatusFromValue(log?.status);
    if (log?.resistanceCount != null) {
      _resistanceController.text = log!.resistanceCount.toString();
    }
    _noteController.text = log?.note ?? '';
  }

  @override
  void dispose() {
    _resistanceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.logReflection,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(widget.item.title),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.privateReflectionHint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: AppLineHeights.normal,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumDropdownField<GunahStatus>(
              value: _status,
              labelText: l10n.reflectionStatus,
              items: GunahStatus.values,
              itemLabelBuilder: (status) => status.label(l10n),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumNumberField(
              controller: _resistanceController,
              labelText: l10n.resistanceCount,
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumTextField(
              controller: _noteController,
              minLines: 3,
              maxLines: 5,
              labelText: l10n.privateNote,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : Navigator.of(context).pop,
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    final resistanceText = _resistanceController.text.trim();

    await ref
        .read(trackerRepositoryProvider)
        .setGunahReflection(
          trackerItemId: widget.item.id,
          date: widget.date,
          status: _status,
          resistanceCount: resistanceText.isEmpty
              ? null
              : int.parse(resistanceText),
          note: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> showReflectionLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  GunahLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => LogReflectionSheet(date: date, item: item, log: log),
  );
}
