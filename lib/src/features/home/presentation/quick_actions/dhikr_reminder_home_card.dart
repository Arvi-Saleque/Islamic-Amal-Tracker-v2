import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/data/dhikr_interval_service.dart';
import '../../../reminders/data/dhikr_interval_settings.dart';
import '../../../reminders/presentation/providers/dhikr_interval_providers.dart';
import '../../../settings/presentation/settings_detail_pages.dart';
import '../../../settings/presentation/widgets/dhikr_interval_settings_card.dart'
    show dhikrIntervalNextText;
import '../../../smart/data/smart_event_types.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../providers/home_date_provider.dart';
import '../providers/today_dashboard_providers.dart';

/// Today's Durood and Istighfar on Home: what was recited, the target, and
/// whether the reminders are on.
typedef DhikrReminderToday = ({int count, int target, bool on});

/// The local ids of the Durood and Istighfar items the reminders count into
/// (the same item the reminder's "Recited" uses).
final dhikrReminderItemIdsProvider =
    FutureProvider.autoDispose<Map<DhikrIntervalKind, String>>((ref) async {
      ref.watch(todayDhikrItemsProvider);
      final service = ref.watch(dhikrIntervalServiceProvider);
      final ids = <DhikrIntervalKind, String>{};
      for (final kind in DhikrIntervalKind.values) {
        final settings = await ref.watch(
          dhikrIntervalSettingsProvider(kind).future,
        );
        final item = await service.findTrackerItem(
          kind,
          settings.trackerItemId,
        );
        if (item != null) ids[kind] = item.id;
      }
      return ids;
    });

final dhikrReminderTodayProvider = Provider.autoDispose<DhikrReminderToday>((
  ref,
) {
  final ids = ref.watch(dhikrReminderItemIdsProvider).value ?? const {};
  final logs = ref.watch(todayDhikrLogsProvider).value ?? const [];
  var count = 0;
  for (final log in logs) {
    if (ids.containsValue(log.trackerItemId)) count += log.completedCount;
  }
  var target = 0;
  var on = false;
  for (final kind in DhikrIntervalKind.values) {
    final settings = ref.watch(dhikrIntervalSettingsProvider(kind)).value;
    if (settings?.enabled != true) continue;
    on = true;
    target +=
        ref.watch(dhikrIntervalTodayPlanProvider(kind)).value?.target ?? 0;
  }
  return (count: count, target: target, on: on);
});

/// Text under the Durood/Istighfar circle: "আজ 33/176 বার" or "আজ 33 বার".
String dhikrReminderTodayText(AppLocalizations l10n, DhikrReminderToday t) =>
    t.target > 0
    ? l10n.dhikrCardToday(t.count, t.target)
    : l10n.dhikrCardTodayCount(t.count);

void openDhikrReminderSettings(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RemindersSettingsPage()),
  );
}

class DhikrReminderHomeCard extends ConsumerStatefulWidget {
  const DhikrReminderHomeCard({super.key});

  @override
  ConsumerState<DhikrReminderHomeCard> createState() =>
      _DhikrReminderHomeCardState();
}

class _DhikrReminderHomeCardState extends ConsumerState<DhikrReminderHomeCard> {
  bool _busy = false;

  Future<void> _setOn(bool on) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final service = ref.read(dhikrIntervalServiceProvider);
      for (final kind in DhikrIntervalKind.values) {
        final settings = ref.read(dhikrIntervalSettingsProvider(kind)).value;
        if (settings == null || settings.enabled == on) continue;
        await service.save(settings.copyWith(enabled: on));
      }
      ref.invalidate(dhikrIntervalStatusProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recite(DhikrIntervalKind kind) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var ok = false;
    final settings =
        ref.read(dhikrIntervalSettingsProvider(kind)).value ??
        DhikrIntervalSettings(kind: kind);
    try {
      final item = await ref
          .read(dhikrIntervalServiceProvider)
          .ensureTrackerItem(kind, settings.trackerItemId);
      if (item != null) {
        await ref
            .read(trackerRepositoryProvider)
            .addDhikrCount(
              trackerItemId: item.id,
              date: ref.read(todayDateProvider),
              amount: settings.countPerTap,
              source: SmartEventSource.manual,
              fromReminder: true,
            );
        ok = true;
        ref.invalidate(dhikrReminderItemIdsProvider);
      }
    } catch (_) {
      ok = false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? l10n.dhikrCardAdded(settings.countPerTap)
                : l10n.dhikrCardNotAdded,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.dhikr;
    final today = ref.watch(dhikrReminderTodayProvider);
    final status = ref.watch(dhikrIntervalStatusProvider).value;
    final durood = ref
        .watch(dhikrIntervalSettingsProvider(DhikrIntervalKind.durood))
        .value;
    final istighfar = ref
        .watch(dhikrIntervalSettingsProvider(DhikrIntervalKind.istighfar))
        .value;
    final loaded = durood != null && istighfar != null;

    final String line;
    if (!today.on) {
      line = l10n.dhikrCardOff;
    } else if (status != null &&
        {
          if (durood?.enabled == true) DhikrIntervalKind.durood,
          if (istighfar?.enabled == true) DhikrIntervalKind.istighfar,
        }.every(status.paused.contains)) {
      line = l10n.dhikrCardPausedToday;
    } else if (status?.nextFire != null) {
      line = dhikrIntervalNextText(l10n, status!.nextFire!, DateTime.now());
    } else {
      line = '';
    }

    final progress = today.target > 0 ? today.count / today.target : null;
    final countText = AppTimeFormatter.localizeDigits(
      '${today.count}',
      l10n.localeName,
    );

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 64,
                      child: CircularProgressIndicator(
                        value: (progress ?? 0).clamp(0.0, 1.0),
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: accent.withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation(accent),
                      ),
                    ),
                    Text(
                      countText,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dhikrCardTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dhikrReminderTodayText(l10n, today),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (line.isNotEmpty)
                      Text(
                        line,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Semantics(
                label: l10n.dhikrCardSwitch,
                child: Switch(
                  value: today.on,
                  onChanged: !loaded || _busy ? null : _setOn,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () => _recite(DhikrIntervalKind.durood),
                  child: Text(
                    l10n.dhikrCardDurood(durood?.countPerTap ?? 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () => _recite(DhikrIntervalKind.istighfar),
                  child: Text(
                    l10n.dhikrCardIstighfar(istighfar?.countPerTap ?? 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                tooltip: l10n.settings,
                onPressed: () => openDhikrReminderSettings(context),
                icon: Icon(Icons.tune_rounded, color: accent),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
