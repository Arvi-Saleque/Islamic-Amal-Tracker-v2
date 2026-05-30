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

  WidgetActionEvent copyWith({bool? synced}) {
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
    );
  }
}
