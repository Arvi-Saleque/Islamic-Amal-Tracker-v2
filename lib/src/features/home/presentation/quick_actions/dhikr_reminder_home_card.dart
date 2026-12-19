import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/app_tones.dart';
import '../../../../core/utils/app_time_formatter.dart';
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
import 'shortcut_tiles.dart';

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
    final tone = tokens.tones.worship;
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
    final targetText = today.target > 0
        ? AppTimeFormatter.localizeDigits('/${today.target}', l10n.localeName)
        : null;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ToneSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: tone.tint,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox.square(
                      dimension: 76,
                      child: CircularProgressIndicator(
                        value: (progress ?? 0).clamp(0.0, 1.0),
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: tone.solid.withValues(
                          alpha: dark ? 0.28 : 0.18,
                        ),
                        valueColor: AlwaysStoppedAnimation(tone.solid),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          countText,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                        if (targetText != null)
                          Text(
                            targetText,
                            style: textTheme.labelMedium?.copyWith(
                              color: tokens.textMuted,
                              fontSize: 12,
                              height: 1.1,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dhikrCardTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      dhikrReminderTodayText(l10n, today),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tone.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (line.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.notifications_none_rounded,
                                size: 14,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                line,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Semantics(
                label: l10n.dhikrCardSwitch,
                child: Switch(
                  value: today.on,
                  activeTrackColor: tone.solid,
                  activeThumbColor: tone.onSolid,
                  onChanged: !loaded || _busy ? null : _setOn,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _RecitePill(
                  tone: tone,
                  label: l10n.dhikrCardDurood(durood?.countPerTap ?? 11),
                  onTap: _busy ? null : () => _recite(DhikrIntervalKind.durood),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _RecitePill(
                  tone: tone,
                  label: l10n.dhikrCardIstighfar(istighfar?.countPerTap ?? 11),
                  onTap: _busy
                      ? null
                      : () => _recite(DhikrIntervalKind.istighfar),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Tooltip(
                message: l10n.settings,
                child: Material(
                  color: tone.tint,
                  shape: CircleBorder(side: BorderSide(color: tone.border)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => openDhikrReminderSettings(context),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        Icons.tune_rounded,
                        color: tone.ink,
                        semanticLabel: l10n.settings,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A filled pill in the tone's gradient; dimmed while [onTap] is null.
class _RecitePill extends StatelessWidget {
  const _RecitePill({
    required this.tone,
    required this.label,
    required this.onTap,
  });

  final AppTone tone;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: ShapeDecoration(
              gradient: tone.gradient,
              shape: const StadiumBorder(),
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const StadiumBorder(),
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: tone.onSolid,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
