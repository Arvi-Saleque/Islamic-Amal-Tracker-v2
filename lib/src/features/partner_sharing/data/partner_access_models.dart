import '../../../core/utils/app_date_utils.dart';

/// What one friend may see of the other (Trusted Circle full access,
/// migration 0086). No grant = [summary], the snapshot sharing as before.
enum PartnerAccessLevel {
  summary('summary'),
  full('full'),

  /// Connected, but the friend sees nothing, not even the summary.
  none('none');

  const PartnerAccessLevel(this.rpcValue);

  final String rpcValue;

  static PartnerAccessLevel fromRpcValue(String? value) {
    return switch (value) {
      'full' => PartnerAccessLevel.full,
      'none' => PartnerAccessLevel.none,
      _ => PartnerAccessLevel.summary,
    };
  }
}

/// The parts of a day the owner can share. Order = the order on screen.
/// Gunah logs, muhasabah notes, locations, settings and lock codes are never
/// a choice: the server has no field for them.
enum PartnerAccessScope {
  prayer('prayer'),
  jamaat('jamaat'),
  sunnah('sunnah'),
  amal('amal'),
  dhikr('dhikr'),
  reading('reading'),
  kaza('kaza'),
  routine('routine'),
  goals('goals'),

  /// Muhasabah mood and tomorrow's niyyah only (an extra, private choice).
  mood('mood');

  const PartnerAccessScope(this.rpcValue);

  final String rpcValue;

  /// The nine regular parts ([mood] is asked apart).
  static const regular = [
    prayer,
    jamaat,
    sunnah,
    amal,
    dhikr,
    reading,
    kaza,
    routine,
    goals,
  ];

  static PartnerAccessScope? fromRpcValue(String value) {
    for (final scope in values) {
      if (scope.rpcValue == value) return scope;
    }
    return null;
  }
}

/// Jamaat and sunnah are details of the prayer rows, so they bring prayer.
Set<PartnerAccessScope> normalizePartnerScopes(Set<PartnerAccessScope> scopes) {
  final result = {...scopes};
  if (result.contains(PartnerAccessScope.jamaat) ||
      result.contains(PartnerAccessScope.sunnah)) {
    result.add(PartnerAccessScope.prayer);
  }
  return result;
}

/// How long a full access lasts.
enum PartnerAccessDuration {
  sevenDays(7),
  thirtyDays(30),
  untilStopped(null);

  const PartnerAccessDuration(this.days);

  final int? days;

  DateTime? expiresAt(DateTime now) =>
      days == null ? null : now.add(Duration(days: days!));
}

/// One choice of "what will they see" (add friend, accept, change).
final class PartnerAccessChoice {
  const PartnerAccessChoice({
    this.level = PartnerAccessLevel.summary,
    this.scopes = const {},
    this.fromToday = true,
    this.duration = PartnerAccessDuration.untilStopped,
    this.keptShareFrom,
    this.keptExpiresAt,
  });

  /// Starts from what the owner gives [grant] now (the "change" sheet).
  factory PartnerAccessChoice.fromGrant(PartnerAccessGrant? grant) {
    if (grant == null || !grant.isLiveFull) {
      return PartnerAccessChoice(
        level: grant?.level == PartnerAccessLevel.none
            ? PartnerAccessLevel.none
            : PartnerAccessLevel.summary,
      );
    }
    final expiresAt = grant.expiresAt;
    return PartnerAccessChoice(
      level: PartnerAccessLevel.full,
      scopes: grant.scopes,
      fromToday: grant.shareFrom != null,
      duration: expiresAt == null
          ? PartnerAccessDuration.untilStopped
          : expiresAt.difference(DateTime.now()).inDays < 7
          ? PartnerAccessDuration.sevenDays
          : PartnerAccessDuration.thirtyDays,
      keptShareFrom: grant.shareFrom,
      keptExpiresAt: expiresAt,
    );
  }

  final PartnerAccessLevel level;
  final Set<PartnerAccessScope> scopes;

  /// true = "আজ থেকে" (only days from today), false = earlier days too.
  final bool fromToday;
  final PartnerAccessDuration duration;

  /// The grant's own first day, kept while "আজ থেকে" stays picked, so a
  /// change never hides days the friend could already see.
  final DateTime? keptShareFrom;

  /// The grant's own end, kept until another length is picked.
  final DateTime? keptExpiresAt;

  bool get sharesMood => scopes.contains(PartnerAccessScope.mood);

  Set<PartnerAccessScope> get regularScopes => {
    for (final scope in scopes)
      if (scope != PartnerAccessScope.mood) scope,
  };

  /// Full needs at least one regular part to be sendable.
  bool get isComplete =>
      level != PartnerAccessLevel.full || regularScopes.isNotEmpty;

  PartnerAccessChoice copyWith({
    PartnerAccessLevel? level,
    Set<PartnerAccessScope>? scopes,
    bool? fromToday,
    PartnerAccessDuration? duration,
  }) {
    return PartnerAccessChoice(
      level: level ?? this.level,
      scopes: scopes ?? this.scopes,
      fromToday: fromToday ?? this.fromToday,
      duration: duration ?? this.duration,
      keptShareFrom: keptShareFrom,
      keptExpiresAt: duration == null ? keptExpiresAt : null,
    );
  }

  PartnerAccessChoice toggle(PartnerAccessScope scope) {
    final next = {...scopes};
    if (!next.remove(scope)) next.add(scope);
    // Prayer can't go while jamaat or sunnah stay: they hang on it.
    if (scope == PartnerAccessScope.prayer &&
        !next.contains(PartnerAccessScope.prayer)) {
      next
        ..remove(PartnerAccessScope.jamaat)
        ..remove(PartnerAccessScope.sunnah);
    }
    return copyWith(scopes: normalizePartnerScopes(next));
  }

  PartnerAccessChoice selectAll(bool selected) {
    return copyWith(
      scopes: {
        if (selected) ...PartnerAccessScope.regular,
        if (sharesMood) PartnerAccessScope.mood,
      },
    );
  }

  /// RPC parameters (p_level, p_scopes, p_share_from, p_expires_at).
  Map<String, dynamic> toRpcParams({required DateTime now}) {
    final full = level == PartnerAccessLevel.full;
    return {
      'p_level': level.rpcValue,
      'p_scopes': full
          ? [
              for (final scope in PartnerAccessScope.values)
                if (normalizePartnerScopes(scopes).contains(scope))
                  scope.rpcValue,
            ]
          : const <String>[],
      'p_share_from': full && fromToday
          ? formatPartnerDate(keptShareFrom ?? now)
          : null,
      'p_expires_at': full
          ? (keptExpiresAt ?? duration.expiresAt(now))
                ?.toUtc()
                .toIso8601String()
          : null,
    };
  }
}

/// One grant row: what [ownerSide] shows, seen from either side.
final class PartnerAccessGrant {
  const PartnerAccessGrant({
    required this.connectionId,
    required this.userId,
    required this.level,
    required this.scopes,
    required this.status,
    this.shareFrom,
    this.expiresAt,
    this.expired = false,
    this.activatedAt,
    this.lastViewedAt,
  });

  factory PartnerAccessGrant.fromJson(Map<String, dynamic> json) {
    final scopes = <PartnerAccessScope>{};
    final rawScopes = json['scopes'];
    if (rawScopes is List) {
      for (final value in rawScopes) {
        final scope = PartnerAccessScope.fromRpcValue(value.toString());
        if (scope != null) scopes.add(scope);
      }
    }
    return PartnerAccessGrant(
      connectionId: _string(json, 'connection_id'),
      userId: _string(json, 'user_id'),
      level: PartnerAccessLevel.fromRpcValue(json['level'] as String?),
      scopes: scopes,
      status: json['status'] as String? ?? 'active',
      shareFrom: _date(json['share_from']),
      expiresAt: _dateTime(json['expires_at']),
      expired: json['expired'] == true,
      activatedAt: _dateTime(json['activated_at']),
      lastViewedAt: _dateTime(json['last_viewed_at']),
    );
  }

  final String connectionId;

  /// The other person: the viewer for a given grant, the owner for a
  /// received one.
  final String userId;
  final PartnerAccessLevel level;
  final Set<PartnerAccessScope> scopes;

  /// pending (offered in a request) or active.
  final String status;
  final DateTime? shareFrom;
  final DateTime? expiresAt;
  final bool expired;
  final DateTime? activatedAt;
  final DateTime? lastViewedAt;

  bool get isPending => status == 'pending';
  bool get isActive => status == 'active';

  /// Full access that works now (an expired one is the summary again).
  bool get isLiveFull => level == PartnerAccessLevel.full && !expired;

  /// What the other person sees now.
  PartnerAccessLevel get effectiveLevel {
    if (!isActive) return PartnerAccessLevel.summary;
    if (level == PartnerAccessLevel.full && expired) {
      return PartnerAccessLevel.summary;
    }
    return level;
  }

  Set<PartnerAccessScope> get regularScopes => {
    for (final scope in scopes)
      if (scope != PartnerAccessScope.mood) scope,
  };
}

/// get_my_partner_access: what I give each friend and what each gives me.
final class PartnerAccessOverview {
  const PartnerAccessOverview({
    this.given = const {},
    this.received = const {},
  });

  factory PartnerAccessOverview.fromJson(Map<String, dynamic> json) {
    Map<String, PartnerAccessGrant> byConnection(Object? value) {
      final result = <String, PartnerAccessGrant>{};
      if (value is List) {
        for (final item in value) {
          if (item is Map) {
            final grant = PartnerAccessGrant.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            );
            result[grant.connectionId] = grant;
          }
        }
      }
      return result;
    }

    return PartnerAccessOverview(
      given: byConnection(json['given']),
      received: byConnection(json['received']),
    );
  }

  /// By connection id: what I let that friend see.
  final Map<String, PartnerAccessGrant> given;

  /// By connection id: what that friend lets me see (or offers, pending).
  final Map<String, PartnerAccessGrant> received;

  PartnerAccessLevel givenLevel(String connectionId) =>
      given[connectionId]?.effectiveLevel ?? PartnerAccessLevel.summary;

  PartnerAccessLevel receivedLevel(String connectionId) =>
      received[connectionId]?.effectiveLevel ?? PartnerAccessLevel.summary;
}

enum PartnerAccessLogKind { granted, changed, summary, blocked, viewed }

/// One line of the owner's history (last 30 days).
final class PartnerAccessLogEntry {
  const PartnerAccessLogEntry({
    required this.kind,
    required this.at,
    this.dayFrom,
    this.dayTo,
  });

  factory PartnerAccessLogEntry.fromJson(Map<String, dynamic> json) {
    return PartnerAccessLogEntry(
      kind: switch (json['kind']) {
        'granted' => PartnerAccessLogKind.granted,
        'changed' => PartnerAccessLogKind.changed,
        'summary' => PartnerAccessLogKind.summary,
        'blocked' => PartnerAccessLogKind.blocked,
        _ => PartnerAccessLogKind.viewed,
      },
      at: _dateTime(json['at']) ?? DateTime.now(),
      dayFrom: _date(json['day_from']),
      dayTo: _date(json['day_to']),
    );
  }

  final PartnerAccessLogKind kind;
  final DateTime at;
  final DateTime? dayFrom;
  final DateTime? dayTo;
}

/// One prayer as a friend sees it (only the fields the scopes allow).
final class SharedPrayer {
  const SharedPrayer({
    required this.key,
    required this.fard,
    this.punctuality,
    this.isJumuah = false,
    this.jumuah,
    this.jamaat,
    this.sunnahBefore,
    this.sunnahAfter,
    this.witr,
    this.sunnahBeforeRakat,
    this.sunnahAfterRakat,
    this.witrRakat,
    this.at,
  });

  factory SharedPrayer.fromJson(Map<String, dynamic> json) {
    return SharedPrayer(
      key: _string(json, 'key'),
      fard: json['fard'] as String? ?? 'not_marked',
      punctuality: json['punctuality'] as String?,
      isJumuah: json['is_jumuah'] == true,
      jumuah: json['jumuah'] as String?,
      jamaat: json['jamaat'] as String?,
      sunnahBefore: json['sunnah_before'] as String?,
      sunnahAfter: json['sunnah_after'] as String?,
      witr: json['witr'] as String?,
      sunnahBeforeRakat: _int(json['sunnah_before_rakat']),
      sunnahAfterRakat: _int(json['sunnah_after_rakat']),
      witrRakat: _int(json['witr_rakat']),
      at: _dateTime(json['at']),
    );
  }

  final String key;
  final String fard;
  final String? punctuality;
  final bool isJumuah;
  final String? jumuah;
  final String? jamaat;
  final String? sunnahBefore;
  final String? sunnahAfter;
  final String? witr;
  final int? sunnahBeforeRakat;
  final int? sunnahAfterRakat;
  final int? witrRakat;
  final DateTime? at;

  /// The status that counts: Jumu'ah's on a Jumu'ah row.
  String get mainStatus => isJumuah && jumuah != null ? jumuah! : fard;

  bool get isExcused => mainStatus == 'excused';
}

/// An amal, habit, dhikr or reading line of a shared day.
final class SharedItem {
  const SharedItem({
    required this.id,
    required this.title,
    this.done = false,
    this.value,
    this.target,
    this.unit,
    this.minutes,
  });

  factory SharedItem.fromJson(Map<String, dynamic> json) {
    return SharedItem(
      id: _string(json, 'id'),
      title: json['title'] as String? ?? '?',
      done: json['done'] == true,
      value: _double(json['value'] ?? json['count']),
      target: _double(json['target']),
      unit: json['unit'] as String?,
      minutes: _int(json['minutes']),
    );
  }

  final String id;
  final String title;
  final bool done;
  final double? value;
  final double? target;
  final String? unit;
  final int? minutes;
}

final class SharedBlock {
  const SharedBlock({required this.id, required this.title, this.status});

  factory SharedBlock.fromJson(Map<String, dynamic> json) => SharedBlock(
    id: _string(json, 'id'),
    title: json['title'] as String? ?? '?',
    status: json['status'] as String?,
  );

  final String id;
  final String title;

  /// done, partial, skipped or null (not marked).
  final String? status;
}

final class SharedTask {
  const SharedTask({required this.title, this.done = false});

  factory SharedTask.fromJson(Map<String, dynamic> json) => SharedTask(
    title: json['title'] as String? ?? '?',
    done: json['done'] == true,
  );

  final String title;
  final bool done;
}

final class SharedKaza {
  const SharedKaza({required this.key, required this.count});

  factory SharedKaza.fromJson(Map<String, dynamic> json) => SharedKaza(
    key: json['key'] as String? ?? '',
    count: _int(json['count'] ?? json['pending']) ?? 0,
  );

  final String key;
  final int count;
}

final class SharedGoal {
  const SharedGoal({
    required this.title,
    this.done = false,
    this.tasksDone = 0,
    this.tasksTotal = 0,
    this.targetDate,
  });

  factory SharedGoal.fromJson(Map<String, dynamic> json) => SharedGoal(
    title: json['title'] as String? ?? '?',
    done: json['done'] == true,
    tasksDone: _int(json['tasks_done']) ?? 0,
    tasksTotal: _int(json['tasks_total']) ?? 0,
    targetDate: _date(json['target_date']),
  );

  final String title;
  final bool done;
  final int tasksDone;
  final int tasksTotal;
  final DateTime? targetDate;
}

/// One day of a friend's record. [locked] = before the day they share from.
final class SharedDay {
  const SharedDay({
    required this.date,
    this.locked = false,
    this.prayers = const [],
    this.amal = const [],
    this.habits = const [],
    this.dhikr = const [],
    this.reading = const [],
    this.kaza = const [],
    this.blocks = const [],
    this.tasks = const [],
    this.focusMinutes = 0,
    this.mood,
    this.intention,
  });

  factory SharedDay.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
      final value = json[key];
      if (value is! List) return const [];
      return [
        for (final item in value)
          if (item is Map)
            parse(item.map((key, value) => MapEntry(key.toString(), value))),
      ];
    }

    var focus = 0;
    final rawFocus = json['focus'];
    if (rawFocus is List) {
      for (final item in rawFocus) {
        if (item is Map) focus += _int(item['minutes']) ?? 0;
      }
    }
    final mood = json['mood'];
    return SharedDay(
      date: _date(json['date']) ?? DateTime(1970),
      locked: json['locked'] == true,
      prayers: list('prayers', SharedPrayer.fromJson),
      amal: list('amal', SharedItem.fromJson),
      habits: list('habits', SharedItem.fromJson),
      dhikr: list('dhikr', SharedItem.fromJson),
      reading: list('reading', SharedItem.fromJson),
      kaza: list('kaza', SharedKaza.fromJson),
      blocks: list('blocks', SharedBlock.fromJson),
      tasks: list('tasks', SharedTask.fromJson),
      focusMinutes: focus,
      mood: mood is Map ? mood['mood'] as String? : null,
      intention: mood is Map ? mood['intention'] as String? : null,
    );
  }

  final DateTime date;
  final bool locked;
  final List<SharedPrayer> prayers;
  final List<SharedItem> amal;
  final List<SharedItem> habits;
  final List<SharedItem> dhikr;
  final List<SharedItem> reading;
  final List<SharedKaza> kaza;
  final List<SharedBlock> blocks;
  final List<SharedTask> tasks;
  final int focusMinutes;
  final String? mood;
  final String? intention;
}

/// get_shared_days: a friend's days with what they share.
final class SharedDays {
  const SharedDays({
    required this.ownerId,
    required this.scopes,
    required this.days,
    this.shareFrom,
    this.expiresAt,
    this.lastUpdate,
    this.gender,
    this.jamaatSplit = false,
    this.kazaBalance = const [],
    this.goals = const [],
  });

  factory SharedDays.fromJson(Map<String, dynamic> json) {
    final scopes = <PartnerAccessScope>{};
    final rawScopes = json['scopes'];
    if (rawScopes is List) {
      for (final value in rawScopes) {
        final scope = PartnerAccessScope.fromRpcValue(value.toString());
        if (scope != null) scopes.add(scope);
      }
    }
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
      final value = json[key];
      if (value is! List) return const [];
      return [
        for (final item in value)
          if (item is Map)
            parse(item.map((key, value) => MapEntry(key.toString(), value))),
      ];
    }

    return SharedDays(
      ownerId: _string(json, 'owner_id'),
      scopes: scopes,
      days: list('days', SharedDay.fromJson),
      shareFrom: _date(json['share_from']),
      expiresAt: _dateTime(json['expires_at']),
      lastUpdate: _dateTime(json['last_update']),
      gender: json['gender'] as String?,
      jamaatSplit: json['jamaat_split'] == true,
      kazaBalance: list('kaza_balance', SharedKaza.fromJson),
      goals: list('goals', SharedGoal.fromJson),
    );
  }

  final String ownerId;
  final Set<PartnerAccessScope> scopes;
  final List<SharedDay> days;
  final DateTime? shareFrom;
  final DateTime? expiresAt;
  final DateTime? lastUpdate;
  final String? gender;
  final bool jamaatSplit;
  final List<SharedKaza> kazaBalance;
  final List<SharedGoal> goals;

  bool shares(PartnerAccessScope scope) => scopes.contains(scope);

  SharedDay? dayOf(DateTime date) {
    final day = AppDateUtils.dateOnly(date);
    for (final item in days) {
      if (AppDateUtils.dateOnly(item.date) == day) return item;
    }
    return null;
  }
}

String formatPartnerDate(DateTime date) {
  final day = AppDateUtils.dateOnly(date);
  final month = day.month.toString().padLeft(2, '0');
  final dayOfMonth = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$dayOfMonth';
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing required string field: $key');
}

DateTime? _date(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final parsed = DateTime.tryParse(value);
  return parsed == null ? null : AppDateUtils.dateOnly(parsed);
}

DateTime? _dateTime(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _double(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
