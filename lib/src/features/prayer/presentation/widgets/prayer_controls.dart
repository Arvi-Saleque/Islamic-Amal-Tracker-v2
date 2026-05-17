part of '../prayer_screen.dart';

class _ExpandedPrayerControls extends ConsumerWidget {
  const _ExpandedPrayerControls({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (log.isJumuah) {
      return _JumuahControls(log: log);
    }

    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final fardStatus = _fardStatusFromValue(log.fardStatus);
    final punctualityStatus = _punctualityStatusFromValue(
      log.punctualityStatus,
    );
    final jamaatStatus = _jamaatStatusFromValue(log.jamaatStatus);
    final isFardPrayed = fardStatus == FardStatus.prayed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.fard,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              icon: Icons.check_rounded,
              label: l10n.onTime,
              selected:
                  isFardPrayed && punctualityStatus == PunctualityStatus.onTime,
              accent: tokens.prayer,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.onTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.congregation
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: fardStatus == FardStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.late,
              selected:
                  isFardPrayed &&
                  punctualityStatus == PunctualityStatus.lateWithinTime,
              accent: tokens.warning,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.lateWithinTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.alone
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              label: l10n.kaza,
              selected: fardStatus == FardStatus.kaza,
              accent: tokens.warning,
              onTap: () => _updateFard(ref, FardStatus.kaza),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: fardStatus == FardStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateFard(ref, FardStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: fardStatus == FardStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.excused),
            ),
          ],
        ),
        if (isFardPrayed) ...[
          const SizedBox(height: AppSpacing.md),
          PremiumSegmentedControl<JamaatStatus>(
            value: jamaatStatus == JamaatStatus.notApplicable
                ? JamaatStatus.alone
                : jamaatStatus,
            accent: tokens.prayer,
            options: [
              PremiumSegmentedOption(
                value: JamaatStatus.congregation,
                icon: Icons.groups_rounded,
                label: l10n.congregation,
              ),
              PremiumSegmentedOption(
                value: JamaatStatus.alone,
                icon: Icons.person_rounded,
                label: l10n.alone,
              ),
            ],
            onChanged: (value) => _updateFard(
              ref,
              FardStatus.prayed,
              punctuality: punctualityStatus == PunctualityStatus.notApplicable
                  ? PunctualityStatus.onTime
                  : punctualityStatus,
              jamaat: value,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _SunnahControls(log: log),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _PrayerNoteCard(log: log),
        ],
      ],
    );
  }

  Future<void> _updateFard(
    WidgetRef ref,
    FardStatus status, {
    PunctualityStatus? punctuality,
    JamaatStatus? jamaat,
  }) {
    return ref
        .read(prayerRepositoryProvider)
        .updateFardStatus(
          prayerLogId: log.id,
          fardStatus: status,
          punctualityStatus: punctuality,
          jamaatStatus: jamaat,
        );
  }
}

class _JumuahControls extends ConsumerWidget {
  const _JumuahControls({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final status = _jumuahStatusFromValue(log.jumuahStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.jumuah,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              icon: Icons.groups_rounded,
              label: l10n.jumuahWithCongregation,
              selected: status == JumuahStatus.prayedJumuah,
              accent: tokens.prayer,
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedJumuah),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: status == JumuahStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.dhuhrPrayedInstead,
              selected: status == JumuahStatus.prayedDhuhrInstead,
              accent: tokens.warning,
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedDhuhrInstead),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: status == JumuahStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateJumuah(ref, JumuahStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: status == JumuahStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.excused),
            ),
          ],
        ),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _PrayerNoteCard(log: log),
        ],
      ],
    );
  }

  Future<void> _updateJumuah(WidgetRef ref, JumuahStatus status) {
    return ref
        .read(prayerRepositoryProvider)
        .updateJumuahStatus(prayerLogId: log.id, status: status);
  }
}

class _SunnahControls extends ConsumerWidget {
  const _SunnahControls({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        if (log.sunnahBeforeRakat > 0)
          _OptionalPrayerSegment<SunnahStatus>(
            title: l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
            value: _sunnahStatusFromValue(log.sunnahBeforeStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateSunnahBeforeStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _sunnahStatusLabel(l10n, status),
          ),
        if (log.sunnahBeforeRakat > 0 && log.sunnahAfterRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.sunnahAfterRakat > 0)
          _OptionalPrayerSegment<SunnahStatus>(
            title: l10n.sunnahAfterRakat(log.sunnahAfterRakat),
            value: _sunnahStatusFromValue(log.sunnahAfterStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateSunnahAfterStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _sunnahStatusLabel(l10n, status),
          ),
        if ((log.sunnahBeforeRakat > 0 || log.sunnahAfterRakat > 0) &&
            log.witrRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.witrRakat > 0)
          _OptionalPrayerSegment<WitrStatus>(
            title: l10n.witrRakat(log.witrRakat),
            value: _witrStatusFromValue(log.witrStatus),
            prayedValue: WitrStatus.prayed,
            missedValue: WitrStatus.missed,
            notMarkedValue: WitrStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateWitrStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _witrStatusLabel(l10n, status),
          ),
      ],
    );
  }
}

class _OptionalPrayerSegment<T> extends StatelessWidget {
  const _OptionalPrayerSegment({
    required this.title,
    required this.value,
    required this.prayedValue,
    required this.missedValue,
    required this.notMarkedValue,
    required this.onChanged,
    required this.labelFor,
  });

  final String title;
  final T value;
  final T prayedValue;
  final T missedValue;
  final T notMarkedValue;
  final ValueChanged<T> onChanged;
  final String Function(T value) labelFor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumSegmentedControl<T>(
          value: value,
          accent: tokens.prayer,
          options: [
            PremiumSegmentedOption(
              value: prayedValue,
              label: labelFor(prayedValue),
            ),
            PremiumSegmentedOption(
              value: missedValue,
              label: labelFor(missedValue),
              accent: Theme.of(context).colorScheme.error,
            ),
            PremiumSegmentedOption(
              value: notMarkedValue,
              label: labelFor(notMarkedValue),
              accent: tokens.warning,
            ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

int _prayerOrder(String prayerName) {
  return switch (prayerName) {
    'fajr' => 1,
    'dhuhr' => 2,
    'asr' => 3,
    'maghrib' => 4,
    'isha' => 5,
    _ => 99,
  };
}

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
}

String _prayerNameLabel(AppLocalizations l10n, String prayerName) {
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => prayerName,
  };
}

FardStatus _fardStatusFromValue(String value) {
  return FardStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => FardStatus.notMarked,
  );
}

JumuahStatus _jumuahStatusFromValue(String value) {
  return JumuahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JumuahStatus.notMarked,
  );
}

FardStatus _displayStatusForLog(PrayerLog log) {
  if (!log.isJumuah) {
    return _fardStatusFromValue(log.fardStatus);
  }

  return switch (_jumuahStatusFromValue(log.jumuahStatus)) {
    JumuahStatus.prayedJumuah ||
    JumuahStatus.prayedDhuhrInstead => FardStatus.prayed,
    JumuahStatus.missed => FardStatus.missed,
    JumuahStatus.excused => FardStatus.excused,
    JumuahStatus.notMarked => FardStatus.notMarked,
  };
}

bool _isPrayerCompleted(PrayerLog log) {
  if (log.isJumuah) {
    final status = _jumuahStatusFromValue(log.jumuahStatus);
    return status == JumuahStatus.prayedJumuah ||
        status == JumuahStatus.prayedDhuhrInstead;
  }

  return log.fardStatus == FardStatus.prayed.value;
}

bool _isPrayerKaza(PrayerLog log) {
  return !log.isJumuah && log.fardStatus == FardStatus.kaza.value;
}

bool _isPrayerMissed(PrayerLog log) {
  if (log.isJumuah) {
    return _jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.missed;
  }

  return log.fardStatus == FardStatus.missed.value;
}

bool _isPrayerInCongregation(PrayerLog log) {
  if (log.isJumuah) {
    return _jumuahStatusFromValue(log.jumuahStatus) ==
        JumuahStatus.prayedJumuah;
  }

  return log.fardStatus == FardStatus.prayed.value &&
      log.jamaatStatus == JamaatStatus.congregation.value;
}

PunctualityStatus _punctualityStatusFromValue(String value) {
  return PunctualityStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => PunctualityStatus.notApplicable,
  );
}

JamaatStatus _jamaatStatusFromValue(String value) {
  return JamaatStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JamaatStatus.notApplicable,
  );
}

SunnahStatus _sunnahStatusFromValue(String value) {
  return SunnahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => SunnahStatus.notMarked,
  );
}

WitrStatus _witrStatusFromValue(String value) {
  return WitrStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => WitrStatus.notMarked,
  );
}

String _sunnahStatusLabel(AppLocalizations l10n, SunnahStatus status) {
  return switch (status) {
    SunnahStatus.prayed => l10n.prayed,
    SunnahStatus.missed => l10n.missed,
    SunnahStatus.notMarked => l10n.pending,
    SunnahStatus.notApplicable => l10n.notApplicable,
  };
}

String _witrStatusLabel(AppLocalizations l10n, WitrStatus status) {
  return switch (status) {
    WitrStatus.prayed => l10n.prayed,
    WitrStatus.missed => l10n.missed,
    WitrStatus.notMarked => l10n.pending,
    WitrStatus.notApplicable => l10n.notApplicable,
  };
}

Color _statusColor(BuildContext context, FardStatus status) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return switch (status) {
    FardStatus.prayed => tokens.prayer,
    FardStatus.kaza => tokens.warning,
    FardStatus.missed => colorScheme.error,
    FardStatus.excused => colorScheme.onSurfaceVariant,
    FardStatus.notMarked => colorScheme.onSurfaceVariant,
  };
}

IconData _statusIcon(FardStatus status) {
  return switch (status) {
    FardStatus.prayed => Icons.check_rounded,
    FardStatus.kaza => Icons.schedule_rounded,
    FardStatus.missed => Icons.close_rounded,
    FardStatus.excused => Icons.remove_rounded,
    FardStatus.notMarked => Icons.circle_outlined,
  };
}
