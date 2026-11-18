class WidgetActionEvent {
  const WidgetActionEvent({
    required this.id,
    required this.type,
    required this.prayerKey,
    required this.partId,
    required this.partType,
    required this.trackerItemId,
    required this.dateIso,
    required this.createdAtIso,
    required this.source,
    required this.synced,
    this.amount = 1,
    this.routineSlot,
  });

  final String id;
  final String type;
  final String? prayerKey;
  final String? partId;
  final String? partType;
  final String? trackerItemId;
  final String dateIso;
  final String createdAtIso;
  final String source;
  final bool synced;

  /// How much an `increment_dhikir_count` adds; Durood/Istighfar reminder
  /// taps add more than one.
  final int amount;

  /// The routine time a routine-widget "+" counted in (its key value);
  /// null for other widgets (routine review #9).
  final String? routineSlot;

  WidgetActionEvent copyWith({bool? synced, int? amount}) {
    return WidgetActionEvent(
      id: id,
      type: type,
      prayerKey: prayerKey,
      partId: partId,
      partType: partType,
      trackerItemId: trackerItemId,
      dateIso: dateIso,
      createdAtIso: createdAtIso,
      source: source,
      synced: synced ?? this.synced,
      amount: amount ?? this.amount,
      routineSlot: routineSlot,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'prayerKey': prayerKey,
      'partId': partId,
      'partType': partType,
      'trackerItemId': trackerItemId,
      'dateIso': dateIso,
      'createdAtIso': createdAtIso,
      'source': source,
      'synced': synced,
      if (amount != 1) 'amount': amount,
      if (routineSlot != null) 'routineSlot': routineSlot,
    };
  }

  factory WidgetActionEvent.fromJson(Map<String, dynamic> json) {
    return WidgetActionEvent(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      prayerKey: json['prayerKey'] as String?,
      partId: json['partId'] as String?,
      partType: json['partType'] as String?,
      trackerItemId: json['trackerItemId'] as String?,
      dateIso: json['dateIso'] as String? ?? '',
      createdAtIso: json['createdAtIso'] as String? ?? '',
      source: json['source'] as String? ?? 'android_home_widget',
      synced: json['synced'] as bool? ?? false,
      amount: _amountFrom(json['amount']),
      routineSlot: json['routineSlot'] as String?,
    );
  }

  static int _amountFrom(Object? value) {
    if (value is! num) return 1;
    final amount = value.toInt();
    return amount < 1 ? 1 : (amount > 1000 ? 1000 : amount);
  }
}

/// The queue to write back after applying events: [current] is the queue as
/// it is now (native code may have added or merged entries since it was
/// read), [handledAmounts] maps each applied or dropped event id to the
/// amount that was applied. Entries not handled are kept; a merged entry
/// keeps the part that was added after it was read.
List<WidgetActionEvent> pendingWidgetEventsAfterHandled(
  List<WidgetActionEvent> current,
  Map<String, int> handledAmounts,
) {
  final remaining = <WidgetActionEvent>[];
  for (final event in current) {
    final handled = handledAmounts[event.id];
    if (handled == null) {
      remaining.add(event);
      continue;
    }
    final left = event.amount - handled;
    if (left > 0) remaining.add(event.copyWith(amount: left));
  }
  return remaining;
}
