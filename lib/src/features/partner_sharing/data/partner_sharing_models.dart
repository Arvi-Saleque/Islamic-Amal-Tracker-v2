import '../../../core/utils/app_date_utils.dart';

enum StatsPeriod {
  today('today'),
  week('week'),
  month('month');

  const StatsPeriod(this.rpcValue);

  final String rpcValue;

  static StatsPeriod fromRpcValue(String value) {
    return switch (value) {
      'today' => StatsPeriod.today,
      'week' => StatsPeriod.week,
      'month' => StatsPeriod.month,
      _ => throw FormatException('Unknown stats period: $value'),
    };
  }
}

enum PartnerConnectionDirection { incoming, outgoing, accepted }

final class PartnerUserSearchResult {
  const PartnerUserSearchResult({
    required this.userId,
    required this.email,
    this.displayName,
  });

  factory PartnerUserSearchResult.fromJson(Map<String, dynamic> json) {
    return PartnerUserSearchResult(
      userId: _requiredString(json, 'user_id'),
      email: _requiredString(json, 'email'),
      displayName: _nullableString(json['display_name']),
    );
  }

  final String userId;
  final String email;
  final String? displayName;
}

final class PartnerConnectionStatus {
  const PartnerConnectionStatus({
    required this.acceptedFriends,
    required this.incomingRequests,
    required this.outgoingRequests,
  });

  factory PartnerConnectionStatus.empty() {
    return const PartnerConnectionStatus(
      acceptedFriends: [],
      incomingRequests: [],
      outgoingRequests: [],
    );
  }

  factory PartnerConnectionStatus.fromJson(Map<String, dynamic> json) {
    // Legacy single accepted connection
    final acceptedJson = _nullableMap(json['accepted']);
    final legacyAccepted = acceptedJson == null
        ? null
        : PartnerConnection.fromStatusJson(
            acceptedJson,
            PartnerConnectionDirection.accepted,
          );

    // New accepted_friends array
    var acceptedFriends = _jsonList(json['accepted_friends'])
        .map(
          (item) => PartnerConnection.fromStatusJson(
            item,
            PartnerConnectionDirection.accepted,
          ),
        )
        .toList(growable: false);

    // Fallback if accepted_friends is absent but legacy accepted exists
    if (acceptedFriends.isEmpty && legacyAccepted != null) {
      acceptedFriends = [legacyAccepted];
    }

    return PartnerConnectionStatus(
      acceptedFriends: acceptedFriends,
      incomingRequests: _jsonList(json['incoming_pending'])
          .map(
            (item) => PartnerConnection.fromStatusJson(
              item,
              PartnerConnectionDirection.incoming,
            ),
          )
          .toList(growable: false),
      outgoingRequests: _jsonList(json['outgoing_pending'])
          .map(
            (item) => PartnerConnection.fromStatusJson(
              item,
              PartnerConnectionDirection.outgoing,
            ),
          )
          .toList(growable: false),
    );
  }

  final List<PartnerConnection> acceptedFriends;
  final List<PartnerConnection> incomingRequests;
  final List<PartnerConnection> outgoingRequests;

  PartnerConnection? get acceptedConnection => acceptedFriends.firstOrNull;

  Iterable<PartnerConnection> get allConnections sync* {
    yield* acceptedFriends;
    yield* incomingRequests;
    yield* outgoingRequests;
  }

  PartnerConnection? findById(String id) {
    for (final connection in allConnections) {
      if (connection.id == id) return connection;
    }
    return null;
  }

  bool hasPendingWithEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return incomingRequests.any(
          (request) => request.partnerEmail.toLowerCase() == normalized,
        ) ||
        outgoingRequests.any(
          (request) => request.partnerEmail.toLowerCase() == normalized,
        );
  }

  bool hasAcceptedWithEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return acceptedFriends.any(
      (accepted) => accepted.partnerEmail.toLowerCase() == normalized,
    );
  }
}

final class PartnerConnection {
  const PartnerConnection({
    required this.id,
    required this.requesterId,
    required this.receiverId,
    required this.partnerUserId,
    required this.partnerEmail,
    this.partnerDisplayName,
    required this.status,
    required this.createdAt,
    this.acceptedAt,
    required this.updatedAt,
    required this.direction,
  });

  factory PartnerConnection.fromStatusJson(
    Map<String, dynamic> json,
    PartnerConnectionDirection direction,
  ) {
    final partnerJson =
        _nullableMap(json['partner']) ??
        _nullableMap(json['requester']) ??
        _nullableMap(json['receiver']);

    return PartnerConnection(
      id: _requiredString(json, 'connection_id'),
      requesterId: _requiredString(json, 'requester_id'),
      receiverId: _requiredString(json, 'receiver_id'),
      partnerUserId: _requiredString(partnerJson ?? json, 'user_id'),
      partnerEmail: _requiredString(partnerJson ?? json, 'email'),
      partnerDisplayName: _nullableString(
        (partnerJson ?? json)['display_name'],
      ),
      status: _requiredString(json, 'status'),
      createdAt: _requiredDateTime(json, 'created_at'),
      acceptedAt: _nullableDateTime(json['accepted_at']),
      updatedAt: _requiredDateTime(json, 'updated_at'),
      direction: direction,
    );
  }

  final String id;
  final String requesterId;
  final String receiverId;
  final String partnerUserId;
  final String partnerEmail;
  final String? partnerDisplayName;
  final String status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime updatedAt;
  final PartnerConnectionDirection direction;
}

final class PartnerStatsSnapshot {
  const PartnerStatsSnapshot({
    required this.partnerUserId,
    this.partnerDisplayName,
    required this.partnerEmail,
    required this.period,
    required this.summaryDate,
    required this.payloadJson,
    required this.updatedAt,
  });

  factory PartnerStatsSnapshot.fromJson(Map<String, dynamic> json) {
    return PartnerStatsSnapshot(
      partnerUserId: _requiredString(json, 'partner_user_id'),
      partnerDisplayName: _nullableString(json['partner_display_name']),
      partnerEmail: _requiredString(json, 'partner_email'),
      period: StatsPeriod.fromRpcValue(_requiredString(json, 'period')),
      summaryDate: _requiredDate(json, 'summary_date'),
      payloadJson: _requiredMap(json, 'payload_json'),
      updatedAt: _requiredDateTime(json, 'updated_at'),
    );
  }

  final String partnerUserId;
  final String? partnerDisplayName;
  final String partnerEmail;
  final StatsPeriod period;
  final DateTime summaryDate;
  final Map<String, dynamic> payloadJson;
  final DateTime updatedAt;
}

String formatPartnerSummaryDate(DateTime date) {
  final normalized = AppDateUtils.dateOnly(date);
  final month = normalized.month.toString().padLeft(2, '0');
  final day = normalized.day.toString().padLeft(2, '0');
  return '${normalized.year}-$month-$day';
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing required string field: $key');
}

DateTime _requiredDateTime(Map<String, dynamic> json, String key) {
  final value = _nullableDateTime(json[key]);
  if (value != null) return value;
  throw FormatException('Missing required datetime field: $key');
}

DateTime _requiredDate(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Missing required date field: $key');
  }
  return AppDateUtils.dateOnly(DateTime.parse(value));
}

Map<String, dynamic> _requiredMap(Map<String, dynamic> json, String key) {
  final value = _nullableMap(json[key]);
  if (value != null) return value;
  throw FormatException('Missing required object field: $key');
}

Map<String, dynamic>? _nullableMap(Object? value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return null;
}

List<Map<String, dynamic>> _jsonList(Object? value) {
  if (value is! List) return const [];
  return value
      .map(_nullableMap)
      .whereType<Map<String, dynamic>>()
      .toList(growable: false);
}

String? _nullableString(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return null;
}

DateTime? _nullableDateTime(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.parse(value).toLocal();
}
