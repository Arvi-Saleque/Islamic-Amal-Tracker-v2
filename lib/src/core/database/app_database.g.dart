// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $PrayerDefinitionsTable extends PrayerDefinitions
    with TableInfo<$PrayerDefinitionsTable, PrayerDefinition> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerDefinitionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameKeyMeta = const VerificationMeta(
    'displayNameKey',
  );
  @override
  late final GeneratedColumn<String> displayNameKey = GeneratedColumn<String>(
    'display_name_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayOrderMeta = const VerificationMeta(
    'displayOrder',
  );
  @override
  late final GeneratedColumn<int> displayOrder = GeneratedColumn<int>(
    'display_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fardRakatMeta = const VerificationMeta(
    'fardRakat',
  );
  @override
  late final GeneratedColumn<int> fardRakat = GeneratedColumn<int>(
    'fard_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sunnahBeforeRakatMeta = const VerificationMeta(
    'sunnahBeforeRakat',
  );
  @override
  late final GeneratedColumn<int> sunnahBeforeRakat = GeneratedColumn<int>(
    'sunnah_before_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sunnahAfterRakatMeta = const VerificationMeta(
    'sunnahAfterRakat',
  );
  @override
  late final GeneratedColumn<int> sunnahAfterRakat = GeneratedColumn<int>(
    'sunnah_after_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasWitrMeta = const VerificationMeta(
    'hasWitr',
  );
  @override
  late final GeneratedColumn<bool> hasWitr = GeneratedColumn<bool>(
    'has_witr',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_witr" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _witrRakatMeta = const VerificationMeta(
    'witrRakat',
  );
  @override
  late final GeneratedColumn<int> witrRakat = GeneratedColumn<int>(
    'witr_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    prayerName,
    displayNameKey,
    displayOrder,
    fardRakat,
    sunnahBeforeRakat,
    sunnahAfterRakat,
    hasWitr,
    witrRakat,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_definitions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerDefinition> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerNameMeta);
    }
    if (data.containsKey('display_name_key')) {
      context.handle(
        _displayNameKeyMeta,
        displayNameKey.isAcceptableOrUnknown(
          data['display_name_key']!,
          _displayNameKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameKeyMeta);
    }
    if (data.containsKey('display_order')) {
      context.handle(
        _displayOrderMeta,
        displayOrder.isAcceptableOrUnknown(
          data['display_order']!,
          _displayOrderMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayOrderMeta);
    }
    if (data.containsKey('fard_rakat')) {
      context.handle(
        _fardRakatMeta,
        fardRakat.isAcceptableOrUnknown(data['fard_rakat']!, _fardRakatMeta),
      );
    } else if (isInserting) {
      context.missing(_fardRakatMeta);
    }
    if (data.containsKey('sunnah_before_rakat')) {
      context.handle(
        _sunnahBeforeRakatMeta,
        sunnahBeforeRakat.isAcceptableOrUnknown(
          data['sunnah_before_rakat']!,
          _sunnahBeforeRakatMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sunnahBeforeRakatMeta);
    }
    if (data.containsKey('sunnah_after_rakat')) {
      context.handle(
        _sunnahAfterRakatMeta,
        sunnahAfterRakat.isAcceptableOrUnknown(
          data['sunnah_after_rakat']!,
          _sunnahAfterRakatMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sunnahAfterRakatMeta);
    }
    if (data.containsKey('has_witr')) {
      context.handle(
        _hasWitrMeta,
        hasWitr.isAcceptableOrUnknown(data['has_witr']!, _hasWitrMeta),
      );
    }
    if (data.containsKey('witr_rakat')) {
      context.handle(
        _witrRakatMeta,
        witrRakat.isAcceptableOrUnknown(data['witr_rakat']!, _witrRakatMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PrayerDefinition map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerDefinition(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      )!,
      displayNameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name_key'],
      )!,
      displayOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}display_order'],
      )!,
      fardRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fard_rakat'],
      )!,
      sunnahBeforeRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sunnah_before_rakat'],
      )!,
      sunnahAfterRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sunnah_after_rakat'],
      )!,
      hasWitr: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_witr'],
      )!,
      witrRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}witr_rakat'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PrayerDefinitionsTable createAlias(String alias) {
    return $PrayerDefinitionsTable(attachedDatabase, alias);
  }
}

class PrayerDefinition extends DataClass
    implements Insertable<PrayerDefinition> {
  final String id;
  final String prayerName;
  final String displayNameKey;
  final int displayOrder;
  final int fardRakat;
  final int sunnahBeforeRakat;
  final int sunnahAfterRakat;
  final bool hasWitr;
  final int witrRakat;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  const PrayerDefinition({
    required this.id,
    required this.prayerName,
    required this.displayNameKey,
    required this.displayOrder,
    required this.fardRakat,
    required this.sunnahBeforeRakat,
    required this.sunnahAfterRakat,
    required this.hasWitr,
    required this.witrRakat,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['prayer_name'] = Variable<String>(prayerName);
    map['display_name_key'] = Variable<String>(displayNameKey);
    map['display_order'] = Variable<int>(displayOrder);
    map['fard_rakat'] = Variable<int>(fardRakat);
    map['sunnah_before_rakat'] = Variable<int>(sunnahBeforeRakat);
    map['sunnah_after_rakat'] = Variable<int>(sunnahAfterRakat);
    map['has_witr'] = Variable<bool>(hasWitr);
    map['witr_rakat'] = Variable<int>(witrRakat);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PrayerDefinitionsCompanion toCompanion(bool nullToAbsent) {
    return PrayerDefinitionsCompanion(
      id: Value(id),
      prayerName: Value(prayerName),
      displayNameKey: Value(displayNameKey),
      displayOrder: Value(displayOrder),
      fardRakat: Value(fardRakat),
      sunnahBeforeRakat: Value(sunnahBeforeRakat),
      sunnahAfterRakat: Value(sunnahAfterRakat),
      hasWitr: Value(hasWitr),
      witrRakat: Value(witrRakat),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PrayerDefinition.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerDefinition(
      id: serializer.fromJson<String>(json['id']),
      prayerName: serializer.fromJson<String>(json['prayerName']),
      displayNameKey: serializer.fromJson<String>(json['displayNameKey']),
      displayOrder: serializer.fromJson<int>(json['displayOrder']),
      fardRakat: serializer.fromJson<int>(json['fardRakat']),
      sunnahBeforeRakat: serializer.fromJson<int>(json['sunnahBeforeRakat']),
      sunnahAfterRakat: serializer.fromJson<int>(json['sunnahAfterRakat']),
      hasWitr: serializer.fromJson<bool>(json['hasWitr']),
      witrRakat: serializer.fromJson<int>(json['witrRakat']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'prayerName': serializer.toJson<String>(prayerName),
      'displayNameKey': serializer.toJson<String>(displayNameKey),
      'displayOrder': serializer.toJson<int>(displayOrder),
      'fardRakat': serializer.toJson<int>(fardRakat),
      'sunnahBeforeRakat': serializer.toJson<int>(sunnahBeforeRakat),
      'sunnahAfterRakat': serializer.toJson<int>(sunnahAfterRakat),
      'hasWitr': serializer.toJson<bool>(hasWitr),
      'witrRakat': serializer.toJson<int>(witrRakat),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PrayerDefinition copyWith({
    String? id,
    String? prayerName,
    String? displayNameKey,
    int? displayOrder,
    int? fardRakat,
    int? sunnahBeforeRakat,
    int? sunnahAfterRakat,
    bool? hasWitr,
    int? witrRakat,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => PrayerDefinition(
    id: id ?? this.id,
    prayerName: prayerName ?? this.prayerName,
    displayNameKey: displayNameKey ?? this.displayNameKey,
    displayOrder: displayOrder ?? this.displayOrder,
    fardRakat: fardRakat ?? this.fardRakat,
    sunnahBeforeRakat: sunnahBeforeRakat ?? this.sunnahBeforeRakat,
    sunnahAfterRakat: sunnahAfterRakat ?? this.sunnahAfterRakat,
    hasWitr: hasWitr ?? this.hasWitr,
    witrRakat: witrRakat ?? this.witrRakat,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PrayerDefinition copyWithCompanion(PrayerDefinitionsCompanion data) {
    return PrayerDefinition(
      id: data.id.present ? data.id.value : this.id,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      displayNameKey: data.displayNameKey.present
          ? data.displayNameKey.value
          : this.displayNameKey,
      displayOrder: data.displayOrder.present
          ? data.displayOrder.value
          : this.displayOrder,
      fardRakat: data.fardRakat.present ? data.fardRakat.value : this.fardRakat,
      sunnahBeforeRakat: data.sunnahBeforeRakat.present
          ? data.sunnahBeforeRakat.value
          : this.sunnahBeforeRakat,
      sunnahAfterRakat: data.sunnahAfterRakat.present
          ? data.sunnahAfterRakat.value
          : this.sunnahAfterRakat,
      hasWitr: data.hasWitr.present ? data.hasWitr.value : this.hasWitr,
      witrRakat: data.witrRakat.present ? data.witrRakat.value : this.witrRakat,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerDefinition(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('displayNameKey: $displayNameKey, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('fardRakat: $fardRakat, ')
          ..write('sunnahBeforeRakat: $sunnahBeforeRakat, ')
          ..write('sunnahAfterRakat: $sunnahAfterRakat, ')
          ..write('hasWitr: $hasWitr, ')
          ..write('witrRakat: $witrRakat, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    prayerName,
    displayNameKey,
    displayOrder,
    fardRakat,
    sunnahBeforeRakat,
    sunnahAfterRakat,
    hasWitr,
    witrRakat,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerDefinition &&
          other.id == this.id &&
          other.prayerName == this.prayerName &&
          other.displayNameKey == this.displayNameKey &&
          other.displayOrder == this.displayOrder &&
          other.fardRakat == this.fardRakat &&
          other.sunnahBeforeRakat == this.sunnahBeforeRakat &&
          other.sunnahAfterRakat == this.sunnahAfterRakat &&
          other.hasWitr == this.hasWitr &&
          other.witrRakat == this.witrRakat &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PrayerDefinitionsCompanion extends UpdateCompanion<PrayerDefinition> {
  final Value<String> id;
  final Value<String> prayerName;
  final Value<String> displayNameKey;
  final Value<int> displayOrder;
  final Value<int> fardRakat;
  final Value<int> sunnahBeforeRakat;
  final Value<int> sunnahAfterRakat;
  final Value<bool> hasWitr;
  final Value<int> witrRakat;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PrayerDefinitionsCompanion({
    this.id = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.displayNameKey = const Value.absent(),
    this.displayOrder = const Value.absent(),
    this.fardRakat = const Value.absent(),
    this.sunnahBeforeRakat = const Value.absent(),
    this.sunnahAfterRakat = const Value.absent(),
    this.hasWitr = const Value.absent(),
    this.witrRakat = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerDefinitionsCompanion.insert({
    required String id,
    required String prayerName,
    required String displayNameKey,
    required int displayOrder,
    required int fardRakat,
    required int sunnahBeforeRakat,
    required int sunnahAfterRakat,
    this.hasWitr = const Value.absent(),
    this.witrRakat = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       prayerName = Value(prayerName),
       displayNameKey = Value(displayNameKey),
       displayOrder = Value(displayOrder),
       fardRakat = Value(fardRakat),
       sunnahBeforeRakat = Value(sunnahBeforeRakat),
       sunnahAfterRakat = Value(sunnahAfterRakat),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PrayerDefinition> custom({
    Expression<String>? id,
    Expression<String>? prayerName,
    Expression<String>? displayNameKey,
    Expression<int>? displayOrder,
    Expression<int>? fardRakat,
    Expression<int>? sunnahBeforeRakat,
    Expression<int>? sunnahAfterRakat,
    Expression<bool>? hasWitr,
    Expression<int>? witrRakat,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (prayerName != null) 'prayer_name': prayerName,
      if (displayNameKey != null) 'display_name_key': displayNameKey,
      if (displayOrder != null) 'display_order': displayOrder,
      if (fardRakat != null) 'fard_rakat': fardRakat,
      if (sunnahBeforeRakat != null) 'sunnah_before_rakat': sunnahBeforeRakat,
      if (sunnahAfterRakat != null) 'sunnah_after_rakat': sunnahAfterRakat,
      if (hasWitr != null) 'has_witr': hasWitr,
      if (witrRakat != null) 'witr_rakat': witrRakat,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerDefinitionsCompanion copyWith({
    Value<String>? id,
    Value<String>? prayerName,
    Value<String>? displayNameKey,
    Value<int>? displayOrder,
    Value<int>? fardRakat,
    Value<int>? sunnahBeforeRakat,
    Value<int>? sunnahAfterRakat,
    Value<bool>? hasWitr,
    Value<int>? witrRakat,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PrayerDefinitionsCompanion(
      id: id ?? this.id,
      prayerName: prayerName ?? this.prayerName,
      displayNameKey: displayNameKey ?? this.displayNameKey,
      displayOrder: displayOrder ?? this.displayOrder,
      fardRakat: fardRakat ?? this.fardRakat,
      sunnahBeforeRakat: sunnahBeforeRakat ?? this.sunnahBeforeRakat,
      sunnahAfterRakat: sunnahAfterRakat ?? this.sunnahAfterRakat,
      hasWitr: hasWitr ?? this.hasWitr,
      witrRakat: witrRakat ?? this.witrRakat,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (displayNameKey.present) {
      map['display_name_key'] = Variable<String>(displayNameKey.value);
    }
    if (displayOrder.present) {
      map['display_order'] = Variable<int>(displayOrder.value);
    }
    if (fardRakat.present) {
      map['fard_rakat'] = Variable<int>(fardRakat.value);
    }
    if (sunnahBeforeRakat.present) {
      map['sunnah_before_rakat'] = Variable<int>(sunnahBeforeRakat.value);
    }
    if (sunnahAfterRakat.present) {
      map['sunnah_after_rakat'] = Variable<int>(sunnahAfterRakat.value);
    }
    if (hasWitr.present) {
      map['has_witr'] = Variable<bool>(hasWitr.value);
    }
    if (witrRakat.present) {
      map['witr_rakat'] = Variable<int>(witrRakat.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerDefinitionsCompanion(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('displayNameKey: $displayNameKey, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('fardRakat: $fardRakat, ')
          ..write('sunnahBeforeRakat: $sunnahBeforeRakat, ')
          ..write('sunnahAfterRakat: $sunnahAfterRakat, ')
          ..write('hasWitr: $hasWitr, ')
          ..write('witrRakat: $witrRakat, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrayerLogsTable extends PrayerLogs
    with TableInfo<$PrayerLogsTable, PrayerLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _prayerDateMeta = const VerificationMeta(
    'prayerDate',
  );
  @override
  late final GeneratedColumn<DateTime> prayerDate = GeneratedColumn<DateTime>(
    'prayer_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fardRakatMeta = const VerificationMeta(
    'fardRakat',
  );
  @override
  late final GeneratedColumn<int> fardRakat = GeneratedColumn<int>(
    'fard_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fardStatusMeta = const VerificationMeta(
    'fardStatus',
  );
  @override
  late final GeneratedColumn<String> fardStatus = GeneratedColumn<String>(
    'fard_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(FardStatus.notMarked.value),
  );
  static const VerificationMeta _punctualityStatusMeta = const VerificationMeta(
    'punctualityStatus',
  );
  @override
  late final GeneratedColumn<String> punctualityStatus =
      GeneratedColumn<String>(
        'punctuality_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(PunctualityStatus.notApplicable.value),
      );
  static const VerificationMeta _jamaatStatusMeta = const VerificationMeta(
    'jamaatStatus',
  );
  @override
  late final GeneratedColumn<String> jamaatStatus = GeneratedColumn<String>(
    'jamaat_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(JamaatStatus.notApplicable.value),
  );
  static const VerificationMeta _sunnahBeforeRakatMeta = const VerificationMeta(
    'sunnahBeforeRakat',
  );
  @override
  late final GeneratedColumn<int> sunnahBeforeRakat = GeneratedColumn<int>(
    'sunnah_before_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sunnahBeforeStatusMeta =
      const VerificationMeta('sunnahBeforeStatus');
  @override
  late final GeneratedColumn<String> sunnahBeforeStatus =
      GeneratedColumn<String>(
        'sunnah_before_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(SunnahStatus.notApplicable.value),
      );
  static const VerificationMeta _sunnahAfterRakatMeta = const VerificationMeta(
    'sunnahAfterRakat',
  );
  @override
  late final GeneratedColumn<int> sunnahAfterRakat = GeneratedColumn<int>(
    'sunnah_after_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sunnahAfterStatusMeta = const VerificationMeta(
    'sunnahAfterStatus',
  );
  @override
  late final GeneratedColumn<String> sunnahAfterStatus =
      GeneratedColumn<String>(
        'sunnah_after_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(SunnahStatus.notApplicable.value),
      );
  static const VerificationMeta _witrRakatMeta = const VerificationMeta(
    'witrRakat',
  );
  @override
  late final GeneratedColumn<int> witrRakat = GeneratedColumn<int>(
    'witr_rakat',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _witrStatusMeta = const VerificationMeta(
    'witrStatus',
  );
  @override
  late final GeneratedColumn<String> witrStatus = GeneratedColumn<String>(
    'witr_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(WitrStatus.notApplicable.value),
  );
  static const VerificationMeta _isJumuahMeta = const VerificationMeta(
    'isJumuah',
  );
  @override
  late final GeneratedColumn<bool> isJumuah = GeneratedColumn<bool>(
    'is_jumuah',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_jumuah" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _jumuahStatusMeta = const VerificationMeta(
    'jumuahStatus',
  );
  @override
  late final GeneratedColumn<String> jumuahStatus = GeneratedColumn<String>(
    'jumuah_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(JumuahStatus.notMarked.value),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    prayerDate,
    prayerName,
    fardRakat,
    fardStatus,
    punctualityStatus,
    jamaatStatus,
    sunnahBeforeRakat,
    sunnahBeforeStatus,
    sunnahAfterRakat,
    sunnahAfterStatus,
    witrRakat,
    witrStatus,
    isJumuah,
    jumuahStatus,
    note,
    loggedAt,
    completedAt,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
    isArchived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('prayer_date')) {
      context.handle(
        _prayerDateMeta,
        prayerDate.isAcceptableOrUnknown(data['prayer_date']!, _prayerDateMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerDateMeta);
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerNameMeta);
    }
    if (data.containsKey('fard_rakat')) {
      context.handle(
        _fardRakatMeta,
        fardRakat.isAcceptableOrUnknown(data['fard_rakat']!, _fardRakatMeta),
      );
    } else if (isInserting) {
      context.missing(_fardRakatMeta);
    }
    if (data.containsKey('fard_status')) {
      context.handle(
        _fardStatusMeta,
        fardStatus.isAcceptableOrUnknown(data['fard_status']!, _fardStatusMeta),
      );
    }
    if (data.containsKey('punctuality_status')) {
      context.handle(
        _punctualityStatusMeta,
        punctualityStatus.isAcceptableOrUnknown(
          data['punctuality_status']!,
          _punctualityStatusMeta,
        ),
      );
    }
    if (data.containsKey('jamaat_status')) {
      context.handle(
        _jamaatStatusMeta,
        jamaatStatus.isAcceptableOrUnknown(
          data['jamaat_status']!,
          _jamaatStatusMeta,
        ),
      );
    }
    if (data.containsKey('sunnah_before_rakat')) {
      context.handle(
        _sunnahBeforeRakatMeta,
        sunnahBeforeRakat.isAcceptableOrUnknown(
          data['sunnah_before_rakat']!,
          _sunnahBeforeRakatMeta,
        ),
      );
    }
    if (data.containsKey('sunnah_before_status')) {
      context.handle(
        _sunnahBeforeStatusMeta,
        sunnahBeforeStatus.isAcceptableOrUnknown(
          data['sunnah_before_status']!,
          _sunnahBeforeStatusMeta,
        ),
      );
    }
    if (data.containsKey('sunnah_after_rakat')) {
      context.handle(
        _sunnahAfterRakatMeta,
        sunnahAfterRakat.isAcceptableOrUnknown(
          data['sunnah_after_rakat']!,
          _sunnahAfterRakatMeta,
        ),
      );
    }
    if (data.containsKey('sunnah_after_status')) {
      context.handle(
        _sunnahAfterStatusMeta,
        sunnahAfterStatus.isAcceptableOrUnknown(
          data['sunnah_after_status']!,
          _sunnahAfterStatusMeta,
        ),
      );
    }
    if (data.containsKey('witr_rakat')) {
      context.handle(
        _witrRakatMeta,
        witrRakat.isAcceptableOrUnknown(data['witr_rakat']!, _witrRakatMeta),
      );
    }
    if (data.containsKey('witr_status')) {
      context.handle(
        _witrStatusMeta,
        witrStatus.isAcceptableOrUnknown(data['witr_status']!, _witrStatusMeta),
      );
    }
    if (data.containsKey('is_jumuah')) {
      context.handle(
        _isJumuahMeta,
        isJumuah.isAcceptableOrUnknown(data['is_jumuah']!, _isJumuahMeta),
      );
    }
    if (data.containsKey('jumuah_status')) {
      context.handle(
        _jumuahStatusMeta,
        jumuahStatus.isAcceptableOrUnknown(
          data['jumuah_status']!,
          _jumuahStatusMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PrayerLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      prayerDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}prayer_date'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      )!,
      fardRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fard_rakat'],
      )!,
      fardStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fard_status'],
      )!,
      punctualityStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}punctuality_status'],
      )!,
      jamaatStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jamaat_status'],
      )!,
      sunnahBeforeRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sunnah_before_rakat'],
      )!,
      sunnahBeforeStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sunnah_before_status'],
      )!,
      sunnahAfterRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sunnah_after_rakat'],
      )!,
      sunnahAfterStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sunnah_after_status'],
      )!,
      witrRakat: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}witr_rakat'],
      )!,
      witrStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}witr_status'],
      )!,
      isJumuah: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_jumuah'],
      )!,
      jumuahStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jumuah_status'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
    );
  }

  @override
  $PrayerLogsTable createAlias(String alias) {
    return $PrayerLogsTable(attachedDatabase, alias);
  }
}

class PrayerLog extends DataClass implements Insertable<PrayerLog> {
  final String id;
  final String? remoteId;
  final String? userId;
  final DateTime prayerDate;
  final String prayerName;
  final int fardRakat;
  final String fardStatus;
  final String punctualityStatus;
  final String jamaatStatus;
  final int sunnahBeforeRakat;
  final String sunnahBeforeStatus;
  final int sunnahAfterRakat;
  final String sunnahAfterStatus;
  final int witrRakat;
  final String witrStatus;
  final bool isJumuah;
  final String jumuahStatus;
  final String? note;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isArchived;
  const PrayerLog({
    required this.id,
    this.remoteId,
    this.userId,
    required this.prayerDate,
    required this.prayerName,
    required this.fardRakat,
    required this.fardStatus,
    required this.punctualityStatus,
    required this.jamaatStatus,
    required this.sunnahBeforeRakat,
    required this.sunnahBeforeStatus,
    required this.sunnahAfterRakat,
    required this.sunnahAfterStatus,
    required this.witrRakat,
    required this.witrStatus,
    required this.isJumuah,
    required this.jumuahStatus,
    this.note,
    this.loggedAt,
    this.completedAt,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.isArchived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['prayer_date'] = Variable<DateTime>(prayerDate);
    map['prayer_name'] = Variable<String>(prayerName);
    map['fard_rakat'] = Variable<int>(fardRakat);
    map['fard_status'] = Variable<String>(fardStatus);
    map['punctuality_status'] = Variable<String>(punctualityStatus);
    map['jamaat_status'] = Variable<String>(jamaatStatus);
    map['sunnah_before_rakat'] = Variable<int>(sunnahBeforeRakat);
    map['sunnah_before_status'] = Variable<String>(sunnahBeforeStatus);
    map['sunnah_after_rakat'] = Variable<int>(sunnahAfterRakat);
    map['sunnah_after_status'] = Variable<String>(sunnahAfterStatus);
    map['witr_rakat'] = Variable<int>(witrRakat);
    map['witr_status'] = Variable<String>(witrStatus);
    map['is_jumuah'] = Variable<bool>(isJumuah);
    map['jumuah_status'] = Variable<String>(jumuahStatus);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    return map;
  }

  PrayerLogsCompanion toCompanion(bool nullToAbsent) {
    return PrayerLogsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      prayerDate: Value(prayerDate),
      prayerName: Value(prayerName),
      fardRakat: Value(fardRakat),
      fardStatus: Value(fardStatus),
      punctualityStatus: Value(punctualityStatus),
      jamaatStatus: Value(jamaatStatus),
      sunnahBeforeRakat: Value(sunnahBeforeRakat),
      sunnahBeforeStatus: Value(sunnahBeforeStatus),
      sunnahAfterRakat: Value(sunnahAfterRakat),
      sunnahAfterStatus: Value(sunnahAfterStatus),
      witrRakat: Value(witrRakat),
      witrStatus: Value(witrStatus),
      isJumuah: Value(isJumuah),
      jumuahStatus: Value(jumuahStatus),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      isArchived: Value(isArchived),
    );
  }

  factory PrayerLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerLog(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      prayerDate: serializer.fromJson<DateTime>(json['prayerDate']),
      prayerName: serializer.fromJson<String>(json['prayerName']),
      fardRakat: serializer.fromJson<int>(json['fardRakat']),
      fardStatus: serializer.fromJson<String>(json['fardStatus']),
      punctualityStatus: serializer.fromJson<String>(json['punctualityStatus']),
      jamaatStatus: serializer.fromJson<String>(json['jamaatStatus']),
      sunnahBeforeRakat: serializer.fromJson<int>(json['sunnahBeforeRakat']),
      sunnahBeforeStatus: serializer.fromJson<String>(
        json['sunnahBeforeStatus'],
      ),
      sunnahAfterRakat: serializer.fromJson<int>(json['sunnahAfterRakat']),
      sunnahAfterStatus: serializer.fromJson<String>(json['sunnahAfterStatus']),
      witrRakat: serializer.fromJson<int>(json['witrRakat']),
      witrStatus: serializer.fromJson<String>(json['witrStatus']),
      isJumuah: serializer.fromJson<bool>(json['isJumuah']),
      jumuahStatus: serializer.fromJson<String>(json['jumuahStatus']),
      note: serializer.fromJson<String?>(json['note']),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'prayerDate': serializer.toJson<DateTime>(prayerDate),
      'prayerName': serializer.toJson<String>(prayerName),
      'fardRakat': serializer.toJson<int>(fardRakat),
      'fardStatus': serializer.toJson<String>(fardStatus),
      'punctualityStatus': serializer.toJson<String>(punctualityStatus),
      'jamaatStatus': serializer.toJson<String>(jamaatStatus),
      'sunnahBeforeRakat': serializer.toJson<int>(sunnahBeforeRakat),
      'sunnahBeforeStatus': serializer.toJson<String>(sunnahBeforeStatus),
      'sunnahAfterRakat': serializer.toJson<int>(sunnahAfterRakat),
      'sunnahAfterStatus': serializer.toJson<String>(sunnahAfterStatus),
      'witrRakat': serializer.toJson<int>(witrRakat),
      'witrStatus': serializer.toJson<String>(witrStatus),
      'isJumuah': serializer.toJson<bool>(isJumuah),
      'jumuahStatus': serializer.toJson<String>(jumuahStatus),
      'note': serializer.toJson<String?>(note),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'isArchived': serializer.toJson<bool>(isArchived),
    };
  }

  PrayerLog copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    DateTime? prayerDate,
    String? prayerName,
    int? fardRakat,
    String? fardStatus,
    String? punctualityStatus,
    String? jamaatStatus,
    int? sunnahBeforeRakat,
    String? sunnahBeforeStatus,
    int? sunnahAfterRakat,
    String? sunnahAfterStatus,
    int? witrRakat,
    String? witrStatus,
    bool? isJumuah,
    String? jumuahStatus,
    Value<String?> note = const Value.absent(),
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? isArchived,
  }) => PrayerLog(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    prayerDate: prayerDate ?? this.prayerDate,
    prayerName: prayerName ?? this.prayerName,
    fardRakat: fardRakat ?? this.fardRakat,
    fardStatus: fardStatus ?? this.fardStatus,
    punctualityStatus: punctualityStatus ?? this.punctualityStatus,
    jamaatStatus: jamaatStatus ?? this.jamaatStatus,
    sunnahBeforeRakat: sunnahBeforeRakat ?? this.sunnahBeforeRakat,
    sunnahBeforeStatus: sunnahBeforeStatus ?? this.sunnahBeforeStatus,
    sunnahAfterRakat: sunnahAfterRakat ?? this.sunnahAfterRakat,
    sunnahAfterStatus: sunnahAfterStatus ?? this.sunnahAfterStatus,
    witrRakat: witrRakat ?? this.witrRakat,
    witrStatus: witrStatus ?? this.witrStatus,
    isJumuah: isJumuah ?? this.isJumuah,
    jumuahStatus: jumuahStatus ?? this.jumuahStatus,
    note: note.present ? note.value : this.note,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    isArchived: isArchived ?? this.isArchived,
  );
  PrayerLog copyWithCompanion(PrayerLogsCompanion data) {
    return PrayerLog(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      prayerDate: data.prayerDate.present
          ? data.prayerDate.value
          : this.prayerDate,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      fardRakat: data.fardRakat.present ? data.fardRakat.value : this.fardRakat,
      fardStatus: data.fardStatus.present
          ? data.fardStatus.value
          : this.fardStatus,
      punctualityStatus: data.punctualityStatus.present
          ? data.punctualityStatus.value
          : this.punctualityStatus,
      jamaatStatus: data.jamaatStatus.present
          ? data.jamaatStatus.value
          : this.jamaatStatus,
      sunnahBeforeRakat: data.sunnahBeforeRakat.present
          ? data.sunnahBeforeRakat.value
          : this.sunnahBeforeRakat,
      sunnahBeforeStatus: data.sunnahBeforeStatus.present
          ? data.sunnahBeforeStatus.value
          : this.sunnahBeforeStatus,
      sunnahAfterRakat: data.sunnahAfterRakat.present
          ? data.sunnahAfterRakat.value
          : this.sunnahAfterRakat,
      sunnahAfterStatus: data.sunnahAfterStatus.present
          ? data.sunnahAfterStatus.value
          : this.sunnahAfterStatus,
      witrRakat: data.witrRakat.present ? data.witrRakat.value : this.witrRakat,
      witrStatus: data.witrStatus.present
          ? data.witrStatus.value
          : this.witrStatus,
      isJumuah: data.isJumuah.present ? data.isJumuah.value : this.isJumuah,
      jumuahStatus: data.jumuahStatus.present
          ? data.jumuahStatus.value
          : this.jumuahStatus,
      note: data.note.present ? data.note.value : this.note,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerLog(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('prayerDate: $prayerDate, ')
          ..write('prayerName: $prayerName, ')
          ..write('fardRakat: $fardRakat, ')
          ..write('fardStatus: $fardStatus, ')
          ..write('punctualityStatus: $punctualityStatus, ')
          ..write('jamaatStatus: $jamaatStatus, ')
          ..write('sunnahBeforeRakat: $sunnahBeforeRakat, ')
          ..write('sunnahBeforeStatus: $sunnahBeforeStatus, ')
          ..write('sunnahAfterRakat: $sunnahAfterRakat, ')
          ..write('sunnahAfterStatus: $sunnahAfterStatus, ')
          ..write('witrRakat: $witrRakat, ')
          ..write('witrStatus: $witrStatus, ')
          ..write('isJumuah: $isJumuah, ')
          ..write('jumuahStatus: $jumuahStatus, ')
          ..write('note: $note, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isArchived: $isArchived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    prayerDate,
    prayerName,
    fardRakat,
    fardStatus,
    punctualityStatus,
    jamaatStatus,
    sunnahBeforeRakat,
    sunnahBeforeStatus,
    sunnahAfterRakat,
    sunnahAfterStatus,
    witrRakat,
    witrStatus,
    isJumuah,
    jumuahStatus,
    note,
    loggedAt,
    completedAt,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
    isArchived,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerLog &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.prayerDate == this.prayerDate &&
          other.prayerName == this.prayerName &&
          other.fardRakat == this.fardRakat &&
          other.fardStatus == this.fardStatus &&
          other.punctualityStatus == this.punctualityStatus &&
          other.jamaatStatus == this.jamaatStatus &&
          other.sunnahBeforeRakat == this.sunnahBeforeRakat &&
          other.sunnahBeforeStatus == this.sunnahBeforeStatus &&
          other.sunnahAfterRakat == this.sunnahAfterRakat &&
          other.sunnahAfterStatus == this.sunnahAfterStatus &&
          other.witrRakat == this.witrRakat &&
          other.witrStatus == this.witrStatus &&
          other.isJumuah == this.isJumuah &&
          other.jumuahStatus == this.jumuahStatus &&
          other.note == this.note &&
          other.loggedAt == this.loggedAt &&
          other.completedAt == this.completedAt &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.isArchived == this.isArchived);
}

class PrayerLogsCompanion extends UpdateCompanion<PrayerLog> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<DateTime> prayerDate;
  final Value<String> prayerName;
  final Value<int> fardRakat;
  final Value<String> fardStatus;
  final Value<String> punctualityStatus;
  final Value<String> jamaatStatus;
  final Value<int> sunnahBeforeRakat;
  final Value<String> sunnahBeforeStatus;
  final Value<int> sunnahAfterRakat;
  final Value<String> sunnahAfterStatus;
  final Value<int> witrRakat;
  final Value<String> witrStatus;
  final Value<bool> isJumuah;
  final Value<String> jumuahStatus;
  final Value<String?> note;
  final Value<DateTime?> loggedAt;
  final Value<DateTime?> completedAt;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> isArchived;
  final Value<int> rowid;
  const PrayerLogsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.prayerDate = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.fardRakat = const Value.absent(),
    this.fardStatus = const Value.absent(),
    this.punctualityStatus = const Value.absent(),
    this.jamaatStatus = const Value.absent(),
    this.sunnahBeforeRakat = const Value.absent(),
    this.sunnahBeforeStatus = const Value.absent(),
    this.sunnahAfterRakat = const Value.absent(),
    this.sunnahAfterStatus = const Value.absent(),
    this.witrRakat = const Value.absent(),
    this.witrStatus = const Value.absent(),
    this.isJumuah = const Value.absent(),
    this.jumuahStatus = const Value.absent(),
    this.note = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerLogsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required DateTime prayerDate,
    required String prayerName,
    required int fardRakat,
    this.fardStatus = const Value.absent(),
    this.punctualityStatus = const Value.absent(),
    this.jamaatStatus = const Value.absent(),
    this.sunnahBeforeRakat = const Value.absent(),
    this.sunnahBeforeStatus = const Value.absent(),
    this.sunnahAfterRakat = const Value.absent(),
    this.sunnahAfterStatus = const Value.absent(),
    this.witrRakat = const Value.absent(),
    this.witrStatus = const Value.absent(),
    this.isJumuah = const Value.absent(),
    this.jumuahStatus = const Value.absent(),
    this.note = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       prayerDate = Value(prayerDate),
       prayerName = Value(prayerName),
       fardRakat = Value(fardRakat),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PrayerLog> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<DateTime>? prayerDate,
    Expression<String>? prayerName,
    Expression<int>? fardRakat,
    Expression<String>? fardStatus,
    Expression<String>? punctualityStatus,
    Expression<String>? jamaatStatus,
    Expression<int>? sunnahBeforeRakat,
    Expression<String>? sunnahBeforeStatus,
    Expression<int>? sunnahAfterRakat,
    Expression<String>? sunnahAfterStatus,
    Expression<int>? witrRakat,
    Expression<String>? witrStatus,
    Expression<bool>? isJumuah,
    Expression<String>? jumuahStatus,
    Expression<String>? note,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? isArchived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (prayerDate != null) 'prayer_date': prayerDate,
      if (prayerName != null) 'prayer_name': prayerName,
      if (fardRakat != null) 'fard_rakat': fardRakat,
      if (fardStatus != null) 'fard_status': fardStatus,
      if (punctualityStatus != null) 'punctuality_status': punctualityStatus,
      if (jamaatStatus != null) 'jamaat_status': jamaatStatus,
      if (sunnahBeforeRakat != null) 'sunnah_before_rakat': sunnahBeforeRakat,
      if (sunnahBeforeStatus != null)
        'sunnah_before_status': sunnahBeforeStatus,
      if (sunnahAfterRakat != null) 'sunnah_after_rakat': sunnahAfterRakat,
      if (sunnahAfterStatus != null) 'sunnah_after_status': sunnahAfterStatus,
      if (witrRakat != null) 'witr_rakat': witrRakat,
      if (witrStatus != null) 'witr_status': witrStatus,
      if (isJumuah != null) 'is_jumuah': isJumuah,
      if (jumuahStatus != null) 'jumuah_status': jumuahStatus,
      if (note != null) 'note': note,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (isArchived != null) 'is_archived': isArchived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<DateTime>? prayerDate,
    Value<String>? prayerName,
    Value<int>? fardRakat,
    Value<String>? fardStatus,
    Value<String>? punctualityStatus,
    Value<String>? jamaatStatus,
    Value<int>? sunnahBeforeRakat,
    Value<String>? sunnahBeforeStatus,
    Value<int>? sunnahAfterRakat,
    Value<String>? sunnahAfterStatus,
    Value<int>? witrRakat,
    Value<String>? witrStatus,
    Value<bool>? isJumuah,
    Value<String>? jumuahStatus,
    Value<String?>? note,
    Value<DateTime?>? loggedAt,
    Value<DateTime?>? completedAt,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? isArchived,
    Value<int>? rowid,
  }) {
    return PrayerLogsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      prayerDate: prayerDate ?? this.prayerDate,
      prayerName: prayerName ?? this.prayerName,
      fardRakat: fardRakat ?? this.fardRakat,
      fardStatus: fardStatus ?? this.fardStatus,
      punctualityStatus: punctualityStatus ?? this.punctualityStatus,
      jamaatStatus: jamaatStatus ?? this.jamaatStatus,
      sunnahBeforeRakat: sunnahBeforeRakat ?? this.sunnahBeforeRakat,
      sunnahBeforeStatus: sunnahBeforeStatus ?? this.sunnahBeforeStatus,
      sunnahAfterRakat: sunnahAfterRakat ?? this.sunnahAfterRakat,
      sunnahAfterStatus: sunnahAfterStatus ?? this.sunnahAfterStatus,
      witrRakat: witrRakat ?? this.witrRakat,
      witrStatus: witrStatus ?? this.witrStatus,
      isJumuah: isJumuah ?? this.isJumuah,
      jumuahStatus: jumuahStatus ?? this.jumuahStatus,
      note: note ?? this.note,
      loggedAt: loggedAt ?? this.loggedAt,
      completedAt: completedAt ?? this.completedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      isArchived: isArchived ?? this.isArchived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (prayerDate.present) {
      map['prayer_date'] = Variable<DateTime>(prayerDate.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (fardRakat.present) {
      map['fard_rakat'] = Variable<int>(fardRakat.value);
    }
    if (fardStatus.present) {
      map['fard_status'] = Variable<String>(fardStatus.value);
    }
    if (punctualityStatus.present) {
      map['punctuality_status'] = Variable<String>(punctualityStatus.value);
    }
    if (jamaatStatus.present) {
      map['jamaat_status'] = Variable<String>(jamaatStatus.value);
    }
    if (sunnahBeforeRakat.present) {
      map['sunnah_before_rakat'] = Variable<int>(sunnahBeforeRakat.value);
    }
    if (sunnahBeforeStatus.present) {
      map['sunnah_before_status'] = Variable<String>(sunnahBeforeStatus.value);
    }
    if (sunnahAfterRakat.present) {
      map['sunnah_after_rakat'] = Variable<int>(sunnahAfterRakat.value);
    }
    if (sunnahAfterStatus.present) {
      map['sunnah_after_status'] = Variable<String>(sunnahAfterStatus.value);
    }
    if (witrRakat.present) {
      map['witr_rakat'] = Variable<int>(witrRakat.value);
    }
    if (witrStatus.present) {
      map['witr_status'] = Variable<String>(witrStatus.value);
    }
    if (isJumuah.present) {
      map['is_jumuah'] = Variable<bool>(isJumuah.value);
    }
    if (jumuahStatus.present) {
      map['jumuah_status'] = Variable<String>(jumuahStatus.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerLogsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('prayerDate: $prayerDate, ')
          ..write('prayerName: $prayerName, ')
          ..write('fardRakat: $fardRakat, ')
          ..write('fardStatus: $fardStatus, ')
          ..write('punctualityStatus: $punctualityStatus, ')
          ..write('jamaatStatus: $jamaatStatus, ')
          ..write('sunnahBeforeRakat: $sunnahBeforeRakat, ')
          ..write('sunnahBeforeStatus: $sunnahBeforeStatus, ')
          ..write('sunnahAfterRakat: $sunnahAfterRakat, ')
          ..write('sunnahAfterStatus: $sunnahAfterStatus, ')
          ..write('witrRakat: $witrRakat, ')
          ..write('witrStatus: $witrStatus, ')
          ..write('isJumuah: $isJumuah, ')
          ..write('jumuahStatus: $jumuahStatus, ')
          ..write('note: $note, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isArchived: $isArchived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackerCategoriesTable extends TrackerCategories
    with TableInfo<$TrackerCategoriesTable, TrackerCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackerCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    section,
    name,
    description,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    isArchived,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracker_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackerCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackerCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackerCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $TrackerCategoriesTable createAlias(String alias) {
    return $TrackerCategoriesTable(attachedDatabase, alias);
  }
}

class TrackerCategory extends DataClass implements Insertable<TrackerCategory> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String section;
  final String name;
  final String? description;
  final String iconKey;
  final String colorToken;
  final int sortOrder;
  final bool isDefault;
  final bool isArchived;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const TrackerCategory({
    required this.id,
    this.remoteId,
    this.userId,
    required this.section,
    required this.name,
    this.description,
    required this.iconKey,
    required this.colorToken,
    required this.sortOrder,
    required this.isDefault,
    required this.isArchived,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['section'] = Variable<String>(section);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['icon_key'] = Variable<String>(iconKey);
    map['color_token'] = Variable<String>(colorToken);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    map['is_archived'] = Variable<bool>(isArchived);
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  TrackerCategoriesCompanion toCompanion(bool nullToAbsent) {
    return TrackerCategoriesCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      section: Value(section),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      iconKey: Value(iconKey),
      colorToken: Value(colorToken),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      isArchived: Value(isArchived),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory TrackerCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackerCategory(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      section: serializer.fromJson<String>(json['section']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'section': serializer.toJson<String>(section),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'iconKey': serializer.toJson<String>(iconKey),
      'colorToken': serializer.toJson<String>(colorToken),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'isArchived': serializer.toJson<bool>(isArchived),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  TrackerCategory copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? section,
    String? name,
    Value<String?> description = const Value.absent(),
    String? iconKey,
    String? colorToken,
    int? sortOrder,
    bool? isDefault,
    bool? isArchived,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => TrackerCategory(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    section: section ?? this.section,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    iconKey: iconKey ?? this.iconKey,
    colorToken: colorToken ?? this.colorToken,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    isArchived: isArchived ?? this.isArchived,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  TrackerCategory copyWithCompanion(TrackerCategoriesCompanion data) {
    return TrackerCategory(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      section: data.section.present ? data.section.value : this.section,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackerCategory(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('section: $section, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    remoteId,
    userId,
    section,
    name,
    description,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    isArchived,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackerCategory &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.section == this.section &&
          other.name == this.name &&
          other.description == this.description &&
          other.iconKey == this.iconKey &&
          other.colorToken == this.colorToken &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.isArchived == this.isArchived &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class TrackerCategoriesCompanion extends UpdateCompanion<TrackerCategory> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> section;
  final Value<String> name;
  final Value<String?> description;
  final Value<String> iconKey;
  final Value<String> colorToken;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<bool> isArchived;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const TrackerCategoriesCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.section = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackerCategoriesCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String section,
    required String name,
    this.description = const Value.absent(),
    required String iconKey,
    required String colorToken,
    required int sortOrder,
    this.isDefault = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       section = Value(section),
       name = Value(name),
       iconKey = Value(iconKey),
       colorToken = Value(colorToken),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TrackerCategory> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? section,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? iconKey,
    Expression<String>? colorToken,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<bool>? isArchived,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (section != null) 'section': section,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorToken != null) 'color_token': colorToken,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (isArchived != null) 'is_archived': isArchived,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackerCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? section,
    Value<String>? name,
    Value<String?>? description,
    Value<String>? iconKey,
    Value<String>? colorToken,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<bool>? isArchived,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return TrackerCategoriesCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      section: section ?? this.section,
      name: name ?? this.name,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorToken: colorToken ?? this.colorToken,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackerCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('section: $section, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('isArchived: $isArchived, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackerItemsTable extends TrackerItems
    with TableInfo<$TrackerItemsTable, TrackerItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackerItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sectionMeta = const VerificationMeta(
    'section',
  );
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
    'section',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracker_categories (id)',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerTypeMeta = const VerificationMeta(
    'trackerType',
  );
  @override
  late final GeneratedColumn<String> trackerType = GeneratedColumn<String>(
    'tracker_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetValueMeta = const VerificationMeta(
    'targetValue',
  );
  @override
  late final GeneratedColumn<double> targetValue = GeneratedColumn<double>(
    'target_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reminderEnabledMeta = const VerificationMeta(
    'reminderEnabled',
  );
  @override
  late final GeneratedColumn<bool> reminderEnabled = GeneratedColumn<bool>(
    'reminder_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reminder_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _routineSlotMeta = const VerificationMeta(
    'routineSlot',
  );
  @override
  late final GeneratedColumn<String> routineSlot = GeneratedColumn<String>(
    'routine_slot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    section,
    categoryId,
    title,
    description,
    trackerType,
    targetValue,
    unit,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    isFavorite,
    isArchived,
    reminderEnabled,
    routineSlot,
    metadataJson,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracker_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackerItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('section')) {
      context.handle(
        _sectionMeta,
        section.isAcceptableOrUnknown(data['section']!, _sectionMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('tracker_type')) {
      context.handle(
        _trackerTypeMeta,
        trackerType.isAcceptableOrUnknown(
          data['tracker_type']!,
          _trackerTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackerTypeMeta);
    }
    if (data.containsKey('target_value')) {
      context.handle(
        _targetValueMeta,
        targetValue.isAcceptableOrUnknown(
          data['target_value']!,
          _targetValueMeta,
        ),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('reminder_enabled')) {
      context.handle(
        _reminderEnabledMeta,
        reminderEnabled.isAcceptableOrUnknown(
          data['reminder_enabled']!,
          _reminderEnabledMeta,
        ),
      );
    }
    if (data.containsKey('routine_slot')) {
      context.handle(
        _routineSlotMeta,
        routineSlot.isAcceptableOrUnknown(
          data['routine_slot']!,
          _routineSlotMeta,
        ),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackerItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackerItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      section: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      trackerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_type'],
      )!,
      targetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_value'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      reminderEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminder_enabled'],
      )!,
      routineSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}routine_slot'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $TrackerItemsTable createAlias(String alias) {
    return $TrackerItemsTable(attachedDatabase, alias);
  }
}

class TrackerItem extends DataClass implements Insertable<TrackerItem> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String section;
  final String categoryId;
  final String title;
  final String? description;
  final String trackerType;
  final double? targetValue;
  final String? unit;
  final String iconKey;
  final String colorToken;
  final int sortOrder;
  final bool isDefault;
  final bool isFavorite;
  final bool isArchived;
  final bool reminderEnabled;
  final String? routineSlot;
  final String? metadataJson;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const TrackerItem({
    required this.id,
    this.remoteId,
    this.userId,
    required this.section,
    required this.categoryId,
    required this.title,
    this.description,
    required this.trackerType,
    this.targetValue,
    this.unit,
    required this.iconKey,
    required this.colorToken,
    required this.sortOrder,
    required this.isDefault,
    required this.isFavorite,
    required this.isArchived,
    required this.reminderEnabled,
    this.routineSlot,
    this.metadataJson,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['section'] = Variable<String>(section);
    map['category_id'] = Variable<String>(categoryId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['tracker_type'] = Variable<String>(trackerType);
    if (!nullToAbsent || targetValue != null) {
      map['target_value'] = Variable<double>(targetValue);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    map['icon_key'] = Variable<String>(iconKey);
    map['color_token'] = Variable<String>(colorToken);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['is_archived'] = Variable<bool>(isArchived);
    map['reminder_enabled'] = Variable<bool>(reminderEnabled);
    if (!nullToAbsent || routineSlot != null) {
      map['routine_slot'] = Variable<String>(routineSlot);
    }
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  TrackerItemsCompanion toCompanion(bool nullToAbsent) {
    return TrackerItemsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      section: Value(section),
      categoryId: Value(categoryId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      trackerType: Value(trackerType),
      targetValue: targetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(targetValue),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      iconKey: Value(iconKey),
      colorToken: Value(colorToken),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      isFavorite: Value(isFavorite),
      isArchived: Value(isArchived),
      reminderEnabled: Value(reminderEnabled),
      routineSlot: routineSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(routineSlot),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory TrackerItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackerItem(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      section: serializer.fromJson<String>(json['section']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      trackerType: serializer.fromJson<String>(json['trackerType']),
      targetValue: serializer.fromJson<double?>(json['targetValue']),
      unit: serializer.fromJson<String?>(json['unit']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      reminderEnabled: serializer.fromJson<bool>(json['reminderEnabled']),
      routineSlot: serializer.fromJson<String?>(json['routineSlot']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'section': serializer.toJson<String>(section),
      'categoryId': serializer.toJson<String>(categoryId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'trackerType': serializer.toJson<String>(trackerType),
      'targetValue': serializer.toJson<double?>(targetValue),
      'unit': serializer.toJson<String?>(unit),
      'iconKey': serializer.toJson<String>(iconKey),
      'colorToken': serializer.toJson<String>(colorToken),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'isArchived': serializer.toJson<bool>(isArchived),
      'reminderEnabled': serializer.toJson<bool>(reminderEnabled),
      'routineSlot': serializer.toJson<String?>(routineSlot),
      'metadataJson': serializer.toJson<String?>(metadataJson),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  TrackerItem copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? section,
    String? categoryId,
    String? title,
    Value<String?> description = const Value.absent(),
    String? trackerType,
    Value<double?> targetValue = const Value.absent(),
    Value<String?> unit = const Value.absent(),
    String? iconKey,
    String? colorToken,
    int? sortOrder,
    bool? isDefault,
    bool? isFavorite,
    bool? isArchived,
    bool? reminderEnabled,
    Value<String?> routineSlot = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => TrackerItem(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    section: section ?? this.section,
    categoryId: categoryId ?? this.categoryId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    trackerType: trackerType ?? this.trackerType,
    targetValue: targetValue.present ? targetValue.value : this.targetValue,
    unit: unit.present ? unit.value : this.unit,
    iconKey: iconKey ?? this.iconKey,
    colorToken: colorToken ?? this.colorToken,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    isFavorite: isFavorite ?? this.isFavorite,
    isArchived: isArchived ?? this.isArchived,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    routineSlot: routineSlot.present ? routineSlot.value : this.routineSlot,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  TrackerItem copyWithCompanion(TrackerItemsCompanion data) {
    return TrackerItem(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      section: data.section.present ? data.section.value : this.section,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      trackerType: data.trackerType.present
          ? data.trackerType.value
          : this.trackerType,
      targetValue: data.targetValue.present
          ? data.targetValue.value
          : this.targetValue,
      unit: data.unit.present ? data.unit.value : this.unit,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      reminderEnabled: data.reminderEnabled.present
          ? data.reminderEnabled.value
          : this.reminderEnabled,
      routineSlot: data.routineSlot.present
          ? data.routineSlot.value
          : this.routineSlot,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackerItem(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('section: $section, ')
          ..write('categoryId: $categoryId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('trackerType: $trackerType, ')
          ..write('targetValue: $targetValue, ')
          ..write('unit: $unit, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('isArchived: $isArchived, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('routineSlot: $routineSlot, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    section,
    categoryId,
    title,
    description,
    trackerType,
    targetValue,
    unit,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    isFavorite,
    isArchived,
    reminderEnabled,
    routineSlot,
    metadataJson,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackerItem &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.section == this.section &&
          other.categoryId == this.categoryId &&
          other.title == this.title &&
          other.description == this.description &&
          other.trackerType == this.trackerType &&
          other.targetValue == this.targetValue &&
          other.unit == this.unit &&
          other.iconKey == this.iconKey &&
          other.colorToken == this.colorToken &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.isFavorite == this.isFavorite &&
          other.isArchived == this.isArchived &&
          other.reminderEnabled == this.reminderEnabled &&
          other.routineSlot == this.routineSlot &&
          other.metadataJson == this.metadataJson &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class TrackerItemsCompanion extends UpdateCompanion<TrackerItem> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> section;
  final Value<String> categoryId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String> trackerType;
  final Value<double?> targetValue;
  final Value<String?> unit;
  final Value<String> iconKey;
  final Value<String> colorToken;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<bool> isFavorite;
  final Value<bool> isArchived;
  final Value<bool> reminderEnabled;
  final Value<String?> routineSlot;
  final Value<String?> metadataJson;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const TrackerItemsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.section = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.trackerType = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.unit = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.routineSlot = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackerItemsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String section,
    required String categoryId,
    required String title,
    this.description = const Value.absent(),
    required String trackerType,
    this.targetValue = const Value.absent(),
    this.unit = const Value.absent(),
    required String iconKey,
    required String colorToken,
    required int sortOrder,
    this.isDefault = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.routineSlot = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       section = Value(section),
       categoryId = Value(categoryId),
       title = Value(title),
       trackerType = Value(trackerType),
       iconKey = Value(iconKey),
       colorToken = Value(colorToken),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TrackerItem> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? section,
    Expression<String>? categoryId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? trackerType,
    Expression<double>? targetValue,
    Expression<String>? unit,
    Expression<String>? iconKey,
    Expression<String>? colorToken,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<bool>? isFavorite,
    Expression<bool>? isArchived,
    Expression<bool>? reminderEnabled,
    Expression<String>? routineSlot,
    Expression<String>? metadataJson,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (section != null) 'section': section,
      if (categoryId != null) 'category_id': categoryId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (trackerType != null) 'tracker_type': trackerType,
      if (targetValue != null) 'target_value': targetValue,
      if (unit != null) 'unit': unit,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorToken != null) 'color_token': colorToken,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (isArchived != null) 'is_archived': isArchived,
      if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
      if (routineSlot != null) 'routine_slot': routineSlot,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackerItemsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? section,
    Value<String>? categoryId,
    Value<String>? title,
    Value<String?>? description,
    Value<String>? trackerType,
    Value<double?>? targetValue,
    Value<String?>? unit,
    Value<String>? iconKey,
    Value<String>? colorToken,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<bool>? isFavorite,
    Value<bool>? isArchived,
    Value<bool>? reminderEnabled,
    Value<String?>? routineSlot,
    Value<String?>? metadataJson,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return TrackerItemsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      section: section ?? this.section,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      description: description ?? this.description,
      trackerType: trackerType ?? this.trackerType,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      iconKey: iconKey ?? this.iconKey,
      colorToken: colorToken ?? this.colorToken,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      routineSlot: routineSlot ?? this.routineSlot,
      metadataJson: metadataJson ?? this.metadataJson,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (trackerType.present) {
      map['tracker_type'] = Variable<String>(trackerType.value);
    }
    if (targetValue.present) {
      map['target_value'] = Variable<double>(targetValue.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (reminderEnabled.present) {
      map['reminder_enabled'] = Variable<bool>(reminderEnabled.value);
    }
    if (routineSlot.present) {
      map['routine_slot'] = Variable<String>(routineSlot.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackerItemsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('section: $section, ')
          ..write('categoryId: $categoryId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('trackerType: $trackerType, ')
          ..write('targetValue: $targetValue, ')
          ..write('unit: $unit, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('isArchived: $isArchived, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('routineSlot: $routineSlot, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyAmalLogsTable extends DailyAmalLogs
    with TableInfo<$DailyAmalLogsTable, DailyAmalLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyAmalLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerItemIdMeta = const VerificationMeta(
    'trackerItemId',
  );
  @override
  late final GeneratedColumn<String> trackerItemId = GeneratedColumn<String>(
    'tracker_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracker_items (id)',
    ),
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotItemTitleMeta = const VerificationMeta(
    'snapshotItemTitle',
  );
  @override
  late final GeneratedColumn<String> snapshotItemTitle =
      GeneratedColumn<String>(
        'snapshot_item_title',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemDescriptionMeta =
      const VerificationMeta('snapshotItemDescription');
  @override
  late final GeneratedColumn<String> snapshotItemDescription =
      GeneratedColumn<String>(
        'snapshot_item_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryIdMeta =
      const VerificationMeta('snapshotItemCategoryId');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryId =
      GeneratedColumn<String>(
        'snapshot_item_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryNameMeta =
      const VerificationMeta('snapshotItemCategoryName');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryName =
      GeneratedColumn<String>(
        'snapshot_item_category_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryIconKeyMeta =
      const VerificationMeta('snapshotCategoryIconKey');
  @override
  late final GeneratedColumn<String> snapshotCategoryIconKey =
      GeneratedColumn<String>(
        'snapshot_category_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryColorTokenMeta =
      const VerificationMeta('snapshotCategoryColorToken');
  @override
  late final GeneratedColumn<String> snapshotCategoryColorToken =
      GeneratedColumn<String>(
        'snapshot_category_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTrackerTypeMeta =
      const VerificationMeta('snapshotTrackerType');
  @override
  late final GeneratedColumn<String> snapshotTrackerType =
      GeneratedColumn<String>(
        'snapshot_tracker_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTargetValueMeta =
      const VerificationMeta('snapshotTargetValue');
  @override
  late final GeneratedColumn<double> snapshotTargetValue =
      GeneratedColumn<double>(
        'snapshot_target_value',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotUnitMeta = const VerificationMeta(
    'snapshotUnit',
  );
  @override
  late final GeneratedColumn<String> snapshotUnit = GeneratedColumn<String>(
    'snapshot_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotItemIconKeyMeta =
      const VerificationMeta('snapshotItemIconKey');
  @override
  late final GeneratedColumn<String> snapshotItemIconKey =
      GeneratedColumn<String>(
        'snapshot_item_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemColorTokenMeta =
      const VerificationMeta('snapshotItemColorToken');
  @override
  late final GeneratedColumn<String> snapshotItemColorToken =
      GeneratedColumn<String>(
        'snapshot_item_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _completedValueMeta = const VerificationMeta(
    'completedValue',
  );
  @override
  late final GeneratedColumn<double> completedValue = GeneratedColumn<double>(
    'completed_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetValueSnapshotMeta =
      const VerificationMeta('targetValueSnapshot');
  @override
  late final GeneratedColumn<double> targetValueSnapshot =
      GeneratedColumn<double>(
        'target_value_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _unitSnapshotMeta = const VerificationMeta(
    'unitSnapshot',
  );
  @override
  late final GeneratedColumn<String> unitSnapshot = GeneratedColumn<String>(
    'unit_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerTypeSnapshotMeta =
      const VerificationMeta('trackerTypeSnapshot');
  @override
  late final GeneratedColumn<String> trackerTypeSnapshot =
      GeneratedColumn<String>(
        'tracker_type_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _itemTitleSnapshotMeta = const VerificationMeta(
    'itemTitleSnapshot',
  );
  @override
  late final GeneratedColumn<String> itemTitleSnapshot =
      GeneratedColumn<String>(
        'item_title_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _categoryNameSnapshotMeta =
      const VerificationMeta('categoryNameSnapshot');
  @override
  late final GeneratedColumn<String> categoryNameSnapshot =
      GeneratedColumn<String>(
        'category_name_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _iconKeySnapshotMeta = const VerificationMeta(
    'iconKeySnapshot',
  );
  @override
  late final GeneratedColumn<String> iconKeySnapshot = GeneratedColumn<String>(
    'icon_key_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenSnapshotMeta =
      const VerificationMeta('colorTokenSnapshot');
  @override
  late final GeneratedColumn<String> colorTokenSnapshot =
      GeneratedColumn<String>(
        'color_token_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCompletedMeta = const VerificationMeta(
    'isCompleted',
  );
  @override
  late final GeneratedColumn<bool> isCompleted = GeneratedColumn<bool>(
    'is_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    completedValue,
    targetValueSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    loggedAt,
    completedAt,
    isCompleted,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_amal_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyAmalLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('tracker_item_id')) {
      context.handle(
        _trackerItemIdMeta,
        trackerItemId.isAcceptableOrUnknown(
          data['tracker_item_id']!,
          _trackerItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackerItemIdMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('snapshot_item_title')) {
      context.handle(
        _snapshotItemTitleMeta,
        snapshotItemTitle.isAcceptableOrUnknown(
          data['snapshot_item_title']!,
          _snapshotItemTitleMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_description')) {
      context.handle(
        _snapshotItemDescriptionMeta,
        snapshotItemDescription.isAcceptableOrUnknown(
          data['snapshot_item_description']!,
          _snapshotItemDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_id')) {
      context.handle(
        _snapshotItemCategoryIdMeta,
        snapshotItemCategoryId.isAcceptableOrUnknown(
          data['snapshot_item_category_id']!,
          _snapshotItemCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_name')) {
      context.handle(
        _snapshotItemCategoryNameMeta,
        snapshotItemCategoryName.isAcceptableOrUnknown(
          data['snapshot_item_category_name']!,
          _snapshotItemCategoryNameMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_icon_key')) {
      context.handle(
        _snapshotCategoryIconKeyMeta,
        snapshotCategoryIconKey.isAcceptableOrUnknown(
          data['snapshot_category_icon_key']!,
          _snapshotCategoryIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_color_token')) {
      context.handle(
        _snapshotCategoryColorTokenMeta,
        snapshotCategoryColorToken.isAcceptableOrUnknown(
          data['snapshot_category_color_token']!,
          _snapshotCategoryColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_tracker_type')) {
      context.handle(
        _snapshotTrackerTypeMeta,
        snapshotTrackerType.isAcceptableOrUnknown(
          data['snapshot_tracker_type']!,
          _snapshotTrackerTypeMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_target_value')) {
      context.handle(
        _snapshotTargetValueMeta,
        snapshotTargetValue.isAcceptableOrUnknown(
          data['snapshot_target_value']!,
          _snapshotTargetValueMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_unit')) {
      context.handle(
        _snapshotUnitMeta,
        snapshotUnit.isAcceptableOrUnknown(
          data['snapshot_unit']!,
          _snapshotUnitMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_icon_key')) {
      context.handle(
        _snapshotItemIconKeyMeta,
        snapshotItemIconKey.isAcceptableOrUnknown(
          data['snapshot_item_icon_key']!,
          _snapshotItemIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_color_token')) {
      context.handle(
        _snapshotItemColorTokenMeta,
        snapshotItemColorToken.isAcceptableOrUnknown(
          data['snapshot_item_color_token']!,
          _snapshotItemColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('completed_value')) {
      context.handle(
        _completedValueMeta,
        completedValue.isAcceptableOrUnknown(
          data['completed_value']!,
          _completedValueMeta,
        ),
      );
    }
    if (data.containsKey('target_value_snapshot')) {
      context.handle(
        _targetValueSnapshotMeta,
        targetValueSnapshot.isAcceptableOrUnknown(
          data['target_value_snapshot']!,
          _targetValueSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('unit_snapshot')) {
      context.handle(
        _unitSnapshotMeta,
        unitSnapshot.isAcceptableOrUnknown(
          data['unit_snapshot']!,
          _unitSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('tracker_type_snapshot')) {
      context.handle(
        _trackerTypeSnapshotMeta,
        trackerTypeSnapshot.isAcceptableOrUnknown(
          data['tracker_type_snapshot']!,
          _trackerTypeSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('item_title_snapshot')) {
      context.handle(
        _itemTitleSnapshotMeta,
        itemTitleSnapshot.isAcceptableOrUnknown(
          data['item_title_snapshot']!,
          _itemTitleSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('category_name_snapshot')) {
      context.handle(
        _categoryNameSnapshotMeta,
        categoryNameSnapshot.isAcceptableOrUnknown(
          data['category_name_snapshot']!,
          _categoryNameSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('icon_key_snapshot')) {
      context.handle(
        _iconKeySnapshotMeta,
        iconKeySnapshot.isAcceptableOrUnknown(
          data['icon_key_snapshot']!,
          _iconKeySnapshotMeta,
        ),
      );
    }
    if (data.containsKey('color_token_snapshot')) {
      context.handle(
        _colorTokenSnapshotMeta,
        colorTokenSnapshot.isAcceptableOrUnknown(
          data['color_token_snapshot']!,
          _colorTokenSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_completed')) {
      context.handle(
        _isCompletedMeta,
        isCompleted.isAcceptableOrUnknown(
          data['is_completed']!,
          _isCompletedMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DailyAmalLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyAmalLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      trackerItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_item_id'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      snapshotItemTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_title'],
      ),
      snapshotItemDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_description'],
      ),
      snapshotItemCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_id'],
      ),
      snapshotItemCategoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_name'],
      ),
      snapshotCategoryIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_icon_key'],
      ),
      snapshotCategoryColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_color_token'],
      ),
      snapshotTrackerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_tracker_type'],
      ),
      snapshotTargetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}snapshot_target_value'],
      ),
      snapshotUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_unit'],
      ),
      snapshotItemIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_icon_key'],
      ),
      snapshotItemColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_color_token'],
      ),
      completedValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}completed_value'],
      ),
      targetValueSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_value_snapshot'],
      ),
      unitSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_snapshot'],
      ),
      trackerTypeSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_type_snapshot'],
      ),
      itemTitleSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_title_snapshot'],
      ),
      categoryNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name_snapshot'],
      ),
      iconKeySnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key_snapshot'],
      ),
      colorTokenSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token_snapshot'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      isCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_completed'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $DailyAmalLogsTable createAlias(String alias) {
    return $DailyAmalLogsTable(attachedDatabase, alias);
  }
}

class DailyAmalLog extends DataClass implements Insertable<DailyAmalLog> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String trackerItemId;
  final DateTime logDate;
  final String? snapshotItemTitle;
  final String? snapshotItemDescription;
  final String? snapshotItemCategoryId;
  final String? snapshotItemCategoryName;
  final String? snapshotCategoryIconKey;
  final String? snapshotCategoryColorToken;
  final String? snapshotTrackerType;
  final double? snapshotTargetValue;
  final String? snapshotUnit;
  final String? snapshotItemIconKey;
  final String? snapshotItemColorToken;
  final double? completedValue;
  final double? targetValueSnapshot;
  final String? unitSnapshot;
  final String? trackerTypeSnapshot;
  final String? itemTitleSnapshot;
  final String? categoryNameSnapshot;
  final String? iconKeySnapshot;
  final String? colorTokenSnapshot;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final bool isCompleted;
  final String? note;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const DailyAmalLog({
    required this.id,
    this.remoteId,
    this.userId,
    required this.trackerItemId,
    required this.logDate,
    this.snapshotItemTitle,
    this.snapshotItemDescription,
    this.snapshotItemCategoryId,
    this.snapshotItemCategoryName,
    this.snapshotCategoryIconKey,
    this.snapshotCategoryColorToken,
    this.snapshotTrackerType,
    this.snapshotTargetValue,
    this.snapshotUnit,
    this.snapshotItemIconKey,
    this.snapshotItemColorToken,
    this.completedValue,
    this.targetValueSnapshot,
    this.unitSnapshot,
    this.trackerTypeSnapshot,
    this.itemTitleSnapshot,
    this.categoryNameSnapshot,
    this.iconKeySnapshot,
    this.colorTokenSnapshot,
    this.loggedAt,
    this.completedAt,
    required this.isCompleted,
    this.note,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['tracker_item_id'] = Variable<String>(trackerItemId);
    map['log_date'] = Variable<DateTime>(logDate);
    if (!nullToAbsent || snapshotItemTitle != null) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle);
    }
    if (!nullToAbsent || snapshotItemDescription != null) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryId != null) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryName != null) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName,
      );
    }
    if (!nullToAbsent || snapshotCategoryIconKey != null) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey,
      );
    }
    if (!nullToAbsent || snapshotCategoryColorToken != null) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken,
      );
    }
    if (!nullToAbsent || snapshotTrackerType != null) {
      map['snapshot_tracker_type'] = Variable<String>(snapshotTrackerType);
    }
    if (!nullToAbsent || snapshotTargetValue != null) {
      map['snapshot_target_value'] = Variable<double>(snapshotTargetValue);
    }
    if (!nullToAbsent || snapshotUnit != null) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit);
    }
    if (!nullToAbsent || snapshotItemIconKey != null) {
      map['snapshot_item_icon_key'] = Variable<String>(snapshotItemIconKey);
    }
    if (!nullToAbsent || snapshotItemColorToken != null) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken,
      );
    }
    if (!nullToAbsent || completedValue != null) {
      map['completed_value'] = Variable<double>(completedValue);
    }
    if (!nullToAbsent || targetValueSnapshot != null) {
      map['target_value_snapshot'] = Variable<double>(targetValueSnapshot);
    }
    if (!nullToAbsent || unitSnapshot != null) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot);
    }
    if (!nullToAbsent || trackerTypeSnapshot != null) {
      map['tracker_type_snapshot'] = Variable<String>(trackerTypeSnapshot);
    }
    if (!nullToAbsent || itemTitleSnapshot != null) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot);
    }
    if (!nullToAbsent || categoryNameSnapshot != null) {
      map['category_name_snapshot'] = Variable<String>(categoryNameSnapshot);
    }
    if (!nullToAbsent || iconKeySnapshot != null) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot);
    }
    if (!nullToAbsent || colorTokenSnapshot != null) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['is_completed'] = Variable<bool>(isCompleted);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  DailyAmalLogsCompanion toCompanion(bool nullToAbsent) {
    return DailyAmalLogsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      trackerItemId: Value(trackerItemId),
      logDate: Value(logDate),
      snapshotItemTitle: snapshotItemTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemTitle),
      snapshotItemDescription: snapshotItemDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemDescription),
      snapshotItemCategoryId: snapshotItemCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryId),
      snapshotItemCategoryName: snapshotItemCategoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryName),
      snapshotCategoryIconKey: snapshotCategoryIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryIconKey),
      snapshotCategoryColorToken:
          snapshotCategoryColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryColorToken),
      snapshotTrackerType: snapshotTrackerType == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTrackerType),
      snapshotTargetValue: snapshotTargetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTargetValue),
      snapshotUnit: snapshotUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotUnit),
      snapshotItemIconKey: snapshotItemIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemIconKey),
      snapshotItemColorToken: snapshotItemColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemColorToken),
      completedValue: completedValue == null && nullToAbsent
          ? const Value.absent()
          : Value(completedValue),
      targetValueSnapshot: targetValueSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(targetValueSnapshot),
      unitSnapshot: unitSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(unitSnapshot),
      trackerTypeSnapshot: trackerTypeSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(trackerTypeSnapshot),
      itemTitleSnapshot: itemTitleSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(itemTitleSnapshot),
      categoryNameSnapshot: categoryNameSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryNameSnapshot),
      iconKeySnapshot: iconKeySnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(iconKeySnapshot),
      colorTokenSnapshot: colorTokenSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(colorTokenSnapshot),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      isCompleted: Value(isCompleted),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory DailyAmalLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyAmalLog(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      trackerItemId: serializer.fromJson<String>(json['trackerItemId']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      snapshotItemTitle: serializer.fromJson<String?>(
        json['snapshotItemTitle'],
      ),
      snapshotItemDescription: serializer.fromJson<String?>(
        json['snapshotItemDescription'],
      ),
      snapshotItemCategoryId: serializer.fromJson<String?>(
        json['snapshotItemCategoryId'],
      ),
      snapshotItemCategoryName: serializer.fromJson<String?>(
        json['snapshotItemCategoryName'],
      ),
      snapshotCategoryIconKey: serializer.fromJson<String?>(
        json['snapshotCategoryIconKey'],
      ),
      snapshotCategoryColorToken: serializer.fromJson<String?>(
        json['snapshotCategoryColorToken'],
      ),
      snapshotTrackerType: serializer.fromJson<String?>(
        json['snapshotTrackerType'],
      ),
      snapshotTargetValue: serializer.fromJson<double?>(
        json['snapshotTargetValue'],
      ),
      snapshotUnit: serializer.fromJson<String?>(json['snapshotUnit']),
      snapshotItemIconKey: serializer.fromJson<String?>(
        json['snapshotItemIconKey'],
      ),
      snapshotItemColorToken: serializer.fromJson<String?>(
        json['snapshotItemColorToken'],
      ),
      completedValue: serializer.fromJson<double?>(json['completedValue']),
      targetValueSnapshot: serializer.fromJson<double?>(
        json['targetValueSnapshot'],
      ),
      unitSnapshot: serializer.fromJson<String?>(json['unitSnapshot']),
      trackerTypeSnapshot: serializer.fromJson<String?>(
        json['trackerTypeSnapshot'],
      ),
      itemTitleSnapshot: serializer.fromJson<String?>(
        json['itemTitleSnapshot'],
      ),
      categoryNameSnapshot: serializer.fromJson<String?>(
        json['categoryNameSnapshot'],
      ),
      iconKeySnapshot: serializer.fromJson<String?>(json['iconKeySnapshot']),
      colorTokenSnapshot: serializer.fromJson<String?>(
        json['colorTokenSnapshot'],
      ),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      isCompleted: serializer.fromJson<bool>(json['isCompleted']),
      note: serializer.fromJson<String?>(json['note']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'trackerItemId': serializer.toJson<String>(trackerItemId),
      'logDate': serializer.toJson<DateTime>(logDate),
      'snapshotItemTitle': serializer.toJson<String?>(snapshotItemTitle),
      'snapshotItemDescription': serializer.toJson<String?>(
        snapshotItemDescription,
      ),
      'snapshotItemCategoryId': serializer.toJson<String?>(
        snapshotItemCategoryId,
      ),
      'snapshotItemCategoryName': serializer.toJson<String?>(
        snapshotItemCategoryName,
      ),
      'snapshotCategoryIconKey': serializer.toJson<String?>(
        snapshotCategoryIconKey,
      ),
      'snapshotCategoryColorToken': serializer.toJson<String?>(
        snapshotCategoryColorToken,
      ),
      'snapshotTrackerType': serializer.toJson<String?>(snapshotTrackerType),
      'snapshotTargetValue': serializer.toJson<double?>(snapshotTargetValue),
      'snapshotUnit': serializer.toJson<String?>(snapshotUnit),
      'snapshotItemIconKey': serializer.toJson<String?>(snapshotItemIconKey),
      'snapshotItemColorToken': serializer.toJson<String?>(
        snapshotItemColorToken,
      ),
      'completedValue': serializer.toJson<double?>(completedValue),
      'targetValueSnapshot': serializer.toJson<double?>(targetValueSnapshot),
      'unitSnapshot': serializer.toJson<String?>(unitSnapshot),
      'trackerTypeSnapshot': serializer.toJson<String?>(trackerTypeSnapshot),
      'itemTitleSnapshot': serializer.toJson<String?>(itemTitleSnapshot),
      'categoryNameSnapshot': serializer.toJson<String?>(categoryNameSnapshot),
      'iconKeySnapshot': serializer.toJson<String?>(iconKeySnapshot),
      'colorTokenSnapshot': serializer.toJson<String?>(colorTokenSnapshot),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'isCompleted': serializer.toJson<bool>(isCompleted),
      'note': serializer.toJson<String?>(note),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  DailyAmalLog copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? trackerItemId,
    DateTime? logDate,
    Value<String?> snapshotItemTitle = const Value.absent(),
    Value<String?> snapshotItemDescription = const Value.absent(),
    Value<String?> snapshotItemCategoryId = const Value.absent(),
    Value<String?> snapshotItemCategoryName = const Value.absent(),
    Value<String?> snapshotCategoryIconKey = const Value.absent(),
    Value<String?> snapshotCategoryColorToken = const Value.absent(),
    Value<String?> snapshotTrackerType = const Value.absent(),
    Value<double?> snapshotTargetValue = const Value.absent(),
    Value<String?> snapshotUnit = const Value.absent(),
    Value<String?> snapshotItemIconKey = const Value.absent(),
    Value<String?> snapshotItemColorToken = const Value.absent(),
    Value<double?> completedValue = const Value.absent(),
    Value<double?> targetValueSnapshot = const Value.absent(),
    Value<String?> unitSnapshot = const Value.absent(),
    Value<String?> trackerTypeSnapshot = const Value.absent(),
    Value<String?> itemTitleSnapshot = const Value.absent(),
    Value<String?> categoryNameSnapshot = const Value.absent(),
    Value<String?> iconKeySnapshot = const Value.absent(),
    Value<String?> colorTokenSnapshot = const Value.absent(),
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    bool? isCompleted,
    Value<String?> note = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => DailyAmalLog(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    trackerItemId: trackerItemId ?? this.trackerItemId,
    logDate: logDate ?? this.logDate,
    snapshotItemTitle: snapshotItemTitle.present
        ? snapshotItemTitle.value
        : this.snapshotItemTitle,
    snapshotItemDescription: snapshotItemDescription.present
        ? snapshotItemDescription.value
        : this.snapshotItemDescription,
    snapshotItemCategoryId: snapshotItemCategoryId.present
        ? snapshotItemCategoryId.value
        : this.snapshotItemCategoryId,
    snapshotItemCategoryName: snapshotItemCategoryName.present
        ? snapshotItemCategoryName.value
        : this.snapshotItemCategoryName,
    snapshotCategoryIconKey: snapshotCategoryIconKey.present
        ? snapshotCategoryIconKey.value
        : this.snapshotCategoryIconKey,
    snapshotCategoryColorToken: snapshotCategoryColorToken.present
        ? snapshotCategoryColorToken.value
        : this.snapshotCategoryColorToken,
    snapshotTrackerType: snapshotTrackerType.present
        ? snapshotTrackerType.value
        : this.snapshotTrackerType,
    snapshotTargetValue: snapshotTargetValue.present
        ? snapshotTargetValue.value
        : this.snapshotTargetValue,
    snapshotUnit: snapshotUnit.present ? snapshotUnit.value : this.snapshotUnit,
    snapshotItemIconKey: snapshotItemIconKey.present
        ? snapshotItemIconKey.value
        : this.snapshotItemIconKey,
    snapshotItemColorToken: snapshotItemColorToken.present
        ? snapshotItemColorToken.value
        : this.snapshotItemColorToken,
    completedValue: completedValue.present
        ? completedValue.value
        : this.completedValue,
    targetValueSnapshot: targetValueSnapshot.present
        ? targetValueSnapshot.value
        : this.targetValueSnapshot,
    unitSnapshot: unitSnapshot.present ? unitSnapshot.value : this.unitSnapshot,
    trackerTypeSnapshot: trackerTypeSnapshot.present
        ? trackerTypeSnapshot.value
        : this.trackerTypeSnapshot,
    itemTitleSnapshot: itemTitleSnapshot.present
        ? itemTitleSnapshot.value
        : this.itemTitleSnapshot,
    categoryNameSnapshot: categoryNameSnapshot.present
        ? categoryNameSnapshot.value
        : this.categoryNameSnapshot,
    iconKeySnapshot: iconKeySnapshot.present
        ? iconKeySnapshot.value
        : this.iconKeySnapshot,
    colorTokenSnapshot: colorTokenSnapshot.present
        ? colorTokenSnapshot.value
        : this.colorTokenSnapshot,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    isCompleted: isCompleted ?? this.isCompleted,
    note: note.present ? note.value : this.note,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  DailyAmalLog copyWithCompanion(DailyAmalLogsCompanion data) {
    return DailyAmalLog(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      trackerItemId: data.trackerItemId.present
          ? data.trackerItemId.value
          : this.trackerItemId,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      snapshotItemTitle: data.snapshotItemTitle.present
          ? data.snapshotItemTitle.value
          : this.snapshotItemTitle,
      snapshotItemDescription: data.snapshotItemDescription.present
          ? data.snapshotItemDescription.value
          : this.snapshotItemDescription,
      snapshotItemCategoryId: data.snapshotItemCategoryId.present
          ? data.snapshotItemCategoryId.value
          : this.snapshotItemCategoryId,
      snapshotItemCategoryName: data.snapshotItemCategoryName.present
          ? data.snapshotItemCategoryName.value
          : this.snapshotItemCategoryName,
      snapshotCategoryIconKey: data.snapshotCategoryIconKey.present
          ? data.snapshotCategoryIconKey.value
          : this.snapshotCategoryIconKey,
      snapshotCategoryColorToken: data.snapshotCategoryColorToken.present
          ? data.snapshotCategoryColorToken.value
          : this.snapshotCategoryColorToken,
      snapshotTrackerType: data.snapshotTrackerType.present
          ? data.snapshotTrackerType.value
          : this.snapshotTrackerType,
      snapshotTargetValue: data.snapshotTargetValue.present
          ? data.snapshotTargetValue.value
          : this.snapshotTargetValue,
      snapshotUnit: data.snapshotUnit.present
          ? data.snapshotUnit.value
          : this.snapshotUnit,
      snapshotItemIconKey: data.snapshotItemIconKey.present
          ? data.snapshotItemIconKey.value
          : this.snapshotItemIconKey,
      snapshotItemColorToken: data.snapshotItemColorToken.present
          ? data.snapshotItemColorToken.value
          : this.snapshotItemColorToken,
      completedValue: data.completedValue.present
          ? data.completedValue.value
          : this.completedValue,
      targetValueSnapshot: data.targetValueSnapshot.present
          ? data.targetValueSnapshot.value
          : this.targetValueSnapshot,
      unitSnapshot: data.unitSnapshot.present
          ? data.unitSnapshot.value
          : this.unitSnapshot,
      trackerTypeSnapshot: data.trackerTypeSnapshot.present
          ? data.trackerTypeSnapshot.value
          : this.trackerTypeSnapshot,
      itemTitleSnapshot: data.itemTitleSnapshot.present
          ? data.itemTitleSnapshot.value
          : this.itemTitleSnapshot,
      categoryNameSnapshot: data.categoryNameSnapshot.present
          ? data.categoryNameSnapshot.value
          : this.categoryNameSnapshot,
      iconKeySnapshot: data.iconKeySnapshot.present
          ? data.iconKeySnapshot.value
          : this.iconKeySnapshot,
      colorTokenSnapshot: data.colorTokenSnapshot.present
          ? data.colorTokenSnapshot.value
          : this.colorTokenSnapshot,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      isCompleted: data.isCompleted.present
          ? data.isCompleted.value
          : this.isCompleted,
      note: data.note.present ? data.note.value : this.note,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyAmalLog(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('completedValue: $completedValue, ')
          ..write('targetValueSnapshot: $targetValueSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    completedValue,
    targetValueSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    loggedAt,
    completedAt,
    isCompleted,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyAmalLog &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.trackerItemId == this.trackerItemId &&
          other.logDate == this.logDate &&
          other.snapshotItemTitle == this.snapshotItemTitle &&
          other.snapshotItemDescription == this.snapshotItemDescription &&
          other.snapshotItemCategoryId == this.snapshotItemCategoryId &&
          other.snapshotItemCategoryName == this.snapshotItemCategoryName &&
          other.snapshotCategoryIconKey == this.snapshotCategoryIconKey &&
          other.snapshotCategoryColorToken == this.snapshotCategoryColorToken &&
          other.snapshotTrackerType == this.snapshotTrackerType &&
          other.snapshotTargetValue == this.snapshotTargetValue &&
          other.snapshotUnit == this.snapshotUnit &&
          other.snapshotItemIconKey == this.snapshotItemIconKey &&
          other.snapshotItemColorToken == this.snapshotItemColorToken &&
          other.completedValue == this.completedValue &&
          other.targetValueSnapshot == this.targetValueSnapshot &&
          other.unitSnapshot == this.unitSnapshot &&
          other.trackerTypeSnapshot == this.trackerTypeSnapshot &&
          other.itemTitleSnapshot == this.itemTitleSnapshot &&
          other.categoryNameSnapshot == this.categoryNameSnapshot &&
          other.iconKeySnapshot == this.iconKeySnapshot &&
          other.colorTokenSnapshot == this.colorTokenSnapshot &&
          other.loggedAt == this.loggedAt &&
          other.completedAt == this.completedAt &&
          other.isCompleted == this.isCompleted &&
          other.note == this.note &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class DailyAmalLogsCompanion extends UpdateCompanion<DailyAmalLog> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> trackerItemId;
  final Value<DateTime> logDate;
  final Value<String?> snapshotItemTitle;
  final Value<String?> snapshotItemDescription;
  final Value<String?> snapshotItemCategoryId;
  final Value<String?> snapshotItemCategoryName;
  final Value<String?> snapshotCategoryIconKey;
  final Value<String?> snapshotCategoryColorToken;
  final Value<String?> snapshotTrackerType;
  final Value<double?> snapshotTargetValue;
  final Value<String?> snapshotUnit;
  final Value<String?> snapshotItemIconKey;
  final Value<String?> snapshotItemColorToken;
  final Value<double?> completedValue;
  final Value<double?> targetValueSnapshot;
  final Value<String?> unitSnapshot;
  final Value<String?> trackerTypeSnapshot;
  final Value<String?> itemTitleSnapshot;
  final Value<String?> categoryNameSnapshot;
  final Value<String?> iconKeySnapshot;
  final Value<String?> colorTokenSnapshot;
  final Value<DateTime?> loggedAt;
  final Value<DateTime?> completedAt;
  final Value<bool> isCompleted;
  final Value<String?> note;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const DailyAmalLogsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.trackerItemId = const Value.absent(),
    this.logDate = const Value.absent(),
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.completedValue = const Value.absent(),
    this.targetValueSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyAmalLogsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String trackerItemId,
    required DateTime logDate,
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.completedValue = const Value.absent(),
    this.targetValueSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerItemId = Value(trackerItemId),
       logDate = Value(logDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DailyAmalLog> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? trackerItemId,
    Expression<DateTime>? logDate,
    Expression<String>? snapshotItemTitle,
    Expression<String>? snapshotItemDescription,
    Expression<String>? snapshotItemCategoryId,
    Expression<String>? snapshotItemCategoryName,
    Expression<String>? snapshotCategoryIconKey,
    Expression<String>? snapshotCategoryColorToken,
    Expression<String>? snapshotTrackerType,
    Expression<double>? snapshotTargetValue,
    Expression<String>? snapshotUnit,
    Expression<String>? snapshotItemIconKey,
    Expression<String>? snapshotItemColorToken,
    Expression<double>? completedValue,
    Expression<double>? targetValueSnapshot,
    Expression<String>? unitSnapshot,
    Expression<String>? trackerTypeSnapshot,
    Expression<String>? itemTitleSnapshot,
    Expression<String>? categoryNameSnapshot,
    Expression<String>? iconKeySnapshot,
    Expression<String>? colorTokenSnapshot,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? completedAt,
    Expression<bool>? isCompleted,
    Expression<String>? note,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (trackerItemId != null) 'tracker_item_id': trackerItemId,
      if (logDate != null) 'log_date': logDate,
      if (snapshotItemTitle != null) 'snapshot_item_title': snapshotItemTitle,
      if (snapshotItemDescription != null)
        'snapshot_item_description': snapshotItemDescription,
      if (snapshotItemCategoryId != null)
        'snapshot_item_category_id': snapshotItemCategoryId,
      if (snapshotItemCategoryName != null)
        'snapshot_item_category_name': snapshotItemCategoryName,
      if (snapshotCategoryIconKey != null)
        'snapshot_category_icon_key': snapshotCategoryIconKey,
      if (snapshotCategoryColorToken != null)
        'snapshot_category_color_token': snapshotCategoryColorToken,
      if (snapshotTrackerType != null)
        'snapshot_tracker_type': snapshotTrackerType,
      if (snapshotTargetValue != null)
        'snapshot_target_value': snapshotTargetValue,
      if (snapshotUnit != null) 'snapshot_unit': snapshotUnit,
      if (snapshotItemIconKey != null)
        'snapshot_item_icon_key': snapshotItemIconKey,
      if (snapshotItemColorToken != null)
        'snapshot_item_color_token': snapshotItemColorToken,
      if (completedValue != null) 'completed_value': completedValue,
      if (targetValueSnapshot != null)
        'target_value_snapshot': targetValueSnapshot,
      if (unitSnapshot != null) 'unit_snapshot': unitSnapshot,
      if (trackerTypeSnapshot != null)
        'tracker_type_snapshot': trackerTypeSnapshot,
      if (itemTitleSnapshot != null) 'item_title_snapshot': itemTitleSnapshot,
      if (categoryNameSnapshot != null)
        'category_name_snapshot': categoryNameSnapshot,
      if (iconKeySnapshot != null) 'icon_key_snapshot': iconKeySnapshot,
      if (colorTokenSnapshot != null)
        'color_token_snapshot': colorTokenSnapshot,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (isCompleted != null) 'is_completed': isCompleted,
      if (note != null) 'note': note,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyAmalLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? trackerItemId,
    Value<DateTime>? logDate,
    Value<String?>? snapshotItemTitle,
    Value<String?>? snapshotItemDescription,
    Value<String?>? snapshotItemCategoryId,
    Value<String?>? snapshotItemCategoryName,
    Value<String?>? snapshotCategoryIconKey,
    Value<String?>? snapshotCategoryColorToken,
    Value<String?>? snapshotTrackerType,
    Value<double?>? snapshotTargetValue,
    Value<String?>? snapshotUnit,
    Value<String?>? snapshotItemIconKey,
    Value<String?>? snapshotItemColorToken,
    Value<double?>? completedValue,
    Value<double?>? targetValueSnapshot,
    Value<String?>? unitSnapshot,
    Value<String?>? trackerTypeSnapshot,
    Value<String?>? itemTitleSnapshot,
    Value<String?>? categoryNameSnapshot,
    Value<String?>? iconKeySnapshot,
    Value<String?>? colorTokenSnapshot,
    Value<DateTime?>? loggedAt,
    Value<DateTime?>? completedAt,
    Value<bool>? isCompleted,
    Value<String?>? note,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return DailyAmalLogsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      trackerItemId: trackerItemId ?? this.trackerItemId,
      logDate: logDate ?? this.logDate,
      snapshotItemTitle: snapshotItemTitle ?? this.snapshotItemTitle,
      snapshotItemDescription:
          snapshotItemDescription ?? this.snapshotItemDescription,
      snapshotItemCategoryId:
          snapshotItemCategoryId ?? this.snapshotItemCategoryId,
      snapshotItemCategoryName:
          snapshotItemCategoryName ?? this.snapshotItemCategoryName,
      snapshotCategoryIconKey:
          snapshotCategoryIconKey ?? this.snapshotCategoryIconKey,
      snapshotCategoryColorToken:
          snapshotCategoryColorToken ?? this.snapshotCategoryColorToken,
      snapshotTrackerType: snapshotTrackerType ?? this.snapshotTrackerType,
      snapshotTargetValue: snapshotTargetValue ?? this.snapshotTargetValue,
      snapshotUnit: snapshotUnit ?? this.snapshotUnit,
      snapshotItemIconKey: snapshotItemIconKey ?? this.snapshotItemIconKey,
      snapshotItemColorToken:
          snapshotItemColorToken ?? this.snapshotItemColorToken,
      completedValue: completedValue ?? this.completedValue,
      targetValueSnapshot: targetValueSnapshot ?? this.targetValueSnapshot,
      unitSnapshot: unitSnapshot ?? this.unitSnapshot,
      trackerTypeSnapshot: trackerTypeSnapshot ?? this.trackerTypeSnapshot,
      itemTitleSnapshot: itemTitleSnapshot ?? this.itemTitleSnapshot,
      categoryNameSnapshot: categoryNameSnapshot ?? this.categoryNameSnapshot,
      iconKeySnapshot: iconKeySnapshot ?? this.iconKeySnapshot,
      colorTokenSnapshot: colorTokenSnapshot ?? this.colorTokenSnapshot,
      loggedAt: loggedAt ?? this.loggedAt,
      completedAt: completedAt ?? this.completedAt,
      isCompleted: isCompleted ?? this.isCompleted,
      note: note ?? this.note,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (trackerItemId.present) {
      map['tracker_item_id'] = Variable<String>(trackerItemId.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (snapshotItemTitle.present) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle.value);
    }
    if (snapshotItemDescription.present) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription.value,
      );
    }
    if (snapshotItemCategoryId.present) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId.value,
      );
    }
    if (snapshotItemCategoryName.present) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName.value,
      );
    }
    if (snapshotCategoryIconKey.present) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey.value,
      );
    }
    if (snapshotCategoryColorToken.present) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken.value,
      );
    }
    if (snapshotTrackerType.present) {
      map['snapshot_tracker_type'] = Variable<String>(
        snapshotTrackerType.value,
      );
    }
    if (snapshotTargetValue.present) {
      map['snapshot_target_value'] = Variable<double>(
        snapshotTargetValue.value,
      );
    }
    if (snapshotUnit.present) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit.value);
    }
    if (snapshotItemIconKey.present) {
      map['snapshot_item_icon_key'] = Variable<String>(
        snapshotItemIconKey.value,
      );
    }
    if (snapshotItemColorToken.present) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken.value,
      );
    }
    if (completedValue.present) {
      map['completed_value'] = Variable<double>(completedValue.value);
    }
    if (targetValueSnapshot.present) {
      map['target_value_snapshot'] = Variable<double>(
        targetValueSnapshot.value,
      );
    }
    if (unitSnapshot.present) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot.value);
    }
    if (trackerTypeSnapshot.present) {
      map['tracker_type_snapshot'] = Variable<String>(
        trackerTypeSnapshot.value,
      );
    }
    if (itemTitleSnapshot.present) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot.value);
    }
    if (categoryNameSnapshot.present) {
      map['category_name_snapshot'] = Variable<String>(
        categoryNameSnapshot.value,
      );
    }
    if (iconKeySnapshot.present) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot.value);
    }
    if (colorTokenSnapshot.present) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (isCompleted.present) {
      map['is_completed'] = Variable<bool>(isCompleted.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyAmalLogsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('completedValue: $completedValue, ')
          ..write('targetValueSnapshot: $targetValueSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DhikrLogsTable extends DhikrLogs
    with TableInfo<$DhikrLogsTable, DhikrLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DhikrLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerItemIdMeta = const VerificationMeta(
    'trackerItemId',
  );
  @override
  late final GeneratedColumn<String> trackerItemId = GeneratedColumn<String>(
    'tracker_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracker_items (id)',
    ),
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotItemTitleMeta = const VerificationMeta(
    'snapshotItemTitle',
  );
  @override
  late final GeneratedColumn<String> snapshotItemTitle =
      GeneratedColumn<String>(
        'snapshot_item_title',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemDescriptionMeta =
      const VerificationMeta('snapshotItemDescription');
  @override
  late final GeneratedColumn<String> snapshotItemDescription =
      GeneratedColumn<String>(
        'snapshot_item_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryIdMeta =
      const VerificationMeta('snapshotItemCategoryId');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryId =
      GeneratedColumn<String>(
        'snapshot_item_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryNameMeta =
      const VerificationMeta('snapshotItemCategoryName');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryName =
      GeneratedColumn<String>(
        'snapshot_item_category_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryIconKeyMeta =
      const VerificationMeta('snapshotCategoryIconKey');
  @override
  late final GeneratedColumn<String> snapshotCategoryIconKey =
      GeneratedColumn<String>(
        'snapshot_category_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryColorTokenMeta =
      const VerificationMeta('snapshotCategoryColorToken');
  @override
  late final GeneratedColumn<String> snapshotCategoryColorToken =
      GeneratedColumn<String>(
        'snapshot_category_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTrackerTypeMeta =
      const VerificationMeta('snapshotTrackerType');
  @override
  late final GeneratedColumn<String> snapshotTrackerType =
      GeneratedColumn<String>(
        'snapshot_tracker_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTargetValueMeta =
      const VerificationMeta('snapshotTargetValue');
  @override
  late final GeneratedColumn<double> snapshotTargetValue =
      GeneratedColumn<double>(
        'snapshot_target_value',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotUnitMeta = const VerificationMeta(
    'snapshotUnit',
  );
  @override
  late final GeneratedColumn<String> snapshotUnit = GeneratedColumn<String>(
    'snapshot_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotItemIconKeyMeta =
      const VerificationMeta('snapshotItemIconKey');
  @override
  late final GeneratedColumn<String> snapshotItemIconKey =
      GeneratedColumn<String>(
        'snapshot_item_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemColorTokenMeta =
      const VerificationMeta('snapshotItemColorToken');
  @override
  late final GeneratedColumn<String> snapshotItemColorToken =
      GeneratedColumn<String>(
        'snapshot_item_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _itemTitleSnapshotMeta = const VerificationMeta(
    'itemTitleSnapshot',
  );
  @override
  late final GeneratedColumn<String> itemTitleSnapshot =
      GeneratedColumn<String>(
        'item_title_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _categoryNameSnapshotMeta =
      const VerificationMeta('categoryNameSnapshot');
  @override
  late final GeneratedColumn<String> categoryNameSnapshot =
      GeneratedColumn<String>(
        'category_name_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _iconKeySnapshotMeta = const VerificationMeta(
    'iconKeySnapshot',
  );
  @override
  late final GeneratedColumn<String> iconKeySnapshot = GeneratedColumn<String>(
    'icon_key_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenSnapshotMeta =
      const VerificationMeta('colorTokenSnapshot');
  @override
  late final GeneratedColumn<String> colorTokenSnapshot =
      GeneratedColumn<String>(
        'color_token_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _unitSnapshotMeta = const VerificationMeta(
    'unitSnapshot',
  );
  @override
  late final GeneratedColumn<String> unitSnapshot = GeneratedColumn<String>(
    'unit_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerTypeSnapshotMeta =
      const VerificationMeta('trackerTypeSnapshot');
  @override
  late final GeneratedColumn<String> trackerTypeSnapshot =
      GeneratedColumn<String>(
        'tracker_type_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetCountMeta = const VerificationMeta(
    'targetCount',
  );
  @override
  late final GeneratedColumn<int> targetCount = GeneratedColumn<int>(
    'target_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedCountMeta = const VerificationMeta(
    'completedCount',
  );
  @override
  late final GeneratedColumn<int> completedCount = GeneratedColumn<int>(
    'completed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sessionCountMeta = const VerificationMeta(
    'sessionCount',
  );
  @override
  late final GeneratedColumn<int> sessionCount = GeneratedColumn<int>(
    'session_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    targetCount,
    completedCount,
    sessionCount,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dhikr_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DhikrLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('tracker_item_id')) {
      context.handle(
        _trackerItemIdMeta,
        trackerItemId.isAcceptableOrUnknown(
          data['tracker_item_id']!,
          _trackerItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackerItemIdMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('snapshot_item_title')) {
      context.handle(
        _snapshotItemTitleMeta,
        snapshotItemTitle.isAcceptableOrUnknown(
          data['snapshot_item_title']!,
          _snapshotItemTitleMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_description')) {
      context.handle(
        _snapshotItemDescriptionMeta,
        snapshotItemDescription.isAcceptableOrUnknown(
          data['snapshot_item_description']!,
          _snapshotItemDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_id')) {
      context.handle(
        _snapshotItemCategoryIdMeta,
        snapshotItemCategoryId.isAcceptableOrUnknown(
          data['snapshot_item_category_id']!,
          _snapshotItemCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_name')) {
      context.handle(
        _snapshotItemCategoryNameMeta,
        snapshotItemCategoryName.isAcceptableOrUnknown(
          data['snapshot_item_category_name']!,
          _snapshotItemCategoryNameMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_icon_key')) {
      context.handle(
        _snapshotCategoryIconKeyMeta,
        snapshotCategoryIconKey.isAcceptableOrUnknown(
          data['snapshot_category_icon_key']!,
          _snapshotCategoryIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_color_token')) {
      context.handle(
        _snapshotCategoryColorTokenMeta,
        snapshotCategoryColorToken.isAcceptableOrUnknown(
          data['snapshot_category_color_token']!,
          _snapshotCategoryColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_tracker_type')) {
      context.handle(
        _snapshotTrackerTypeMeta,
        snapshotTrackerType.isAcceptableOrUnknown(
          data['snapshot_tracker_type']!,
          _snapshotTrackerTypeMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_target_value')) {
      context.handle(
        _snapshotTargetValueMeta,
        snapshotTargetValue.isAcceptableOrUnknown(
          data['snapshot_target_value']!,
          _snapshotTargetValueMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_unit')) {
      context.handle(
        _snapshotUnitMeta,
        snapshotUnit.isAcceptableOrUnknown(
          data['snapshot_unit']!,
          _snapshotUnitMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_icon_key')) {
      context.handle(
        _snapshotItemIconKeyMeta,
        snapshotItemIconKey.isAcceptableOrUnknown(
          data['snapshot_item_icon_key']!,
          _snapshotItemIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_color_token')) {
      context.handle(
        _snapshotItemColorTokenMeta,
        snapshotItemColorToken.isAcceptableOrUnknown(
          data['snapshot_item_color_token']!,
          _snapshotItemColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('item_title_snapshot')) {
      context.handle(
        _itemTitleSnapshotMeta,
        itemTitleSnapshot.isAcceptableOrUnknown(
          data['item_title_snapshot']!,
          _itemTitleSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('category_name_snapshot')) {
      context.handle(
        _categoryNameSnapshotMeta,
        categoryNameSnapshot.isAcceptableOrUnknown(
          data['category_name_snapshot']!,
          _categoryNameSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('icon_key_snapshot')) {
      context.handle(
        _iconKeySnapshotMeta,
        iconKeySnapshot.isAcceptableOrUnknown(
          data['icon_key_snapshot']!,
          _iconKeySnapshotMeta,
        ),
      );
    }
    if (data.containsKey('color_token_snapshot')) {
      context.handle(
        _colorTokenSnapshotMeta,
        colorTokenSnapshot.isAcceptableOrUnknown(
          data['color_token_snapshot']!,
          _colorTokenSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('unit_snapshot')) {
      context.handle(
        _unitSnapshotMeta,
        unitSnapshot.isAcceptableOrUnknown(
          data['unit_snapshot']!,
          _unitSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('tracker_type_snapshot')) {
      context.handle(
        _trackerTypeSnapshotMeta,
        trackerTypeSnapshot.isAcceptableOrUnknown(
          data['tracker_type_snapshot']!,
          _trackerTypeSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('target_count')) {
      context.handle(
        _targetCountMeta,
        targetCount.isAcceptableOrUnknown(
          data['target_count']!,
          _targetCountMeta,
        ),
      );
    }
    if (data.containsKey('completed_count')) {
      context.handle(
        _completedCountMeta,
        completedCount.isAcceptableOrUnknown(
          data['completed_count']!,
          _completedCountMeta,
        ),
      );
    }
    if (data.containsKey('session_count')) {
      context.handle(
        _sessionCountMeta,
        sessionCount.isAcceptableOrUnknown(
          data['session_count']!,
          _sessionCountMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DhikrLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DhikrLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      trackerItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_item_id'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      snapshotItemTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_title'],
      ),
      snapshotItemDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_description'],
      ),
      snapshotItemCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_id'],
      ),
      snapshotItemCategoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_name'],
      ),
      snapshotCategoryIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_icon_key'],
      ),
      snapshotCategoryColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_color_token'],
      ),
      snapshotTrackerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_tracker_type'],
      ),
      snapshotTargetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}snapshot_target_value'],
      ),
      snapshotUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_unit'],
      ),
      snapshotItemIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_icon_key'],
      ),
      snapshotItemColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_color_token'],
      ),
      itemTitleSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_title_snapshot'],
      ),
      categoryNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name_snapshot'],
      ),
      iconKeySnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key_snapshot'],
      ),
      colorTokenSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token_snapshot'],
      ),
      unitSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_snapshot'],
      ),
      trackerTypeSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_type_snapshot'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      targetCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_count'],
      ),
      completedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_count'],
      )!,
      sessionCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_count'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $DhikrLogsTable createAlias(String alias) {
    return $DhikrLogsTable(attachedDatabase, alias);
  }
}

class DhikrLog extends DataClass implements Insertable<DhikrLog> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String trackerItemId;
  final DateTime logDate;
  final String? snapshotItemTitle;
  final String? snapshotItemDescription;
  final String? snapshotItemCategoryId;
  final String? snapshotItemCategoryName;
  final String? snapshotCategoryIconKey;
  final String? snapshotCategoryColorToken;
  final String? snapshotTrackerType;
  final double? snapshotTargetValue;
  final String? snapshotUnit;
  final String? snapshotItemIconKey;
  final String? snapshotItemColorToken;
  final String? itemTitleSnapshot;
  final String? categoryNameSnapshot;
  final String? iconKeySnapshot;
  final String? colorTokenSnapshot;
  final String? unitSnapshot;
  final String? trackerTypeSnapshot;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final int? targetCount;
  final int completedCount;
  final int sessionCount;
  final String? note;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const DhikrLog({
    required this.id,
    this.remoteId,
    this.userId,
    required this.trackerItemId,
    required this.logDate,
    this.snapshotItemTitle,
    this.snapshotItemDescription,
    this.snapshotItemCategoryId,
    this.snapshotItemCategoryName,
    this.snapshotCategoryIconKey,
    this.snapshotCategoryColorToken,
    this.snapshotTrackerType,
    this.snapshotTargetValue,
    this.snapshotUnit,
    this.snapshotItemIconKey,
    this.snapshotItemColorToken,
    this.itemTitleSnapshot,
    this.categoryNameSnapshot,
    this.iconKeySnapshot,
    this.colorTokenSnapshot,
    this.unitSnapshot,
    this.trackerTypeSnapshot,
    this.loggedAt,
    this.completedAt,
    this.targetCount,
    required this.completedCount,
    required this.sessionCount,
    this.note,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['tracker_item_id'] = Variable<String>(trackerItemId);
    map['log_date'] = Variable<DateTime>(logDate);
    if (!nullToAbsent || snapshotItemTitle != null) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle);
    }
    if (!nullToAbsent || snapshotItemDescription != null) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryId != null) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryName != null) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName,
      );
    }
    if (!nullToAbsent || snapshotCategoryIconKey != null) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey,
      );
    }
    if (!nullToAbsent || snapshotCategoryColorToken != null) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken,
      );
    }
    if (!nullToAbsent || snapshotTrackerType != null) {
      map['snapshot_tracker_type'] = Variable<String>(snapshotTrackerType);
    }
    if (!nullToAbsent || snapshotTargetValue != null) {
      map['snapshot_target_value'] = Variable<double>(snapshotTargetValue);
    }
    if (!nullToAbsent || snapshotUnit != null) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit);
    }
    if (!nullToAbsent || snapshotItemIconKey != null) {
      map['snapshot_item_icon_key'] = Variable<String>(snapshotItemIconKey);
    }
    if (!nullToAbsent || snapshotItemColorToken != null) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken,
      );
    }
    if (!nullToAbsent || itemTitleSnapshot != null) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot);
    }
    if (!nullToAbsent || categoryNameSnapshot != null) {
      map['category_name_snapshot'] = Variable<String>(categoryNameSnapshot);
    }
    if (!nullToAbsent || iconKeySnapshot != null) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot);
    }
    if (!nullToAbsent || colorTokenSnapshot != null) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot);
    }
    if (!nullToAbsent || unitSnapshot != null) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot);
    }
    if (!nullToAbsent || trackerTypeSnapshot != null) {
      map['tracker_type_snapshot'] = Variable<String>(trackerTypeSnapshot);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || targetCount != null) {
      map['target_count'] = Variable<int>(targetCount);
    }
    map['completed_count'] = Variable<int>(completedCount);
    map['session_count'] = Variable<int>(sessionCount);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  DhikrLogsCompanion toCompanion(bool nullToAbsent) {
    return DhikrLogsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      trackerItemId: Value(trackerItemId),
      logDate: Value(logDate),
      snapshotItemTitle: snapshotItemTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemTitle),
      snapshotItemDescription: snapshotItemDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemDescription),
      snapshotItemCategoryId: snapshotItemCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryId),
      snapshotItemCategoryName: snapshotItemCategoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryName),
      snapshotCategoryIconKey: snapshotCategoryIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryIconKey),
      snapshotCategoryColorToken:
          snapshotCategoryColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryColorToken),
      snapshotTrackerType: snapshotTrackerType == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTrackerType),
      snapshotTargetValue: snapshotTargetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTargetValue),
      snapshotUnit: snapshotUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotUnit),
      snapshotItemIconKey: snapshotItemIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemIconKey),
      snapshotItemColorToken: snapshotItemColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemColorToken),
      itemTitleSnapshot: itemTitleSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(itemTitleSnapshot),
      categoryNameSnapshot: categoryNameSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryNameSnapshot),
      iconKeySnapshot: iconKeySnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(iconKeySnapshot),
      colorTokenSnapshot: colorTokenSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(colorTokenSnapshot),
      unitSnapshot: unitSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(unitSnapshot),
      trackerTypeSnapshot: trackerTypeSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(trackerTypeSnapshot),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      targetCount: targetCount == null && nullToAbsent
          ? const Value.absent()
          : Value(targetCount),
      completedCount: Value(completedCount),
      sessionCount: Value(sessionCount),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory DhikrLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DhikrLog(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      trackerItemId: serializer.fromJson<String>(json['trackerItemId']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      snapshotItemTitle: serializer.fromJson<String?>(
        json['snapshotItemTitle'],
      ),
      snapshotItemDescription: serializer.fromJson<String?>(
        json['snapshotItemDescription'],
      ),
      snapshotItemCategoryId: serializer.fromJson<String?>(
        json['snapshotItemCategoryId'],
      ),
      snapshotItemCategoryName: serializer.fromJson<String?>(
        json['snapshotItemCategoryName'],
      ),
      snapshotCategoryIconKey: serializer.fromJson<String?>(
        json['snapshotCategoryIconKey'],
      ),
      snapshotCategoryColorToken: serializer.fromJson<String?>(
        json['snapshotCategoryColorToken'],
      ),
      snapshotTrackerType: serializer.fromJson<String?>(
        json['snapshotTrackerType'],
      ),
      snapshotTargetValue: serializer.fromJson<double?>(
        json['snapshotTargetValue'],
      ),
      snapshotUnit: serializer.fromJson<String?>(json['snapshotUnit']),
      snapshotItemIconKey: serializer.fromJson<String?>(
        json['snapshotItemIconKey'],
      ),
      snapshotItemColorToken: serializer.fromJson<String?>(
        json['snapshotItemColorToken'],
      ),
      itemTitleSnapshot: serializer.fromJson<String?>(
        json['itemTitleSnapshot'],
      ),
      categoryNameSnapshot: serializer.fromJson<String?>(
        json['categoryNameSnapshot'],
      ),
      iconKeySnapshot: serializer.fromJson<String?>(json['iconKeySnapshot']),
      colorTokenSnapshot: serializer.fromJson<String?>(
        json['colorTokenSnapshot'],
      ),
      unitSnapshot: serializer.fromJson<String?>(json['unitSnapshot']),
      trackerTypeSnapshot: serializer.fromJson<String?>(
        json['trackerTypeSnapshot'],
      ),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      targetCount: serializer.fromJson<int?>(json['targetCount']),
      completedCount: serializer.fromJson<int>(json['completedCount']),
      sessionCount: serializer.fromJson<int>(json['sessionCount']),
      note: serializer.fromJson<String?>(json['note']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'trackerItemId': serializer.toJson<String>(trackerItemId),
      'logDate': serializer.toJson<DateTime>(logDate),
      'snapshotItemTitle': serializer.toJson<String?>(snapshotItemTitle),
      'snapshotItemDescription': serializer.toJson<String?>(
        snapshotItemDescription,
      ),
      'snapshotItemCategoryId': serializer.toJson<String?>(
        snapshotItemCategoryId,
      ),
      'snapshotItemCategoryName': serializer.toJson<String?>(
        snapshotItemCategoryName,
      ),
      'snapshotCategoryIconKey': serializer.toJson<String?>(
        snapshotCategoryIconKey,
      ),
      'snapshotCategoryColorToken': serializer.toJson<String?>(
        snapshotCategoryColorToken,
      ),
      'snapshotTrackerType': serializer.toJson<String?>(snapshotTrackerType),
      'snapshotTargetValue': serializer.toJson<double?>(snapshotTargetValue),
      'snapshotUnit': serializer.toJson<String?>(snapshotUnit),
      'snapshotItemIconKey': serializer.toJson<String?>(snapshotItemIconKey),
      'snapshotItemColorToken': serializer.toJson<String?>(
        snapshotItemColorToken,
      ),
      'itemTitleSnapshot': serializer.toJson<String?>(itemTitleSnapshot),
      'categoryNameSnapshot': serializer.toJson<String?>(categoryNameSnapshot),
      'iconKeySnapshot': serializer.toJson<String?>(iconKeySnapshot),
      'colorTokenSnapshot': serializer.toJson<String?>(colorTokenSnapshot),
      'unitSnapshot': serializer.toJson<String?>(unitSnapshot),
      'trackerTypeSnapshot': serializer.toJson<String?>(trackerTypeSnapshot),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'targetCount': serializer.toJson<int?>(targetCount),
      'completedCount': serializer.toJson<int>(completedCount),
      'sessionCount': serializer.toJson<int>(sessionCount),
      'note': serializer.toJson<String?>(note),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  DhikrLog copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? trackerItemId,
    DateTime? logDate,
    Value<String?> snapshotItemTitle = const Value.absent(),
    Value<String?> snapshotItemDescription = const Value.absent(),
    Value<String?> snapshotItemCategoryId = const Value.absent(),
    Value<String?> snapshotItemCategoryName = const Value.absent(),
    Value<String?> snapshotCategoryIconKey = const Value.absent(),
    Value<String?> snapshotCategoryColorToken = const Value.absent(),
    Value<String?> snapshotTrackerType = const Value.absent(),
    Value<double?> snapshotTargetValue = const Value.absent(),
    Value<String?> snapshotUnit = const Value.absent(),
    Value<String?> snapshotItemIconKey = const Value.absent(),
    Value<String?> snapshotItemColorToken = const Value.absent(),
    Value<String?> itemTitleSnapshot = const Value.absent(),
    Value<String?> categoryNameSnapshot = const Value.absent(),
    Value<String?> iconKeySnapshot = const Value.absent(),
    Value<String?> colorTokenSnapshot = const Value.absent(),
    Value<String?> unitSnapshot = const Value.absent(),
    Value<String?> trackerTypeSnapshot = const Value.absent(),
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    Value<int?> targetCount = const Value.absent(),
    int? completedCount,
    int? sessionCount,
    Value<String?> note = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => DhikrLog(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    trackerItemId: trackerItemId ?? this.trackerItemId,
    logDate: logDate ?? this.logDate,
    snapshotItemTitle: snapshotItemTitle.present
        ? snapshotItemTitle.value
        : this.snapshotItemTitle,
    snapshotItemDescription: snapshotItemDescription.present
        ? snapshotItemDescription.value
        : this.snapshotItemDescription,
    snapshotItemCategoryId: snapshotItemCategoryId.present
        ? snapshotItemCategoryId.value
        : this.snapshotItemCategoryId,
    snapshotItemCategoryName: snapshotItemCategoryName.present
        ? snapshotItemCategoryName.value
        : this.snapshotItemCategoryName,
    snapshotCategoryIconKey: snapshotCategoryIconKey.present
        ? snapshotCategoryIconKey.value
        : this.snapshotCategoryIconKey,
    snapshotCategoryColorToken: snapshotCategoryColorToken.present
        ? snapshotCategoryColorToken.value
        : this.snapshotCategoryColorToken,
    snapshotTrackerType: snapshotTrackerType.present
        ? snapshotTrackerType.value
        : this.snapshotTrackerType,
    snapshotTargetValue: snapshotTargetValue.present
        ? snapshotTargetValue.value
        : this.snapshotTargetValue,
    snapshotUnit: snapshotUnit.present ? snapshotUnit.value : this.snapshotUnit,
    snapshotItemIconKey: snapshotItemIconKey.present
        ? snapshotItemIconKey.value
        : this.snapshotItemIconKey,
    snapshotItemColorToken: snapshotItemColorToken.present
        ? snapshotItemColorToken.value
        : this.snapshotItemColorToken,
    itemTitleSnapshot: itemTitleSnapshot.present
        ? itemTitleSnapshot.value
        : this.itemTitleSnapshot,
    categoryNameSnapshot: categoryNameSnapshot.present
        ? categoryNameSnapshot.value
        : this.categoryNameSnapshot,
    iconKeySnapshot: iconKeySnapshot.present
        ? iconKeySnapshot.value
        : this.iconKeySnapshot,
    colorTokenSnapshot: colorTokenSnapshot.present
        ? colorTokenSnapshot.value
        : this.colorTokenSnapshot,
    unitSnapshot: unitSnapshot.present ? unitSnapshot.value : this.unitSnapshot,
    trackerTypeSnapshot: trackerTypeSnapshot.present
        ? trackerTypeSnapshot.value
        : this.trackerTypeSnapshot,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    targetCount: targetCount.present ? targetCount.value : this.targetCount,
    completedCount: completedCount ?? this.completedCount,
    sessionCount: sessionCount ?? this.sessionCount,
    note: note.present ? note.value : this.note,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  DhikrLog copyWithCompanion(DhikrLogsCompanion data) {
    return DhikrLog(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      trackerItemId: data.trackerItemId.present
          ? data.trackerItemId.value
          : this.trackerItemId,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      snapshotItemTitle: data.snapshotItemTitle.present
          ? data.snapshotItemTitle.value
          : this.snapshotItemTitle,
      snapshotItemDescription: data.snapshotItemDescription.present
          ? data.snapshotItemDescription.value
          : this.snapshotItemDescription,
      snapshotItemCategoryId: data.snapshotItemCategoryId.present
          ? data.snapshotItemCategoryId.value
          : this.snapshotItemCategoryId,
      snapshotItemCategoryName: data.snapshotItemCategoryName.present
          ? data.snapshotItemCategoryName.value
          : this.snapshotItemCategoryName,
      snapshotCategoryIconKey: data.snapshotCategoryIconKey.present
          ? data.snapshotCategoryIconKey.value
          : this.snapshotCategoryIconKey,
      snapshotCategoryColorToken: data.snapshotCategoryColorToken.present
          ? data.snapshotCategoryColorToken.value
          : this.snapshotCategoryColorToken,
      snapshotTrackerType: data.snapshotTrackerType.present
          ? data.snapshotTrackerType.value
          : this.snapshotTrackerType,
      snapshotTargetValue: data.snapshotTargetValue.present
          ? data.snapshotTargetValue.value
          : this.snapshotTargetValue,
      snapshotUnit: data.snapshotUnit.present
          ? data.snapshotUnit.value
          : this.snapshotUnit,
      snapshotItemIconKey: data.snapshotItemIconKey.present
          ? data.snapshotItemIconKey.value
          : this.snapshotItemIconKey,
      snapshotItemColorToken: data.snapshotItemColorToken.present
          ? data.snapshotItemColorToken.value
          : this.snapshotItemColorToken,
      itemTitleSnapshot: data.itemTitleSnapshot.present
          ? data.itemTitleSnapshot.value
          : this.itemTitleSnapshot,
      categoryNameSnapshot: data.categoryNameSnapshot.present
          ? data.categoryNameSnapshot.value
          : this.categoryNameSnapshot,
      iconKeySnapshot: data.iconKeySnapshot.present
          ? data.iconKeySnapshot.value
          : this.iconKeySnapshot,
      colorTokenSnapshot: data.colorTokenSnapshot.present
          ? data.colorTokenSnapshot.value
          : this.colorTokenSnapshot,
      unitSnapshot: data.unitSnapshot.present
          ? data.unitSnapshot.value
          : this.unitSnapshot,
      trackerTypeSnapshot: data.trackerTypeSnapshot.present
          ? data.trackerTypeSnapshot.value
          : this.trackerTypeSnapshot,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      targetCount: data.targetCount.present
          ? data.targetCount.value
          : this.targetCount,
      completedCount: data.completedCount.present
          ? data.completedCount.value
          : this.completedCount,
      sessionCount: data.sessionCount.present
          ? data.sessionCount.value
          : this.sessionCount,
      note: data.note.present ? data.note.value : this.note,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DhikrLog(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('targetCount: $targetCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('sessionCount: $sessionCount, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    targetCount,
    completedCount,
    sessionCount,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DhikrLog &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.trackerItemId == this.trackerItemId &&
          other.logDate == this.logDate &&
          other.snapshotItemTitle == this.snapshotItemTitle &&
          other.snapshotItemDescription == this.snapshotItemDescription &&
          other.snapshotItemCategoryId == this.snapshotItemCategoryId &&
          other.snapshotItemCategoryName == this.snapshotItemCategoryName &&
          other.snapshotCategoryIconKey == this.snapshotCategoryIconKey &&
          other.snapshotCategoryColorToken == this.snapshotCategoryColorToken &&
          other.snapshotTrackerType == this.snapshotTrackerType &&
          other.snapshotTargetValue == this.snapshotTargetValue &&
          other.snapshotUnit == this.snapshotUnit &&
          other.snapshotItemIconKey == this.snapshotItemIconKey &&
          other.snapshotItemColorToken == this.snapshotItemColorToken &&
          other.itemTitleSnapshot == this.itemTitleSnapshot &&
          other.categoryNameSnapshot == this.categoryNameSnapshot &&
          other.iconKeySnapshot == this.iconKeySnapshot &&
          other.colorTokenSnapshot == this.colorTokenSnapshot &&
          other.unitSnapshot == this.unitSnapshot &&
          other.trackerTypeSnapshot == this.trackerTypeSnapshot &&
          other.loggedAt == this.loggedAt &&
          other.completedAt == this.completedAt &&
          other.targetCount == this.targetCount &&
          other.completedCount == this.completedCount &&
          other.sessionCount == this.sessionCount &&
          other.note == this.note &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class DhikrLogsCompanion extends UpdateCompanion<DhikrLog> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> trackerItemId;
  final Value<DateTime> logDate;
  final Value<String?> snapshotItemTitle;
  final Value<String?> snapshotItemDescription;
  final Value<String?> snapshotItemCategoryId;
  final Value<String?> snapshotItemCategoryName;
  final Value<String?> snapshotCategoryIconKey;
  final Value<String?> snapshotCategoryColorToken;
  final Value<String?> snapshotTrackerType;
  final Value<double?> snapshotTargetValue;
  final Value<String?> snapshotUnit;
  final Value<String?> snapshotItemIconKey;
  final Value<String?> snapshotItemColorToken;
  final Value<String?> itemTitleSnapshot;
  final Value<String?> categoryNameSnapshot;
  final Value<String?> iconKeySnapshot;
  final Value<String?> colorTokenSnapshot;
  final Value<String?> unitSnapshot;
  final Value<String?> trackerTypeSnapshot;
  final Value<DateTime?> loggedAt;
  final Value<DateTime?> completedAt;
  final Value<int?> targetCount;
  final Value<int> completedCount;
  final Value<int> sessionCount;
  final Value<String?> note;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const DhikrLogsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.trackerItemId = const Value.absent(),
    this.logDate = const Value.absent(),
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.targetCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.sessionCount = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DhikrLogsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String trackerItemId,
    required DateTime logDate,
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.targetCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.sessionCount = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerItemId = Value(trackerItemId),
       logDate = Value(logDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DhikrLog> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? trackerItemId,
    Expression<DateTime>? logDate,
    Expression<String>? snapshotItemTitle,
    Expression<String>? snapshotItemDescription,
    Expression<String>? snapshotItemCategoryId,
    Expression<String>? snapshotItemCategoryName,
    Expression<String>? snapshotCategoryIconKey,
    Expression<String>? snapshotCategoryColorToken,
    Expression<String>? snapshotTrackerType,
    Expression<double>? snapshotTargetValue,
    Expression<String>? snapshotUnit,
    Expression<String>? snapshotItemIconKey,
    Expression<String>? snapshotItemColorToken,
    Expression<String>? itemTitleSnapshot,
    Expression<String>? categoryNameSnapshot,
    Expression<String>? iconKeySnapshot,
    Expression<String>? colorTokenSnapshot,
    Expression<String>? unitSnapshot,
    Expression<String>? trackerTypeSnapshot,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? completedAt,
    Expression<int>? targetCount,
    Expression<int>? completedCount,
    Expression<int>? sessionCount,
    Expression<String>? note,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (trackerItemId != null) 'tracker_item_id': trackerItemId,
      if (logDate != null) 'log_date': logDate,
      if (snapshotItemTitle != null) 'snapshot_item_title': snapshotItemTitle,
      if (snapshotItemDescription != null)
        'snapshot_item_description': snapshotItemDescription,
      if (snapshotItemCategoryId != null)
        'snapshot_item_category_id': snapshotItemCategoryId,
      if (snapshotItemCategoryName != null)
        'snapshot_item_category_name': snapshotItemCategoryName,
      if (snapshotCategoryIconKey != null)
        'snapshot_category_icon_key': snapshotCategoryIconKey,
      if (snapshotCategoryColorToken != null)
        'snapshot_category_color_token': snapshotCategoryColorToken,
      if (snapshotTrackerType != null)
        'snapshot_tracker_type': snapshotTrackerType,
      if (snapshotTargetValue != null)
        'snapshot_target_value': snapshotTargetValue,
      if (snapshotUnit != null) 'snapshot_unit': snapshotUnit,
      if (snapshotItemIconKey != null)
        'snapshot_item_icon_key': snapshotItemIconKey,
      if (snapshotItemColorToken != null)
        'snapshot_item_color_token': snapshotItemColorToken,
      if (itemTitleSnapshot != null) 'item_title_snapshot': itemTitleSnapshot,
      if (categoryNameSnapshot != null)
        'category_name_snapshot': categoryNameSnapshot,
      if (iconKeySnapshot != null) 'icon_key_snapshot': iconKeySnapshot,
      if (colorTokenSnapshot != null)
        'color_token_snapshot': colorTokenSnapshot,
      if (unitSnapshot != null) 'unit_snapshot': unitSnapshot,
      if (trackerTypeSnapshot != null)
        'tracker_type_snapshot': trackerTypeSnapshot,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (targetCount != null) 'target_count': targetCount,
      if (completedCount != null) 'completed_count': completedCount,
      if (sessionCount != null) 'session_count': sessionCount,
      if (note != null) 'note': note,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DhikrLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? trackerItemId,
    Value<DateTime>? logDate,
    Value<String?>? snapshotItemTitle,
    Value<String?>? snapshotItemDescription,
    Value<String?>? snapshotItemCategoryId,
    Value<String?>? snapshotItemCategoryName,
    Value<String?>? snapshotCategoryIconKey,
    Value<String?>? snapshotCategoryColorToken,
    Value<String?>? snapshotTrackerType,
    Value<double?>? snapshotTargetValue,
    Value<String?>? snapshotUnit,
    Value<String?>? snapshotItemIconKey,
    Value<String?>? snapshotItemColorToken,
    Value<String?>? itemTitleSnapshot,
    Value<String?>? categoryNameSnapshot,
    Value<String?>? iconKeySnapshot,
    Value<String?>? colorTokenSnapshot,
    Value<String?>? unitSnapshot,
    Value<String?>? trackerTypeSnapshot,
    Value<DateTime?>? loggedAt,
    Value<DateTime?>? completedAt,
    Value<int?>? targetCount,
    Value<int>? completedCount,
    Value<int>? sessionCount,
    Value<String?>? note,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return DhikrLogsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      trackerItemId: trackerItemId ?? this.trackerItemId,
      logDate: logDate ?? this.logDate,
      snapshotItemTitle: snapshotItemTitle ?? this.snapshotItemTitle,
      snapshotItemDescription:
          snapshotItemDescription ?? this.snapshotItemDescription,
      snapshotItemCategoryId:
          snapshotItemCategoryId ?? this.snapshotItemCategoryId,
      snapshotItemCategoryName:
          snapshotItemCategoryName ?? this.snapshotItemCategoryName,
      snapshotCategoryIconKey:
          snapshotCategoryIconKey ?? this.snapshotCategoryIconKey,
      snapshotCategoryColorToken:
          snapshotCategoryColorToken ?? this.snapshotCategoryColorToken,
      snapshotTrackerType: snapshotTrackerType ?? this.snapshotTrackerType,
      snapshotTargetValue: snapshotTargetValue ?? this.snapshotTargetValue,
      snapshotUnit: snapshotUnit ?? this.snapshotUnit,
      snapshotItemIconKey: snapshotItemIconKey ?? this.snapshotItemIconKey,
      snapshotItemColorToken:
          snapshotItemColorToken ?? this.snapshotItemColorToken,
      itemTitleSnapshot: itemTitleSnapshot ?? this.itemTitleSnapshot,
      categoryNameSnapshot: categoryNameSnapshot ?? this.categoryNameSnapshot,
      iconKeySnapshot: iconKeySnapshot ?? this.iconKeySnapshot,
      colorTokenSnapshot: colorTokenSnapshot ?? this.colorTokenSnapshot,
      unitSnapshot: unitSnapshot ?? this.unitSnapshot,
      trackerTypeSnapshot: trackerTypeSnapshot ?? this.trackerTypeSnapshot,
      loggedAt: loggedAt ?? this.loggedAt,
      completedAt: completedAt ?? this.completedAt,
      targetCount: targetCount ?? this.targetCount,
      completedCount: completedCount ?? this.completedCount,
      sessionCount: sessionCount ?? this.sessionCount,
      note: note ?? this.note,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (trackerItemId.present) {
      map['tracker_item_id'] = Variable<String>(trackerItemId.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (snapshotItemTitle.present) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle.value);
    }
    if (snapshotItemDescription.present) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription.value,
      );
    }
    if (snapshotItemCategoryId.present) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId.value,
      );
    }
    if (snapshotItemCategoryName.present) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName.value,
      );
    }
    if (snapshotCategoryIconKey.present) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey.value,
      );
    }
    if (snapshotCategoryColorToken.present) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken.value,
      );
    }
    if (snapshotTrackerType.present) {
      map['snapshot_tracker_type'] = Variable<String>(
        snapshotTrackerType.value,
      );
    }
    if (snapshotTargetValue.present) {
      map['snapshot_target_value'] = Variable<double>(
        snapshotTargetValue.value,
      );
    }
    if (snapshotUnit.present) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit.value);
    }
    if (snapshotItemIconKey.present) {
      map['snapshot_item_icon_key'] = Variable<String>(
        snapshotItemIconKey.value,
      );
    }
    if (snapshotItemColorToken.present) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken.value,
      );
    }
    if (itemTitleSnapshot.present) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot.value);
    }
    if (categoryNameSnapshot.present) {
      map['category_name_snapshot'] = Variable<String>(
        categoryNameSnapshot.value,
      );
    }
    if (iconKeySnapshot.present) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot.value);
    }
    if (colorTokenSnapshot.present) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot.value);
    }
    if (unitSnapshot.present) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot.value);
    }
    if (trackerTypeSnapshot.present) {
      map['tracker_type_snapshot'] = Variable<String>(
        trackerTypeSnapshot.value,
      );
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (targetCount.present) {
      map['target_count'] = Variable<int>(targetCount.value);
    }
    if (completedCount.present) {
      map['completed_count'] = Variable<int>(completedCount.value);
    }
    if (sessionCount.present) {
      map['session_count'] = Variable<int>(sessionCount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DhikrLogsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('targetCount: $targetCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('sessionCount: $sessionCount, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingLogsTable extends ReadingLogs
    with TableInfo<$ReadingLogsTable, ReadingLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerItemIdMeta = const VerificationMeta(
    'trackerItemId',
  );
  @override
  late final GeneratedColumn<String> trackerItemId = GeneratedColumn<String>(
    'tracker_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracker_items (id)',
    ),
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotItemTitleMeta = const VerificationMeta(
    'snapshotItemTitle',
  );
  @override
  late final GeneratedColumn<String> snapshotItemTitle =
      GeneratedColumn<String>(
        'snapshot_item_title',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemDescriptionMeta =
      const VerificationMeta('snapshotItemDescription');
  @override
  late final GeneratedColumn<String> snapshotItemDescription =
      GeneratedColumn<String>(
        'snapshot_item_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryIdMeta =
      const VerificationMeta('snapshotItemCategoryId');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryId =
      GeneratedColumn<String>(
        'snapshot_item_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryNameMeta =
      const VerificationMeta('snapshotItemCategoryName');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryName =
      GeneratedColumn<String>(
        'snapshot_item_category_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryIconKeyMeta =
      const VerificationMeta('snapshotCategoryIconKey');
  @override
  late final GeneratedColumn<String> snapshotCategoryIconKey =
      GeneratedColumn<String>(
        'snapshot_category_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryColorTokenMeta =
      const VerificationMeta('snapshotCategoryColorToken');
  @override
  late final GeneratedColumn<String> snapshotCategoryColorToken =
      GeneratedColumn<String>(
        'snapshot_category_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTrackerTypeMeta =
      const VerificationMeta('snapshotTrackerType');
  @override
  late final GeneratedColumn<String> snapshotTrackerType =
      GeneratedColumn<String>(
        'snapshot_tracker_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTargetValueMeta =
      const VerificationMeta('snapshotTargetValue');
  @override
  late final GeneratedColumn<double> snapshotTargetValue =
      GeneratedColumn<double>(
        'snapshot_target_value',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotUnitMeta = const VerificationMeta(
    'snapshotUnit',
  );
  @override
  late final GeneratedColumn<String> snapshotUnit = GeneratedColumn<String>(
    'snapshot_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotItemIconKeyMeta =
      const VerificationMeta('snapshotItemIconKey');
  @override
  late final GeneratedColumn<String> snapshotItemIconKey =
      GeneratedColumn<String>(
        'snapshot_item_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemColorTokenMeta =
      const VerificationMeta('snapshotItemColorToken');
  @override
  late final GeneratedColumn<String> snapshotItemColorToken =
      GeneratedColumn<String>(
        'snapshot_item_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _itemTitleSnapshotMeta = const VerificationMeta(
    'itemTitleSnapshot',
  );
  @override
  late final GeneratedColumn<String> itemTitleSnapshot =
      GeneratedColumn<String>(
        'item_title_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _categoryNameSnapshotMeta =
      const VerificationMeta('categoryNameSnapshot');
  @override
  late final GeneratedColumn<String> categoryNameSnapshot =
      GeneratedColumn<String>(
        'category_name_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _iconKeySnapshotMeta = const VerificationMeta(
    'iconKeySnapshot',
  );
  @override
  late final GeneratedColumn<String> iconKeySnapshot = GeneratedColumn<String>(
    'icon_key_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenSnapshotMeta =
      const VerificationMeta('colorTokenSnapshot');
  @override
  late final GeneratedColumn<String> colorTokenSnapshot =
      GeneratedColumn<String>(
        'color_token_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _targetValueSnapshotMeta =
      const VerificationMeta('targetValueSnapshot');
  @override
  late final GeneratedColumn<double> targetValueSnapshot =
      GeneratedColumn<double>(
        'target_value_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _unitSnapshotMeta = const VerificationMeta(
    'unitSnapshot',
  );
  @override
  late final GeneratedColumn<String> unitSnapshot = GeneratedColumn<String>(
    'unit_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerTypeSnapshotMeta =
      const VerificationMeta('trackerTypeSnapshot');
  @override
  late final GeneratedColumn<String> trackerTypeSnapshot =
      GeneratedColumn<String>(
        'tracker_type_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readingTypeMeta = const VerificationMeta(
    'readingType',
  );
  @override
  late final GeneratedColumn<String> readingType = GeneratedColumn<String>(
    'reading_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(ReadingType.custom.value),
  );
  static const VerificationMeta _targetValueMeta = const VerificationMeta(
    'targetValue',
  );
  @override
  late final GeneratedColumn<double> targetValue = GeneratedColumn<double>(
    'target_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedValueMeta = const VerificationMeta(
    'completedValue',
  );
  @override
  late final GeneratedColumn<double> completedValue = GeneratedColumn<double>(
    'completed_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(ReadingUnit.custom.value),
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'source_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startReferenceMeta = const VerificationMeta(
    'startReference',
  );
  @override
  late final GeneratedColumn<String> startReference = GeneratedColumn<String>(
    'start_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endReferenceMeta = const VerificationMeta(
    'endReference',
  );
  @override
  late final GeneratedColumn<String> endReference = GeneratedColumn<String>(
    'end_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMinutesMeta = const VerificationMeta(
    'durationMinutes',
  );
  @override
  late final GeneratedColumn<int> durationMinutes = GeneratedColumn<int>(
    'duration_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    targetValueSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    readingType,
    targetValue,
    completedValue,
    unit,
    sourceName,
    startReference,
    endReference,
    durationMinutes,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('tracker_item_id')) {
      context.handle(
        _trackerItemIdMeta,
        trackerItemId.isAcceptableOrUnknown(
          data['tracker_item_id']!,
          _trackerItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackerItemIdMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('snapshot_item_title')) {
      context.handle(
        _snapshotItemTitleMeta,
        snapshotItemTitle.isAcceptableOrUnknown(
          data['snapshot_item_title']!,
          _snapshotItemTitleMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_description')) {
      context.handle(
        _snapshotItemDescriptionMeta,
        snapshotItemDescription.isAcceptableOrUnknown(
          data['snapshot_item_description']!,
          _snapshotItemDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_id')) {
      context.handle(
        _snapshotItemCategoryIdMeta,
        snapshotItemCategoryId.isAcceptableOrUnknown(
          data['snapshot_item_category_id']!,
          _snapshotItemCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_name')) {
      context.handle(
        _snapshotItemCategoryNameMeta,
        snapshotItemCategoryName.isAcceptableOrUnknown(
          data['snapshot_item_category_name']!,
          _snapshotItemCategoryNameMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_icon_key')) {
      context.handle(
        _snapshotCategoryIconKeyMeta,
        snapshotCategoryIconKey.isAcceptableOrUnknown(
          data['snapshot_category_icon_key']!,
          _snapshotCategoryIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_color_token')) {
      context.handle(
        _snapshotCategoryColorTokenMeta,
        snapshotCategoryColorToken.isAcceptableOrUnknown(
          data['snapshot_category_color_token']!,
          _snapshotCategoryColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_tracker_type')) {
      context.handle(
        _snapshotTrackerTypeMeta,
        snapshotTrackerType.isAcceptableOrUnknown(
          data['snapshot_tracker_type']!,
          _snapshotTrackerTypeMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_target_value')) {
      context.handle(
        _snapshotTargetValueMeta,
        snapshotTargetValue.isAcceptableOrUnknown(
          data['snapshot_target_value']!,
          _snapshotTargetValueMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_unit')) {
      context.handle(
        _snapshotUnitMeta,
        snapshotUnit.isAcceptableOrUnknown(
          data['snapshot_unit']!,
          _snapshotUnitMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_icon_key')) {
      context.handle(
        _snapshotItemIconKeyMeta,
        snapshotItemIconKey.isAcceptableOrUnknown(
          data['snapshot_item_icon_key']!,
          _snapshotItemIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_color_token')) {
      context.handle(
        _snapshotItemColorTokenMeta,
        snapshotItemColorToken.isAcceptableOrUnknown(
          data['snapshot_item_color_token']!,
          _snapshotItemColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('item_title_snapshot')) {
      context.handle(
        _itemTitleSnapshotMeta,
        itemTitleSnapshot.isAcceptableOrUnknown(
          data['item_title_snapshot']!,
          _itemTitleSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('category_name_snapshot')) {
      context.handle(
        _categoryNameSnapshotMeta,
        categoryNameSnapshot.isAcceptableOrUnknown(
          data['category_name_snapshot']!,
          _categoryNameSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('icon_key_snapshot')) {
      context.handle(
        _iconKeySnapshotMeta,
        iconKeySnapshot.isAcceptableOrUnknown(
          data['icon_key_snapshot']!,
          _iconKeySnapshotMeta,
        ),
      );
    }
    if (data.containsKey('color_token_snapshot')) {
      context.handle(
        _colorTokenSnapshotMeta,
        colorTokenSnapshot.isAcceptableOrUnknown(
          data['color_token_snapshot']!,
          _colorTokenSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('target_value_snapshot')) {
      context.handle(
        _targetValueSnapshotMeta,
        targetValueSnapshot.isAcceptableOrUnknown(
          data['target_value_snapshot']!,
          _targetValueSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('unit_snapshot')) {
      context.handle(
        _unitSnapshotMeta,
        unitSnapshot.isAcceptableOrUnknown(
          data['unit_snapshot']!,
          _unitSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('tracker_type_snapshot')) {
      context.handle(
        _trackerTypeSnapshotMeta,
        trackerTypeSnapshot.isAcceptableOrUnknown(
          data['tracker_type_snapshot']!,
          _trackerTypeSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('reading_type')) {
      context.handle(
        _readingTypeMeta,
        readingType.isAcceptableOrUnknown(
          data['reading_type']!,
          _readingTypeMeta,
        ),
      );
    }
    if (data.containsKey('target_value')) {
      context.handle(
        _targetValueMeta,
        targetValue.isAcceptableOrUnknown(
          data['target_value']!,
          _targetValueMeta,
        ),
      );
    }
    if (data.containsKey('completed_value')) {
      context.handle(
        _completedValueMeta,
        completedValue.isAcceptableOrUnknown(
          data['completed_value']!,
          _completedValueMeta,
        ),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('source_name')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['source_name']!, _sourceNameMeta),
      );
    }
    if (data.containsKey('start_reference')) {
      context.handle(
        _startReferenceMeta,
        startReference.isAcceptableOrUnknown(
          data['start_reference']!,
          _startReferenceMeta,
        ),
      );
    }
    if (data.containsKey('end_reference')) {
      context.handle(
        _endReferenceMeta,
        endReference.isAcceptableOrUnknown(
          data['end_reference']!,
          _endReferenceMeta,
        ),
      );
    }
    if (data.containsKey('duration_minutes')) {
      context.handle(
        _durationMinutesMeta,
        durationMinutes.isAcceptableOrUnknown(
          data['duration_minutes']!,
          _durationMinutesMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      trackerItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_item_id'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      snapshotItemTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_title'],
      ),
      snapshotItemDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_description'],
      ),
      snapshotItemCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_id'],
      ),
      snapshotItemCategoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_name'],
      ),
      snapshotCategoryIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_icon_key'],
      ),
      snapshotCategoryColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_color_token'],
      ),
      snapshotTrackerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_tracker_type'],
      ),
      snapshotTargetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}snapshot_target_value'],
      ),
      snapshotUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_unit'],
      ),
      snapshotItemIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_icon_key'],
      ),
      snapshotItemColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_color_token'],
      ),
      itemTitleSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_title_snapshot'],
      ),
      categoryNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name_snapshot'],
      ),
      iconKeySnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key_snapshot'],
      ),
      colorTokenSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token_snapshot'],
      ),
      targetValueSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_value_snapshot'],
      ),
      unitSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_snapshot'],
      ),
      trackerTypeSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_type_snapshot'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      readingType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_type'],
      )!,
      targetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_value'],
      ),
      completedValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}completed_value'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_name'],
      ),
      startReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_reference'],
      ),
      endReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_reference'],
      ),
      durationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_minutes'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ReadingLogsTable createAlias(String alias) {
    return $ReadingLogsTable(attachedDatabase, alias);
  }
}

class ReadingLog extends DataClass implements Insertable<ReadingLog> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String trackerItemId;
  final DateTime logDate;
  final String? snapshotItemTitle;
  final String? snapshotItemDescription;
  final String? snapshotItemCategoryId;
  final String? snapshotItemCategoryName;
  final String? snapshotCategoryIconKey;
  final String? snapshotCategoryColorToken;
  final String? snapshotTrackerType;
  final double? snapshotTargetValue;
  final String? snapshotUnit;
  final String? snapshotItemIconKey;
  final String? snapshotItemColorToken;
  final String? itemTitleSnapshot;
  final String? categoryNameSnapshot;
  final String? iconKeySnapshot;
  final String? colorTokenSnapshot;
  final double? targetValueSnapshot;
  final String? unitSnapshot;
  final String? trackerTypeSnapshot;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final String readingType;
  final double? targetValue;
  final double completedValue;
  final String unit;
  final String? sourceName;
  final String? startReference;
  final String? endReference;
  final int? durationMinutes;
  final String? note;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ReadingLog({
    required this.id,
    this.remoteId,
    this.userId,
    required this.trackerItemId,
    required this.logDate,
    this.snapshotItemTitle,
    this.snapshotItemDescription,
    this.snapshotItemCategoryId,
    this.snapshotItemCategoryName,
    this.snapshotCategoryIconKey,
    this.snapshotCategoryColorToken,
    this.snapshotTrackerType,
    this.snapshotTargetValue,
    this.snapshotUnit,
    this.snapshotItemIconKey,
    this.snapshotItemColorToken,
    this.itemTitleSnapshot,
    this.categoryNameSnapshot,
    this.iconKeySnapshot,
    this.colorTokenSnapshot,
    this.targetValueSnapshot,
    this.unitSnapshot,
    this.trackerTypeSnapshot,
    this.loggedAt,
    this.completedAt,
    required this.readingType,
    this.targetValue,
    required this.completedValue,
    required this.unit,
    this.sourceName,
    this.startReference,
    this.endReference,
    this.durationMinutes,
    this.note,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['tracker_item_id'] = Variable<String>(trackerItemId);
    map['log_date'] = Variable<DateTime>(logDate);
    if (!nullToAbsent || snapshotItemTitle != null) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle);
    }
    if (!nullToAbsent || snapshotItemDescription != null) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryId != null) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryName != null) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName,
      );
    }
    if (!nullToAbsent || snapshotCategoryIconKey != null) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey,
      );
    }
    if (!nullToAbsent || snapshotCategoryColorToken != null) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken,
      );
    }
    if (!nullToAbsent || snapshotTrackerType != null) {
      map['snapshot_tracker_type'] = Variable<String>(snapshotTrackerType);
    }
    if (!nullToAbsent || snapshotTargetValue != null) {
      map['snapshot_target_value'] = Variable<double>(snapshotTargetValue);
    }
    if (!nullToAbsent || snapshotUnit != null) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit);
    }
    if (!nullToAbsent || snapshotItemIconKey != null) {
      map['snapshot_item_icon_key'] = Variable<String>(snapshotItemIconKey);
    }
    if (!nullToAbsent || snapshotItemColorToken != null) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken,
      );
    }
    if (!nullToAbsent || itemTitleSnapshot != null) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot);
    }
    if (!nullToAbsent || categoryNameSnapshot != null) {
      map['category_name_snapshot'] = Variable<String>(categoryNameSnapshot);
    }
    if (!nullToAbsent || iconKeySnapshot != null) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot);
    }
    if (!nullToAbsent || colorTokenSnapshot != null) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot);
    }
    if (!nullToAbsent || targetValueSnapshot != null) {
      map['target_value_snapshot'] = Variable<double>(targetValueSnapshot);
    }
    if (!nullToAbsent || unitSnapshot != null) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot);
    }
    if (!nullToAbsent || trackerTypeSnapshot != null) {
      map['tracker_type_snapshot'] = Variable<String>(trackerTypeSnapshot);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['reading_type'] = Variable<String>(readingType);
    if (!nullToAbsent || targetValue != null) {
      map['target_value'] = Variable<double>(targetValue);
    }
    map['completed_value'] = Variable<double>(completedValue);
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || sourceName != null) {
      map['source_name'] = Variable<String>(sourceName);
    }
    if (!nullToAbsent || startReference != null) {
      map['start_reference'] = Variable<String>(startReference);
    }
    if (!nullToAbsent || endReference != null) {
      map['end_reference'] = Variable<String>(endReference);
    }
    if (!nullToAbsent || durationMinutes != null) {
      map['duration_minutes'] = Variable<int>(durationMinutes);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ReadingLogsCompanion toCompanion(bool nullToAbsent) {
    return ReadingLogsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      trackerItemId: Value(trackerItemId),
      logDate: Value(logDate),
      snapshotItemTitle: snapshotItemTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemTitle),
      snapshotItemDescription: snapshotItemDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemDescription),
      snapshotItemCategoryId: snapshotItemCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryId),
      snapshotItemCategoryName: snapshotItemCategoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryName),
      snapshotCategoryIconKey: snapshotCategoryIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryIconKey),
      snapshotCategoryColorToken:
          snapshotCategoryColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryColorToken),
      snapshotTrackerType: snapshotTrackerType == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTrackerType),
      snapshotTargetValue: snapshotTargetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTargetValue),
      snapshotUnit: snapshotUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotUnit),
      snapshotItemIconKey: snapshotItemIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemIconKey),
      snapshotItemColorToken: snapshotItemColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemColorToken),
      itemTitleSnapshot: itemTitleSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(itemTitleSnapshot),
      categoryNameSnapshot: categoryNameSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryNameSnapshot),
      iconKeySnapshot: iconKeySnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(iconKeySnapshot),
      colorTokenSnapshot: colorTokenSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(colorTokenSnapshot),
      targetValueSnapshot: targetValueSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(targetValueSnapshot),
      unitSnapshot: unitSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(unitSnapshot),
      trackerTypeSnapshot: trackerTypeSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(trackerTypeSnapshot),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      readingType: Value(readingType),
      targetValue: targetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(targetValue),
      completedValue: Value(completedValue),
      unit: Value(unit),
      sourceName: sourceName == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceName),
      startReference: startReference == null && nullToAbsent
          ? const Value.absent()
          : Value(startReference),
      endReference: endReference == null && nullToAbsent
          ? const Value.absent()
          : Value(endReference),
      durationMinutes: durationMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMinutes),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ReadingLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingLog(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      trackerItemId: serializer.fromJson<String>(json['trackerItemId']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      snapshotItemTitle: serializer.fromJson<String?>(
        json['snapshotItemTitle'],
      ),
      snapshotItemDescription: serializer.fromJson<String?>(
        json['snapshotItemDescription'],
      ),
      snapshotItemCategoryId: serializer.fromJson<String?>(
        json['snapshotItemCategoryId'],
      ),
      snapshotItemCategoryName: serializer.fromJson<String?>(
        json['snapshotItemCategoryName'],
      ),
      snapshotCategoryIconKey: serializer.fromJson<String?>(
        json['snapshotCategoryIconKey'],
      ),
      snapshotCategoryColorToken: serializer.fromJson<String?>(
        json['snapshotCategoryColorToken'],
      ),
      snapshotTrackerType: serializer.fromJson<String?>(
        json['snapshotTrackerType'],
      ),
      snapshotTargetValue: serializer.fromJson<double?>(
        json['snapshotTargetValue'],
      ),
      snapshotUnit: serializer.fromJson<String?>(json['snapshotUnit']),
      snapshotItemIconKey: serializer.fromJson<String?>(
        json['snapshotItemIconKey'],
      ),
      snapshotItemColorToken: serializer.fromJson<String?>(
        json['snapshotItemColorToken'],
      ),
      itemTitleSnapshot: serializer.fromJson<String?>(
        json['itemTitleSnapshot'],
      ),
      categoryNameSnapshot: serializer.fromJson<String?>(
        json['categoryNameSnapshot'],
      ),
      iconKeySnapshot: serializer.fromJson<String?>(json['iconKeySnapshot']),
      colorTokenSnapshot: serializer.fromJson<String?>(
        json['colorTokenSnapshot'],
      ),
      targetValueSnapshot: serializer.fromJson<double?>(
        json['targetValueSnapshot'],
      ),
      unitSnapshot: serializer.fromJson<String?>(json['unitSnapshot']),
      trackerTypeSnapshot: serializer.fromJson<String?>(
        json['trackerTypeSnapshot'],
      ),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      readingType: serializer.fromJson<String>(json['readingType']),
      targetValue: serializer.fromJson<double?>(json['targetValue']),
      completedValue: serializer.fromJson<double>(json['completedValue']),
      unit: serializer.fromJson<String>(json['unit']),
      sourceName: serializer.fromJson<String?>(json['sourceName']),
      startReference: serializer.fromJson<String?>(json['startReference']),
      endReference: serializer.fromJson<String?>(json['endReference']),
      durationMinutes: serializer.fromJson<int?>(json['durationMinutes']),
      note: serializer.fromJson<String?>(json['note']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'trackerItemId': serializer.toJson<String>(trackerItemId),
      'logDate': serializer.toJson<DateTime>(logDate),
      'snapshotItemTitle': serializer.toJson<String?>(snapshotItemTitle),
      'snapshotItemDescription': serializer.toJson<String?>(
        snapshotItemDescription,
      ),
      'snapshotItemCategoryId': serializer.toJson<String?>(
        snapshotItemCategoryId,
      ),
      'snapshotItemCategoryName': serializer.toJson<String?>(
        snapshotItemCategoryName,
      ),
      'snapshotCategoryIconKey': serializer.toJson<String?>(
        snapshotCategoryIconKey,
      ),
      'snapshotCategoryColorToken': serializer.toJson<String?>(
        snapshotCategoryColorToken,
      ),
      'snapshotTrackerType': serializer.toJson<String?>(snapshotTrackerType),
      'snapshotTargetValue': serializer.toJson<double?>(snapshotTargetValue),
      'snapshotUnit': serializer.toJson<String?>(snapshotUnit),
      'snapshotItemIconKey': serializer.toJson<String?>(snapshotItemIconKey),
      'snapshotItemColorToken': serializer.toJson<String?>(
        snapshotItemColorToken,
      ),
      'itemTitleSnapshot': serializer.toJson<String?>(itemTitleSnapshot),
      'categoryNameSnapshot': serializer.toJson<String?>(categoryNameSnapshot),
      'iconKeySnapshot': serializer.toJson<String?>(iconKeySnapshot),
      'colorTokenSnapshot': serializer.toJson<String?>(colorTokenSnapshot),
      'targetValueSnapshot': serializer.toJson<double?>(targetValueSnapshot),
      'unitSnapshot': serializer.toJson<String?>(unitSnapshot),
      'trackerTypeSnapshot': serializer.toJson<String?>(trackerTypeSnapshot),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'readingType': serializer.toJson<String>(readingType),
      'targetValue': serializer.toJson<double?>(targetValue),
      'completedValue': serializer.toJson<double>(completedValue),
      'unit': serializer.toJson<String>(unit),
      'sourceName': serializer.toJson<String?>(sourceName),
      'startReference': serializer.toJson<String?>(startReference),
      'endReference': serializer.toJson<String?>(endReference),
      'durationMinutes': serializer.toJson<int?>(durationMinutes),
      'note': serializer.toJson<String?>(note),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ReadingLog copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? trackerItemId,
    DateTime? logDate,
    Value<String?> snapshotItemTitle = const Value.absent(),
    Value<String?> snapshotItemDescription = const Value.absent(),
    Value<String?> snapshotItemCategoryId = const Value.absent(),
    Value<String?> snapshotItemCategoryName = const Value.absent(),
    Value<String?> snapshotCategoryIconKey = const Value.absent(),
    Value<String?> snapshotCategoryColorToken = const Value.absent(),
    Value<String?> snapshotTrackerType = const Value.absent(),
    Value<double?> snapshotTargetValue = const Value.absent(),
    Value<String?> snapshotUnit = const Value.absent(),
    Value<String?> snapshotItemIconKey = const Value.absent(),
    Value<String?> snapshotItemColorToken = const Value.absent(),
    Value<String?> itemTitleSnapshot = const Value.absent(),
    Value<String?> categoryNameSnapshot = const Value.absent(),
    Value<String?> iconKeySnapshot = const Value.absent(),
    Value<String?> colorTokenSnapshot = const Value.absent(),
    Value<double?> targetValueSnapshot = const Value.absent(),
    Value<String?> unitSnapshot = const Value.absent(),
    Value<String?> trackerTypeSnapshot = const Value.absent(),
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    String? readingType,
    Value<double?> targetValue = const Value.absent(),
    double? completedValue,
    String? unit,
    Value<String?> sourceName = const Value.absent(),
    Value<String?> startReference = const Value.absent(),
    Value<String?> endReference = const Value.absent(),
    Value<int?> durationMinutes = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ReadingLog(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    trackerItemId: trackerItemId ?? this.trackerItemId,
    logDate: logDate ?? this.logDate,
    snapshotItemTitle: snapshotItemTitle.present
        ? snapshotItemTitle.value
        : this.snapshotItemTitle,
    snapshotItemDescription: snapshotItemDescription.present
        ? snapshotItemDescription.value
        : this.snapshotItemDescription,
    snapshotItemCategoryId: snapshotItemCategoryId.present
        ? snapshotItemCategoryId.value
        : this.snapshotItemCategoryId,
    snapshotItemCategoryName: snapshotItemCategoryName.present
        ? snapshotItemCategoryName.value
        : this.snapshotItemCategoryName,
    snapshotCategoryIconKey: snapshotCategoryIconKey.present
        ? snapshotCategoryIconKey.value
        : this.snapshotCategoryIconKey,
    snapshotCategoryColorToken: snapshotCategoryColorToken.present
        ? snapshotCategoryColorToken.value
        : this.snapshotCategoryColorToken,
    snapshotTrackerType: snapshotTrackerType.present
        ? snapshotTrackerType.value
        : this.snapshotTrackerType,
    snapshotTargetValue: snapshotTargetValue.present
        ? snapshotTargetValue.value
        : this.snapshotTargetValue,
    snapshotUnit: snapshotUnit.present ? snapshotUnit.value : this.snapshotUnit,
    snapshotItemIconKey: snapshotItemIconKey.present
        ? snapshotItemIconKey.value
        : this.snapshotItemIconKey,
    snapshotItemColorToken: snapshotItemColorToken.present
        ? snapshotItemColorToken.value
        : this.snapshotItemColorToken,
    itemTitleSnapshot: itemTitleSnapshot.present
        ? itemTitleSnapshot.value
        : this.itemTitleSnapshot,
    categoryNameSnapshot: categoryNameSnapshot.present
        ? categoryNameSnapshot.value
        : this.categoryNameSnapshot,
    iconKeySnapshot: iconKeySnapshot.present
        ? iconKeySnapshot.value
        : this.iconKeySnapshot,
    colorTokenSnapshot: colorTokenSnapshot.present
        ? colorTokenSnapshot.value
        : this.colorTokenSnapshot,
    targetValueSnapshot: targetValueSnapshot.present
        ? targetValueSnapshot.value
        : this.targetValueSnapshot,
    unitSnapshot: unitSnapshot.present ? unitSnapshot.value : this.unitSnapshot,
    trackerTypeSnapshot: trackerTypeSnapshot.present
        ? trackerTypeSnapshot.value
        : this.trackerTypeSnapshot,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    readingType: readingType ?? this.readingType,
    targetValue: targetValue.present ? targetValue.value : this.targetValue,
    completedValue: completedValue ?? this.completedValue,
    unit: unit ?? this.unit,
    sourceName: sourceName.present ? sourceName.value : this.sourceName,
    startReference: startReference.present
        ? startReference.value
        : this.startReference,
    endReference: endReference.present ? endReference.value : this.endReference,
    durationMinutes: durationMinutes.present
        ? durationMinutes.value
        : this.durationMinutes,
    note: note.present ? note.value : this.note,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ReadingLog copyWithCompanion(ReadingLogsCompanion data) {
    return ReadingLog(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      trackerItemId: data.trackerItemId.present
          ? data.trackerItemId.value
          : this.trackerItemId,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      snapshotItemTitle: data.snapshotItemTitle.present
          ? data.snapshotItemTitle.value
          : this.snapshotItemTitle,
      snapshotItemDescription: data.snapshotItemDescription.present
          ? data.snapshotItemDescription.value
          : this.snapshotItemDescription,
      snapshotItemCategoryId: data.snapshotItemCategoryId.present
          ? data.snapshotItemCategoryId.value
          : this.snapshotItemCategoryId,
      snapshotItemCategoryName: data.snapshotItemCategoryName.present
          ? data.snapshotItemCategoryName.value
          : this.snapshotItemCategoryName,
      snapshotCategoryIconKey: data.snapshotCategoryIconKey.present
          ? data.snapshotCategoryIconKey.value
          : this.snapshotCategoryIconKey,
      snapshotCategoryColorToken: data.snapshotCategoryColorToken.present
          ? data.snapshotCategoryColorToken.value
          : this.snapshotCategoryColorToken,
      snapshotTrackerType: data.snapshotTrackerType.present
          ? data.snapshotTrackerType.value
          : this.snapshotTrackerType,
      snapshotTargetValue: data.snapshotTargetValue.present
          ? data.snapshotTargetValue.value
          : this.snapshotTargetValue,
      snapshotUnit: data.snapshotUnit.present
          ? data.snapshotUnit.value
          : this.snapshotUnit,
      snapshotItemIconKey: data.snapshotItemIconKey.present
          ? data.snapshotItemIconKey.value
          : this.snapshotItemIconKey,
      snapshotItemColorToken: data.snapshotItemColorToken.present
          ? data.snapshotItemColorToken.value
          : this.snapshotItemColorToken,
      itemTitleSnapshot: data.itemTitleSnapshot.present
          ? data.itemTitleSnapshot.value
          : this.itemTitleSnapshot,
      categoryNameSnapshot: data.categoryNameSnapshot.present
          ? data.categoryNameSnapshot.value
          : this.categoryNameSnapshot,
      iconKeySnapshot: data.iconKeySnapshot.present
          ? data.iconKeySnapshot.value
          : this.iconKeySnapshot,
      colorTokenSnapshot: data.colorTokenSnapshot.present
          ? data.colorTokenSnapshot.value
          : this.colorTokenSnapshot,
      targetValueSnapshot: data.targetValueSnapshot.present
          ? data.targetValueSnapshot.value
          : this.targetValueSnapshot,
      unitSnapshot: data.unitSnapshot.present
          ? data.unitSnapshot.value
          : this.unitSnapshot,
      trackerTypeSnapshot: data.trackerTypeSnapshot.present
          ? data.trackerTypeSnapshot.value
          : this.trackerTypeSnapshot,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      readingType: data.readingType.present
          ? data.readingType.value
          : this.readingType,
      targetValue: data.targetValue.present
          ? data.targetValue.value
          : this.targetValue,
      completedValue: data.completedValue.present
          ? data.completedValue.value
          : this.completedValue,
      unit: data.unit.present ? data.unit.value : this.unit,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      startReference: data.startReference.present
          ? data.startReference.value
          : this.startReference,
      endReference: data.endReference.present
          ? data.endReference.value
          : this.endReference,
      durationMinutes: data.durationMinutes.present
          ? data.durationMinutes.value
          : this.durationMinutes,
      note: data.note.present ? data.note.value : this.note,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingLog(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('targetValueSnapshot: $targetValueSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('readingType: $readingType, ')
          ..write('targetValue: $targetValue, ')
          ..write('completedValue: $completedValue, ')
          ..write('unit: $unit, ')
          ..write('sourceName: $sourceName, ')
          ..write('startReference: $startReference, ')
          ..write('endReference: $endReference, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    targetValueSnapshot,
    unitSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    readingType,
    targetValue,
    completedValue,
    unit,
    sourceName,
    startReference,
    endReference,
    durationMinutes,
    note,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingLog &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.trackerItemId == this.trackerItemId &&
          other.logDate == this.logDate &&
          other.snapshotItemTitle == this.snapshotItemTitle &&
          other.snapshotItemDescription == this.snapshotItemDescription &&
          other.snapshotItemCategoryId == this.snapshotItemCategoryId &&
          other.snapshotItemCategoryName == this.snapshotItemCategoryName &&
          other.snapshotCategoryIconKey == this.snapshotCategoryIconKey &&
          other.snapshotCategoryColorToken == this.snapshotCategoryColorToken &&
          other.snapshotTrackerType == this.snapshotTrackerType &&
          other.snapshotTargetValue == this.snapshotTargetValue &&
          other.snapshotUnit == this.snapshotUnit &&
          other.snapshotItemIconKey == this.snapshotItemIconKey &&
          other.snapshotItemColorToken == this.snapshotItemColorToken &&
          other.itemTitleSnapshot == this.itemTitleSnapshot &&
          other.categoryNameSnapshot == this.categoryNameSnapshot &&
          other.iconKeySnapshot == this.iconKeySnapshot &&
          other.colorTokenSnapshot == this.colorTokenSnapshot &&
          other.targetValueSnapshot == this.targetValueSnapshot &&
          other.unitSnapshot == this.unitSnapshot &&
          other.trackerTypeSnapshot == this.trackerTypeSnapshot &&
          other.loggedAt == this.loggedAt &&
          other.completedAt == this.completedAt &&
          other.readingType == this.readingType &&
          other.targetValue == this.targetValue &&
          other.completedValue == this.completedValue &&
          other.unit == this.unit &&
          other.sourceName == this.sourceName &&
          other.startReference == this.startReference &&
          other.endReference == this.endReference &&
          other.durationMinutes == this.durationMinutes &&
          other.note == this.note &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ReadingLogsCompanion extends UpdateCompanion<ReadingLog> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> trackerItemId;
  final Value<DateTime> logDate;
  final Value<String?> snapshotItemTitle;
  final Value<String?> snapshotItemDescription;
  final Value<String?> snapshotItemCategoryId;
  final Value<String?> snapshotItemCategoryName;
  final Value<String?> snapshotCategoryIconKey;
  final Value<String?> snapshotCategoryColorToken;
  final Value<String?> snapshotTrackerType;
  final Value<double?> snapshotTargetValue;
  final Value<String?> snapshotUnit;
  final Value<String?> snapshotItemIconKey;
  final Value<String?> snapshotItemColorToken;
  final Value<String?> itemTitleSnapshot;
  final Value<String?> categoryNameSnapshot;
  final Value<String?> iconKeySnapshot;
  final Value<String?> colorTokenSnapshot;
  final Value<double?> targetValueSnapshot;
  final Value<String?> unitSnapshot;
  final Value<String?> trackerTypeSnapshot;
  final Value<DateTime?> loggedAt;
  final Value<DateTime?> completedAt;
  final Value<String> readingType;
  final Value<double?> targetValue;
  final Value<double> completedValue;
  final Value<String> unit;
  final Value<String?> sourceName;
  final Value<String?> startReference;
  final Value<String?> endReference;
  final Value<int?> durationMinutes;
  final Value<String?> note;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ReadingLogsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.trackerItemId = const Value.absent(),
    this.logDate = const Value.absent(),
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.targetValueSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.readingType = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.completedValue = const Value.absent(),
    this.unit = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.startReference = const Value.absent(),
    this.endReference = const Value.absent(),
    this.durationMinutes = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingLogsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String trackerItemId,
    required DateTime logDate,
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.targetValueSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.readingType = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.completedValue = const Value.absent(),
    this.unit = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.startReference = const Value.absent(),
    this.endReference = const Value.absent(),
    this.durationMinutes = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerItemId = Value(trackerItemId),
       logDate = Value(logDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReadingLog> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? trackerItemId,
    Expression<DateTime>? logDate,
    Expression<String>? snapshotItemTitle,
    Expression<String>? snapshotItemDescription,
    Expression<String>? snapshotItemCategoryId,
    Expression<String>? snapshotItemCategoryName,
    Expression<String>? snapshotCategoryIconKey,
    Expression<String>? snapshotCategoryColorToken,
    Expression<String>? snapshotTrackerType,
    Expression<double>? snapshotTargetValue,
    Expression<String>? snapshotUnit,
    Expression<String>? snapshotItemIconKey,
    Expression<String>? snapshotItemColorToken,
    Expression<String>? itemTitleSnapshot,
    Expression<String>? categoryNameSnapshot,
    Expression<String>? iconKeySnapshot,
    Expression<String>? colorTokenSnapshot,
    Expression<double>? targetValueSnapshot,
    Expression<String>? unitSnapshot,
    Expression<String>? trackerTypeSnapshot,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? readingType,
    Expression<double>? targetValue,
    Expression<double>? completedValue,
    Expression<String>? unit,
    Expression<String>? sourceName,
    Expression<String>? startReference,
    Expression<String>? endReference,
    Expression<int>? durationMinutes,
    Expression<String>? note,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (trackerItemId != null) 'tracker_item_id': trackerItemId,
      if (logDate != null) 'log_date': logDate,
      if (snapshotItemTitle != null) 'snapshot_item_title': snapshotItemTitle,
      if (snapshotItemDescription != null)
        'snapshot_item_description': snapshotItemDescription,
      if (snapshotItemCategoryId != null)
        'snapshot_item_category_id': snapshotItemCategoryId,
      if (snapshotItemCategoryName != null)
        'snapshot_item_category_name': snapshotItemCategoryName,
      if (snapshotCategoryIconKey != null)
        'snapshot_category_icon_key': snapshotCategoryIconKey,
      if (snapshotCategoryColorToken != null)
        'snapshot_category_color_token': snapshotCategoryColorToken,
      if (snapshotTrackerType != null)
        'snapshot_tracker_type': snapshotTrackerType,
      if (snapshotTargetValue != null)
        'snapshot_target_value': snapshotTargetValue,
      if (snapshotUnit != null) 'snapshot_unit': snapshotUnit,
      if (snapshotItemIconKey != null)
        'snapshot_item_icon_key': snapshotItemIconKey,
      if (snapshotItemColorToken != null)
        'snapshot_item_color_token': snapshotItemColorToken,
      if (itemTitleSnapshot != null) 'item_title_snapshot': itemTitleSnapshot,
      if (categoryNameSnapshot != null)
        'category_name_snapshot': categoryNameSnapshot,
      if (iconKeySnapshot != null) 'icon_key_snapshot': iconKeySnapshot,
      if (colorTokenSnapshot != null)
        'color_token_snapshot': colorTokenSnapshot,
      if (targetValueSnapshot != null)
        'target_value_snapshot': targetValueSnapshot,
      if (unitSnapshot != null) 'unit_snapshot': unitSnapshot,
      if (trackerTypeSnapshot != null)
        'tracker_type_snapshot': trackerTypeSnapshot,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (readingType != null) 'reading_type': readingType,
      if (targetValue != null) 'target_value': targetValue,
      if (completedValue != null) 'completed_value': completedValue,
      if (unit != null) 'unit': unit,
      if (sourceName != null) 'source_name': sourceName,
      if (startReference != null) 'start_reference': startReference,
      if (endReference != null) 'end_reference': endReference,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      if (note != null) 'note': note,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? trackerItemId,
    Value<DateTime>? logDate,
    Value<String?>? snapshotItemTitle,
    Value<String?>? snapshotItemDescription,
    Value<String?>? snapshotItemCategoryId,
    Value<String?>? snapshotItemCategoryName,
    Value<String?>? snapshotCategoryIconKey,
    Value<String?>? snapshotCategoryColorToken,
    Value<String?>? snapshotTrackerType,
    Value<double?>? snapshotTargetValue,
    Value<String?>? snapshotUnit,
    Value<String?>? snapshotItemIconKey,
    Value<String?>? snapshotItemColorToken,
    Value<String?>? itemTitleSnapshot,
    Value<String?>? categoryNameSnapshot,
    Value<String?>? iconKeySnapshot,
    Value<String?>? colorTokenSnapshot,
    Value<double?>? targetValueSnapshot,
    Value<String?>? unitSnapshot,
    Value<String?>? trackerTypeSnapshot,
    Value<DateTime?>? loggedAt,
    Value<DateTime?>? completedAt,
    Value<String>? readingType,
    Value<double?>? targetValue,
    Value<double>? completedValue,
    Value<String>? unit,
    Value<String?>? sourceName,
    Value<String?>? startReference,
    Value<String?>? endReference,
    Value<int?>? durationMinutes,
    Value<String?>? note,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ReadingLogsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      trackerItemId: trackerItemId ?? this.trackerItemId,
      logDate: logDate ?? this.logDate,
      snapshotItemTitle: snapshotItemTitle ?? this.snapshotItemTitle,
      snapshotItemDescription:
          snapshotItemDescription ?? this.snapshotItemDescription,
      snapshotItemCategoryId:
          snapshotItemCategoryId ?? this.snapshotItemCategoryId,
      snapshotItemCategoryName:
          snapshotItemCategoryName ?? this.snapshotItemCategoryName,
      snapshotCategoryIconKey:
          snapshotCategoryIconKey ?? this.snapshotCategoryIconKey,
      snapshotCategoryColorToken:
          snapshotCategoryColorToken ?? this.snapshotCategoryColorToken,
      snapshotTrackerType: snapshotTrackerType ?? this.snapshotTrackerType,
      snapshotTargetValue: snapshotTargetValue ?? this.snapshotTargetValue,
      snapshotUnit: snapshotUnit ?? this.snapshotUnit,
      snapshotItemIconKey: snapshotItemIconKey ?? this.snapshotItemIconKey,
      snapshotItemColorToken:
          snapshotItemColorToken ?? this.snapshotItemColorToken,
      itemTitleSnapshot: itemTitleSnapshot ?? this.itemTitleSnapshot,
      categoryNameSnapshot: categoryNameSnapshot ?? this.categoryNameSnapshot,
      iconKeySnapshot: iconKeySnapshot ?? this.iconKeySnapshot,
      colorTokenSnapshot: colorTokenSnapshot ?? this.colorTokenSnapshot,
      targetValueSnapshot: targetValueSnapshot ?? this.targetValueSnapshot,
      unitSnapshot: unitSnapshot ?? this.unitSnapshot,
      trackerTypeSnapshot: trackerTypeSnapshot ?? this.trackerTypeSnapshot,
      loggedAt: loggedAt ?? this.loggedAt,
      completedAt: completedAt ?? this.completedAt,
      readingType: readingType ?? this.readingType,
      targetValue: targetValue ?? this.targetValue,
      completedValue: completedValue ?? this.completedValue,
      unit: unit ?? this.unit,
      sourceName: sourceName ?? this.sourceName,
      startReference: startReference ?? this.startReference,
      endReference: endReference ?? this.endReference,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      note: note ?? this.note,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (trackerItemId.present) {
      map['tracker_item_id'] = Variable<String>(trackerItemId.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (snapshotItemTitle.present) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle.value);
    }
    if (snapshotItemDescription.present) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription.value,
      );
    }
    if (snapshotItemCategoryId.present) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId.value,
      );
    }
    if (snapshotItemCategoryName.present) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName.value,
      );
    }
    if (snapshotCategoryIconKey.present) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey.value,
      );
    }
    if (snapshotCategoryColorToken.present) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken.value,
      );
    }
    if (snapshotTrackerType.present) {
      map['snapshot_tracker_type'] = Variable<String>(
        snapshotTrackerType.value,
      );
    }
    if (snapshotTargetValue.present) {
      map['snapshot_target_value'] = Variable<double>(
        snapshotTargetValue.value,
      );
    }
    if (snapshotUnit.present) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit.value);
    }
    if (snapshotItemIconKey.present) {
      map['snapshot_item_icon_key'] = Variable<String>(
        snapshotItemIconKey.value,
      );
    }
    if (snapshotItemColorToken.present) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken.value,
      );
    }
    if (itemTitleSnapshot.present) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot.value);
    }
    if (categoryNameSnapshot.present) {
      map['category_name_snapshot'] = Variable<String>(
        categoryNameSnapshot.value,
      );
    }
    if (iconKeySnapshot.present) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot.value);
    }
    if (colorTokenSnapshot.present) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot.value);
    }
    if (targetValueSnapshot.present) {
      map['target_value_snapshot'] = Variable<double>(
        targetValueSnapshot.value,
      );
    }
    if (unitSnapshot.present) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot.value);
    }
    if (trackerTypeSnapshot.present) {
      map['tracker_type_snapshot'] = Variable<String>(
        trackerTypeSnapshot.value,
      );
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (readingType.present) {
      map['reading_type'] = Variable<String>(readingType.value);
    }
    if (targetValue.present) {
      map['target_value'] = Variable<double>(targetValue.value);
    }
    if (completedValue.present) {
      map['completed_value'] = Variable<double>(completedValue.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (sourceName.present) {
      map['source_name'] = Variable<String>(sourceName.value);
    }
    if (startReference.present) {
      map['start_reference'] = Variable<String>(startReference.value);
    }
    if (endReference.present) {
      map['end_reference'] = Variable<String>(endReference.value);
    }
    if (durationMinutes.present) {
      map['duration_minutes'] = Variable<int>(durationMinutes.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingLogsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('targetValueSnapshot: $targetValueSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('readingType: $readingType, ')
          ..write('targetValue: $targetValue, ')
          ..write('completedValue: $completedValue, ')
          ..write('unit: $unit, ')
          ..write('sourceName: $sourceName, ')
          ..write('startReference: $startReference, ')
          ..write('endReference: $endReference, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GunahLogsTable extends GunahLogs
    with TableInfo<$GunahLogsTable, GunahLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GunahLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackerItemIdMeta = const VerificationMeta(
    'trackerItemId',
  );
  @override
  late final GeneratedColumn<String> trackerItemId = GeneratedColumn<String>(
    'tracker_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tracker_items (id)',
    ),
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotItemTitleMeta = const VerificationMeta(
    'snapshotItemTitle',
  );
  @override
  late final GeneratedColumn<String> snapshotItemTitle =
      GeneratedColumn<String>(
        'snapshot_item_title',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemDescriptionMeta =
      const VerificationMeta('snapshotItemDescription');
  @override
  late final GeneratedColumn<String> snapshotItemDescription =
      GeneratedColumn<String>(
        'snapshot_item_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryIdMeta =
      const VerificationMeta('snapshotItemCategoryId');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryId =
      GeneratedColumn<String>(
        'snapshot_item_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemCategoryNameMeta =
      const VerificationMeta('snapshotItemCategoryName');
  @override
  late final GeneratedColumn<String> snapshotItemCategoryName =
      GeneratedColumn<String>(
        'snapshot_item_category_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryIconKeyMeta =
      const VerificationMeta('snapshotCategoryIconKey');
  @override
  late final GeneratedColumn<String> snapshotCategoryIconKey =
      GeneratedColumn<String>(
        'snapshot_category_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotCategoryColorTokenMeta =
      const VerificationMeta('snapshotCategoryColorToken');
  @override
  late final GeneratedColumn<String> snapshotCategoryColorToken =
      GeneratedColumn<String>(
        'snapshot_category_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTrackerTypeMeta =
      const VerificationMeta('snapshotTrackerType');
  @override
  late final GeneratedColumn<String> snapshotTrackerType =
      GeneratedColumn<String>(
        'snapshot_tracker_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotTargetValueMeta =
      const VerificationMeta('snapshotTargetValue');
  @override
  late final GeneratedColumn<double> snapshotTargetValue =
      GeneratedColumn<double>(
        'snapshot_target_value',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotUnitMeta = const VerificationMeta(
    'snapshotUnit',
  );
  @override
  late final GeneratedColumn<String> snapshotUnit = GeneratedColumn<String>(
    'snapshot_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotItemIconKeyMeta =
      const VerificationMeta('snapshotItemIconKey');
  @override
  late final GeneratedColumn<String> snapshotItemIconKey =
      GeneratedColumn<String>(
        'snapshot_item_icon_key',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snapshotItemColorTokenMeta =
      const VerificationMeta('snapshotItemColorToken');
  @override
  late final GeneratedColumn<String> snapshotItemColorToken =
      GeneratedColumn<String>(
        'snapshot_item_color_token',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _itemTitleSnapshotMeta = const VerificationMeta(
    'itemTitleSnapshot',
  );
  @override
  late final GeneratedColumn<String> itemTitleSnapshot =
      GeneratedColumn<String>(
        'item_title_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _categoryNameSnapshotMeta =
      const VerificationMeta('categoryNameSnapshot');
  @override
  late final GeneratedColumn<String> categoryNameSnapshot =
      GeneratedColumn<String>(
        'category_name_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _iconKeySnapshotMeta = const VerificationMeta(
    'iconKeySnapshot',
  );
  @override
  late final GeneratedColumn<String> iconKeySnapshot = GeneratedColumn<String>(
    'icon_key_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenSnapshotMeta =
      const VerificationMeta('colorTokenSnapshot');
  @override
  late final GeneratedColumn<String> colorTokenSnapshot =
      GeneratedColumn<String>(
        'color_token_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _trackerTypeSnapshotMeta =
      const VerificationMeta('trackerTypeSnapshot');
  @override
  late final GeneratedColumn<String> trackerTypeSnapshot =
      GeneratedColumn<String>(
        'tracker_type_snapshot',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(GunahStatus.notMarked.value),
  );
  static const VerificationMeta _resistanceCountMeta = const VerificationMeta(
    'resistanceCount',
  );
  @override
  late final GeneratedColumn<int> resistanceCount = GeneratedColumn<int>(
    'resistance_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPrivateMeta = const VerificationMeta(
    'isPrivate',
  );
  @override
  late final GeneratedColumn<bool> isPrivate = GeneratedColumn<bool>(
    'is_private',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_private" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    status,
    resistanceCount,
    note,
    isPrivate,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gunah_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<GunahLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('tracker_item_id')) {
      context.handle(
        _trackerItemIdMeta,
        trackerItemId.isAcceptableOrUnknown(
          data['tracker_item_id']!,
          _trackerItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_trackerItemIdMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('snapshot_item_title')) {
      context.handle(
        _snapshotItemTitleMeta,
        snapshotItemTitle.isAcceptableOrUnknown(
          data['snapshot_item_title']!,
          _snapshotItemTitleMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_description')) {
      context.handle(
        _snapshotItemDescriptionMeta,
        snapshotItemDescription.isAcceptableOrUnknown(
          data['snapshot_item_description']!,
          _snapshotItemDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_id')) {
      context.handle(
        _snapshotItemCategoryIdMeta,
        snapshotItemCategoryId.isAcceptableOrUnknown(
          data['snapshot_item_category_id']!,
          _snapshotItemCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_category_name')) {
      context.handle(
        _snapshotItemCategoryNameMeta,
        snapshotItemCategoryName.isAcceptableOrUnknown(
          data['snapshot_item_category_name']!,
          _snapshotItemCategoryNameMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_icon_key')) {
      context.handle(
        _snapshotCategoryIconKeyMeta,
        snapshotCategoryIconKey.isAcceptableOrUnknown(
          data['snapshot_category_icon_key']!,
          _snapshotCategoryIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_category_color_token')) {
      context.handle(
        _snapshotCategoryColorTokenMeta,
        snapshotCategoryColorToken.isAcceptableOrUnknown(
          data['snapshot_category_color_token']!,
          _snapshotCategoryColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_tracker_type')) {
      context.handle(
        _snapshotTrackerTypeMeta,
        snapshotTrackerType.isAcceptableOrUnknown(
          data['snapshot_tracker_type']!,
          _snapshotTrackerTypeMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_target_value')) {
      context.handle(
        _snapshotTargetValueMeta,
        snapshotTargetValue.isAcceptableOrUnknown(
          data['snapshot_target_value']!,
          _snapshotTargetValueMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_unit')) {
      context.handle(
        _snapshotUnitMeta,
        snapshotUnit.isAcceptableOrUnknown(
          data['snapshot_unit']!,
          _snapshotUnitMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_icon_key')) {
      context.handle(
        _snapshotItemIconKeyMeta,
        snapshotItemIconKey.isAcceptableOrUnknown(
          data['snapshot_item_icon_key']!,
          _snapshotItemIconKeyMeta,
        ),
      );
    }
    if (data.containsKey('snapshot_item_color_token')) {
      context.handle(
        _snapshotItemColorTokenMeta,
        snapshotItemColorToken.isAcceptableOrUnknown(
          data['snapshot_item_color_token']!,
          _snapshotItemColorTokenMeta,
        ),
      );
    }
    if (data.containsKey('item_title_snapshot')) {
      context.handle(
        _itemTitleSnapshotMeta,
        itemTitleSnapshot.isAcceptableOrUnknown(
          data['item_title_snapshot']!,
          _itemTitleSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('category_name_snapshot')) {
      context.handle(
        _categoryNameSnapshotMeta,
        categoryNameSnapshot.isAcceptableOrUnknown(
          data['category_name_snapshot']!,
          _categoryNameSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('icon_key_snapshot')) {
      context.handle(
        _iconKeySnapshotMeta,
        iconKeySnapshot.isAcceptableOrUnknown(
          data['icon_key_snapshot']!,
          _iconKeySnapshotMeta,
        ),
      );
    }
    if (data.containsKey('color_token_snapshot')) {
      context.handle(
        _colorTokenSnapshotMeta,
        colorTokenSnapshot.isAcceptableOrUnknown(
          data['color_token_snapshot']!,
          _colorTokenSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('tracker_type_snapshot')) {
      context.handle(
        _trackerTypeSnapshotMeta,
        trackerTypeSnapshot.isAcceptableOrUnknown(
          data['tracker_type_snapshot']!,
          _trackerTypeSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('resistance_count')) {
      context.handle(
        _resistanceCountMeta,
        resistanceCount.isAcceptableOrUnknown(
          data['resistance_count']!,
          _resistanceCountMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('is_private')) {
      context.handle(
        _isPrivateMeta,
        isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GunahLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GunahLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      trackerItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_item_id'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      snapshotItemTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_title'],
      ),
      snapshotItemDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_description'],
      ),
      snapshotItemCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_id'],
      ),
      snapshotItemCategoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_category_name'],
      ),
      snapshotCategoryIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_icon_key'],
      ),
      snapshotCategoryColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_category_color_token'],
      ),
      snapshotTrackerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_tracker_type'],
      ),
      snapshotTargetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}snapshot_target_value'],
      ),
      snapshotUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_unit'],
      ),
      snapshotItemIconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_icon_key'],
      ),
      snapshotItemColorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_item_color_token'],
      ),
      itemTitleSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_title_snapshot'],
      ),
      categoryNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name_snapshot'],
      ),
      iconKeySnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key_snapshot'],
      ),
      colorTokenSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token_snapshot'],
      ),
      trackerTypeSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracker_type_snapshot'],
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      resistanceCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resistance_count'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      isPrivate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_private'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $GunahLogsTable createAlias(String alias) {
    return $GunahLogsTable(attachedDatabase, alias);
  }
}

class GunahLog extends DataClass implements Insertable<GunahLog> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String trackerItemId;
  final DateTime logDate;
  final String? snapshotItemTitle;
  final String? snapshotItemDescription;
  final String? snapshotItemCategoryId;
  final String? snapshotItemCategoryName;
  final String? snapshotCategoryIconKey;
  final String? snapshotCategoryColorToken;
  final String? snapshotTrackerType;
  final double? snapshotTargetValue;
  final String? snapshotUnit;
  final String? snapshotItemIconKey;
  final String? snapshotItemColorToken;
  final String? itemTitleSnapshot;
  final String? categoryNameSnapshot;
  final String? iconKeySnapshot;
  final String? colorTokenSnapshot;
  final String? trackerTypeSnapshot;
  final DateTime? loggedAt;
  final DateTime? completedAt;
  final String status;
  final int? resistanceCount;
  final String? note;
  final bool isPrivate;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const GunahLog({
    required this.id,
    this.remoteId,
    this.userId,
    required this.trackerItemId,
    required this.logDate,
    this.snapshotItemTitle,
    this.snapshotItemDescription,
    this.snapshotItemCategoryId,
    this.snapshotItemCategoryName,
    this.snapshotCategoryIconKey,
    this.snapshotCategoryColorToken,
    this.snapshotTrackerType,
    this.snapshotTargetValue,
    this.snapshotUnit,
    this.snapshotItemIconKey,
    this.snapshotItemColorToken,
    this.itemTitleSnapshot,
    this.categoryNameSnapshot,
    this.iconKeySnapshot,
    this.colorTokenSnapshot,
    this.trackerTypeSnapshot,
    this.loggedAt,
    this.completedAt,
    required this.status,
    this.resistanceCount,
    this.note,
    required this.isPrivate,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['tracker_item_id'] = Variable<String>(trackerItemId);
    map['log_date'] = Variable<DateTime>(logDate);
    if (!nullToAbsent || snapshotItemTitle != null) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle);
    }
    if (!nullToAbsent || snapshotItemDescription != null) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryId != null) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId,
      );
    }
    if (!nullToAbsent || snapshotItemCategoryName != null) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName,
      );
    }
    if (!nullToAbsent || snapshotCategoryIconKey != null) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey,
      );
    }
    if (!nullToAbsent || snapshotCategoryColorToken != null) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken,
      );
    }
    if (!nullToAbsent || snapshotTrackerType != null) {
      map['snapshot_tracker_type'] = Variable<String>(snapshotTrackerType);
    }
    if (!nullToAbsent || snapshotTargetValue != null) {
      map['snapshot_target_value'] = Variable<double>(snapshotTargetValue);
    }
    if (!nullToAbsent || snapshotUnit != null) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit);
    }
    if (!nullToAbsent || snapshotItemIconKey != null) {
      map['snapshot_item_icon_key'] = Variable<String>(snapshotItemIconKey);
    }
    if (!nullToAbsent || snapshotItemColorToken != null) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken,
      );
    }
    if (!nullToAbsent || itemTitleSnapshot != null) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot);
    }
    if (!nullToAbsent || categoryNameSnapshot != null) {
      map['category_name_snapshot'] = Variable<String>(categoryNameSnapshot);
    }
    if (!nullToAbsent || iconKeySnapshot != null) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot);
    }
    if (!nullToAbsent || colorTokenSnapshot != null) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot);
    }
    if (!nullToAbsent || trackerTypeSnapshot != null) {
      map['tracker_type_snapshot'] = Variable<String>(trackerTypeSnapshot);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || resistanceCount != null) {
      map['resistance_count'] = Variable<int>(resistanceCount);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['is_private'] = Variable<bool>(isPrivate);
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  GunahLogsCompanion toCompanion(bool nullToAbsent) {
    return GunahLogsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      trackerItemId: Value(trackerItemId),
      logDate: Value(logDate),
      snapshotItemTitle: snapshotItemTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemTitle),
      snapshotItemDescription: snapshotItemDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemDescription),
      snapshotItemCategoryId: snapshotItemCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryId),
      snapshotItemCategoryName: snapshotItemCategoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemCategoryName),
      snapshotCategoryIconKey: snapshotCategoryIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryIconKey),
      snapshotCategoryColorToken:
          snapshotCategoryColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotCategoryColorToken),
      snapshotTrackerType: snapshotTrackerType == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTrackerType),
      snapshotTargetValue: snapshotTargetValue == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotTargetValue),
      snapshotUnit: snapshotUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotUnit),
      snapshotItemIconKey: snapshotItemIconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemIconKey),
      snapshotItemColorToken: snapshotItemColorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotItemColorToken),
      itemTitleSnapshot: itemTitleSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(itemTitleSnapshot),
      categoryNameSnapshot: categoryNameSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryNameSnapshot),
      iconKeySnapshot: iconKeySnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(iconKeySnapshot),
      colorTokenSnapshot: colorTokenSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(colorTokenSnapshot),
      trackerTypeSnapshot: trackerTypeSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(trackerTypeSnapshot),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      status: Value(status),
      resistanceCount: resistanceCount == null && nullToAbsent
          ? const Value.absent()
          : Value(resistanceCount),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      isPrivate: Value(isPrivate),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory GunahLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GunahLog(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      trackerItemId: serializer.fromJson<String>(json['trackerItemId']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      snapshotItemTitle: serializer.fromJson<String?>(
        json['snapshotItemTitle'],
      ),
      snapshotItemDescription: serializer.fromJson<String?>(
        json['snapshotItemDescription'],
      ),
      snapshotItemCategoryId: serializer.fromJson<String?>(
        json['snapshotItemCategoryId'],
      ),
      snapshotItemCategoryName: serializer.fromJson<String?>(
        json['snapshotItemCategoryName'],
      ),
      snapshotCategoryIconKey: serializer.fromJson<String?>(
        json['snapshotCategoryIconKey'],
      ),
      snapshotCategoryColorToken: serializer.fromJson<String?>(
        json['snapshotCategoryColorToken'],
      ),
      snapshotTrackerType: serializer.fromJson<String?>(
        json['snapshotTrackerType'],
      ),
      snapshotTargetValue: serializer.fromJson<double?>(
        json['snapshotTargetValue'],
      ),
      snapshotUnit: serializer.fromJson<String?>(json['snapshotUnit']),
      snapshotItemIconKey: serializer.fromJson<String?>(
        json['snapshotItemIconKey'],
      ),
      snapshotItemColorToken: serializer.fromJson<String?>(
        json['snapshotItemColorToken'],
      ),
      itemTitleSnapshot: serializer.fromJson<String?>(
        json['itemTitleSnapshot'],
      ),
      categoryNameSnapshot: serializer.fromJson<String?>(
        json['categoryNameSnapshot'],
      ),
      iconKeySnapshot: serializer.fromJson<String?>(json['iconKeySnapshot']),
      colorTokenSnapshot: serializer.fromJson<String?>(
        json['colorTokenSnapshot'],
      ),
      trackerTypeSnapshot: serializer.fromJson<String?>(
        json['trackerTypeSnapshot'],
      ),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      status: serializer.fromJson<String>(json['status']),
      resistanceCount: serializer.fromJson<int?>(json['resistanceCount']),
      note: serializer.fromJson<String?>(json['note']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'trackerItemId': serializer.toJson<String>(trackerItemId),
      'logDate': serializer.toJson<DateTime>(logDate),
      'snapshotItemTitle': serializer.toJson<String?>(snapshotItemTitle),
      'snapshotItemDescription': serializer.toJson<String?>(
        snapshotItemDescription,
      ),
      'snapshotItemCategoryId': serializer.toJson<String?>(
        snapshotItemCategoryId,
      ),
      'snapshotItemCategoryName': serializer.toJson<String?>(
        snapshotItemCategoryName,
      ),
      'snapshotCategoryIconKey': serializer.toJson<String?>(
        snapshotCategoryIconKey,
      ),
      'snapshotCategoryColorToken': serializer.toJson<String?>(
        snapshotCategoryColorToken,
      ),
      'snapshotTrackerType': serializer.toJson<String?>(snapshotTrackerType),
      'snapshotTargetValue': serializer.toJson<double?>(snapshotTargetValue),
      'snapshotUnit': serializer.toJson<String?>(snapshotUnit),
      'snapshotItemIconKey': serializer.toJson<String?>(snapshotItemIconKey),
      'snapshotItemColorToken': serializer.toJson<String?>(
        snapshotItemColorToken,
      ),
      'itemTitleSnapshot': serializer.toJson<String?>(itemTitleSnapshot),
      'categoryNameSnapshot': serializer.toJson<String?>(categoryNameSnapshot),
      'iconKeySnapshot': serializer.toJson<String?>(iconKeySnapshot),
      'colorTokenSnapshot': serializer.toJson<String?>(colorTokenSnapshot),
      'trackerTypeSnapshot': serializer.toJson<String?>(trackerTypeSnapshot),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'status': serializer.toJson<String>(status),
      'resistanceCount': serializer.toJson<int?>(resistanceCount),
      'note': serializer.toJson<String?>(note),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  GunahLog copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? trackerItemId,
    DateTime? logDate,
    Value<String?> snapshotItemTitle = const Value.absent(),
    Value<String?> snapshotItemDescription = const Value.absent(),
    Value<String?> snapshotItemCategoryId = const Value.absent(),
    Value<String?> snapshotItemCategoryName = const Value.absent(),
    Value<String?> snapshotCategoryIconKey = const Value.absent(),
    Value<String?> snapshotCategoryColorToken = const Value.absent(),
    Value<String?> snapshotTrackerType = const Value.absent(),
    Value<double?> snapshotTargetValue = const Value.absent(),
    Value<String?> snapshotUnit = const Value.absent(),
    Value<String?> snapshotItemIconKey = const Value.absent(),
    Value<String?> snapshotItemColorToken = const Value.absent(),
    Value<String?> itemTitleSnapshot = const Value.absent(),
    Value<String?> categoryNameSnapshot = const Value.absent(),
    Value<String?> iconKeySnapshot = const Value.absent(),
    Value<String?> colorTokenSnapshot = const Value.absent(),
    Value<String?> trackerTypeSnapshot = const Value.absent(),
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    String? status,
    Value<int?> resistanceCount = const Value.absent(),
    Value<String?> note = const Value.absent(),
    bool? isPrivate,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => GunahLog(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    trackerItemId: trackerItemId ?? this.trackerItemId,
    logDate: logDate ?? this.logDate,
    snapshotItemTitle: snapshotItemTitle.present
        ? snapshotItemTitle.value
        : this.snapshotItemTitle,
    snapshotItemDescription: snapshotItemDescription.present
        ? snapshotItemDescription.value
        : this.snapshotItemDescription,
    snapshotItemCategoryId: snapshotItemCategoryId.present
        ? snapshotItemCategoryId.value
        : this.snapshotItemCategoryId,
    snapshotItemCategoryName: snapshotItemCategoryName.present
        ? snapshotItemCategoryName.value
        : this.snapshotItemCategoryName,
    snapshotCategoryIconKey: snapshotCategoryIconKey.present
        ? snapshotCategoryIconKey.value
        : this.snapshotCategoryIconKey,
    snapshotCategoryColorToken: snapshotCategoryColorToken.present
        ? snapshotCategoryColorToken.value
        : this.snapshotCategoryColorToken,
    snapshotTrackerType: snapshotTrackerType.present
        ? snapshotTrackerType.value
        : this.snapshotTrackerType,
    snapshotTargetValue: snapshotTargetValue.present
        ? snapshotTargetValue.value
        : this.snapshotTargetValue,
    snapshotUnit: snapshotUnit.present ? snapshotUnit.value : this.snapshotUnit,
    snapshotItemIconKey: snapshotItemIconKey.present
        ? snapshotItemIconKey.value
        : this.snapshotItemIconKey,
    snapshotItemColorToken: snapshotItemColorToken.present
        ? snapshotItemColorToken.value
        : this.snapshotItemColorToken,
    itemTitleSnapshot: itemTitleSnapshot.present
        ? itemTitleSnapshot.value
        : this.itemTitleSnapshot,
    categoryNameSnapshot: categoryNameSnapshot.present
        ? categoryNameSnapshot.value
        : this.categoryNameSnapshot,
    iconKeySnapshot: iconKeySnapshot.present
        ? iconKeySnapshot.value
        : this.iconKeySnapshot,
    colorTokenSnapshot: colorTokenSnapshot.present
        ? colorTokenSnapshot.value
        : this.colorTokenSnapshot,
    trackerTypeSnapshot: trackerTypeSnapshot.present
        ? trackerTypeSnapshot.value
        : this.trackerTypeSnapshot,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    status: status ?? this.status,
    resistanceCount: resistanceCount.present
        ? resistanceCount.value
        : this.resistanceCount,
    note: note.present ? note.value : this.note,
    isPrivate: isPrivate ?? this.isPrivate,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  GunahLog copyWithCompanion(GunahLogsCompanion data) {
    return GunahLog(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      trackerItemId: data.trackerItemId.present
          ? data.trackerItemId.value
          : this.trackerItemId,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      snapshotItemTitle: data.snapshotItemTitle.present
          ? data.snapshotItemTitle.value
          : this.snapshotItemTitle,
      snapshotItemDescription: data.snapshotItemDescription.present
          ? data.snapshotItemDescription.value
          : this.snapshotItemDescription,
      snapshotItemCategoryId: data.snapshotItemCategoryId.present
          ? data.snapshotItemCategoryId.value
          : this.snapshotItemCategoryId,
      snapshotItemCategoryName: data.snapshotItemCategoryName.present
          ? data.snapshotItemCategoryName.value
          : this.snapshotItemCategoryName,
      snapshotCategoryIconKey: data.snapshotCategoryIconKey.present
          ? data.snapshotCategoryIconKey.value
          : this.snapshotCategoryIconKey,
      snapshotCategoryColorToken: data.snapshotCategoryColorToken.present
          ? data.snapshotCategoryColorToken.value
          : this.snapshotCategoryColorToken,
      snapshotTrackerType: data.snapshotTrackerType.present
          ? data.snapshotTrackerType.value
          : this.snapshotTrackerType,
      snapshotTargetValue: data.snapshotTargetValue.present
          ? data.snapshotTargetValue.value
          : this.snapshotTargetValue,
      snapshotUnit: data.snapshotUnit.present
          ? data.snapshotUnit.value
          : this.snapshotUnit,
      snapshotItemIconKey: data.snapshotItemIconKey.present
          ? data.snapshotItemIconKey.value
          : this.snapshotItemIconKey,
      snapshotItemColorToken: data.snapshotItemColorToken.present
          ? data.snapshotItemColorToken.value
          : this.snapshotItemColorToken,
      itemTitleSnapshot: data.itemTitleSnapshot.present
          ? data.itemTitleSnapshot.value
          : this.itemTitleSnapshot,
      categoryNameSnapshot: data.categoryNameSnapshot.present
          ? data.categoryNameSnapshot.value
          : this.categoryNameSnapshot,
      iconKeySnapshot: data.iconKeySnapshot.present
          ? data.iconKeySnapshot.value
          : this.iconKeySnapshot,
      colorTokenSnapshot: data.colorTokenSnapshot.present
          ? data.colorTokenSnapshot.value
          : this.colorTokenSnapshot,
      trackerTypeSnapshot: data.trackerTypeSnapshot.present
          ? data.trackerTypeSnapshot.value
          : this.trackerTypeSnapshot,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      status: data.status.present ? data.status.value : this.status,
      resistanceCount: data.resistanceCount.present
          ? data.resistanceCount.value
          : this.resistanceCount,
      note: data.note.present ? data.note.value : this.note,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GunahLog(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('status: $status, ')
          ..write('resistanceCount: $resistanceCount, ')
          ..write('note: $note, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    trackerItemId,
    logDate,
    snapshotItemTitle,
    snapshotItemDescription,
    snapshotItemCategoryId,
    snapshotItemCategoryName,
    snapshotCategoryIconKey,
    snapshotCategoryColorToken,
    snapshotTrackerType,
    snapshotTargetValue,
    snapshotUnit,
    snapshotItemIconKey,
    snapshotItemColorToken,
    itemTitleSnapshot,
    categoryNameSnapshot,
    iconKeySnapshot,
    colorTokenSnapshot,
    trackerTypeSnapshot,
    loggedAt,
    completedAt,
    status,
    resistanceCount,
    note,
    isPrivate,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GunahLog &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.trackerItemId == this.trackerItemId &&
          other.logDate == this.logDate &&
          other.snapshotItemTitle == this.snapshotItemTitle &&
          other.snapshotItemDescription == this.snapshotItemDescription &&
          other.snapshotItemCategoryId == this.snapshotItemCategoryId &&
          other.snapshotItemCategoryName == this.snapshotItemCategoryName &&
          other.snapshotCategoryIconKey == this.snapshotCategoryIconKey &&
          other.snapshotCategoryColorToken == this.snapshotCategoryColorToken &&
          other.snapshotTrackerType == this.snapshotTrackerType &&
          other.snapshotTargetValue == this.snapshotTargetValue &&
          other.snapshotUnit == this.snapshotUnit &&
          other.snapshotItemIconKey == this.snapshotItemIconKey &&
          other.snapshotItemColorToken == this.snapshotItemColorToken &&
          other.itemTitleSnapshot == this.itemTitleSnapshot &&
          other.categoryNameSnapshot == this.categoryNameSnapshot &&
          other.iconKeySnapshot == this.iconKeySnapshot &&
          other.colorTokenSnapshot == this.colorTokenSnapshot &&
          other.trackerTypeSnapshot == this.trackerTypeSnapshot &&
          other.loggedAt == this.loggedAt &&
          other.completedAt == this.completedAt &&
          other.status == this.status &&
          other.resistanceCount == this.resistanceCount &&
          other.note == this.note &&
          other.isPrivate == this.isPrivate &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class GunahLogsCompanion extends UpdateCompanion<GunahLog> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> trackerItemId;
  final Value<DateTime> logDate;
  final Value<String?> snapshotItemTitle;
  final Value<String?> snapshotItemDescription;
  final Value<String?> snapshotItemCategoryId;
  final Value<String?> snapshotItemCategoryName;
  final Value<String?> snapshotCategoryIconKey;
  final Value<String?> snapshotCategoryColorToken;
  final Value<String?> snapshotTrackerType;
  final Value<double?> snapshotTargetValue;
  final Value<String?> snapshotUnit;
  final Value<String?> snapshotItemIconKey;
  final Value<String?> snapshotItemColorToken;
  final Value<String?> itemTitleSnapshot;
  final Value<String?> categoryNameSnapshot;
  final Value<String?> iconKeySnapshot;
  final Value<String?> colorTokenSnapshot;
  final Value<String?> trackerTypeSnapshot;
  final Value<DateTime?> loggedAt;
  final Value<DateTime?> completedAt;
  final Value<String> status;
  final Value<int?> resistanceCount;
  final Value<String?> note;
  final Value<bool> isPrivate;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const GunahLogsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.trackerItemId = const Value.absent(),
    this.logDate = const Value.absent(),
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.resistanceCount = const Value.absent(),
    this.note = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GunahLogsCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String trackerItemId,
    required DateTime logDate,
    this.snapshotItemTitle = const Value.absent(),
    this.snapshotItemDescription = const Value.absent(),
    this.snapshotItemCategoryId = const Value.absent(),
    this.snapshotItemCategoryName = const Value.absent(),
    this.snapshotCategoryIconKey = const Value.absent(),
    this.snapshotCategoryColorToken = const Value.absent(),
    this.snapshotTrackerType = const Value.absent(),
    this.snapshotTargetValue = const Value.absent(),
    this.snapshotUnit = const Value.absent(),
    this.snapshotItemIconKey = const Value.absent(),
    this.snapshotItemColorToken = const Value.absent(),
    this.itemTitleSnapshot = const Value.absent(),
    this.categoryNameSnapshot = const Value.absent(),
    this.iconKeySnapshot = const Value.absent(),
    this.colorTokenSnapshot = const Value.absent(),
    this.trackerTypeSnapshot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.resistanceCount = const Value.absent(),
    this.note = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trackerItemId = Value(trackerItemId),
       logDate = Value(logDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<GunahLog> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? trackerItemId,
    Expression<DateTime>? logDate,
    Expression<String>? snapshotItemTitle,
    Expression<String>? snapshotItemDescription,
    Expression<String>? snapshotItemCategoryId,
    Expression<String>? snapshotItemCategoryName,
    Expression<String>? snapshotCategoryIconKey,
    Expression<String>? snapshotCategoryColorToken,
    Expression<String>? snapshotTrackerType,
    Expression<double>? snapshotTargetValue,
    Expression<String>? snapshotUnit,
    Expression<String>? snapshotItemIconKey,
    Expression<String>? snapshotItemColorToken,
    Expression<String>? itemTitleSnapshot,
    Expression<String>? categoryNameSnapshot,
    Expression<String>? iconKeySnapshot,
    Expression<String>? colorTokenSnapshot,
    Expression<String>? trackerTypeSnapshot,
    Expression<DateTime>? loggedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? status,
    Expression<int>? resistanceCount,
    Expression<String>? note,
    Expression<bool>? isPrivate,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (trackerItemId != null) 'tracker_item_id': trackerItemId,
      if (logDate != null) 'log_date': logDate,
      if (snapshotItemTitle != null) 'snapshot_item_title': snapshotItemTitle,
      if (snapshotItemDescription != null)
        'snapshot_item_description': snapshotItemDescription,
      if (snapshotItemCategoryId != null)
        'snapshot_item_category_id': snapshotItemCategoryId,
      if (snapshotItemCategoryName != null)
        'snapshot_item_category_name': snapshotItemCategoryName,
      if (snapshotCategoryIconKey != null)
        'snapshot_category_icon_key': snapshotCategoryIconKey,
      if (snapshotCategoryColorToken != null)
        'snapshot_category_color_token': snapshotCategoryColorToken,
      if (snapshotTrackerType != null)
        'snapshot_tracker_type': snapshotTrackerType,
      if (snapshotTargetValue != null)
        'snapshot_target_value': snapshotTargetValue,
      if (snapshotUnit != null) 'snapshot_unit': snapshotUnit,
      if (snapshotItemIconKey != null)
        'snapshot_item_icon_key': snapshotItemIconKey,
      if (snapshotItemColorToken != null)
        'snapshot_item_color_token': snapshotItemColorToken,
      if (itemTitleSnapshot != null) 'item_title_snapshot': itemTitleSnapshot,
      if (categoryNameSnapshot != null)
        'category_name_snapshot': categoryNameSnapshot,
      if (iconKeySnapshot != null) 'icon_key_snapshot': iconKeySnapshot,
      if (colorTokenSnapshot != null)
        'color_token_snapshot': colorTokenSnapshot,
      if (trackerTypeSnapshot != null)
        'tracker_type_snapshot': trackerTypeSnapshot,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (status != null) 'status': status,
      if (resistanceCount != null) 'resistance_count': resistanceCount,
      if (note != null) 'note': note,
      if (isPrivate != null) 'is_private': isPrivate,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GunahLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? trackerItemId,
    Value<DateTime>? logDate,
    Value<String?>? snapshotItemTitle,
    Value<String?>? snapshotItemDescription,
    Value<String?>? snapshotItemCategoryId,
    Value<String?>? snapshotItemCategoryName,
    Value<String?>? snapshotCategoryIconKey,
    Value<String?>? snapshotCategoryColorToken,
    Value<String?>? snapshotTrackerType,
    Value<double?>? snapshotTargetValue,
    Value<String?>? snapshotUnit,
    Value<String?>? snapshotItemIconKey,
    Value<String?>? snapshotItemColorToken,
    Value<String?>? itemTitleSnapshot,
    Value<String?>? categoryNameSnapshot,
    Value<String?>? iconKeySnapshot,
    Value<String?>? colorTokenSnapshot,
    Value<String?>? trackerTypeSnapshot,
    Value<DateTime?>? loggedAt,
    Value<DateTime?>? completedAt,
    Value<String>? status,
    Value<int?>? resistanceCount,
    Value<String?>? note,
    Value<bool>? isPrivate,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return GunahLogsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      trackerItemId: trackerItemId ?? this.trackerItemId,
      logDate: logDate ?? this.logDate,
      snapshotItemTitle: snapshotItemTitle ?? this.snapshotItemTitle,
      snapshotItemDescription:
          snapshotItemDescription ?? this.snapshotItemDescription,
      snapshotItemCategoryId:
          snapshotItemCategoryId ?? this.snapshotItemCategoryId,
      snapshotItemCategoryName:
          snapshotItemCategoryName ?? this.snapshotItemCategoryName,
      snapshotCategoryIconKey:
          snapshotCategoryIconKey ?? this.snapshotCategoryIconKey,
      snapshotCategoryColorToken:
          snapshotCategoryColorToken ?? this.snapshotCategoryColorToken,
      snapshotTrackerType: snapshotTrackerType ?? this.snapshotTrackerType,
      snapshotTargetValue: snapshotTargetValue ?? this.snapshotTargetValue,
      snapshotUnit: snapshotUnit ?? this.snapshotUnit,
      snapshotItemIconKey: snapshotItemIconKey ?? this.snapshotItemIconKey,
      snapshotItemColorToken:
          snapshotItemColorToken ?? this.snapshotItemColorToken,
      itemTitleSnapshot: itemTitleSnapshot ?? this.itemTitleSnapshot,
      categoryNameSnapshot: categoryNameSnapshot ?? this.categoryNameSnapshot,
      iconKeySnapshot: iconKeySnapshot ?? this.iconKeySnapshot,
      colorTokenSnapshot: colorTokenSnapshot ?? this.colorTokenSnapshot,
      trackerTypeSnapshot: trackerTypeSnapshot ?? this.trackerTypeSnapshot,
      loggedAt: loggedAt ?? this.loggedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      resistanceCount: resistanceCount ?? this.resistanceCount,
      note: note ?? this.note,
      isPrivate: isPrivate ?? this.isPrivate,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (trackerItemId.present) {
      map['tracker_item_id'] = Variable<String>(trackerItemId.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (snapshotItemTitle.present) {
      map['snapshot_item_title'] = Variable<String>(snapshotItemTitle.value);
    }
    if (snapshotItemDescription.present) {
      map['snapshot_item_description'] = Variable<String>(
        snapshotItemDescription.value,
      );
    }
    if (snapshotItemCategoryId.present) {
      map['snapshot_item_category_id'] = Variable<String>(
        snapshotItemCategoryId.value,
      );
    }
    if (snapshotItemCategoryName.present) {
      map['snapshot_item_category_name'] = Variable<String>(
        snapshotItemCategoryName.value,
      );
    }
    if (snapshotCategoryIconKey.present) {
      map['snapshot_category_icon_key'] = Variable<String>(
        snapshotCategoryIconKey.value,
      );
    }
    if (snapshotCategoryColorToken.present) {
      map['snapshot_category_color_token'] = Variable<String>(
        snapshotCategoryColorToken.value,
      );
    }
    if (snapshotTrackerType.present) {
      map['snapshot_tracker_type'] = Variable<String>(
        snapshotTrackerType.value,
      );
    }
    if (snapshotTargetValue.present) {
      map['snapshot_target_value'] = Variable<double>(
        snapshotTargetValue.value,
      );
    }
    if (snapshotUnit.present) {
      map['snapshot_unit'] = Variable<String>(snapshotUnit.value);
    }
    if (snapshotItemIconKey.present) {
      map['snapshot_item_icon_key'] = Variable<String>(
        snapshotItemIconKey.value,
      );
    }
    if (snapshotItemColorToken.present) {
      map['snapshot_item_color_token'] = Variable<String>(
        snapshotItemColorToken.value,
      );
    }
    if (itemTitleSnapshot.present) {
      map['item_title_snapshot'] = Variable<String>(itemTitleSnapshot.value);
    }
    if (categoryNameSnapshot.present) {
      map['category_name_snapshot'] = Variable<String>(
        categoryNameSnapshot.value,
      );
    }
    if (iconKeySnapshot.present) {
      map['icon_key_snapshot'] = Variable<String>(iconKeySnapshot.value);
    }
    if (colorTokenSnapshot.present) {
      map['color_token_snapshot'] = Variable<String>(colorTokenSnapshot.value);
    }
    if (trackerTypeSnapshot.present) {
      map['tracker_type_snapshot'] = Variable<String>(
        trackerTypeSnapshot.value,
      );
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (resistanceCount.present) {
      map['resistance_count'] = Variable<int>(resistanceCount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GunahLogsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('trackerItemId: $trackerItemId, ')
          ..write('logDate: $logDate, ')
          ..write('snapshotItemTitle: $snapshotItemTitle, ')
          ..write('snapshotItemDescription: $snapshotItemDescription, ')
          ..write('snapshotItemCategoryId: $snapshotItemCategoryId, ')
          ..write('snapshotItemCategoryName: $snapshotItemCategoryName, ')
          ..write('snapshotCategoryIconKey: $snapshotCategoryIconKey, ')
          ..write('snapshotCategoryColorToken: $snapshotCategoryColorToken, ')
          ..write('snapshotTrackerType: $snapshotTrackerType, ')
          ..write('snapshotTargetValue: $snapshotTargetValue, ')
          ..write('snapshotUnit: $snapshotUnit, ')
          ..write('snapshotItemIconKey: $snapshotItemIconKey, ')
          ..write('snapshotItemColorToken: $snapshotItemColorToken, ')
          ..write('itemTitleSnapshot: $itemTitleSnapshot, ')
          ..write('categoryNameSnapshot: $categoryNameSnapshot, ')
          ..write('iconKeySnapshot: $iconKeySnapshot, ')
          ..write('colorTokenSnapshot: $colorTokenSnapshot, ')
          ..write('trackerTypeSnapshot: $trackerTypeSnapshot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('status: $status, ')
          ..write('resistanceCount: $resistanceCount, ')
          ..write('note: $note, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DuaCategoriesTable extends DuaCategories
    with TableInfo<$DuaCategoriesTable, DuaCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DuaCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dua_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<DuaCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DuaCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DuaCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DuaCategoriesTable createAlias(String alias) {
    return $DuaCategoriesTable(attachedDatabase, alias);
  }
}

class DuaCategory extends DataClass implements Insertable<DuaCategory> {
  final String id;
  final String name;
  final String? description;
  final String iconKey;
  final String colorToken;
  final int sortOrder;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DuaCategory({
    required this.id,
    required this.name,
    this.description,
    required this.iconKey,
    required this.colorToken,
    required this.sortOrder,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['icon_key'] = Variable<String>(iconKey);
    map['color_token'] = Variable<String>(colorToken);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DuaCategoriesCompanion toCompanion(bool nullToAbsent) {
    return DuaCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      iconKey: Value(iconKey),
      colorToken: Value(colorToken),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DuaCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DuaCategory(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'iconKey': serializer.toJson<String>(iconKey),
      'colorToken': serializer.toJson<String>(colorToken),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DuaCategory copyWith({
    String? id,
    String? name,
    Value<String?> description = const Value.absent(),
    String? iconKey,
    String? colorToken,
    int? sortOrder,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DuaCategory(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    iconKey: iconKey ?? this.iconKey,
    colorToken: colorToken ?? this.colorToken,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DuaCategory copyWithCompanion(DuaCategoriesCompanion data) {
    return DuaCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DuaCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    iconKey,
    colorToken,
    sortOrder,
    isDefault,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DuaCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.iconKey == this.iconKey &&
          other.colorToken == this.colorToken &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DuaCategoriesCompanion extends UpdateCompanion<DuaCategory> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> description;
  final Value<String> iconKey;
  final Value<String> colorToken;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DuaCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DuaCategoriesCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    required String iconKey,
    required String colorToken,
    required int sortOrder,
    this.isDefault = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       iconKey = Value(iconKey),
       colorToken = Value(colorToken),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DuaCategory> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? iconKey,
    Expression<String>? colorToken,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorToken != null) 'color_token': colorToken,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DuaCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? description,
    Value<String>? iconKey,
    Value<String>? colorToken,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DuaCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorToken: colorToken ?? this.colorToken,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DuaCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DuaEntriesTable extends DuaEntries
    with TableInfo<$DuaEntriesTable, DuaEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DuaEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dua_categories (id)',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _arabicTextMeta = const VerificationMeta(
    'arabicText',
  );
  @override
  late final GeneratedColumn<String> arabicText = GeneratedColumn<String>(
    'arabic_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transliterationMeta = const VerificationMeta(
    'transliteration',
  );
  @override
  late final GeneratedColumn<String> transliteration = GeneratedColumn<String>(
    'transliteration',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _englishMeaningMeta = const VerificationMeta(
    'englishMeaning',
  );
  @override
  late final GeneratedColumn<String> englishMeaning = GeneratedColumn<String>(
    'english_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _banglaMeaningMeta = const VerificationMeta(
    'banglaMeaning',
  );
  @override
  late final GeneratedColumn<String> banglaMeaning = GeneratedColumn<String>(
    'bangla_meaning',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceReferenceMeta = const VerificationMeta(
    'sourceReference',
  );
  @override
  late final GeneratedColumn<String> sourceReference = GeneratedColumn<String>(
    'source_reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _benefitNoteMeta = const VerificationMeta(
    'benefitNote',
  );
  @override
  late final GeneratedColumn<String> benefitNote = GeneratedColumn<String>(
    'benefit_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    categoryId,
    title,
    arabicText,
    transliteration,
    englishMeaning,
    banglaMeaning,
    sourceReference,
    benefitNote,
    sortOrder,
    isDefault,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dua_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DuaEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('arabic_text')) {
      context.handle(
        _arabicTextMeta,
        arabicText.isAcceptableOrUnknown(data['arabic_text']!, _arabicTextMeta),
      );
    } else if (isInserting) {
      context.missing(_arabicTextMeta);
    }
    if (data.containsKey('transliteration')) {
      context.handle(
        _transliterationMeta,
        transliteration.isAcceptableOrUnknown(
          data['transliteration']!,
          _transliterationMeta,
        ),
      );
    }
    if (data.containsKey('english_meaning')) {
      context.handle(
        _englishMeaningMeta,
        englishMeaning.isAcceptableOrUnknown(
          data['english_meaning']!,
          _englishMeaningMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_englishMeaningMeta);
    }
    if (data.containsKey('bangla_meaning')) {
      context.handle(
        _banglaMeaningMeta,
        banglaMeaning.isAcceptableOrUnknown(
          data['bangla_meaning']!,
          _banglaMeaningMeta,
        ),
      );
    }
    if (data.containsKey('source_reference')) {
      context.handle(
        _sourceReferenceMeta,
        sourceReference.isAcceptableOrUnknown(
          data['source_reference']!,
          _sourceReferenceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceReferenceMeta);
    }
    if (data.containsKey('benefit_note')) {
      context.handle(
        _benefitNoteMeta,
        benefitNote.isAcceptableOrUnknown(
          data['benefit_note']!,
          _benefitNoteMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DuaEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DuaEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      arabicText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arabic_text'],
      )!,
      transliteration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transliteration'],
      ),
      englishMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}english_meaning'],
      )!,
      banglaMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bangla_meaning'],
      ),
      sourceReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_reference'],
      )!,
      benefitNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}benefit_note'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DuaEntriesTable createAlias(String alias) {
    return $DuaEntriesTable(attachedDatabase, alias);
  }
}

class DuaEntry extends DataClass implements Insertable<DuaEntry> {
  final String id;
  final String categoryId;
  final String title;
  final String arabicText;
  final String? transliteration;
  final String englishMeaning;
  final String? banglaMeaning;
  final String sourceReference;
  final String? benefitNote;
  final int sortOrder;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DuaEntry({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.arabicText,
    this.transliteration,
    required this.englishMeaning,
    this.banglaMeaning,
    required this.sourceReference,
    this.benefitNote,
    required this.sortOrder,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['category_id'] = Variable<String>(categoryId);
    map['title'] = Variable<String>(title);
    map['arabic_text'] = Variable<String>(arabicText);
    if (!nullToAbsent || transliteration != null) {
      map['transliteration'] = Variable<String>(transliteration);
    }
    map['english_meaning'] = Variable<String>(englishMeaning);
    if (!nullToAbsent || banglaMeaning != null) {
      map['bangla_meaning'] = Variable<String>(banglaMeaning);
    }
    map['source_reference'] = Variable<String>(sourceReference);
    if (!nullToAbsent || benefitNote != null) {
      map['benefit_note'] = Variable<String>(benefitNote);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DuaEntriesCompanion toCompanion(bool nullToAbsent) {
    return DuaEntriesCompanion(
      id: Value(id),
      categoryId: Value(categoryId),
      title: Value(title),
      arabicText: Value(arabicText),
      transliteration: transliteration == null && nullToAbsent
          ? const Value.absent()
          : Value(transliteration),
      englishMeaning: Value(englishMeaning),
      banglaMeaning: banglaMeaning == null && nullToAbsent
          ? const Value.absent()
          : Value(banglaMeaning),
      sourceReference: Value(sourceReference),
      benefitNote: benefitNote == null && nullToAbsent
          ? const Value.absent()
          : Value(benefitNote),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DuaEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DuaEntry(
      id: serializer.fromJson<String>(json['id']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      title: serializer.fromJson<String>(json['title']),
      arabicText: serializer.fromJson<String>(json['arabicText']),
      transliteration: serializer.fromJson<String?>(json['transliteration']),
      englishMeaning: serializer.fromJson<String>(json['englishMeaning']),
      banglaMeaning: serializer.fromJson<String?>(json['banglaMeaning']),
      sourceReference: serializer.fromJson<String>(json['sourceReference']),
      benefitNote: serializer.fromJson<String?>(json['benefitNote']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'categoryId': serializer.toJson<String>(categoryId),
      'title': serializer.toJson<String>(title),
      'arabicText': serializer.toJson<String>(arabicText),
      'transliteration': serializer.toJson<String?>(transliteration),
      'englishMeaning': serializer.toJson<String>(englishMeaning),
      'banglaMeaning': serializer.toJson<String?>(banglaMeaning),
      'sourceReference': serializer.toJson<String>(sourceReference),
      'benefitNote': serializer.toJson<String?>(benefitNote),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DuaEntry copyWith({
    String? id,
    String? categoryId,
    String? title,
    String? arabicText,
    Value<String?> transliteration = const Value.absent(),
    String? englishMeaning,
    Value<String?> banglaMeaning = const Value.absent(),
    String? sourceReference,
    Value<String?> benefitNote = const Value.absent(),
    int? sortOrder,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => DuaEntry(
    id: id ?? this.id,
    categoryId: categoryId ?? this.categoryId,
    title: title ?? this.title,
    arabicText: arabicText ?? this.arabicText,
    transliteration: transliteration.present
        ? transliteration.value
        : this.transliteration,
    englishMeaning: englishMeaning ?? this.englishMeaning,
    banglaMeaning: banglaMeaning.present
        ? banglaMeaning.value
        : this.banglaMeaning,
    sourceReference: sourceReference ?? this.sourceReference,
    benefitNote: benefitNote.present ? benefitNote.value : this.benefitNote,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DuaEntry copyWithCompanion(DuaEntriesCompanion data) {
    return DuaEntry(
      id: data.id.present ? data.id.value : this.id,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      title: data.title.present ? data.title.value : this.title,
      arabicText: data.arabicText.present
          ? data.arabicText.value
          : this.arabicText,
      transliteration: data.transliteration.present
          ? data.transliteration.value
          : this.transliteration,
      englishMeaning: data.englishMeaning.present
          ? data.englishMeaning.value
          : this.englishMeaning,
      banglaMeaning: data.banglaMeaning.present
          ? data.banglaMeaning.value
          : this.banglaMeaning,
      sourceReference: data.sourceReference.present
          ? data.sourceReference.value
          : this.sourceReference,
      benefitNote: data.benefitNote.present
          ? data.benefitNote.value
          : this.benefitNote,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DuaEntry(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('title: $title, ')
          ..write('arabicText: $arabicText, ')
          ..write('transliteration: $transliteration, ')
          ..write('englishMeaning: $englishMeaning, ')
          ..write('banglaMeaning: $banglaMeaning, ')
          ..write('sourceReference: $sourceReference, ')
          ..write('benefitNote: $benefitNote, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    categoryId,
    title,
    arabicText,
    transliteration,
    englishMeaning,
    banglaMeaning,
    sourceReference,
    benefitNote,
    sortOrder,
    isDefault,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DuaEntry &&
          other.id == this.id &&
          other.categoryId == this.categoryId &&
          other.title == this.title &&
          other.arabicText == this.arabicText &&
          other.transliteration == this.transliteration &&
          other.englishMeaning == this.englishMeaning &&
          other.banglaMeaning == this.banglaMeaning &&
          other.sourceReference == this.sourceReference &&
          other.benefitNote == this.benefitNote &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DuaEntriesCompanion extends UpdateCompanion<DuaEntry> {
  final Value<String> id;
  final Value<String> categoryId;
  final Value<String> title;
  final Value<String> arabicText;
  final Value<String?> transliteration;
  final Value<String> englishMeaning;
  final Value<String?> banglaMeaning;
  final Value<String> sourceReference;
  final Value<String?> benefitNote;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DuaEntriesCompanion({
    this.id = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.title = const Value.absent(),
    this.arabicText = const Value.absent(),
    this.transliteration = const Value.absent(),
    this.englishMeaning = const Value.absent(),
    this.banglaMeaning = const Value.absent(),
    this.sourceReference = const Value.absent(),
    this.benefitNote = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DuaEntriesCompanion.insert({
    required String id,
    required String categoryId,
    required String title,
    required String arabicText,
    this.transliteration = const Value.absent(),
    required String englishMeaning,
    this.banglaMeaning = const Value.absent(),
    required String sourceReference,
    this.benefitNote = const Value.absent(),
    required int sortOrder,
    this.isDefault = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       categoryId = Value(categoryId),
       title = Value(title),
       arabicText = Value(arabicText),
       englishMeaning = Value(englishMeaning),
       sourceReference = Value(sourceReference),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DuaEntry> custom({
    Expression<String>? id,
    Expression<String>? categoryId,
    Expression<String>? title,
    Expression<String>? arabicText,
    Expression<String>? transliteration,
    Expression<String>? englishMeaning,
    Expression<String>? banglaMeaning,
    Expression<String>? sourceReference,
    Expression<String>? benefitNote,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categoryId != null) 'category_id': categoryId,
      if (title != null) 'title': title,
      if (arabicText != null) 'arabic_text': arabicText,
      if (transliteration != null) 'transliteration': transliteration,
      if (englishMeaning != null) 'english_meaning': englishMeaning,
      if (banglaMeaning != null) 'bangla_meaning': banglaMeaning,
      if (sourceReference != null) 'source_reference': sourceReference,
      if (benefitNote != null) 'benefit_note': benefitNote,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DuaEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? categoryId,
    Value<String>? title,
    Value<String>? arabicText,
    Value<String?>? transliteration,
    Value<String>? englishMeaning,
    Value<String?>? banglaMeaning,
    Value<String>? sourceReference,
    Value<String?>? benefitNote,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DuaEntriesCompanion(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      title: title ?? this.title,
      arabicText: arabicText ?? this.arabicText,
      transliteration: transliteration ?? this.transliteration,
      englishMeaning: englishMeaning ?? this.englishMeaning,
      banglaMeaning: banglaMeaning ?? this.banglaMeaning,
      sourceReference: sourceReference ?? this.sourceReference,
      benefitNote: benefitNote ?? this.benefitNote,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (arabicText.present) {
      map['arabic_text'] = Variable<String>(arabicText.value);
    }
    if (transliteration.present) {
      map['transliteration'] = Variable<String>(transliteration.value);
    }
    if (englishMeaning.present) {
      map['english_meaning'] = Variable<String>(englishMeaning.value);
    }
    if (banglaMeaning.present) {
      map['bangla_meaning'] = Variable<String>(banglaMeaning.value);
    }
    if (sourceReference.present) {
      map['source_reference'] = Variable<String>(sourceReference.value);
    }
    if (benefitNote.present) {
      map['benefit_note'] = Variable<String>(benefitNote.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DuaEntriesCompanion(')
          ..write('id: $id, ')
          ..write('categoryId: $categoryId, ')
          ..write('title: $title, ')
          ..write('arabicText: $arabicText, ')
          ..write('transliteration: $transliteration, ')
          ..write('englishMeaning: $englishMeaning, ')
          ..write('banglaMeaning: $banglaMeaning, ')
          ..write('sourceReference: $sourceReference, ')
          ..write('benefitNote: $benefitNote, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DuaUserStatesTable extends DuaUserStates
    with TableInfo<$DuaUserStatesTable, DuaUserState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DuaUserStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _duaIdMeta = const VerificationMeta('duaId');
  @override
  late final GeneratedColumn<String> duaId = GeneratedColumn<String>(
    'dua_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dua_entries (id)',
    ),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _personalNoteMeta = const VerificationMeta(
    'personalNote',
  );
  @override
  late final GeneratedColumn<String> personalNote = GeneratedColumn<String>(
    'personal_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    duaId,
    isFavorite,
    personalNote,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dua_user_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<DuaUserState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('dua_id')) {
      context.handle(
        _duaIdMeta,
        duaId.isAcceptableOrUnknown(data['dua_id']!, _duaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_duaIdMeta);
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('personal_note')) {
      context.handle(
        _personalNoteMeta,
        personalNote.isAcceptableOrUnknown(
          data['personal_note']!,
          _personalNoteMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DuaUserState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DuaUserState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      duaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dua_id'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      personalNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}personal_note'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $DuaUserStatesTable createAlias(String alias) {
    return $DuaUserStatesTable(attachedDatabase, alias);
  }
}

class DuaUserState extends DataClass implements Insertable<DuaUserState> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String duaId;
  final bool isFavorite;
  final String? personalNote;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const DuaUserState({
    required this.id,
    this.remoteId,
    this.userId,
    required this.duaId,
    required this.isFavorite,
    this.personalNote,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['dua_id'] = Variable<String>(duaId);
    map['is_favorite'] = Variable<bool>(isFavorite);
    if (!nullToAbsent || personalNote != null) {
      map['personal_note'] = Variable<String>(personalNote);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  DuaUserStatesCompanion toCompanion(bool nullToAbsent) {
    return DuaUserStatesCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      duaId: Value(duaId),
      isFavorite: Value(isFavorite),
      personalNote: personalNote == null && nullToAbsent
          ? const Value.absent()
          : Value(personalNote),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory DuaUserState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DuaUserState(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      duaId: serializer.fromJson<String>(json['duaId']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      personalNote: serializer.fromJson<String?>(json['personalNote']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'duaId': serializer.toJson<String>(duaId),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'personalNote': serializer.toJson<String?>(personalNote),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  DuaUserState copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? duaId,
    bool? isFavorite,
    Value<String?> personalNote = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => DuaUserState(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    duaId: duaId ?? this.duaId,
    isFavorite: isFavorite ?? this.isFavorite,
    personalNote: personalNote.present ? personalNote.value : this.personalNote,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  DuaUserState copyWithCompanion(DuaUserStatesCompanion data) {
    return DuaUserState(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      duaId: data.duaId.present ? data.duaId.value : this.duaId,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      personalNote: data.personalNote.present
          ? data.personalNote.value
          : this.personalNote,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DuaUserState(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('duaId: $duaId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('personalNote: $personalNote, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    remoteId,
    userId,
    duaId,
    isFavorite,
    personalNote,
    syncStatus,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DuaUserState &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.duaId == this.duaId &&
          other.isFavorite == this.isFavorite &&
          other.personalNote == this.personalNote &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class DuaUserStatesCompanion extends UpdateCompanion<DuaUserState> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> duaId;
  final Value<bool> isFavorite;
  final Value<String?> personalNote;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const DuaUserStatesCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.duaId = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.personalNote = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DuaUserStatesCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String duaId,
    this.isFavorite = const Value.absent(),
    this.personalNote = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       duaId = Value(duaId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DuaUserState> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? duaId,
    Expression<bool>? isFavorite,
    Expression<String>? personalNote,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (duaId != null) 'dua_id': duaId,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (personalNote != null) 'personal_note': personalNote,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DuaUserStatesCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? duaId,
    Value<bool>? isFavorite,
    Value<String?>? personalNote,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return DuaUserStatesCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      duaId: duaId ?? this.duaId,
      isFavorite: isFavorite ?? this.isFavorite,
      personalNote: personalNote ?? this.personalNote,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (duaId.present) {
      map['dua_id'] = Variable<String>(duaId.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (personalNote.present) {
      map['personal_note'] = Variable<String>(personalNote.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DuaUserStatesCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('duaId: $duaId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('personalNote: $personalNote, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderRulesTable extends ReminderRules
    with TableInfo<$ReminderRulesTable, ReminderRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetTypeMeta = const VerificationMeta(
    'targetType',
  );
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
    'target_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleKeyMeta = const VerificationMeta(
    'titleKey',
  );
  @override
  late final GeneratedColumn<String> titleKey = GeneratedColumn<String>(
    'title_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionKeyMeta = const VerificationMeta(
    'descriptionKey',
  );
  @override
  late final GeneratedColumn<String> descriptionKey = GeneratedColumn<String>(
    'description_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCoreMeta = const VerificationMeta('isCore');
  @override
  late final GeneratedColumn<bool> isCore = GeneratedColumn<bool>(
    'is_core',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_core" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _canDisableMeta = const VerificationMeta(
    'canDisable',
  );
  @override
  late final GeneratedColumn<bool> canDisable = GeneratedColumn<bool>(
    'can_disable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("can_disable" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deliveryModeMeta = const VerificationMeta(
    'deliveryMode',
  );
  @override
  late final GeneratedColumn<String> deliveryMode = GeneratedColumn<String>(
    'delivery_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(DeliveryMode.gentleBeep.value),
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fixedTimeMinutesMeta = const VerificationMeta(
    'fixedTimeMinutes',
  );
  @override
  late final GeneratedColumn<int> fixedTimeMinutes = GeneratedColumn<int>(
    'fixed_time_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offsetMinutesMeta = const VerificationMeta(
    'offsetMinutes',
  );
  @override
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
    'offset_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repeatDaysMeta = const VerificationMeta(
    'repeatDays',
  );
  @override
  late final GeneratedColumn<String> repeatDays = GeneratedColumn<String>(
    'repeat_days',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snoozePolicyMeta = const VerificationMeta(
    'snoozePolicy',
  );
  @override
  late final GeneratedColumn<String> snoozePolicy = GeneratedColumn<String>(
    'snooze_policy',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SnoozePolicy.disabled.value),
  );
  static const VerificationMeta _vibrationEnabledMeta = const VerificationMeta(
    'vibrationEnabled',
  );
  @override
  late final GeneratedColumn<bool> vibrationEnabled = GeneratedColumn<bool>(
    'vibration_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("vibration_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _soundKeyMeta = const VerificationMeta(
    'soundKey',
  );
  @override
  late final GeneratedColumn<String> soundKey = GeneratedColumn<String>(
    'sound_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduleTypeMeta = const VerificationMeta(
    'scheduleType',
  );
  @override
  late final GeneratedColumn<String> scheduleType = GeneratedColumn<String>(
    'schedule_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(ReminderScheduleType.fixedTime.value),
  );
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _minuteMeta = const VerificationMeta('minute');
  @override
  late final GeneratedColumn<int> minute = GeneratedColumn<int>(
    'minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _daysOfWeekMeta = const VerificationMeta(
    'daysOfWeek',
  );
  @override
  late final GeneratedColumn<String> daysOfWeek = GeneratedColumn<String>(
    'days_of_week',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorPrayerMeta = const VerificationMeta(
    'anchorPrayer',
  );
  @override
  late final GeneratedColumn<String> anchorPrayer = GeneratedColumn<String>(
    'anchor_prayer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorOffsetMeta = const VerificationMeta(
    'anchorOffset',
  );
  @override
  late final GeneratedColumn<int> anchorOffset = GeneratedColumn<int>(
    'anchor_offset',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _toneMeta = const VerificationMeta('tone');
  @override
  late final GeneratedColumn<String> tone = GeneratedColumn<String>(
    'tone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(ReminderTone.gentle.value),
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    userId,
    targetType,
    targetId,
    title,
    titleKey,
    descriptionKey,
    isCore,
    canDisable,
    deliveryMode,
    prayerName,
    fixedTimeMinutes,
    offsetMinutes,
    repeatDays,
    snoozePolicy,
    vibrationEnabled,
    soundKey,
    scheduleType,
    hour,
    minute,
    daysOfWeek,
    anchorPrayer,
    anchorOffset,
    tone,
    isEnabled,
    syncStatus,
    note,
    categoryId,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('target_type')) {
      context.handle(
        _targetTypeMeta,
        targetType.isAcceptableOrUnknown(data['target_type']!, _targetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_key')) {
      context.handle(
        _titleKeyMeta,
        titleKey.isAcceptableOrUnknown(data['title_key']!, _titleKeyMeta),
      );
    }
    if (data.containsKey('description_key')) {
      context.handle(
        _descriptionKeyMeta,
        descriptionKey.isAcceptableOrUnknown(
          data['description_key']!,
          _descriptionKeyMeta,
        ),
      );
    }
    if (data.containsKey('is_core')) {
      context.handle(
        _isCoreMeta,
        isCore.isAcceptableOrUnknown(data['is_core']!, _isCoreMeta),
      );
    }
    if (data.containsKey('can_disable')) {
      context.handle(
        _canDisableMeta,
        canDisable.isAcceptableOrUnknown(data['can_disable']!, _canDisableMeta),
      );
    }
    if (data.containsKey('delivery_mode')) {
      context.handle(
        _deliveryModeMeta,
        deliveryMode.isAcceptableOrUnknown(
          data['delivery_mode']!,
          _deliveryModeMeta,
        ),
      );
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    }
    if (data.containsKey('fixed_time_minutes')) {
      context.handle(
        _fixedTimeMinutesMeta,
        fixedTimeMinutes.isAcceptableOrUnknown(
          data['fixed_time_minutes']!,
          _fixedTimeMinutesMeta,
        ),
      );
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
        _offsetMinutesMeta,
        offsetMinutes.isAcceptableOrUnknown(
          data['offset_minutes']!,
          _offsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('repeat_days')) {
      context.handle(
        _repeatDaysMeta,
        repeatDays.isAcceptableOrUnknown(data['repeat_days']!, _repeatDaysMeta),
      );
    }
    if (data.containsKey('snooze_policy')) {
      context.handle(
        _snoozePolicyMeta,
        snoozePolicy.isAcceptableOrUnknown(
          data['snooze_policy']!,
          _snoozePolicyMeta,
        ),
      );
    }
    if (data.containsKey('vibration_enabled')) {
      context.handle(
        _vibrationEnabledMeta,
        vibrationEnabled.isAcceptableOrUnknown(
          data['vibration_enabled']!,
          _vibrationEnabledMeta,
        ),
      );
    }
    if (data.containsKey('sound_key')) {
      context.handle(
        _soundKeyMeta,
        soundKey.isAcceptableOrUnknown(data['sound_key']!, _soundKeyMeta),
      );
    }
    if (data.containsKey('schedule_type')) {
      context.handle(
        _scheduleTypeMeta,
        scheduleType.isAcceptableOrUnknown(
          data['schedule_type']!,
          _scheduleTypeMeta,
        ),
      );
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    }
    if (data.containsKey('minute')) {
      context.handle(
        _minuteMeta,
        minute.isAcceptableOrUnknown(data['minute']!, _minuteMeta),
      );
    }
    if (data.containsKey('days_of_week')) {
      context.handle(
        _daysOfWeekMeta,
        daysOfWeek.isAcceptableOrUnknown(
          data['days_of_week']!,
          _daysOfWeekMeta,
        ),
      );
    }
    if (data.containsKey('anchor_prayer')) {
      context.handle(
        _anchorPrayerMeta,
        anchorPrayer.isAcceptableOrUnknown(
          data['anchor_prayer']!,
          _anchorPrayerMeta,
        ),
      );
    }
    if (data.containsKey('anchor_offset')) {
      context.handle(
        _anchorOffsetMeta,
        anchorOffset.isAcceptableOrUnknown(
          data['anchor_offset']!,
          _anchorOffsetMeta,
        ),
      );
    }
    if (data.containsKey('tone')) {
      context.handle(
        _toneMeta,
        tone.isAcceptableOrUnknown(data['tone']!, _toneMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      targetType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_key'],
      ),
      descriptionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description_key'],
      ),
      isCore: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_core'],
      )!,
      canDisable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}can_disable'],
      )!,
      deliveryMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}delivery_mode'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      ),
      fixedTimeMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fixed_time_minutes'],
      ),
      offsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutes'],
      ),
      repeatDays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repeat_days'],
      ),
      snoozePolicy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snooze_policy'],
      )!,
      vibrationEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}vibration_enabled'],
      )!,
      soundKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sound_key'],
      ),
      scheduleType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_type'],
      )!,
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      ),
      minute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute'],
      ),
      daysOfWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}days_of_week'],
      ),
      anchorPrayer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_prayer'],
      ),
      anchorOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anchor_offset'],
      ),
      tone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tone'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ReminderRulesTable createAlias(String alias) {
    return $ReminderRulesTable(attachedDatabase, alias);
  }
}

class ReminderRule extends DataClass implements Insertable<ReminderRule> {
  final String id;
  final String? remoteId;
  final String? userId;
  final String targetType;
  final String targetId;
  final String title;
  final String? titleKey;
  final String? descriptionKey;
  final bool isCore;
  final bool canDisable;
  final String deliveryMode;
  final String? prayerName;
  final int? fixedTimeMinutes;
  final int? offsetMinutes;
  final String? repeatDays;
  final String snoozePolicy;
  final bool vibrationEnabled;
  final String? soundKey;
  final String scheduleType;
  final int? hour;
  final int? minute;
  final String? daysOfWeek;
  final String? anchorPrayer;
  final int? anchorOffset;
  final String tone;
  final bool isEnabled;
  final String syncStatus;
  final String? note;
  final String? categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ReminderRule({
    required this.id,
    this.remoteId,
    this.userId,
    required this.targetType,
    required this.targetId,
    required this.title,
    this.titleKey,
    this.descriptionKey,
    required this.isCore,
    required this.canDisable,
    required this.deliveryMode,
    this.prayerName,
    this.fixedTimeMinutes,
    this.offsetMinutes,
    this.repeatDays,
    required this.snoozePolicy,
    required this.vibrationEnabled,
    this.soundKey,
    required this.scheduleType,
    this.hour,
    this.minute,
    this.daysOfWeek,
    this.anchorPrayer,
    this.anchorOffset,
    required this.tone,
    required this.isEnabled,
    required this.syncStatus,
    this.note,
    this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<String>(remoteId);
    }
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleKey != null) {
      map['title_key'] = Variable<String>(titleKey);
    }
    if (!nullToAbsent || descriptionKey != null) {
      map['description_key'] = Variable<String>(descriptionKey);
    }
    map['is_core'] = Variable<bool>(isCore);
    map['can_disable'] = Variable<bool>(canDisable);
    map['delivery_mode'] = Variable<String>(deliveryMode);
    if (!nullToAbsent || prayerName != null) {
      map['prayer_name'] = Variable<String>(prayerName);
    }
    if (!nullToAbsent || fixedTimeMinutes != null) {
      map['fixed_time_minutes'] = Variable<int>(fixedTimeMinutes);
    }
    if (!nullToAbsent || offsetMinutes != null) {
      map['offset_minutes'] = Variable<int>(offsetMinutes);
    }
    if (!nullToAbsent || repeatDays != null) {
      map['repeat_days'] = Variable<String>(repeatDays);
    }
    map['snooze_policy'] = Variable<String>(snoozePolicy);
    map['vibration_enabled'] = Variable<bool>(vibrationEnabled);
    if (!nullToAbsent || soundKey != null) {
      map['sound_key'] = Variable<String>(soundKey);
    }
    map['schedule_type'] = Variable<String>(scheduleType);
    if (!nullToAbsent || hour != null) {
      map['hour'] = Variable<int>(hour);
    }
    if (!nullToAbsent || minute != null) {
      map['minute'] = Variable<int>(minute);
    }
    if (!nullToAbsent || daysOfWeek != null) {
      map['days_of_week'] = Variable<String>(daysOfWeek);
    }
    if (!nullToAbsent || anchorPrayer != null) {
      map['anchor_prayer'] = Variable<String>(anchorPrayer);
    }
    if (!nullToAbsent || anchorOffset != null) {
      map['anchor_offset'] = Variable<int>(anchorOffset);
    }
    map['tone'] = Variable<String>(tone);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ReminderRulesCompanion toCompanion(bool nullToAbsent) {
    return ReminderRulesCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      targetType: Value(targetType),
      targetId: Value(targetId),
      title: Value(title),
      titleKey: titleKey == null && nullToAbsent
          ? const Value.absent()
          : Value(titleKey),
      descriptionKey: descriptionKey == null && nullToAbsent
          ? const Value.absent()
          : Value(descriptionKey),
      isCore: Value(isCore),
      canDisable: Value(canDisable),
      deliveryMode: Value(deliveryMode),
      prayerName: prayerName == null && nullToAbsent
          ? const Value.absent()
          : Value(prayerName),
      fixedTimeMinutes: fixedTimeMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(fixedTimeMinutes),
      offsetMinutes: offsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(offsetMinutes),
      repeatDays: repeatDays == null && nullToAbsent
          ? const Value.absent()
          : Value(repeatDays),
      snoozePolicy: Value(snoozePolicy),
      vibrationEnabled: Value(vibrationEnabled),
      soundKey: soundKey == null && nullToAbsent
          ? const Value.absent()
          : Value(soundKey),
      scheduleType: Value(scheduleType),
      hour: hour == null && nullToAbsent ? const Value.absent() : Value(hour),
      minute: minute == null && nullToAbsent
          ? const Value.absent()
          : Value(minute),
      daysOfWeek: daysOfWeek == null && nullToAbsent
          ? const Value.absent()
          : Value(daysOfWeek),
      anchorPrayer: anchorPrayer == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorPrayer),
      anchorOffset: anchorOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorOffset),
      tone: Value(tone),
      isEnabled: Value(isEnabled),
      syncStatus: Value(syncStatus),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ReminderRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRule(
      id: serializer.fromJson<String>(json['id']),
      remoteId: serializer.fromJson<String?>(json['remoteId']),
      userId: serializer.fromJson<String?>(json['userId']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      title: serializer.fromJson<String>(json['title']),
      titleKey: serializer.fromJson<String?>(json['titleKey']),
      descriptionKey: serializer.fromJson<String?>(json['descriptionKey']),
      isCore: serializer.fromJson<bool>(json['isCore']),
      canDisable: serializer.fromJson<bool>(json['canDisable']),
      deliveryMode: serializer.fromJson<String>(json['deliveryMode']),
      prayerName: serializer.fromJson<String?>(json['prayerName']),
      fixedTimeMinutes: serializer.fromJson<int?>(json['fixedTimeMinutes']),
      offsetMinutes: serializer.fromJson<int?>(json['offsetMinutes']),
      repeatDays: serializer.fromJson<String?>(json['repeatDays']),
      snoozePolicy: serializer.fromJson<String>(json['snoozePolicy']),
      vibrationEnabled: serializer.fromJson<bool>(json['vibrationEnabled']),
      soundKey: serializer.fromJson<String?>(json['soundKey']),
      scheduleType: serializer.fromJson<String>(json['scheduleType']),
      hour: serializer.fromJson<int?>(json['hour']),
      minute: serializer.fromJson<int?>(json['minute']),
      daysOfWeek: serializer.fromJson<String?>(json['daysOfWeek']),
      anchorPrayer: serializer.fromJson<String?>(json['anchorPrayer']),
      anchorOffset: serializer.fromJson<int?>(json['anchorOffset']),
      tone: serializer.fromJson<String>(json['tone']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      note: serializer.fromJson<String?>(json['note']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'remoteId': serializer.toJson<String?>(remoteId),
      'userId': serializer.toJson<String?>(userId),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'title': serializer.toJson<String>(title),
      'titleKey': serializer.toJson<String?>(titleKey),
      'descriptionKey': serializer.toJson<String?>(descriptionKey),
      'isCore': serializer.toJson<bool>(isCore),
      'canDisable': serializer.toJson<bool>(canDisable),
      'deliveryMode': serializer.toJson<String>(deliveryMode),
      'prayerName': serializer.toJson<String?>(prayerName),
      'fixedTimeMinutes': serializer.toJson<int?>(fixedTimeMinutes),
      'offsetMinutes': serializer.toJson<int?>(offsetMinutes),
      'repeatDays': serializer.toJson<String?>(repeatDays),
      'snoozePolicy': serializer.toJson<String>(snoozePolicy),
      'vibrationEnabled': serializer.toJson<bool>(vibrationEnabled),
      'soundKey': serializer.toJson<String?>(soundKey),
      'scheduleType': serializer.toJson<String>(scheduleType),
      'hour': serializer.toJson<int?>(hour),
      'minute': serializer.toJson<int?>(minute),
      'daysOfWeek': serializer.toJson<String?>(daysOfWeek),
      'anchorPrayer': serializer.toJson<String?>(anchorPrayer),
      'anchorOffset': serializer.toJson<int?>(anchorOffset),
      'tone': serializer.toJson<String>(tone),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'note': serializer.toJson<String?>(note),
      'categoryId': serializer.toJson<String?>(categoryId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ReminderRule copyWith({
    String? id,
    Value<String?> remoteId = const Value.absent(),
    Value<String?> userId = const Value.absent(),
    String? targetType,
    String? targetId,
    String? title,
    Value<String?> titleKey = const Value.absent(),
    Value<String?> descriptionKey = const Value.absent(),
    bool? isCore,
    bool? canDisable,
    String? deliveryMode,
    Value<String?> prayerName = const Value.absent(),
    Value<int?> fixedTimeMinutes = const Value.absent(),
    Value<int?> offsetMinutes = const Value.absent(),
    Value<String?> repeatDays = const Value.absent(),
    String? snoozePolicy,
    bool? vibrationEnabled,
    Value<String?> soundKey = const Value.absent(),
    String? scheduleType,
    Value<int?> hour = const Value.absent(),
    Value<int?> minute = const Value.absent(),
    Value<String?> daysOfWeek = const Value.absent(),
    Value<String?> anchorPrayer = const Value.absent(),
    Value<int?> anchorOffset = const Value.absent(),
    String? tone,
    bool? isEnabled,
    String? syncStatus,
    Value<String?> note = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ReminderRule(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    userId: userId.present ? userId.value : this.userId,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    title: title ?? this.title,
    titleKey: titleKey.present ? titleKey.value : this.titleKey,
    descriptionKey: descriptionKey.present
        ? descriptionKey.value
        : this.descriptionKey,
    isCore: isCore ?? this.isCore,
    canDisable: canDisable ?? this.canDisable,
    deliveryMode: deliveryMode ?? this.deliveryMode,
    prayerName: prayerName.present ? prayerName.value : this.prayerName,
    fixedTimeMinutes: fixedTimeMinutes.present
        ? fixedTimeMinutes.value
        : this.fixedTimeMinutes,
    offsetMinutes: offsetMinutes.present
        ? offsetMinutes.value
        : this.offsetMinutes,
    repeatDays: repeatDays.present ? repeatDays.value : this.repeatDays,
    snoozePolicy: snoozePolicy ?? this.snoozePolicy,
    vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    soundKey: soundKey.present ? soundKey.value : this.soundKey,
    scheduleType: scheduleType ?? this.scheduleType,
    hour: hour.present ? hour.value : this.hour,
    minute: minute.present ? minute.value : this.minute,
    daysOfWeek: daysOfWeek.present ? daysOfWeek.value : this.daysOfWeek,
    anchorPrayer: anchorPrayer.present ? anchorPrayer.value : this.anchorPrayer,
    anchorOffset: anchorOffset.present ? anchorOffset.value : this.anchorOffset,
    tone: tone ?? this.tone,
    isEnabled: isEnabled ?? this.isEnabled,
    syncStatus: syncStatus ?? this.syncStatus,
    note: note.present ? note.value : this.note,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ReminderRule copyWithCompanion(ReminderRulesCompanion data) {
    return ReminderRule(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      userId: data.userId.present ? data.userId.value : this.userId,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      title: data.title.present ? data.title.value : this.title,
      titleKey: data.titleKey.present ? data.titleKey.value : this.titleKey,
      descriptionKey: data.descriptionKey.present
          ? data.descriptionKey.value
          : this.descriptionKey,
      isCore: data.isCore.present ? data.isCore.value : this.isCore,
      canDisable: data.canDisable.present
          ? data.canDisable.value
          : this.canDisable,
      deliveryMode: data.deliveryMode.present
          ? data.deliveryMode.value
          : this.deliveryMode,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      fixedTimeMinutes: data.fixedTimeMinutes.present
          ? data.fixedTimeMinutes.value
          : this.fixedTimeMinutes,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
      repeatDays: data.repeatDays.present
          ? data.repeatDays.value
          : this.repeatDays,
      snoozePolicy: data.snoozePolicy.present
          ? data.snoozePolicy.value
          : this.snoozePolicy,
      vibrationEnabled: data.vibrationEnabled.present
          ? data.vibrationEnabled.value
          : this.vibrationEnabled,
      soundKey: data.soundKey.present ? data.soundKey.value : this.soundKey,
      scheduleType: data.scheduleType.present
          ? data.scheduleType.value
          : this.scheduleType,
      hour: data.hour.present ? data.hour.value : this.hour,
      minute: data.minute.present ? data.minute.value : this.minute,
      daysOfWeek: data.daysOfWeek.present
          ? data.daysOfWeek.value
          : this.daysOfWeek,
      anchorPrayer: data.anchorPrayer.present
          ? data.anchorPrayer.value
          : this.anchorPrayer,
      anchorOffset: data.anchorOffset.present
          ? data.anchorOffset.value
          : this.anchorOffset,
      tone: data.tone.present ? data.tone.value : this.tone,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      note: data.note.present ? data.note.value : this.note,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRule(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('title: $title, ')
          ..write('titleKey: $titleKey, ')
          ..write('descriptionKey: $descriptionKey, ')
          ..write('isCore: $isCore, ')
          ..write('canDisable: $canDisable, ')
          ..write('deliveryMode: $deliveryMode, ')
          ..write('prayerName: $prayerName, ')
          ..write('fixedTimeMinutes: $fixedTimeMinutes, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('repeatDays: $repeatDays, ')
          ..write('snoozePolicy: $snoozePolicy, ')
          ..write('vibrationEnabled: $vibrationEnabled, ')
          ..write('soundKey: $soundKey, ')
          ..write('scheduleType: $scheduleType, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('daysOfWeek: $daysOfWeek, ')
          ..write('anchorPrayer: $anchorPrayer, ')
          ..write('anchorOffset: $anchorOffset, ')
          ..write('tone: $tone, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('note: $note, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    userId,
    targetType,
    targetId,
    title,
    titleKey,
    descriptionKey,
    isCore,
    canDisable,
    deliveryMode,
    prayerName,
    fixedTimeMinutes,
    offsetMinutes,
    repeatDays,
    snoozePolicy,
    vibrationEnabled,
    soundKey,
    scheduleType,
    hour,
    minute,
    daysOfWeek,
    anchorPrayer,
    anchorOffset,
    tone,
    isEnabled,
    syncStatus,
    note,
    categoryId,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRule &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.userId == this.userId &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.title == this.title &&
          other.titleKey == this.titleKey &&
          other.descriptionKey == this.descriptionKey &&
          other.isCore == this.isCore &&
          other.canDisable == this.canDisable &&
          other.deliveryMode == this.deliveryMode &&
          other.prayerName == this.prayerName &&
          other.fixedTimeMinutes == this.fixedTimeMinutes &&
          other.offsetMinutes == this.offsetMinutes &&
          other.repeatDays == this.repeatDays &&
          other.snoozePolicy == this.snoozePolicy &&
          other.vibrationEnabled == this.vibrationEnabled &&
          other.soundKey == this.soundKey &&
          other.scheduleType == this.scheduleType &&
          other.hour == this.hour &&
          other.minute == this.minute &&
          other.daysOfWeek == this.daysOfWeek &&
          other.anchorPrayer == this.anchorPrayer &&
          other.anchorOffset == this.anchorOffset &&
          other.tone == this.tone &&
          other.isEnabled == this.isEnabled &&
          other.syncStatus == this.syncStatus &&
          other.note == this.note &&
          other.categoryId == this.categoryId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ReminderRulesCompanion extends UpdateCompanion<ReminderRule> {
  final Value<String> id;
  final Value<String?> remoteId;
  final Value<String?> userId;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<String> title;
  final Value<String?> titleKey;
  final Value<String?> descriptionKey;
  final Value<bool> isCore;
  final Value<bool> canDisable;
  final Value<String> deliveryMode;
  final Value<String?> prayerName;
  final Value<int?> fixedTimeMinutes;
  final Value<int?> offsetMinutes;
  final Value<String?> repeatDays;
  final Value<String> snoozePolicy;
  final Value<bool> vibrationEnabled;
  final Value<String?> soundKey;
  final Value<String> scheduleType;
  final Value<int?> hour;
  final Value<int?> minute;
  final Value<String?> daysOfWeek;
  final Value<String?> anchorPrayer;
  final Value<int?> anchorOffset;
  final Value<String> tone;
  final Value<bool> isEnabled;
  final Value<String> syncStatus;
  final Value<String?> note;
  final Value<String?> categoryId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ReminderRulesCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleKey = const Value.absent(),
    this.descriptionKey = const Value.absent(),
    this.isCore = const Value.absent(),
    this.canDisable = const Value.absent(),
    this.deliveryMode = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.fixedTimeMinutes = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.repeatDays = const Value.absent(),
    this.snoozePolicy = const Value.absent(),
    this.vibrationEnabled = const Value.absent(),
    this.soundKey = const Value.absent(),
    this.scheduleType = const Value.absent(),
    this.hour = const Value.absent(),
    this.minute = const Value.absent(),
    this.daysOfWeek = const Value.absent(),
    this.anchorPrayer = const Value.absent(),
    this.anchorOffset = const Value.absent(),
    this.tone = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.note = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderRulesCompanion.insert({
    required String id,
    this.remoteId = const Value.absent(),
    this.userId = const Value.absent(),
    required String targetType,
    required String targetId,
    required String title,
    this.titleKey = const Value.absent(),
    this.descriptionKey = const Value.absent(),
    this.isCore = const Value.absent(),
    this.canDisable = const Value.absent(),
    this.deliveryMode = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.fixedTimeMinutes = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.repeatDays = const Value.absent(),
    this.snoozePolicy = const Value.absent(),
    this.vibrationEnabled = const Value.absent(),
    this.soundKey = const Value.absent(),
    this.scheduleType = const Value.absent(),
    this.hour = const Value.absent(),
    this.minute = const Value.absent(),
    this.daysOfWeek = const Value.absent(),
    this.anchorPrayer = const Value.absent(),
    this.anchorOffset = const Value.absent(),
    this.tone = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.note = const Value.absent(),
    this.categoryId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       targetType = Value(targetType),
       targetId = Value(targetId),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReminderRule> custom({
    Expression<String>? id,
    Expression<String>? remoteId,
    Expression<String>? userId,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? title,
    Expression<String>? titleKey,
    Expression<String>? descriptionKey,
    Expression<bool>? isCore,
    Expression<bool>? canDisable,
    Expression<String>? deliveryMode,
    Expression<String>? prayerName,
    Expression<int>? fixedTimeMinutes,
    Expression<int>? offsetMinutes,
    Expression<String>? repeatDays,
    Expression<String>? snoozePolicy,
    Expression<bool>? vibrationEnabled,
    Expression<String>? soundKey,
    Expression<String>? scheduleType,
    Expression<int>? hour,
    Expression<int>? minute,
    Expression<String>? daysOfWeek,
    Expression<String>? anchorPrayer,
    Expression<int>? anchorOffset,
    Expression<String>? tone,
    Expression<bool>? isEnabled,
    Expression<String>? syncStatus,
    Expression<String>? note,
    Expression<String>? categoryId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (userId != null) 'user_id': userId,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (title != null) 'title': title,
      if (titleKey != null) 'title_key': titleKey,
      if (descriptionKey != null) 'description_key': descriptionKey,
      if (isCore != null) 'is_core': isCore,
      if (canDisable != null) 'can_disable': canDisable,
      if (deliveryMode != null) 'delivery_mode': deliveryMode,
      if (prayerName != null) 'prayer_name': prayerName,
      if (fixedTimeMinutes != null) 'fixed_time_minutes': fixedTimeMinutes,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
      if (repeatDays != null) 'repeat_days': repeatDays,
      if (snoozePolicy != null) 'snooze_policy': snoozePolicy,
      if (vibrationEnabled != null) 'vibration_enabled': vibrationEnabled,
      if (soundKey != null) 'sound_key': soundKey,
      if (scheduleType != null) 'schedule_type': scheduleType,
      if (hour != null) 'hour': hour,
      if (minute != null) 'minute': minute,
      if (daysOfWeek != null) 'days_of_week': daysOfWeek,
      if (anchorPrayer != null) 'anchor_prayer': anchorPrayer,
      if (anchorOffset != null) 'anchor_offset': anchorOffset,
      if (tone != null) 'tone': tone,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (note != null) 'note': note,
      if (categoryId != null) 'category_id': categoryId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderRulesCompanion copyWith({
    Value<String>? id,
    Value<String?>? remoteId,
    Value<String?>? userId,
    Value<String>? targetType,
    Value<String>? targetId,
    Value<String>? title,
    Value<String?>? titleKey,
    Value<String?>? descriptionKey,
    Value<bool>? isCore,
    Value<bool>? canDisable,
    Value<String>? deliveryMode,
    Value<String?>? prayerName,
    Value<int?>? fixedTimeMinutes,
    Value<int?>? offsetMinutes,
    Value<String?>? repeatDays,
    Value<String>? snoozePolicy,
    Value<bool>? vibrationEnabled,
    Value<String?>? soundKey,
    Value<String>? scheduleType,
    Value<int?>? hour,
    Value<int?>? minute,
    Value<String?>? daysOfWeek,
    Value<String?>? anchorPrayer,
    Value<int?>? anchorOffset,
    Value<String>? tone,
    Value<bool>? isEnabled,
    Value<String>? syncStatus,
    Value<String?>? note,
    Value<String?>? categoryId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ReminderRulesCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      userId: userId ?? this.userId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      title: title ?? this.title,
      titleKey: titleKey ?? this.titleKey,
      descriptionKey: descriptionKey ?? this.descriptionKey,
      isCore: isCore ?? this.isCore,
      canDisable: canDisable ?? this.canDisable,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      prayerName: prayerName ?? this.prayerName,
      fixedTimeMinutes: fixedTimeMinutes ?? this.fixedTimeMinutes,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      repeatDays: repeatDays ?? this.repeatDays,
      snoozePolicy: snoozePolicy ?? this.snoozePolicy,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      soundKey: soundKey ?? this.soundKey,
      scheduleType: scheduleType ?? this.scheduleType,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      anchorPrayer: anchorPrayer ?? this.anchorPrayer,
      anchorOffset: anchorOffset ?? this.anchorOffset,
      tone: tone ?? this.tone,
      isEnabled: isEnabled ?? this.isEnabled,
      syncStatus: syncStatus ?? this.syncStatus,
      note: note ?? this.note,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleKey.present) {
      map['title_key'] = Variable<String>(titleKey.value);
    }
    if (descriptionKey.present) {
      map['description_key'] = Variable<String>(descriptionKey.value);
    }
    if (isCore.present) {
      map['is_core'] = Variable<bool>(isCore.value);
    }
    if (canDisable.present) {
      map['can_disable'] = Variable<bool>(canDisable.value);
    }
    if (deliveryMode.present) {
      map['delivery_mode'] = Variable<String>(deliveryMode.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (fixedTimeMinutes.present) {
      map['fixed_time_minutes'] = Variable<int>(fixedTimeMinutes.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    if (repeatDays.present) {
      map['repeat_days'] = Variable<String>(repeatDays.value);
    }
    if (snoozePolicy.present) {
      map['snooze_policy'] = Variable<String>(snoozePolicy.value);
    }
    if (vibrationEnabled.present) {
      map['vibration_enabled'] = Variable<bool>(vibrationEnabled.value);
    }
    if (soundKey.present) {
      map['sound_key'] = Variable<String>(soundKey.value);
    }
    if (scheduleType.present) {
      map['schedule_type'] = Variable<String>(scheduleType.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (minute.present) {
      map['minute'] = Variable<int>(minute.value);
    }
    if (daysOfWeek.present) {
      map['days_of_week'] = Variable<String>(daysOfWeek.value);
    }
    if (anchorPrayer.present) {
      map['anchor_prayer'] = Variable<String>(anchorPrayer.value);
    }
    if (anchorOffset.present) {
      map['anchor_offset'] = Variable<int>(anchorOffset.value);
    }
    if (tone.present) {
      map['tone'] = Variable<String>(tone.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRulesCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('userId: $userId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('title: $title, ')
          ..write('titleKey: $titleKey, ')
          ..write('descriptionKey: $descriptionKey, ')
          ..write('isCore: $isCore, ')
          ..write('canDisable: $canDisable, ')
          ..write('deliveryMode: $deliveryMode, ')
          ..write('prayerName: $prayerName, ')
          ..write('fixedTimeMinutes: $fixedTimeMinutes, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('repeatDays: $repeatDays, ')
          ..write('snoozePolicy: $snoozePolicy, ')
          ..write('vibrationEnabled: $vibrationEnabled, ')
          ..write('soundKey: $soundKey, ')
          ..write('scheduleType: $scheduleType, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('daysOfWeek: $daysOfWeek, ')
          ..write('anchorPrayer: $anchorPrayer, ')
          ..write('anchorOffset: $anchorOffset, ')
          ..write('tone: $tone, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('note: $note, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderCategoriesTable extends ReminderCategories
    with TableInfo<$ReminderCategoriesTable, ReminderCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    iconKey,
    colorToken,
    isDefault,
    sortOrder,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      ),
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      ),
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ReminderCategoriesTable createAlias(String alias) {
    return $ReminderCategoriesTable(attachedDatabase, alias);
  }
}

class ReminderCategory extends DataClass
    implements Insertable<ReminderCategory> {
  final String id;
  final String name;
  final String? iconKey;
  final String? colorToken;
  final bool isDefault;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ReminderCategory({
    required this.id,
    required this.name,
    this.iconKey,
    this.colorToken,
    required this.isDefault,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || iconKey != null) {
      map['icon_key'] = Variable<String>(iconKey);
    }
    if (!nullToAbsent || colorToken != null) {
      map['color_token'] = Variable<String>(colorToken);
    }
    map['is_default'] = Variable<bool>(isDefault);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ReminderCategoriesCompanion toCompanion(bool nullToAbsent) {
    return ReminderCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      iconKey: iconKey == null && nullToAbsent
          ? const Value.absent()
          : Value(iconKey),
      colorToken: colorToken == null && nullToAbsent
          ? const Value.absent()
          : Value(colorToken),
      isDefault: Value(isDefault),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ReminderCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderCategory(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconKey: serializer.fromJson<String?>(json['iconKey']),
      colorToken: serializer.fromJson<String?>(json['colorToken']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'iconKey': serializer.toJson<String?>(iconKey),
      'colorToken': serializer.toJson<String?>(colorToken),
      'isDefault': serializer.toJson<bool>(isDefault),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ReminderCategory copyWith({
    String? id,
    String? name,
    Value<String?> iconKey = const Value.absent(),
    Value<String?> colorToken = const Value.absent(),
    bool? isDefault,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ReminderCategory(
    id: id ?? this.id,
    name: name ?? this.name,
    iconKey: iconKey.present ? iconKey.value : this.iconKey,
    colorToken: colorToken.present ? colorToken.value : this.colorToken,
    isDefault: isDefault ?? this.isDefault,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ReminderCategory copyWithCompanion(ReminderCategoriesCompanion data) {
    return ReminderCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('isDefault: $isDefault, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    iconKey,
    colorToken,
    isDefault,
    sortOrder,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconKey == this.iconKey &&
          other.colorToken == this.colorToken &&
          other.isDefault == this.isDefault &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ReminderCategoriesCompanion extends UpdateCompanion<ReminderCategory> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> iconKey;
  final Value<String?> colorToken;
  final Value<bool> isDefault;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ReminderCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderCategoriesCompanion.insert({
    required String id,
    required String name,
    this.iconKey = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReminderCategory> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? iconKey,
    Expression<String>? colorToken,
    Expression<bool>? isDefault,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconKey != null) 'icon_key': iconKey,
      if (colorToken != null) 'color_token': colorToken,
      if (isDefault != null) 'is_default': isDefault,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? iconKey,
    Value<String?>? colorToken,
    Value<bool>? isDefault,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ReminderCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorToken: colorToken ?? this.colorToken,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('colorToken: $colorToken, ')
          ..write('isDefault: $isDefault, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KazaTrackersTable extends KazaTrackers
    with TableInfo<$KazaTrackersTable, KazaTracker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KazaTrackersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pendingCountMeta = const VerificationMeta(
    'pendingCount',
  );
  @override
  late final GeneratedColumn<int> pendingCount = GeneratedColumn<int>(
    'pending_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _completedCountMeta = const VerificationMeta(
    'completedCount',
  );
  @override
  late final GeneratedColumn<int> completedCount = GeneratedColumn<int>(
    'completed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _dailyTargetMeta = const VerificationMeta(
    'dailyTarget',
  );
  @override
  late final GeneratedColumn<int> dailyTarget = GeneratedColumn<int>(
    'daily_target',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    prayerName,
    pendingCount,
    completedCount,
    dailyTarget,
    syncStatus,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kaza_trackers';
  @override
  VerificationContext validateIntegrity(
    Insertable<KazaTracker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerNameMeta);
    }
    if (data.containsKey('pending_count')) {
      context.handle(
        _pendingCountMeta,
        pendingCount.isAcceptableOrUnknown(
          data['pending_count']!,
          _pendingCountMeta,
        ),
      );
    }
    if (data.containsKey('completed_count')) {
      context.handle(
        _completedCountMeta,
        completedCount.isAcceptableOrUnknown(
          data['completed_count']!,
          _completedCountMeta,
        ),
      );
    }
    if (data.containsKey('daily_target')) {
      context.handle(
        _dailyTargetMeta,
        dailyTarget.isAcceptableOrUnknown(
          data['daily_target']!,
          _dailyTargetMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KazaTracker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KazaTracker(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      )!,
      pendingCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pending_count'],
      )!,
      completedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_count'],
      )!,
      dailyTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_target'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $KazaTrackersTable createAlias(String alias) {
    return $KazaTrackersTable(attachedDatabase, alias);
  }
}

class KazaTracker extends DataClass implements Insertable<KazaTracker> {
  final String id;
  final String prayerName;
  final int pendingCount;
  final int completedCount;
  final int? dailyTarget;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  const KazaTracker({
    required this.id,
    required this.prayerName,
    required this.pendingCount,
    required this.completedCount,
    this.dailyTarget,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['prayer_name'] = Variable<String>(prayerName);
    map['pending_count'] = Variable<int>(pendingCount);
    map['completed_count'] = Variable<int>(completedCount);
    if (!nullToAbsent || dailyTarget != null) {
      map['daily_target'] = Variable<int>(dailyTarget);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  KazaTrackersCompanion toCompanion(bool nullToAbsent) {
    return KazaTrackersCompanion(
      id: Value(id),
      prayerName: Value(prayerName),
      pendingCount: Value(pendingCount),
      completedCount: Value(completedCount),
      dailyTarget: dailyTarget == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyTarget),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory KazaTracker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KazaTracker(
      id: serializer.fromJson<String>(json['id']),
      prayerName: serializer.fromJson<String>(json['prayerName']),
      pendingCount: serializer.fromJson<int>(json['pendingCount']),
      completedCount: serializer.fromJson<int>(json['completedCount']),
      dailyTarget: serializer.fromJson<int?>(json['dailyTarget']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'prayerName': serializer.toJson<String>(prayerName),
      'pendingCount': serializer.toJson<int>(pendingCount),
      'completedCount': serializer.toJson<int>(completedCount),
      'dailyTarget': serializer.toJson<int?>(dailyTarget),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  KazaTracker copyWith({
    String? id,
    String? prayerName,
    int? pendingCount,
    int? completedCount,
    Value<int?> dailyTarget = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => KazaTracker(
    id: id ?? this.id,
    prayerName: prayerName ?? this.prayerName,
    pendingCount: pendingCount ?? this.pendingCount,
    completedCount: completedCount ?? this.completedCount,
    dailyTarget: dailyTarget.present ? dailyTarget.value : this.dailyTarget,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  KazaTracker copyWithCompanion(KazaTrackersCompanion data) {
    return KazaTracker(
      id: data.id.present ? data.id.value : this.id,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      pendingCount: data.pendingCount.present
          ? data.pendingCount.value
          : this.pendingCount,
      completedCount: data.completedCount.present
          ? data.completedCount.value
          : this.completedCount,
      dailyTarget: data.dailyTarget.present
          ? data.dailyTarget.value
          : this.dailyTarget,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KazaTracker(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('pendingCount: $pendingCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('dailyTarget: $dailyTarget, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    prayerName,
    pendingCount,
    completedCount,
    dailyTarget,
    syncStatus,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KazaTracker &&
          other.id == this.id &&
          other.prayerName == this.prayerName &&
          other.pendingCount == this.pendingCount &&
          other.completedCount == this.completedCount &&
          other.dailyTarget == this.dailyTarget &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class KazaTrackersCompanion extends UpdateCompanion<KazaTracker> {
  final Value<String> id;
  final Value<String> prayerName;
  final Value<int> pendingCount;
  final Value<int> completedCount;
  final Value<int?> dailyTarget;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const KazaTrackersCompanion({
    this.id = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.pendingCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.dailyTarget = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KazaTrackersCompanion.insert({
    required String id,
    required String prayerName,
    this.pendingCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.dailyTarget = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       prayerName = Value(prayerName),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<KazaTracker> custom({
    Expression<String>? id,
    Expression<String>? prayerName,
    Expression<int>? pendingCount,
    Expression<int>? completedCount,
    Expression<int>? dailyTarget,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (prayerName != null) 'prayer_name': prayerName,
      if (pendingCount != null) 'pending_count': pendingCount,
      if (completedCount != null) 'completed_count': completedCount,
      if (dailyTarget != null) 'daily_target': dailyTarget,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KazaTrackersCompanion copyWith({
    Value<String>? id,
    Value<String>? prayerName,
    Value<int>? pendingCount,
    Value<int>? completedCount,
    Value<int?>? dailyTarget,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return KazaTrackersCompanion(
      id: id ?? this.id,
      prayerName: prayerName ?? this.prayerName,
      pendingCount: pendingCount ?? this.pendingCount,
      completedCount: completedCount ?? this.completedCount,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (pendingCount.present) {
      map['pending_count'] = Variable<int>(pendingCount.value);
    }
    if (completedCount.present) {
      map['completed_count'] = Variable<int>(completedCount.value);
    }
    if (dailyTarget.present) {
      map['daily_target'] = Variable<int>(dailyTarget.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KazaTrackersCompanion(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('pendingCount: $pendingCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('dailyTarget: $dailyTarget, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KazaLogsTable extends KazaLogs with TableInfo<$KazaLogsTable, KazaLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KazaLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SyncStatus.localOnly.value),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    prayerName,
    logDate,
    count,
    loggedAt,
    note,
    syncStatus,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kaza_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<KazaLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerNameMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KazaLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KazaLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $KazaLogsTable createAlias(String alias) {
    return $KazaLogsTable(attachedDatabase, alias);
  }
}

class KazaLog extends DataClass implements Insertable<KazaLog> {
  final String id;
  final String prayerName;
  final DateTime logDate;
  final int count;
  final DateTime? loggedAt;
  final String? note;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  const KazaLog({
    required this.id,
    required this.prayerName,
    required this.logDate,
    required this.count,
    this.loggedAt,
    this.note,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['prayer_name'] = Variable<String>(prayerName);
    map['log_date'] = Variable<DateTime>(logDate);
    map['count'] = Variable<int>(count);
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  KazaLogsCompanion toCompanion(bool nullToAbsent) {
    return KazaLogsCompanion(
      id: Value(id),
      prayerName: Value(prayerName),
      logDate: Value(logDate),
      count: Value(count),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory KazaLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KazaLog(
      id: serializer.fromJson<String>(json['id']),
      prayerName: serializer.fromJson<String>(json['prayerName']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      count: serializer.fromJson<int>(json['count']),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      note: serializer.fromJson<String?>(json['note']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'prayerName': serializer.toJson<String>(prayerName),
      'logDate': serializer.toJson<DateTime>(logDate),
      'count': serializer.toJson<int>(count),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'note': serializer.toJson<String?>(note),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  KazaLog copyWith({
    String? id,
    String? prayerName,
    DateTime? logDate,
    int? count,
    Value<DateTime?> loggedAt = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => KazaLog(
    id: id ?? this.id,
    prayerName: prayerName ?? this.prayerName,
    logDate: logDate ?? this.logDate,
    count: count ?? this.count,
    loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
    note: note.present ? note.value : this.note,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  KazaLog copyWithCompanion(KazaLogsCompanion data) {
    return KazaLog(
      id: data.id.present ? data.id.value : this.id,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      count: data.count.present ? data.count.value : this.count,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      note: data.note.present ? data.note.value : this.note,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KazaLog(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('logDate: $logDate, ')
          ..write('count: $count, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    prayerName,
    logDate,
    count,
    loggedAt,
    note,
    syncStatus,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KazaLog &&
          other.id == this.id &&
          other.prayerName == this.prayerName &&
          other.logDate == this.logDate &&
          other.count == this.count &&
          other.loggedAt == this.loggedAt &&
          other.note == this.note &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class KazaLogsCompanion extends UpdateCompanion<KazaLog> {
  final Value<String> id;
  final Value<String> prayerName;
  final Value<DateTime> logDate;
  final Value<int> count;
  final Value<DateTime?> loggedAt;
  final Value<String?> note;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const KazaLogsCompanion({
    this.id = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.logDate = const Value.absent(),
    this.count = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KazaLogsCompanion.insert({
    required String id,
    required String prayerName,
    required DateTime logDate,
    this.count = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       prayerName = Value(prayerName),
       logDate = Value(logDate),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<KazaLog> custom({
    Expression<String>? id,
    Expression<String>? prayerName,
    Expression<DateTime>? logDate,
    Expression<int>? count,
    Expression<DateTime>? loggedAt,
    Expression<String>? note,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (prayerName != null) 'prayer_name': prayerName,
      if (logDate != null) 'log_date': logDate,
      if (count != null) 'count': count,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (note != null) 'note': note,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KazaLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? prayerName,
    Value<DateTime>? logDate,
    Value<int>? count,
    Value<DateTime?>? loggedAt,
    Value<String?>? note,
    Value<String>? syncStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return KazaLogsCompanion(
      id: id ?? this.id,
      prayerName: prayerName ?? this.prayerName,
      logDate: logDate ?? this.logDate,
      count: count ?? this.count,
      loggedAt: loggedAt ?? this.loggedAt,
      note: note ?? this.note,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KazaLogsCompanion(')
          ..write('id: $id, ')
          ..write('prayerName: $prayerName, ')
          ..write('logDate: $logDate, ')
          ..write('count: $count, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('note: $note, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrayerTimeCachesTable extends PrayerTimeCaches
    with TableInfo<$PrayerTimeCachesTable, PrayerTimeCache> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerTimeCachesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calculationMethodMeta = const VerificationMeta(
    'calculationMethod',
  );
  @override
  late final GeneratedColumn<String> calculationMethod =
      GeneratedColumn<String>(
        'calculation_method',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _madhabMeta = const VerificationMeta('madhab');
  @override
  late final GeneratedColumn<String> madhab = GeneratedColumn<String>(
    'madhab',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _highLatitudeRuleMeta = const VerificationMeta(
    'highLatitudeRule',
  );
  @override
  late final GeneratedColumn<String> highLatitudeRule = GeneratedColumn<String>(
    'high_latitude_rule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodNameMeta = const VerificationMeta(
    'methodName',
  );
  @override
  late final GeneratedColumn<String> methodName = GeneratedColumn<String>(
    'method_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fajrMeta = const VerificationMeta('fajr');
  @override
  late final GeneratedColumn<String> fajr = GeneratedColumn<String>(
    'fajr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sunriseMeta = const VerificationMeta(
    'sunrise',
  );
  @override
  late final GeneratedColumn<String> sunrise = GeneratedColumn<String>(
    'sunrise',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dhuhrMeta = const VerificationMeta('dhuhr');
  @override
  late final GeneratedColumn<String> dhuhr = GeneratedColumn<String>(
    'dhuhr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _asrMeta = const VerificationMeta('asr');
  @override
  late final GeneratedColumn<String> asr = GeneratedColumn<String>(
    'asr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maghribMeta = const VerificationMeta(
    'maghrib',
  );
  @override
  late final GeneratedColumn<String> maghrib = GeneratedColumn<String>(
    'maghrib',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ishaMeta = const VerificationMeta('isha');
  @override
  late final GeneratedColumn<String> isha = GeneratedColumn<String>(
    'isha',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    date,
    latitude,
    longitude,
    calculationMethod,
    madhab,
    highLatitudeRule,
    timezone,
    methodName,
    fajr,
    sunrise,
    dhuhr,
    asr,
    maghrib,
    isha,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_time_caches';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerTimeCache> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('calculation_method')) {
      context.handle(
        _calculationMethodMeta,
        calculationMethod.isAcceptableOrUnknown(
          data['calculation_method']!,
          _calculationMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_calculationMethodMeta);
    }
    if (data.containsKey('madhab')) {
      context.handle(
        _madhabMeta,
        madhab.isAcceptableOrUnknown(data['madhab']!, _madhabMeta),
      );
    } else if (isInserting) {
      context.missing(_madhabMeta);
    }
    if (data.containsKey('high_latitude_rule')) {
      context.handle(
        _highLatitudeRuleMeta,
        highLatitudeRule.isAcceptableOrUnknown(
          data['high_latitude_rule']!,
          _highLatitudeRuleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_highLatitudeRuleMeta);
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timezoneMeta);
    }
    if (data.containsKey('method_name')) {
      context.handle(
        _methodNameMeta,
        methodName.isAcceptableOrUnknown(data['method_name']!, _methodNameMeta),
      );
    } else if (isInserting) {
      context.missing(_methodNameMeta);
    }
    if (data.containsKey('fajr')) {
      context.handle(
        _fajrMeta,
        fajr.isAcceptableOrUnknown(data['fajr']!, _fajrMeta),
      );
    } else if (isInserting) {
      context.missing(_fajrMeta);
    }
    if (data.containsKey('sunrise')) {
      context.handle(
        _sunriseMeta,
        sunrise.isAcceptableOrUnknown(data['sunrise']!, _sunriseMeta),
      );
    } else if (isInserting) {
      context.missing(_sunriseMeta);
    }
    if (data.containsKey('dhuhr')) {
      context.handle(
        _dhuhrMeta,
        dhuhr.isAcceptableOrUnknown(data['dhuhr']!, _dhuhrMeta),
      );
    } else if (isInserting) {
      context.missing(_dhuhrMeta);
    }
    if (data.containsKey('asr')) {
      context.handle(
        _asrMeta,
        asr.isAcceptableOrUnknown(data['asr']!, _asrMeta),
      );
    } else if (isInserting) {
      context.missing(_asrMeta);
    }
    if (data.containsKey('maghrib')) {
      context.handle(
        _maghribMeta,
        maghrib.isAcceptableOrUnknown(data['maghrib']!, _maghribMeta),
      );
    } else if (isInserting) {
      context.missing(_maghribMeta);
    }
    if (data.containsKey('isha')) {
      context.handle(
        _ishaMeta,
        isha.isAcceptableOrUnknown(data['isha']!, _ishaMeta),
      );
    } else if (isInserting) {
      context.missing(_ishaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    date,
    latitude,
    longitude,
    calculationMethod,
    madhab,
    highLatitudeRule,
  };
  @override
  PrayerTimeCache map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerTimeCache(
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      calculationMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calculation_method'],
      )!,
      madhab: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}madhab'],
      )!,
      highLatitudeRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}high_latitude_rule'],
      )!,
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      methodName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method_name'],
      )!,
      fajr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fajr'],
      )!,
      sunrise: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sunrise'],
      )!,
      dhuhr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dhuhr'],
      )!,
      asr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asr'],
      )!,
      maghrib: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}maghrib'],
      )!,
      isha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}isha'],
      )!,
    );
  }

  @override
  $PrayerTimeCachesTable createAlias(String alias) {
    return $PrayerTimeCachesTable(attachedDatabase, alias);
  }
}

class PrayerTimeCache extends DataClass implements Insertable<PrayerTimeCache> {
  final DateTime date;
  final double latitude;
  final double longitude;
  final String calculationMethod;
  final String madhab;
  final String highLatitudeRule;
  final String timezone;
  final String methodName;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  const PrayerTimeCache({
    required this.date,
    required this.latitude,
    required this.longitude,
    required this.calculationMethod,
    required this.madhab,
    required this.highLatitudeRule,
    required this.timezone,
    required this.methodName,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date'] = Variable<DateTime>(date);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['calculation_method'] = Variable<String>(calculationMethod);
    map['madhab'] = Variable<String>(madhab);
    map['high_latitude_rule'] = Variable<String>(highLatitudeRule);
    map['timezone'] = Variable<String>(timezone);
    map['method_name'] = Variable<String>(methodName);
    map['fajr'] = Variable<String>(fajr);
    map['sunrise'] = Variable<String>(sunrise);
    map['dhuhr'] = Variable<String>(dhuhr);
    map['asr'] = Variable<String>(asr);
    map['maghrib'] = Variable<String>(maghrib);
    map['isha'] = Variable<String>(isha);
    return map;
  }

  PrayerTimeCachesCompanion toCompanion(bool nullToAbsent) {
    return PrayerTimeCachesCompanion(
      date: Value(date),
      latitude: Value(latitude),
      longitude: Value(longitude),
      calculationMethod: Value(calculationMethod),
      madhab: Value(madhab),
      highLatitudeRule: Value(highLatitudeRule),
      timezone: Value(timezone),
      methodName: Value(methodName),
      fajr: Value(fajr),
      sunrise: Value(sunrise),
      dhuhr: Value(dhuhr),
      asr: Value(asr),
      maghrib: Value(maghrib),
      isha: Value(isha),
    );
  }

  factory PrayerTimeCache.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerTimeCache(
      date: serializer.fromJson<DateTime>(json['date']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      calculationMethod: serializer.fromJson<String>(json['calculationMethod']),
      madhab: serializer.fromJson<String>(json['madhab']),
      highLatitudeRule: serializer.fromJson<String>(json['highLatitudeRule']),
      timezone: serializer.fromJson<String>(json['timezone']),
      methodName: serializer.fromJson<String>(json['methodName']),
      fajr: serializer.fromJson<String>(json['fajr']),
      sunrise: serializer.fromJson<String>(json['sunrise']),
      dhuhr: serializer.fromJson<String>(json['dhuhr']),
      asr: serializer.fromJson<String>(json['asr']),
      maghrib: serializer.fromJson<String>(json['maghrib']),
      isha: serializer.fromJson<String>(json['isha']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'date': serializer.toJson<DateTime>(date),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'calculationMethod': serializer.toJson<String>(calculationMethod),
      'madhab': serializer.toJson<String>(madhab),
      'highLatitudeRule': serializer.toJson<String>(highLatitudeRule),
      'timezone': serializer.toJson<String>(timezone),
      'methodName': serializer.toJson<String>(methodName),
      'fajr': serializer.toJson<String>(fajr),
      'sunrise': serializer.toJson<String>(sunrise),
      'dhuhr': serializer.toJson<String>(dhuhr),
      'asr': serializer.toJson<String>(asr),
      'maghrib': serializer.toJson<String>(maghrib),
      'isha': serializer.toJson<String>(isha),
    };
  }

  PrayerTimeCache copyWith({
    DateTime? date,
    double? latitude,
    double? longitude,
    String? calculationMethod,
    String? madhab,
    String? highLatitudeRule,
    String? timezone,
    String? methodName,
    String? fajr,
    String? sunrise,
    String? dhuhr,
    String? asr,
    String? maghrib,
    String? isha,
  }) => PrayerTimeCache(
    date: date ?? this.date,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    calculationMethod: calculationMethod ?? this.calculationMethod,
    madhab: madhab ?? this.madhab,
    highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
    timezone: timezone ?? this.timezone,
    methodName: methodName ?? this.methodName,
    fajr: fajr ?? this.fajr,
    sunrise: sunrise ?? this.sunrise,
    dhuhr: dhuhr ?? this.dhuhr,
    asr: asr ?? this.asr,
    maghrib: maghrib ?? this.maghrib,
    isha: isha ?? this.isha,
  );
  PrayerTimeCache copyWithCompanion(PrayerTimeCachesCompanion data) {
    return PrayerTimeCache(
      date: data.date.present ? data.date.value : this.date,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      calculationMethod: data.calculationMethod.present
          ? data.calculationMethod.value
          : this.calculationMethod,
      madhab: data.madhab.present ? data.madhab.value : this.madhab,
      highLatitudeRule: data.highLatitudeRule.present
          ? data.highLatitudeRule.value
          : this.highLatitudeRule,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      methodName: data.methodName.present
          ? data.methodName.value
          : this.methodName,
      fajr: data.fajr.present ? data.fajr.value : this.fajr,
      sunrise: data.sunrise.present ? data.sunrise.value : this.sunrise,
      dhuhr: data.dhuhr.present ? data.dhuhr.value : this.dhuhr,
      asr: data.asr.present ? data.asr.value : this.asr,
      maghrib: data.maghrib.present ? data.maghrib.value : this.maghrib,
      isha: data.isha.present ? data.isha.value : this.isha,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerTimeCache(')
          ..write('date: $date, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('calculationMethod: $calculationMethod, ')
          ..write('madhab: $madhab, ')
          ..write('highLatitudeRule: $highLatitudeRule, ')
          ..write('timezone: $timezone, ')
          ..write('methodName: $methodName, ')
          ..write('fajr: $fajr, ')
          ..write('sunrise: $sunrise, ')
          ..write('dhuhr: $dhuhr, ')
          ..write('asr: $asr, ')
          ..write('maghrib: $maghrib, ')
          ..write('isha: $isha')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    date,
    latitude,
    longitude,
    calculationMethod,
    madhab,
    highLatitudeRule,
    timezone,
    methodName,
    fajr,
    sunrise,
    dhuhr,
    asr,
    maghrib,
    isha,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerTimeCache &&
          other.date == this.date &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.calculationMethod == this.calculationMethod &&
          other.madhab == this.madhab &&
          other.highLatitudeRule == this.highLatitudeRule &&
          other.timezone == this.timezone &&
          other.methodName == this.methodName &&
          other.fajr == this.fajr &&
          other.sunrise == this.sunrise &&
          other.dhuhr == this.dhuhr &&
          other.asr == this.asr &&
          other.maghrib == this.maghrib &&
          other.isha == this.isha);
}

class PrayerTimeCachesCompanion extends UpdateCompanion<PrayerTimeCache> {
  final Value<DateTime> date;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String> calculationMethod;
  final Value<String> madhab;
  final Value<String> highLatitudeRule;
  final Value<String> timezone;
  final Value<String> methodName;
  final Value<String> fajr;
  final Value<String> sunrise;
  final Value<String> dhuhr;
  final Value<String> asr;
  final Value<String> maghrib;
  final Value<String> isha;
  final Value<int> rowid;
  const PrayerTimeCachesCompanion({
    this.date = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.calculationMethod = const Value.absent(),
    this.madhab = const Value.absent(),
    this.highLatitudeRule = const Value.absent(),
    this.timezone = const Value.absent(),
    this.methodName = const Value.absent(),
    this.fajr = const Value.absent(),
    this.sunrise = const Value.absent(),
    this.dhuhr = const Value.absent(),
    this.asr = const Value.absent(),
    this.maghrib = const Value.absent(),
    this.isha = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerTimeCachesCompanion.insert({
    required DateTime date,
    required double latitude,
    required double longitude,
    required String calculationMethod,
    required String madhab,
    required String highLatitudeRule,
    required String timezone,
    required String methodName,
    required String fajr,
    required String sunrise,
    required String dhuhr,
    required String asr,
    required String maghrib,
    required String isha,
    this.rowid = const Value.absent(),
  }) : date = Value(date),
       latitude = Value(latitude),
       longitude = Value(longitude),
       calculationMethod = Value(calculationMethod),
       madhab = Value(madhab),
       highLatitudeRule = Value(highLatitudeRule),
       timezone = Value(timezone),
       methodName = Value(methodName),
       fajr = Value(fajr),
       sunrise = Value(sunrise),
       dhuhr = Value(dhuhr),
       asr = Value(asr),
       maghrib = Value(maghrib),
       isha = Value(isha);
  static Insertable<PrayerTimeCache> custom({
    Expression<DateTime>? date,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? calculationMethod,
    Expression<String>? madhab,
    Expression<String>? highLatitudeRule,
    Expression<String>? timezone,
    Expression<String>? methodName,
    Expression<String>? fajr,
    Expression<String>? sunrise,
    Expression<String>? dhuhr,
    Expression<String>? asr,
    Expression<String>? maghrib,
    Expression<String>? isha,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (date != null) 'date': date,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (calculationMethod != null) 'calculation_method': calculationMethod,
      if (madhab != null) 'madhab': madhab,
      if (highLatitudeRule != null) 'high_latitude_rule': highLatitudeRule,
      if (timezone != null) 'timezone': timezone,
      if (methodName != null) 'method_name': methodName,
      if (fajr != null) 'fajr': fajr,
      if (sunrise != null) 'sunrise': sunrise,
      if (dhuhr != null) 'dhuhr': dhuhr,
      if (asr != null) 'asr': asr,
      if (maghrib != null) 'maghrib': maghrib,
      if (isha != null) 'isha': isha,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerTimeCachesCompanion copyWith({
    Value<DateTime>? date,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String>? calculationMethod,
    Value<String>? madhab,
    Value<String>? highLatitudeRule,
    Value<String>? timezone,
    Value<String>? methodName,
    Value<String>? fajr,
    Value<String>? sunrise,
    Value<String>? dhuhr,
    Value<String>? asr,
    Value<String>? maghrib,
    Value<String>? isha,
    Value<int>? rowid,
  }) {
    return PrayerTimeCachesCompanion(
      date: date ?? this.date,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
      timezone: timezone ?? this.timezone,
      methodName: methodName ?? this.methodName,
      fajr: fajr ?? this.fajr,
      sunrise: sunrise ?? this.sunrise,
      dhuhr: dhuhr ?? this.dhuhr,
      asr: asr ?? this.asr,
      maghrib: maghrib ?? this.maghrib,
      isha: isha ?? this.isha,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (calculationMethod.present) {
      map['calculation_method'] = Variable<String>(calculationMethod.value);
    }
    if (madhab.present) {
      map['madhab'] = Variable<String>(madhab.value);
    }
    if (highLatitudeRule.present) {
      map['high_latitude_rule'] = Variable<String>(highLatitudeRule.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (methodName.present) {
      map['method_name'] = Variable<String>(methodName.value);
    }
    if (fajr.present) {
      map['fajr'] = Variable<String>(fajr.value);
    }
    if (sunrise.present) {
      map['sunrise'] = Variable<String>(sunrise.value);
    }
    if (dhuhr.present) {
      map['dhuhr'] = Variable<String>(dhuhr.value);
    }
    if (asr.present) {
      map['asr'] = Variable<String>(asr.value);
    }
    if (maghrib.present) {
      map['maghrib'] = Variable<String>(maghrib.value);
    }
    if (isha.present) {
      map['isha'] = Variable<String>(isha.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerTimeCachesCompanion(')
          ..write('date: $date, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('calculationMethod: $calculationMethod, ')
          ..write('madhab: $madhab, ')
          ..write('highLatitudeRule: $highLatitudeRule, ')
          ..write('timezone: $timezone, ')
          ..write('methodName: $methodName, ')
          ..write('fajr: $fajr, ')
          ..write('sunrise: $sunrise, ')
          ..write('dhuhr: $dhuhr, ')
          ..write('asr: $asr, ')
          ..write('maghrib: $maghrib, ')
          ..write('isha: $isha, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $PrayerDefinitionsTable prayerDefinitions =
      $PrayerDefinitionsTable(this);
  late final $PrayerLogsTable prayerLogs = $PrayerLogsTable(this);
  late final $TrackerCategoriesTable trackerCategories =
      $TrackerCategoriesTable(this);
  late final $TrackerItemsTable trackerItems = $TrackerItemsTable(this);
  late final $DailyAmalLogsTable dailyAmalLogs = $DailyAmalLogsTable(this);
  late final $DhikrLogsTable dhikrLogs = $DhikrLogsTable(this);
  late final $ReadingLogsTable readingLogs = $ReadingLogsTable(this);
  late final $GunahLogsTable gunahLogs = $GunahLogsTable(this);
  late final $DuaCategoriesTable duaCategories = $DuaCategoriesTable(this);
  late final $DuaEntriesTable duaEntries = $DuaEntriesTable(this);
  late final $DuaUserStatesTable duaUserStates = $DuaUserStatesTable(this);
  late final $ReminderRulesTable reminderRules = $ReminderRulesTable(this);
  late final $ReminderCategoriesTable reminderCategories =
      $ReminderCategoriesTable(this);
  late final $KazaTrackersTable kazaTrackers = $KazaTrackersTable(this);
  late final $KazaLogsTable kazaLogs = $KazaLogsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $PrayerTimeCachesTable prayerTimeCaches = $PrayerTimeCachesTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    prayerDefinitions,
    prayerLogs,
    trackerCategories,
    trackerItems,
    dailyAmalLogs,
    dhikrLogs,
    readingLogs,
    gunahLogs,
    duaCategories,
    duaEntries,
    duaUserStates,
    reminderRules,
    reminderCategories,
    kazaTrackers,
    kazaLogs,
    appSettings,
    prayerTimeCaches,
  ];
}

typedef $$PrayerDefinitionsTableCreateCompanionBuilder =
    PrayerDefinitionsCompanion Function({
      required String id,
      required String prayerName,
      required String displayNameKey,
      required int displayOrder,
      required int fardRakat,
      required int sunnahBeforeRakat,
      required int sunnahAfterRakat,
      Value<bool> hasWitr,
      Value<int> witrRakat,
      Value<bool> isActive,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$PrayerDefinitionsTableUpdateCompanionBuilder =
    PrayerDefinitionsCompanion Function({
      Value<String> id,
      Value<String> prayerName,
      Value<String> displayNameKey,
      Value<int> displayOrder,
      Value<int> fardRakat,
      Value<int> sunnahBeforeRakat,
      Value<int> sunnahAfterRakat,
      Value<bool> hasWitr,
      Value<int> witrRakat,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PrayerDefinitionsTableFilterComposer
    extends Composer<_$AppDatabase, $PrayerDefinitionsTable> {
  $$PrayerDefinitionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayNameKey => $composableBuilder(
    column: $table.displayNameKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fardRakat => $composableBuilder(
    column: $table.fardRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasWitr => $composableBuilder(
    column: $table.hasWitr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get witrRakat => $composableBuilder(
    column: $table.witrRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerDefinitionsTableOrderingComposer
    extends Composer<_$AppDatabase, $PrayerDefinitionsTable> {
  $$PrayerDefinitionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayNameKey => $composableBuilder(
    column: $table.displayNameKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fardRakat => $composableBuilder(
    column: $table.fardRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasWitr => $composableBuilder(
    column: $table.hasWitr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get witrRakat => $composableBuilder(
    column: $table.witrRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerDefinitionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PrayerDefinitionsTable> {
  $$PrayerDefinitionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayNameKey => $composableBuilder(
    column: $table.displayNameKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fardRakat =>
      $composableBuilder(column: $table.fardRakat, builder: (column) => column);

  GeneratedColumn<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasWitr =>
      $composableBuilder(column: $table.hasWitr, builder: (column) => column);

  GeneratedColumn<int> get witrRakat =>
      $composableBuilder(column: $table.witrRakat, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PrayerDefinitionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrayerDefinitionsTable,
          PrayerDefinition,
          $$PrayerDefinitionsTableFilterComposer,
          $$PrayerDefinitionsTableOrderingComposer,
          $$PrayerDefinitionsTableAnnotationComposer,
          $$PrayerDefinitionsTableCreateCompanionBuilder,
          $$PrayerDefinitionsTableUpdateCompanionBuilder,
          (
            PrayerDefinition,
            BaseReferences<
              _$AppDatabase,
              $PrayerDefinitionsTable,
              PrayerDefinition
            >,
          ),
          PrayerDefinition,
          PrefetchHooks Function()
        > {
  $$PrayerDefinitionsTableTableManager(
    _$AppDatabase db,
    $PrayerDefinitionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerDefinitionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerDefinitionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayerDefinitionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> prayerName = const Value.absent(),
                Value<String> displayNameKey = const Value.absent(),
                Value<int> displayOrder = const Value.absent(),
                Value<int> fardRakat = const Value.absent(),
                Value<int> sunnahBeforeRakat = const Value.absent(),
                Value<int> sunnahAfterRakat = const Value.absent(),
                Value<bool> hasWitr = const Value.absent(),
                Value<int> witrRakat = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerDefinitionsCompanion(
                id: id,
                prayerName: prayerName,
                displayNameKey: displayNameKey,
                displayOrder: displayOrder,
                fardRakat: fardRakat,
                sunnahBeforeRakat: sunnahBeforeRakat,
                sunnahAfterRakat: sunnahAfterRakat,
                hasWitr: hasWitr,
                witrRakat: witrRakat,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String prayerName,
                required String displayNameKey,
                required int displayOrder,
                required int fardRakat,
                required int sunnahBeforeRakat,
                required int sunnahAfterRakat,
                Value<bool> hasWitr = const Value.absent(),
                Value<int> witrRakat = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PrayerDefinitionsCompanion.insert(
                id: id,
                prayerName: prayerName,
                displayNameKey: displayNameKey,
                displayOrder: displayOrder,
                fardRakat: fardRakat,
                sunnahBeforeRakat: sunnahBeforeRakat,
                sunnahAfterRakat: sunnahAfterRakat,
                hasWitr: hasWitr,
                witrRakat: witrRakat,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerDefinitionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrayerDefinitionsTable,
      PrayerDefinition,
      $$PrayerDefinitionsTableFilterComposer,
      $$PrayerDefinitionsTableOrderingComposer,
      $$PrayerDefinitionsTableAnnotationComposer,
      $$PrayerDefinitionsTableCreateCompanionBuilder,
      $$PrayerDefinitionsTableUpdateCompanionBuilder,
      (
        PrayerDefinition,
        BaseReferences<
          _$AppDatabase,
          $PrayerDefinitionsTable,
          PrayerDefinition
        >,
      ),
      PrayerDefinition,
      PrefetchHooks Function()
    >;
typedef $$PrayerLogsTableCreateCompanionBuilder =
    PrayerLogsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required DateTime prayerDate,
      required String prayerName,
      required int fardRakat,
      Value<String> fardStatus,
      Value<String> punctualityStatus,
      Value<String> jamaatStatus,
      Value<int> sunnahBeforeRakat,
      Value<String> sunnahBeforeStatus,
      Value<int> sunnahAfterRakat,
      Value<String> sunnahAfterStatus,
      Value<int> witrRakat,
      Value<String> witrStatus,
      Value<bool> isJumuah,
      Value<String> jumuahStatus,
      Value<String?> note,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isArchived,
      Value<int> rowid,
    });
typedef $$PrayerLogsTableUpdateCompanionBuilder =
    PrayerLogsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<DateTime> prayerDate,
      Value<String> prayerName,
      Value<int> fardRakat,
      Value<String> fardStatus,
      Value<String> punctualityStatus,
      Value<String> jamaatStatus,
      Value<int> sunnahBeforeRakat,
      Value<String> sunnahBeforeStatus,
      Value<int> sunnahAfterRakat,
      Value<String> sunnahAfterStatus,
      Value<int> witrRakat,
      Value<String> witrStatus,
      Value<bool> isJumuah,
      Value<String> jumuahStatus,
      Value<String?> note,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isArchived,
      Value<int> rowid,
    });

class $$PrayerLogsTableFilterComposer
    extends Composer<_$AppDatabase, $PrayerLogsTable> {
  $$PrayerLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get prayerDate => $composableBuilder(
    column: $table.prayerDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fardRakat => $composableBuilder(
    column: $table.fardRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fardStatus => $composableBuilder(
    column: $table.fardStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get punctualityStatus => $composableBuilder(
    column: $table.punctualityStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jamaatStatus => $composableBuilder(
    column: $table.jamaatStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sunnahBeforeStatus => $composableBuilder(
    column: $table.sunnahBeforeStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sunnahAfterStatus => $composableBuilder(
    column: $table.sunnahAfterStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get witrRakat => $composableBuilder(
    column: $table.witrRakat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get witrStatus => $composableBuilder(
    column: $table.witrStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isJumuah => $composableBuilder(
    column: $table.isJumuah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jumuahStatus => $composableBuilder(
    column: $table.jumuahStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $PrayerLogsTable> {
  $$PrayerLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get prayerDate => $composableBuilder(
    column: $table.prayerDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fardRakat => $composableBuilder(
    column: $table.fardRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fardStatus => $composableBuilder(
    column: $table.fardStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get punctualityStatus => $composableBuilder(
    column: $table.punctualityStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jamaatStatus => $composableBuilder(
    column: $table.jamaatStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sunnahBeforeStatus => $composableBuilder(
    column: $table.sunnahBeforeStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sunnahAfterStatus => $composableBuilder(
    column: $table.sunnahAfterStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get witrRakat => $composableBuilder(
    column: $table.witrRakat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get witrStatus => $composableBuilder(
    column: $table.witrStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isJumuah => $composableBuilder(
    column: $table.isJumuah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jumuahStatus => $composableBuilder(
    column: $table.jumuahStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PrayerLogsTable> {
  $$PrayerLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get prayerDate => $composableBuilder(
    column: $table.prayerDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fardRakat =>
      $composableBuilder(column: $table.fardRakat, builder: (column) => column);

  GeneratedColumn<String> get fardStatus => $composableBuilder(
    column: $table.fardStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get punctualityStatus => $composableBuilder(
    column: $table.punctualityStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get jamaatStatus => $composableBuilder(
    column: $table.jamaatStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sunnahBeforeRakat => $composableBuilder(
    column: $table.sunnahBeforeRakat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sunnahBeforeStatus => $composableBuilder(
    column: $table.sunnahBeforeStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sunnahAfterRakat => $composableBuilder(
    column: $table.sunnahAfterRakat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sunnahAfterStatus => $composableBuilder(
    column: $table.sunnahAfterStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get witrRakat =>
      $composableBuilder(column: $table.witrRakat, builder: (column) => column);

  GeneratedColumn<String> get witrStatus => $composableBuilder(
    column: $table.witrStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isJumuah =>
      $composableBuilder(column: $table.isJumuah, builder: (column) => column);

  GeneratedColumn<String> get jumuahStatus => $composableBuilder(
    column: $table.jumuahStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );
}

class $$PrayerLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrayerLogsTable,
          PrayerLog,
          $$PrayerLogsTableFilterComposer,
          $$PrayerLogsTableOrderingComposer,
          $$PrayerLogsTableAnnotationComposer,
          $$PrayerLogsTableCreateCompanionBuilder,
          $$PrayerLogsTableUpdateCompanionBuilder,
          (
            PrayerLog,
            BaseReferences<_$AppDatabase, $PrayerLogsTable, PrayerLog>,
          ),
          PrayerLog,
          PrefetchHooks Function()
        > {
  $$PrayerLogsTableTableManager(_$AppDatabase db, $PrayerLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayerLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<DateTime> prayerDate = const Value.absent(),
                Value<String> prayerName = const Value.absent(),
                Value<int> fardRakat = const Value.absent(),
                Value<String> fardStatus = const Value.absent(),
                Value<String> punctualityStatus = const Value.absent(),
                Value<String> jamaatStatus = const Value.absent(),
                Value<int> sunnahBeforeRakat = const Value.absent(),
                Value<String> sunnahBeforeStatus = const Value.absent(),
                Value<int> sunnahAfterRakat = const Value.absent(),
                Value<String> sunnahAfterStatus = const Value.absent(),
                Value<int> witrRakat = const Value.absent(),
                Value<String> witrStatus = const Value.absent(),
                Value<bool> isJumuah = const Value.absent(),
                Value<String> jumuahStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerLogsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                prayerDate: prayerDate,
                prayerName: prayerName,
                fardRakat: fardRakat,
                fardStatus: fardStatus,
                punctualityStatus: punctualityStatus,
                jamaatStatus: jamaatStatus,
                sunnahBeforeRakat: sunnahBeforeRakat,
                sunnahBeforeStatus: sunnahBeforeStatus,
                sunnahAfterRakat: sunnahAfterRakat,
                sunnahAfterStatus: sunnahAfterStatus,
                witrRakat: witrRakat,
                witrStatus: witrStatus,
                isJumuah: isJumuah,
                jumuahStatus: jumuahStatus,
                note: note,
                loggedAt: loggedAt,
                completedAt: completedAt,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isArchived: isArchived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required DateTime prayerDate,
                required String prayerName,
                required int fardRakat,
                Value<String> fardStatus = const Value.absent(),
                Value<String> punctualityStatus = const Value.absent(),
                Value<String> jamaatStatus = const Value.absent(),
                Value<int> sunnahBeforeRakat = const Value.absent(),
                Value<String> sunnahBeforeStatus = const Value.absent(),
                Value<int> sunnahAfterRakat = const Value.absent(),
                Value<String> sunnahAfterStatus = const Value.absent(),
                Value<int> witrRakat = const Value.absent(),
                Value<String> witrStatus = const Value.absent(),
                Value<bool> isJumuah = const Value.absent(),
                Value<String> jumuahStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerLogsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                prayerDate: prayerDate,
                prayerName: prayerName,
                fardRakat: fardRakat,
                fardStatus: fardStatus,
                punctualityStatus: punctualityStatus,
                jamaatStatus: jamaatStatus,
                sunnahBeforeRakat: sunnahBeforeRakat,
                sunnahBeforeStatus: sunnahBeforeStatus,
                sunnahAfterRakat: sunnahAfterRakat,
                sunnahAfterStatus: sunnahAfterStatus,
                witrRakat: witrRakat,
                witrStatus: witrStatus,
                isJumuah: isJumuah,
                jumuahStatus: jumuahStatus,
                note: note,
                loggedAt: loggedAt,
                completedAt: completedAt,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isArchived: isArchived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrayerLogsTable,
      PrayerLog,
      $$PrayerLogsTableFilterComposer,
      $$PrayerLogsTableOrderingComposer,
      $$PrayerLogsTableAnnotationComposer,
      $$PrayerLogsTableCreateCompanionBuilder,
      $$PrayerLogsTableUpdateCompanionBuilder,
      (PrayerLog, BaseReferences<_$AppDatabase, $PrayerLogsTable, PrayerLog>),
      PrayerLog,
      PrefetchHooks Function()
    >;
typedef $$TrackerCategoriesTableCreateCompanionBuilder =
    TrackerCategoriesCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String section,
      required String name,
      Value<String?> description,
      required String iconKey,
      required String colorToken,
      required int sortOrder,
      Value<bool> isDefault,
      Value<bool> isArchived,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$TrackerCategoriesTableUpdateCompanionBuilder =
    TrackerCategoriesCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> section,
      Value<String> name,
      Value<String?> description,
      Value<String> iconKey,
      Value<String> colorToken,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<bool> isArchived,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$TrackerCategoriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TrackerCategoriesTable,
          TrackerCategory
        > {
  $$TrackerCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$TrackerItemsTable, List<TrackerItem>>
  _trackerItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.trackerItems,
    aliasName: $_aliasNameGenerator(
      db.trackerCategories.id,
      db.trackerItems.categoryId,
    ),
  );

  $$TrackerItemsTableProcessedTableManager get trackerItemsRefs {
    final manager = $$TrackerItemsTableTableManager(
      $_db,
      $_db.trackerItems,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trackerItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TrackerCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $TrackerCategoriesTable> {
  $$TrackerCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> trackerItemsRefs(
    Expression<bool> Function($$TrackerItemsTableFilterComposer f) f,
  ) {
    final $$TrackerItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableFilterComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrackerCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackerCategoriesTable> {
  $$TrackerCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrackerCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackerCategoriesTable> {
  $$TrackerCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> trackerItemsRefs<T extends Object>(
    Expression<T> Function($$TrackerItemsTableAnnotationComposer a) f,
  ) {
    final $$TrackerItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrackerCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackerCategoriesTable,
          TrackerCategory,
          $$TrackerCategoriesTableFilterComposer,
          $$TrackerCategoriesTableOrderingComposer,
          $$TrackerCategoriesTableAnnotationComposer,
          $$TrackerCategoriesTableCreateCompanionBuilder,
          $$TrackerCategoriesTableUpdateCompanionBuilder,
          (TrackerCategory, $$TrackerCategoriesTableReferences),
          TrackerCategory,
          PrefetchHooks Function({bool trackerItemsRefs})
        > {
  $$TrackerCategoriesTableTableManager(
    _$AppDatabase db,
    $TrackerCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackerCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackerCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackerCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> section = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackerCategoriesCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                section: section,
                name: name,
                description: description,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                isArchived: isArchived,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String section,
                required String name,
                Value<String?> description = const Value.absent(),
                required String iconKey,
                required String colorToken,
                required int sortOrder,
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackerCategoriesCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                section: section,
                name: name,
                description: description,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                isArchived: isArchived,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TrackerCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (trackerItemsRefs) db.trackerItems],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (trackerItemsRefs)
                    await $_getPrefetchedData<
                      TrackerCategory,
                      $TrackerCategoriesTable,
                      TrackerItem
                    >(
                      currentTable: table,
                      referencedTable: $$TrackerCategoriesTableReferences
                          ._trackerItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TrackerCategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).trackerItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.categoryId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TrackerCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackerCategoriesTable,
      TrackerCategory,
      $$TrackerCategoriesTableFilterComposer,
      $$TrackerCategoriesTableOrderingComposer,
      $$TrackerCategoriesTableAnnotationComposer,
      $$TrackerCategoriesTableCreateCompanionBuilder,
      $$TrackerCategoriesTableUpdateCompanionBuilder,
      (TrackerCategory, $$TrackerCategoriesTableReferences),
      TrackerCategory,
      PrefetchHooks Function({bool trackerItemsRefs})
    >;
typedef $$TrackerItemsTableCreateCompanionBuilder =
    TrackerItemsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String section,
      required String categoryId,
      required String title,
      Value<String?> description,
      required String trackerType,
      Value<double?> targetValue,
      Value<String?> unit,
      required String iconKey,
      required String colorToken,
      required int sortOrder,
      Value<bool> isDefault,
      Value<bool> isFavorite,
      Value<bool> isArchived,
      Value<bool> reminderEnabled,
      Value<String?> routineSlot,
      Value<String?> metadataJson,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$TrackerItemsTableUpdateCompanionBuilder =
    TrackerItemsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> section,
      Value<String> categoryId,
      Value<String> title,
      Value<String?> description,
      Value<String> trackerType,
      Value<double?> targetValue,
      Value<String?> unit,
      Value<String> iconKey,
      Value<String> colorToken,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<bool> isFavorite,
      Value<bool> isArchived,
      Value<bool> reminderEnabled,
      Value<String?> routineSlot,
      Value<String?> metadataJson,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$TrackerItemsTableReferences
    extends BaseReferences<_$AppDatabase, $TrackerItemsTable, TrackerItem> {
  $$TrackerItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TrackerCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.trackerCategories.createAlias(
        $_aliasNameGenerator(
          db.trackerItems.categoryId,
          db.trackerCategories.id,
        ),
      );

  $$TrackerCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$TrackerCategoriesTableTableManager(
      $_db,
      $_db.trackerCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DailyAmalLogsTable, List<DailyAmalLog>>
  _dailyAmalLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dailyAmalLogs,
    aliasName: $_aliasNameGenerator(
      db.trackerItems.id,
      db.dailyAmalLogs.trackerItemId,
    ),
  );

  $$DailyAmalLogsTableProcessedTableManager get dailyAmalLogsRefs {
    final manager = $$DailyAmalLogsTableTableManager(
      $_db,
      $_db.dailyAmalLogs,
    ).filter((f) => f.trackerItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dailyAmalLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DhikrLogsTable, List<DhikrLog>>
  _dhikrLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dhikrLogs,
    aliasName: $_aliasNameGenerator(
      db.trackerItems.id,
      db.dhikrLogs.trackerItemId,
    ),
  );

  $$DhikrLogsTableProcessedTableManager get dhikrLogsRefs {
    final manager = $$DhikrLogsTableTableManager(
      $_db,
      $_db.dhikrLogs,
    ).filter((f) => f.trackerItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dhikrLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReadingLogsTable, List<ReadingLog>>
  _readingLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.readingLogs,
    aliasName: $_aliasNameGenerator(
      db.trackerItems.id,
      db.readingLogs.trackerItemId,
    ),
  );

  $$ReadingLogsTableProcessedTableManager get readingLogsRefs {
    final manager = $$ReadingLogsTableTableManager(
      $_db,
      $_db.readingLogs,
    ).filter((f) => f.trackerItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_readingLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GunahLogsTable, List<GunahLog>>
  _gunahLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gunahLogs,
    aliasName: $_aliasNameGenerator(
      db.trackerItems.id,
      db.gunahLogs.trackerItemId,
    ),
  );

  $$GunahLogsTableProcessedTableManager get gunahLogsRefs {
    final manager = $$GunahLogsTableTableManager(
      $_db,
      $_db.gunahLogs,
    ).filter((f) => f.trackerItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_gunahLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TrackerItemsTableFilterComposer
    extends Composer<_$AppDatabase, $TrackerItemsTable> {
  $$TrackerItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackerType => $composableBuilder(
    column: $table.trackerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routineSlot => $composableBuilder(
    column: $table.routineSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TrackerCategoriesTableFilterComposer get categoryId {
    final $$TrackerCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.trackerCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.trackerCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> dailyAmalLogsRefs(
    Expression<bool> Function($$DailyAmalLogsTableFilterComposer f) f,
  ) {
    final $$DailyAmalLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyAmalLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyAmalLogsTableFilterComposer(
            $db: $db,
            $table: $db.dailyAmalLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dhikrLogsRefs(
    Expression<bool> Function($$DhikrLogsTableFilterComposer f) f,
  ) {
    final $$DhikrLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dhikrLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DhikrLogsTableFilterComposer(
            $db: $db,
            $table: $db.dhikrLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> readingLogsRefs(
    Expression<bool> Function($$ReadingLogsTableFilterComposer f) f,
  ) {
    final $$ReadingLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingLogsTableFilterComposer(
            $db: $db,
            $table: $db.readingLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> gunahLogsRefs(
    Expression<bool> Function($$GunahLogsTableFilterComposer f) f,
  ) {
    final $$GunahLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gunahLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GunahLogsTableFilterComposer(
            $db: $db,
            $table: $db.gunahLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrackerItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackerItemsTable> {
  $$TrackerItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get section => $composableBuilder(
    column: $table.section,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackerType => $composableBuilder(
    column: $table.trackerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routineSlot => $composableBuilder(
    column: $table.routineSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrackerCategoriesTableOrderingComposer get categoryId {
    final $$TrackerCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.trackerCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.trackerCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrackerItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackerItemsTable> {
  $$TrackerItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackerType => $composableBuilder(
    column: $table.trackerType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get reminderEnabled => $composableBuilder(
    column: $table.reminderEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get routineSlot => $composableBuilder(
    column: $table.routineSlot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$TrackerCategoriesTableAnnotationComposer get categoryId {
    final $$TrackerCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.trackerCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TrackerCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.trackerCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  Expression<T> dailyAmalLogsRefs<T extends Object>(
    Expression<T> Function($$DailyAmalLogsTableAnnotationComposer a) f,
  ) {
    final $$DailyAmalLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyAmalLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyAmalLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.dailyAmalLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dhikrLogsRefs<T extends Object>(
    Expression<T> Function($$DhikrLogsTableAnnotationComposer a) f,
  ) {
    final $$DhikrLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dhikrLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DhikrLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.dhikrLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> readingLogsRefs<T extends Object>(
    Expression<T> Function($$ReadingLogsTableAnnotationComposer a) f,
  ) {
    final $$ReadingLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.readingLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReadingLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.readingLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> gunahLogsRefs<T extends Object>(
    Expression<T> Function($$GunahLogsTableAnnotationComposer a) f,
  ) {
    final $$GunahLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.gunahLogs,
      getReferencedColumn: (t) => t.trackerItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GunahLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.gunahLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrackerItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackerItemsTable,
          TrackerItem,
          $$TrackerItemsTableFilterComposer,
          $$TrackerItemsTableOrderingComposer,
          $$TrackerItemsTableAnnotationComposer,
          $$TrackerItemsTableCreateCompanionBuilder,
          $$TrackerItemsTableUpdateCompanionBuilder,
          (TrackerItem, $$TrackerItemsTableReferences),
          TrackerItem,
          PrefetchHooks Function({
            bool categoryId,
            bool dailyAmalLogsRefs,
            bool dhikrLogsRefs,
            bool readingLogsRefs,
            bool gunahLogsRefs,
          })
        > {
  $$TrackerItemsTableTableManager(_$AppDatabase db, $TrackerItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackerItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackerItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackerItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> section = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> trackerType = const Value.absent(),
                Value<double?> targetValue = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<String?> routineSlot = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackerItemsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                section: section,
                categoryId: categoryId,
                title: title,
                description: description,
                trackerType: trackerType,
                targetValue: targetValue,
                unit: unit,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                isFavorite: isFavorite,
                isArchived: isArchived,
                reminderEnabled: reminderEnabled,
                routineSlot: routineSlot,
                metadataJson: metadataJson,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String section,
                required String categoryId,
                required String title,
                Value<String?> description = const Value.absent(),
                required String trackerType,
                Value<double?> targetValue = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                required String iconKey,
                required String colorToken,
                required int sortOrder,
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> reminderEnabled = const Value.absent(),
                Value<String?> routineSlot = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackerItemsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                section: section,
                categoryId: categoryId,
                title: title,
                description: description,
                trackerType: trackerType,
                targetValue: targetValue,
                unit: unit,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                isFavorite: isFavorite,
                isArchived: isArchived,
                reminderEnabled: reminderEnabled,
                routineSlot: routineSlot,
                metadataJson: metadataJson,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TrackerItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                dailyAmalLogsRefs = false,
                dhikrLogsRefs = false,
                readingLogsRefs = false,
                gunahLogsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (dailyAmalLogsRefs) db.dailyAmalLogs,
                    if (dhikrLogsRefs) db.dhikrLogs,
                    if (readingLogsRefs) db.readingLogs,
                    if (gunahLogsRefs) db.gunahLogs,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$TrackerItemsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$TrackerItemsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (dailyAmalLogsRefs)
                        await $_getPrefetchedData<
                          TrackerItem,
                          $TrackerItemsTable,
                          DailyAmalLog
                        >(
                          currentTable: table,
                          referencedTable: $$TrackerItemsTableReferences
                              ._dailyAmalLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TrackerItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).dailyAmalLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.trackerItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dhikrLogsRefs)
                        await $_getPrefetchedData<
                          TrackerItem,
                          $TrackerItemsTable,
                          DhikrLog
                        >(
                          currentTable: table,
                          referencedTable: $$TrackerItemsTableReferences
                              ._dhikrLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TrackerItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).dhikrLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.trackerItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (readingLogsRefs)
                        await $_getPrefetchedData<
                          TrackerItem,
                          $TrackerItemsTable,
                          ReadingLog
                        >(
                          currentTable: table,
                          referencedTable: $$TrackerItemsTableReferences
                              ._readingLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TrackerItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).readingLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.trackerItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (gunahLogsRefs)
                        await $_getPrefetchedData<
                          TrackerItem,
                          $TrackerItemsTable,
                          GunahLog
                        >(
                          currentTable: table,
                          referencedTable: $$TrackerItemsTableReferences
                              ._gunahLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TrackerItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).gunahLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.trackerItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TrackerItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackerItemsTable,
      TrackerItem,
      $$TrackerItemsTableFilterComposer,
      $$TrackerItemsTableOrderingComposer,
      $$TrackerItemsTableAnnotationComposer,
      $$TrackerItemsTableCreateCompanionBuilder,
      $$TrackerItemsTableUpdateCompanionBuilder,
      (TrackerItem, $$TrackerItemsTableReferences),
      TrackerItem,
      PrefetchHooks Function({
        bool categoryId,
        bool dailyAmalLogsRefs,
        bool dhikrLogsRefs,
        bool readingLogsRefs,
        bool gunahLogsRefs,
      })
    >;
typedef $$DailyAmalLogsTableCreateCompanionBuilder =
    DailyAmalLogsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String trackerItemId,
      required DateTime logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<double?> completedValue,
      Value<double?> targetValueSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<bool> isCompleted,
      Value<String?> note,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$DailyAmalLogsTableUpdateCompanionBuilder =
    DailyAmalLogsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> trackerItemId,
      Value<DateTime> logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<double?> completedValue,
      Value<double?> targetValueSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<bool> isCompleted,
      Value<String?> note,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$DailyAmalLogsTableReferences
    extends BaseReferences<_$AppDatabase, $DailyAmalLogsTable, DailyAmalLog> {
  $$DailyAmalLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TrackerItemsTable _trackerItemIdTable(_$AppDatabase db) =>
      db.trackerItems.createAlias(
        $_aliasNameGenerator(
          db.dailyAmalLogs.trackerItemId,
          db.trackerItems.id,
        ),
      );

  $$TrackerItemsTableProcessedTableManager get trackerItemId {
    final $_column = $_itemColumn<String>('tracker_item_id')!;

    final manager = $$TrackerItemsTableTableManager(
      $_db,
      $_db.trackerItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DailyAmalLogsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyAmalLogsTable> {
  $$DailyAmalLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TrackerItemsTableFilterComposer get trackerItemId {
    final $$TrackerItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableFilterComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyAmalLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyAmalLogsTable> {
  $$DailyAmalLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrackerItemsTableOrderingComposer get trackerItemId {
    final $$TrackerItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableOrderingComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyAmalLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyAmalLogsTable> {
  $$DailyAmalLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$TrackerItemsTableAnnotationComposer get trackerItemId {
    final $$TrackerItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyAmalLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyAmalLogsTable,
          DailyAmalLog,
          $$DailyAmalLogsTableFilterComposer,
          $$DailyAmalLogsTableOrderingComposer,
          $$DailyAmalLogsTableAnnotationComposer,
          $$DailyAmalLogsTableCreateCompanionBuilder,
          $$DailyAmalLogsTableUpdateCompanionBuilder,
          (DailyAmalLog, $$DailyAmalLogsTableReferences),
          DailyAmalLog,
          PrefetchHooks Function({bool trackerItemId})
        > {
  $$DailyAmalLogsTableTableManager(_$AppDatabase db, $DailyAmalLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyAmalLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyAmalLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyAmalLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> trackerItemId = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<double?> completedValue = const Value.absent(),
                Value<double?> targetValueSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyAmalLogsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                completedValue: completedValue,
                targetValueSnapshot: targetValueSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                isCompleted: isCompleted,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String trackerItemId,
                required DateTime logDate,
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<double?> completedValue = const Value.absent(),
                Value<double?> targetValueSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<bool> isCompleted = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyAmalLogsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                completedValue: completedValue,
                targetValueSnapshot: targetValueSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                isCompleted: isCompleted,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DailyAmalLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackerItemId,
                                referencedTable: $$DailyAmalLogsTableReferences
                                    ._trackerItemIdTable(db),
                                referencedColumn: $$DailyAmalLogsTableReferences
                                    ._trackerItemIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DailyAmalLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyAmalLogsTable,
      DailyAmalLog,
      $$DailyAmalLogsTableFilterComposer,
      $$DailyAmalLogsTableOrderingComposer,
      $$DailyAmalLogsTableAnnotationComposer,
      $$DailyAmalLogsTableCreateCompanionBuilder,
      $$DailyAmalLogsTableUpdateCompanionBuilder,
      (DailyAmalLog, $$DailyAmalLogsTableReferences),
      DailyAmalLog,
      PrefetchHooks Function({bool trackerItemId})
    >;
typedef $$DhikrLogsTableCreateCompanionBuilder =
    DhikrLogsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String trackerItemId,
      required DateTime logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<int?> targetCount,
      Value<int> completedCount,
      Value<int> sessionCount,
      Value<String?> note,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$DhikrLogsTableUpdateCompanionBuilder =
    DhikrLogsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> trackerItemId,
      Value<DateTime> logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<int?> targetCount,
      Value<int> completedCount,
      Value<int> sessionCount,
      Value<String?> note,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$DhikrLogsTableReferences
    extends BaseReferences<_$AppDatabase, $DhikrLogsTable, DhikrLog> {
  $$DhikrLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TrackerItemsTable _trackerItemIdTable(_$AppDatabase db) =>
      db.trackerItems.createAlias(
        $_aliasNameGenerator(db.dhikrLogs.trackerItemId, db.trackerItems.id),
      );

  $$TrackerItemsTableProcessedTableManager get trackerItemId {
    final $_column = $_itemColumn<String>('tracker_item_id')!;

    final manager = $$TrackerItemsTableTableManager(
      $_db,
      $_db.trackerItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DhikrLogsTableFilterComposer
    extends Composer<_$AppDatabase, $DhikrLogsTable> {
  $$DhikrLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetCount => $composableBuilder(
    column: $table.targetCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionCount => $composableBuilder(
    column: $table.sessionCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TrackerItemsTableFilterComposer get trackerItemId {
    final $$TrackerItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableFilterComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DhikrLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $DhikrLogsTable> {
  $$DhikrLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetCount => $composableBuilder(
    column: $table.targetCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionCount => $composableBuilder(
    column: $table.sessionCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrackerItemsTableOrderingComposer get trackerItemId {
    final $$TrackerItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableOrderingComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DhikrLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DhikrLogsTable> {
  $$DhikrLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetCount => $composableBuilder(
    column: $table.targetCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sessionCount => $composableBuilder(
    column: $table.sessionCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$TrackerItemsTableAnnotationComposer get trackerItemId {
    final $$TrackerItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DhikrLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DhikrLogsTable,
          DhikrLog,
          $$DhikrLogsTableFilterComposer,
          $$DhikrLogsTableOrderingComposer,
          $$DhikrLogsTableAnnotationComposer,
          $$DhikrLogsTableCreateCompanionBuilder,
          $$DhikrLogsTableUpdateCompanionBuilder,
          (DhikrLog, $$DhikrLogsTableReferences),
          DhikrLog,
          PrefetchHooks Function({bool trackerItemId})
        > {
  $$DhikrLogsTableTableManager(_$AppDatabase db, $DhikrLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DhikrLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DhikrLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DhikrLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> trackerItemId = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int?> targetCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                Value<int> sessionCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DhikrLogsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                targetCount: targetCount,
                completedCount: completedCount,
                sessionCount: sessionCount,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String trackerItemId,
                required DateTime logDate,
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int?> targetCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                Value<int> sessionCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DhikrLogsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                targetCount: targetCount,
                completedCount: completedCount,
                sessionCount: sessionCount,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DhikrLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackerItemId,
                                referencedTable: $$DhikrLogsTableReferences
                                    ._trackerItemIdTable(db),
                                referencedColumn: $$DhikrLogsTableReferences
                                    ._trackerItemIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DhikrLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DhikrLogsTable,
      DhikrLog,
      $$DhikrLogsTableFilterComposer,
      $$DhikrLogsTableOrderingComposer,
      $$DhikrLogsTableAnnotationComposer,
      $$DhikrLogsTableCreateCompanionBuilder,
      $$DhikrLogsTableUpdateCompanionBuilder,
      (DhikrLog, $$DhikrLogsTableReferences),
      DhikrLog,
      PrefetchHooks Function({bool trackerItemId})
    >;
typedef $$ReadingLogsTableCreateCompanionBuilder =
    ReadingLogsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String trackerItemId,
      required DateTime logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<double?> targetValueSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> readingType,
      Value<double?> targetValue,
      Value<double> completedValue,
      Value<String> unit,
      Value<String?> sourceName,
      Value<String?> startReference,
      Value<String?> endReference,
      Value<int?> durationMinutes,
      Value<String?> note,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ReadingLogsTableUpdateCompanionBuilder =
    ReadingLogsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> trackerItemId,
      Value<DateTime> logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<double?> targetValueSnapshot,
      Value<String?> unitSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> readingType,
      Value<double?> targetValue,
      Value<double> completedValue,
      Value<String> unit,
      Value<String?> sourceName,
      Value<String?> startReference,
      Value<String?> endReference,
      Value<int?> durationMinutes,
      Value<String?> note,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$ReadingLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ReadingLogsTable, ReadingLog> {
  $$ReadingLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TrackerItemsTable _trackerItemIdTable(_$AppDatabase db) =>
      db.trackerItems.createAlias(
        $_aliasNameGenerator(db.readingLogs.trackerItemId, db.trackerItems.id),
      );

  $$TrackerItemsTableProcessedTableManager get trackerItemId {
    final $_column = $_itemColumn<String>('tracker_item_id')!;

    final manager = $$TrackerItemsTableTableManager(
      $_db,
      $_db.trackerItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReadingLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingLogsTable> {
  $$ReadingLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startReference => $composableBuilder(
    column: $table.startReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endReference => $composableBuilder(
    column: $table.endReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TrackerItemsTableFilterComposer get trackerItemId {
    final $$TrackerItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableFilterComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingLogsTable> {
  $$ReadingLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startReference => $composableBuilder(
    column: $table.startReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endReference => $composableBuilder(
    column: $table.endReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrackerItemsTableOrderingComposer get trackerItemId {
    final $$TrackerItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableOrderingComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingLogsTable> {
  $$ReadingLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<double> get targetValueSnapshot => $composableBuilder(
    column: $table.targetValueSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitSnapshot => $composableBuilder(
    column: $table.unitSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get readingType => $composableBuilder(
    column: $table.readingType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get completedValue => $composableBuilder(
    column: $table.completedValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get startReference => $composableBuilder(
    column: $table.startReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endReference => $composableBuilder(
    column: $table.endReference,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$TrackerItemsTableAnnotationComposer get trackerItemId {
    final $$TrackerItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReadingLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingLogsTable,
          ReadingLog,
          $$ReadingLogsTableFilterComposer,
          $$ReadingLogsTableOrderingComposer,
          $$ReadingLogsTableAnnotationComposer,
          $$ReadingLogsTableCreateCompanionBuilder,
          $$ReadingLogsTableUpdateCompanionBuilder,
          (ReadingLog, $$ReadingLogsTableReferences),
          ReadingLog,
          PrefetchHooks Function({bool trackerItemId})
        > {
  $$ReadingLogsTableTableManager(_$AppDatabase db, $ReadingLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> trackerItemId = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<double?> targetValueSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> readingType = const Value.absent(),
                Value<double?> targetValue = const Value.absent(),
                Value<double> completedValue = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String?> sourceName = const Value.absent(),
                Value<String?> startReference = const Value.absent(),
                Value<String?> endReference = const Value.absent(),
                Value<int?> durationMinutes = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingLogsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                targetValueSnapshot: targetValueSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                readingType: readingType,
                targetValue: targetValue,
                completedValue: completedValue,
                unit: unit,
                sourceName: sourceName,
                startReference: startReference,
                endReference: endReference,
                durationMinutes: durationMinutes,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String trackerItemId,
                required DateTime logDate,
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<double?> targetValueSnapshot = const Value.absent(),
                Value<String?> unitSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> readingType = const Value.absent(),
                Value<double?> targetValue = const Value.absent(),
                Value<double> completedValue = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String?> sourceName = const Value.absent(),
                Value<String?> startReference = const Value.absent(),
                Value<String?> endReference = const Value.absent(),
                Value<int?> durationMinutes = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingLogsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                targetValueSnapshot: targetValueSnapshot,
                unitSnapshot: unitSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                readingType: readingType,
                targetValue: targetValue,
                completedValue: completedValue,
                unit: unit,
                sourceName: sourceName,
                startReference: startReference,
                endReference: endReference,
                durationMinutes: durationMinutes,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReadingLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackerItemId,
                                referencedTable: $$ReadingLogsTableReferences
                                    ._trackerItemIdTable(db),
                                referencedColumn: $$ReadingLogsTableReferences
                                    ._trackerItemIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReadingLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingLogsTable,
      ReadingLog,
      $$ReadingLogsTableFilterComposer,
      $$ReadingLogsTableOrderingComposer,
      $$ReadingLogsTableAnnotationComposer,
      $$ReadingLogsTableCreateCompanionBuilder,
      $$ReadingLogsTableUpdateCompanionBuilder,
      (ReadingLog, $$ReadingLogsTableReferences),
      ReadingLog,
      PrefetchHooks Function({bool trackerItemId})
    >;
typedef $$GunahLogsTableCreateCompanionBuilder =
    GunahLogsCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String trackerItemId,
      required DateTime logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> status,
      Value<int?> resistanceCount,
      Value<String?> note,
      Value<bool> isPrivate,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$GunahLogsTableUpdateCompanionBuilder =
    GunahLogsCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> trackerItemId,
      Value<DateTime> logDate,
      Value<String?> snapshotItemTitle,
      Value<String?> snapshotItemDescription,
      Value<String?> snapshotItemCategoryId,
      Value<String?> snapshotItemCategoryName,
      Value<String?> snapshotCategoryIconKey,
      Value<String?> snapshotCategoryColorToken,
      Value<String?> snapshotTrackerType,
      Value<double?> snapshotTargetValue,
      Value<String?> snapshotUnit,
      Value<String?> snapshotItemIconKey,
      Value<String?> snapshotItemColorToken,
      Value<String?> itemTitleSnapshot,
      Value<String?> categoryNameSnapshot,
      Value<String?> iconKeySnapshot,
      Value<String?> colorTokenSnapshot,
      Value<String?> trackerTypeSnapshot,
      Value<DateTime?> loggedAt,
      Value<DateTime?> completedAt,
      Value<String> status,
      Value<int?> resistanceCount,
      Value<String?> note,
      Value<bool> isPrivate,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$GunahLogsTableReferences
    extends BaseReferences<_$AppDatabase, $GunahLogsTable, GunahLog> {
  $$GunahLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TrackerItemsTable _trackerItemIdTable(_$AppDatabase db) =>
      db.trackerItems.createAlias(
        $_aliasNameGenerator(db.gunahLogs.trackerItemId, db.trackerItems.id),
      );

  $$TrackerItemsTableProcessedTableManager get trackerItemId {
    final $_column = $_itemColumn<String>('tracker_item_id')!;

    final manager = $$TrackerItemsTableTableManager(
      $_db,
      $_db.trackerItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackerItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GunahLogsTableFilterComposer
    extends Composer<_$AppDatabase, $GunahLogsTable> {
  $$GunahLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resistanceCount => $composableBuilder(
    column: $table.resistanceCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TrackerItemsTableFilterComposer get trackerItemId {
    final $$TrackerItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableFilterComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GunahLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $GunahLogsTable> {
  $$GunahLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resistanceCount => $composableBuilder(
    column: $table.resistanceCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrackerItemsTableOrderingComposer get trackerItemId {
    final $$TrackerItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableOrderingComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GunahLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GunahLogsTable> {
  $$GunahLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<String> get snapshotItemTitle => $composableBuilder(
    column: $table.snapshotItemTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemDescription => $composableBuilder(
    column: $table.snapshotItemDescription,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryId => $composableBuilder(
    column: $table.snapshotItemCategoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemCategoryName => $composableBuilder(
    column: $table.snapshotItemCategoryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryIconKey => $composableBuilder(
    column: $table.snapshotCategoryIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotCategoryColorToken => $composableBuilder(
    column: $table.snapshotCategoryColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotTrackerType => $composableBuilder(
    column: $table.snapshotTrackerType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get snapshotTargetValue => $composableBuilder(
    column: $table.snapshotTargetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotUnit => $composableBuilder(
    column: $table.snapshotUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemIconKey => $composableBuilder(
    column: $table.snapshotItemIconKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snapshotItemColorToken => $composableBuilder(
    column: $table.snapshotItemColorToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemTitleSnapshot => $composableBuilder(
    column: $table.itemTitleSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryNameSnapshot => $composableBuilder(
    column: $table.categoryNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKeySnapshot => $composableBuilder(
    column: $table.iconKeySnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorTokenSnapshot => $composableBuilder(
    column: $table.colorTokenSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackerTypeSnapshot => $composableBuilder(
    column: $table.trackerTypeSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get resistanceCount => $composableBuilder(
    column: $table.resistanceCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$TrackerItemsTableAnnotationComposer get trackerItemId {
    final $$TrackerItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackerItemId,
      referencedTable: $db.trackerItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrackerItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.trackerItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GunahLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GunahLogsTable,
          GunahLog,
          $$GunahLogsTableFilterComposer,
          $$GunahLogsTableOrderingComposer,
          $$GunahLogsTableAnnotationComposer,
          $$GunahLogsTableCreateCompanionBuilder,
          $$GunahLogsTableUpdateCompanionBuilder,
          (GunahLog, $$GunahLogsTableReferences),
          GunahLog,
          PrefetchHooks Function({bool trackerItemId})
        > {
  $$GunahLogsTableTableManager(_$AppDatabase db, $GunahLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GunahLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GunahLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GunahLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> trackerItemId = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> resistanceCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GunahLogsCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                status: status,
                resistanceCount: resistanceCount,
                note: note,
                isPrivate: isPrivate,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String trackerItemId,
                required DateTime logDate,
                Value<String?> snapshotItemTitle = const Value.absent(),
                Value<String?> snapshotItemDescription = const Value.absent(),
                Value<String?> snapshotItemCategoryId = const Value.absent(),
                Value<String?> snapshotItemCategoryName = const Value.absent(),
                Value<String?> snapshotCategoryIconKey = const Value.absent(),
                Value<String?> snapshotCategoryColorToken =
                    const Value.absent(),
                Value<String?> snapshotTrackerType = const Value.absent(),
                Value<double?> snapshotTargetValue = const Value.absent(),
                Value<String?> snapshotUnit = const Value.absent(),
                Value<String?> snapshotItemIconKey = const Value.absent(),
                Value<String?> snapshotItemColorToken = const Value.absent(),
                Value<String?> itemTitleSnapshot = const Value.absent(),
                Value<String?> categoryNameSnapshot = const Value.absent(),
                Value<String?> iconKeySnapshot = const Value.absent(),
                Value<String?> colorTokenSnapshot = const Value.absent(),
                Value<String?> trackerTypeSnapshot = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> resistanceCount = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GunahLogsCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                trackerItemId: trackerItemId,
                logDate: logDate,
                snapshotItemTitle: snapshotItemTitle,
                snapshotItemDescription: snapshotItemDescription,
                snapshotItemCategoryId: snapshotItemCategoryId,
                snapshotItemCategoryName: snapshotItemCategoryName,
                snapshotCategoryIconKey: snapshotCategoryIconKey,
                snapshotCategoryColorToken: snapshotCategoryColorToken,
                snapshotTrackerType: snapshotTrackerType,
                snapshotTargetValue: snapshotTargetValue,
                snapshotUnit: snapshotUnit,
                snapshotItemIconKey: snapshotItemIconKey,
                snapshotItemColorToken: snapshotItemColorToken,
                itemTitleSnapshot: itemTitleSnapshot,
                categoryNameSnapshot: categoryNameSnapshot,
                iconKeySnapshot: iconKeySnapshot,
                colorTokenSnapshot: colorTokenSnapshot,
                trackerTypeSnapshot: trackerTypeSnapshot,
                loggedAt: loggedAt,
                completedAt: completedAt,
                status: status,
                resistanceCount: resistanceCount,
                note: note,
                isPrivate: isPrivate,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GunahLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trackerItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (trackerItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackerItemId,
                                referencedTable: $$GunahLogsTableReferences
                                    ._trackerItemIdTable(db),
                                referencedColumn: $$GunahLogsTableReferences
                                    ._trackerItemIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GunahLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GunahLogsTable,
      GunahLog,
      $$GunahLogsTableFilterComposer,
      $$GunahLogsTableOrderingComposer,
      $$GunahLogsTableAnnotationComposer,
      $$GunahLogsTableCreateCompanionBuilder,
      $$GunahLogsTableUpdateCompanionBuilder,
      (GunahLog, $$GunahLogsTableReferences),
      GunahLog,
      PrefetchHooks Function({bool trackerItemId})
    >;
typedef $$DuaCategoriesTableCreateCompanionBuilder =
    DuaCategoriesCompanion Function({
      required String id,
      required String name,
      Value<String?> description,
      required String iconKey,
      required String colorToken,
      required int sortOrder,
      Value<bool> isDefault,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DuaCategoriesTableUpdateCompanionBuilder =
    DuaCategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> description,
      Value<String> iconKey,
      Value<String> colorToken,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$DuaCategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $DuaCategoriesTable, DuaCategory> {
  $$DuaCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$DuaEntriesTable, List<DuaEntry>>
  _duaEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.duaEntries,
    aliasName: $_aliasNameGenerator(
      db.duaCategories.id,
      db.duaEntries.categoryId,
    ),
  );

  $$DuaEntriesTableProcessedTableManager get duaEntriesRefs {
    final manager = $$DuaEntriesTableTableManager(
      $_db,
      $_db.duaEntries,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_duaEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DuaCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $DuaCategoriesTable> {
  $$DuaCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> duaEntriesRefs(
    Expression<bool> Function($$DuaEntriesTableFilterComposer f) f,
  ) {
    final $$DuaEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.duaEntries,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaEntriesTableFilterComposer(
            $db: $db,
            $table: $db.duaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DuaCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DuaCategoriesTable> {
  $$DuaCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DuaCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DuaCategoriesTable> {
  $$DuaCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> duaEntriesRefs<T extends Object>(
    Expression<T> Function($$DuaEntriesTableAnnotationComposer a) f,
  ) {
    final $$DuaEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.duaEntries,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.duaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DuaCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DuaCategoriesTable,
          DuaCategory,
          $$DuaCategoriesTableFilterComposer,
          $$DuaCategoriesTableOrderingComposer,
          $$DuaCategoriesTableAnnotationComposer,
          $$DuaCategoriesTableCreateCompanionBuilder,
          $$DuaCategoriesTableUpdateCompanionBuilder,
          (DuaCategory, $$DuaCategoriesTableReferences),
          DuaCategory,
          PrefetchHooks Function({bool duaEntriesRefs})
        > {
  $$DuaCategoriesTableTableManager(_$AppDatabase db, $DuaCategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DuaCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DuaCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DuaCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DuaCategoriesCompanion(
                id: id,
                name: name,
                description: description,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> description = const Value.absent(),
                required String iconKey,
                required String colorToken,
                required int sortOrder,
                Value<bool> isDefault = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DuaCategoriesCompanion.insert(
                id: id,
                name: name,
                description: description,
                iconKey: iconKey,
                colorToken: colorToken,
                sortOrder: sortOrder,
                isDefault: isDefault,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DuaCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({duaEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (duaEntriesRefs) db.duaEntries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (duaEntriesRefs)
                    await $_getPrefetchedData<
                      DuaCategory,
                      $DuaCategoriesTable,
                      DuaEntry
                    >(
                      currentTable: table,
                      referencedTable: $$DuaCategoriesTableReferences
                          ._duaEntriesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DuaCategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).duaEntriesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.categoryId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DuaCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DuaCategoriesTable,
      DuaCategory,
      $$DuaCategoriesTableFilterComposer,
      $$DuaCategoriesTableOrderingComposer,
      $$DuaCategoriesTableAnnotationComposer,
      $$DuaCategoriesTableCreateCompanionBuilder,
      $$DuaCategoriesTableUpdateCompanionBuilder,
      (DuaCategory, $$DuaCategoriesTableReferences),
      DuaCategory,
      PrefetchHooks Function({bool duaEntriesRefs})
    >;
typedef $$DuaEntriesTableCreateCompanionBuilder =
    DuaEntriesCompanion Function({
      required String id,
      required String categoryId,
      required String title,
      required String arabicText,
      Value<String?> transliteration,
      required String englishMeaning,
      Value<String?> banglaMeaning,
      required String sourceReference,
      Value<String?> benefitNote,
      required int sortOrder,
      Value<bool> isDefault,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DuaEntriesTableUpdateCompanionBuilder =
    DuaEntriesCompanion Function({
      Value<String> id,
      Value<String> categoryId,
      Value<String> title,
      Value<String> arabicText,
      Value<String?> transliteration,
      Value<String> englishMeaning,
      Value<String?> banglaMeaning,
      Value<String> sourceReference,
      Value<String?> benefitNote,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$DuaEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $DuaEntriesTable, DuaEntry> {
  $$DuaEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DuaCategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.duaCategories.createAlias(
        $_aliasNameGenerator(db.duaEntries.categoryId, db.duaCategories.id),
      );

  $$DuaCategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$DuaCategoriesTableTableManager(
      $_db,
      $_db.duaCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DuaUserStatesTable, List<DuaUserState>>
  _duaUserStatesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.duaUserStates,
    aliasName: $_aliasNameGenerator(db.duaEntries.id, db.duaUserStates.duaId),
  );

  $$DuaUserStatesTableProcessedTableManager get duaUserStatesRefs {
    final manager = $$DuaUserStatesTableTableManager(
      $_db,
      $_db.duaUserStates,
    ).filter((f) => f.duaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_duaUserStatesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DuaEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DuaEntriesTable> {
  $$DuaEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get englishMeaning => $composableBuilder(
    column: $table.englishMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get banglaMeaning => $composableBuilder(
    column: $table.banglaMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get benefitNote => $composableBuilder(
    column: $table.benefitNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DuaCategoriesTableFilterComposer get categoryId {
    final $$DuaCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.duaCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.duaCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> duaUserStatesRefs(
    Expression<bool> Function($$DuaUserStatesTableFilterComposer f) f,
  ) {
    final $$DuaUserStatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.duaUserStates,
      getReferencedColumn: (t) => t.duaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaUserStatesTableFilterComposer(
            $db: $db,
            $table: $db.duaUserStates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DuaEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DuaEntriesTable> {
  $$DuaEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get englishMeaning => $composableBuilder(
    column: $table.englishMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get banglaMeaning => $composableBuilder(
    column: $table.banglaMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get benefitNote => $composableBuilder(
    column: $table.benefitNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DuaCategoriesTableOrderingComposer get categoryId {
    final $$DuaCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.duaCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.duaCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DuaEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DuaEntriesTable> {
  $$DuaEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => column,
  );

  GeneratedColumn<String> get englishMeaning => $composableBuilder(
    column: $table.englishMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get banglaMeaning => $composableBuilder(
    column: $table.banglaMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get benefitNote => $composableBuilder(
    column: $table.benefitNote,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$DuaCategoriesTableAnnotationComposer get categoryId {
    final $$DuaCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.duaCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.duaCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> duaUserStatesRefs<T extends Object>(
    Expression<T> Function($$DuaUserStatesTableAnnotationComposer a) f,
  ) {
    final $$DuaUserStatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.duaUserStates,
      getReferencedColumn: (t) => t.duaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaUserStatesTableAnnotationComposer(
            $db: $db,
            $table: $db.duaUserStates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DuaEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DuaEntriesTable,
          DuaEntry,
          $$DuaEntriesTableFilterComposer,
          $$DuaEntriesTableOrderingComposer,
          $$DuaEntriesTableAnnotationComposer,
          $$DuaEntriesTableCreateCompanionBuilder,
          $$DuaEntriesTableUpdateCompanionBuilder,
          (DuaEntry, $$DuaEntriesTableReferences),
          DuaEntry,
          PrefetchHooks Function({bool categoryId, bool duaUserStatesRefs})
        > {
  $$DuaEntriesTableTableManager(_$AppDatabase db, $DuaEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DuaEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DuaEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DuaEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> arabicText = const Value.absent(),
                Value<String?> transliteration = const Value.absent(),
                Value<String> englishMeaning = const Value.absent(),
                Value<String?> banglaMeaning = const Value.absent(),
                Value<String> sourceReference = const Value.absent(),
                Value<String?> benefitNote = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DuaEntriesCompanion(
                id: id,
                categoryId: categoryId,
                title: title,
                arabicText: arabicText,
                transliteration: transliteration,
                englishMeaning: englishMeaning,
                banglaMeaning: banglaMeaning,
                sourceReference: sourceReference,
                benefitNote: benefitNote,
                sortOrder: sortOrder,
                isDefault: isDefault,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String categoryId,
                required String title,
                required String arabicText,
                Value<String?> transliteration = const Value.absent(),
                required String englishMeaning,
                Value<String?> banglaMeaning = const Value.absent(),
                required String sourceReference,
                Value<String?> benefitNote = const Value.absent(),
                required int sortOrder,
                Value<bool> isDefault = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DuaEntriesCompanion.insert(
                id: id,
                categoryId: categoryId,
                title: title,
                arabicText: arabicText,
                transliteration: transliteration,
                englishMeaning: englishMeaning,
                banglaMeaning: banglaMeaning,
                sourceReference: sourceReference,
                benefitNote: benefitNote,
                sortOrder: sortOrder,
                isDefault: isDefault,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DuaEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({categoryId = false, duaUserStatesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (duaUserStatesRefs) db.duaUserStates,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable: $$DuaEntriesTableReferences
                                        ._categoryIdTable(db),
                                    referencedColumn:
                                        $$DuaEntriesTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (duaUserStatesRefs)
                        await $_getPrefetchedData<
                          DuaEntry,
                          $DuaEntriesTable,
                          DuaUserState
                        >(
                          currentTable: table,
                          referencedTable: $$DuaEntriesTableReferences
                              ._duaUserStatesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DuaEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).duaUserStatesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.duaId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DuaEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DuaEntriesTable,
      DuaEntry,
      $$DuaEntriesTableFilterComposer,
      $$DuaEntriesTableOrderingComposer,
      $$DuaEntriesTableAnnotationComposer,
      $$DuaEntriesTableCreateCompanionBuilder,
      $$DuaEntriesTableUpdateCompanionBuilder,
      (DuaEntry, $$DuaEntriesTableReferences),
      DuaEntry,
      PrefetchHooks Function({bool categoryId, bool duaUserStatesRefs})
    >;
typedef $$DuaUserStatesTableCreateCompanionBuilder =
    DuaUserStatesCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String duaId,
      Value<bool> isFavorite,
      Value<String?> personalNote,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$DuaUserStatesTableUpdateCompanionBuilder =
    DuaUserStatesCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> duaId,
      Value<bool> isFavorite,
      Value<String?> personalNote,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

final class $$DuaUserStatesTableReferences
    extends BaseReferences<_$AppDatabase, $DuaUserStatesTable, DuaUserState> {
  $$DuaUserStatesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DuaEntriesTable _duaIdTable(_$AppDatabase db) =>
      db.duaEntries.createAlias(
        $_aliasNameGenerator(db.duaUserStates.duaId, db.duaEntries.id),
      );

  $$DuaEntriesTableProcessedTableManager get duaId {
    final $_column = $_itemColumn<String>('dua_id')!;

    final manager = $$DuaEntriesTableTableManager(
      $_db,
      $_db.duaEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_duaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DuaUserStatesTableFilterComposer
    extends Composer<_$AppDatabase, $DuaUserStatesTable> {
  $$DuaUserStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personalNote => $composableBuilder(
    column: $table.personalNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DuaEntriesTableFilterComposer get duaId {
    final $$DuaEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.duaId,
      referencedTable: $db.duaEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaEntriesTableFilterComposer(
            $db: $db,
            $table: $db.duaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DuaUserStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $DuaUserStatesTable> {
  $$DuaUserStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personalNote => $composableBuilder(
    column: $table.personalNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DuaEntriesTableOrderingComposer get duaId {
    final $$DuaEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.duaId,
      referencedTable: $db.duaEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.duaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DuaUserStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DuaUserStatesTable> {
  $$DuaUserStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<String> get personalNote => $composableBuilder(
    column: $table.personalNote,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  $$DuaEntriesTableAnnotationComposer get duaId {
    final $$DuaEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.duaId,
      referencedTable: $db.duaEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DuaEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.duaEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DuaUserStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DuaUserStatesTable,
          DuaUserState,
          $$DuaUserStatesTableFilterComposer,
          $$DuaUserStatesTableOrderingComposer,
          $$DuaUserStatesTableAnnotationComposer,
          $$DuaUserStatesTableCreateCompanionBuilder,
          $$DuaUserStatesTableUpdateCompanionBuilder,
          (DuaUserState, $$DuaUserStatesTableReferences),
          DuaUserState,
          PrefetchHooks Function({bool duaId})
        > {
  $$DuaUserStatesTableTableManager(_$AppDatabase db, $DuaUserStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DuaUserStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DuaUserStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DuaUserStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> duaId = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<String?> personalNote = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DuaUserStatesCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                duaId: duaId,
                isFavorite: isFavorite,
                personalNote: personalNote,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String duaId,
                Value<bool> isFavorite = const Value.absent(),
                Value<String?> personalNote = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DuaUserStatesCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                duaId: duaId,
                isFavorite: isFavorite,
                personalNote: personalNote,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DuaUserStatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({duaId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (duaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.duaId,
                                referencedTable: $$DuaUserStatesTableReferences
                                    ._duaIdTable(db),
                                referencedColumn: $$DuaUserStatesTableReferences
                                    ._duaIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DuaUserStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DuaUserStatesTable,
      DuaUserState,
      $$DuaUserStatesTableFilterComposer,
      $$DuaUserStatesTableOrderingComposer,
      $$DuaUserStatesTableAnnotationComposer,
      $$DuaUserStatesTableCreateCompanionBuilder,
      $$DuaUserStatesTableUpdateCompanionBuilder,
      (DuaUserState, $$DuaUserStatesTableReferences),
      DuaUserState,
      PrefetchHooks Function({bool duaId})
    >;
typedef $$ReminderRulesTableCreateCompanionBuilder =
    ReminderRulesCompanion Function({
      required String id,
      Value<String?> remoteId,
      Value<String?> userId,
      required String targetType,
      required String targetId,
      required String title,
      Value<String?> titleKey,
      Value<String?> descriptionKey,
      Value<bool> isCore,
      Value<bool> canDisable,
      Value<String> deliveryMode,
      Value<String?> prayerName,
      Value<int?> fixedTimeMinutes,
      Value<int?> offsetMinutes,
      Value<String?> repeatDays,
      Value<String> snoozePolicy,
      Value<bool> vibrationEnabled,
      Value<String?> soundKey,
      Value<String> scheduleType,
      Value<int?> hour,
      Value<int?> minute,
      Value<String?> daysOfWeek,
      Value<String?> anchorPrayer,
      Value<int?> anchorOffset,
      Value<String> tone,
      Value<bool> isEnabled,
      Value<String> syncStatus,
      Value<String?> note,
      Value<String?> categoryId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ReminderRulesTableUpdateCompanionBuilder =
    ReminderRulesCompanion Function({
      Value<String> id,
      Value<String?> remoteId,
      Value<String?> userId,
      Value<String> targetType,
      Value<String> targetId,
      Value<String> title,
      Value<String?> titleKey,
      Value<String?> descriptionKey,
      Value<bool> isCore,
      Value<bool> canDisable,
      Value<String> deliveryMode,
      Value<String?> prayerName,
      Value<int?> fixedTimeMinutes,
      Value<int?> offsetMinutes,
      Value<String?> repeatDays,
      Value<String> snoozePolicy,
      Value<bool> vibrationEnabled,
      Value<String?> soundKey,
      Value<String> scheduleType,
      Value<int?> hour,
      Value<int?> minute,
      Value<String?> daysOfWeek,
      Value<String?> anchorPrayer,
      Value<int?> anchorOffset,
      Value<String> tone,
      Value<bool> isEnabled,
      Value<String> syncStatus,
      Value<String?> note,
      Value<String?> categoryId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$ReminderRulesTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descriptionKey => $composableBuilder(
    column: $table.descriptionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCore => $composableBuilder(
    column: $table.isCore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get canDisable => $composableBuilder(
    column: $table.canDisable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deliveryMode => $composableBuilder(
    column: $table.deliveryMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fixedTimeMinutes => $composableBuilder(
    column: $table.fixedTimeMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repeatDays => $composableBuilder(
    column: $table.repeatDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snoozePolicy => $composableBuilder(
    column: $table.snoozePolicy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get vibrationEnabled => $composableBuilder(
    column: $table.vibrationEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get soundKey => $composableBuilder(
    column: $table.soundKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleType => $composableBuilder(
    column: $table.scheduleType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorPrayer => $composableBuilder(
    column: $table.anchorPrayer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anchorOffset => $composableBuilder(
    column: $table.anchorOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tone => $composableBuilder(
    column: $table.tone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descriptionKey => $composableBuilder(
    column: $table.descriptionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCore => $composableBuilder(
    column: $table.isCore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get canDisable => $composableBuilder(
    column: $table.canDisable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deliveryMode => $composableBuilder(
    column: $table.deliveryMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fixedTimeMinutes => $composableBuilder(
    column: $table.fixedTimeMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repeatDays => $composableBuilder(
    column: $table.repeatDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snoozePolicy => $composableBuilder(
    column: $table.snoozePolicy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get vibrationEnabled => $composableBuilder(
    column: $table.vibrationEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get soundKey => $composableBuilder(
    column: $table.soundKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleType => $composableBuilder(
    column: $table.scheduleType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorPrayer => $composableBuilder(
    column: $table.anchorPrayer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anchorOffset => $composableBuilder(
    column: $table.anchorOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tone => $composableBuilder(
    column: $table.tone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderRulesTable> {
  $$ReminderRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleKey =>
      $composableBuilder(column: $table.titleKey, builder: (column) => column);

  GeneratedColumn<String> get descriptionKey => $composableBuilder(
    column: $table.descriptionKey,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCore =>
      $composableBuilder(column: $table.isCore, builder: (column) => column);

  GeneratedColumn<bool> get canDisable => $composableBuilder(
    column: $table.canDisable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deliveryMode => $composableBuilder(
    column: $table.deliveryMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fixedTimeMinutes => $composableBuilder(
    column: $table.fixedTimeMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get repeatDays => $composableBuilder(
    column: $table.repeatDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get snoozePolicy => $composableBuilder(
    column: $table.snoozePolicy,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get vibrationEnabled => $composableBuilder(
    column: $table.vibrationEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get soundKey =>
      $composableBuilder(column: $table.soundKey, builder: (column) => column);

  GeneratedColumn<String> get scheduleType => $composableBuilder(
    column: $table.scheduleType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get minute =>
      $composableBuilder(column: $table.minute, builder: (column) => column);

  GeneratedColumn<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anchorPrayer => $composableBuilder(
    column: $table.anchorPrayer,
    builder: (column) => column,
  );

  GeneratedColumn<int> get anchorOffset => $composableBuilder(
    column: $table.anchorOffset,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tone =>
      $composableBuilder(column: $table.tone, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$ReminderRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderRulesTable,
          ReminderRule,
          $$ReminderRulesTableFilterComposer,
          $$ReminderRulesTableOrderingComposer,
          $$ReminderRulesTableAnnotationComposer,
          $$ReminderRulesTableCreateCompanionBuilder,
          $$ReminderRulesTableUpdateCompanionBuilder,
          (
            ReminderRule,
            BaseReferences<_$AppDatabase, $ReminderRulesTable, ReminderRule>,
          ),
          ReminderRule,
          PrefetchHooks Function()
        > {
  $$ReminderRulesTableTableManager(_$AppDatabase db, $ReminderRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> targetType = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleKey = const Value.absent(),
                Value<String?> descriptionKey = const Value.absent(),
                Value<bool> isCore = const Value.absent(),
                Value<bool> canDisable = const Value.absent(),
                Value<String> deliveryMode = const Value.absent(),
                Value<String?> prayerName = const Value.absent(),
                Value<int?> fixedTimeMinutes = const Value.absent(),
                Value<int?> offsetMinutes = const Value.absent(),
                Value<String?> repeatDays = const Value.absent(),
                Value<String> snoozePolicy = const Value.absent(),
                Value<bool> vibrationEnabled = const Value.absent(),
                Value<String?> soundKey = const Value.absent(),
                Value<String> scheduleType = const Value.absent(),
                Value<int?> hour = const Value.absent(),
                Value<int?> minute = const Value.absent(),
                Value<String?> daysOfWeek = const Value.absent(),
                Value<String?> anchorPrayer = const Value.absent(),
                Value<int?> anchorOffset = const Value.absent(),
                Value<String> tone = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderRulesCompanion(
                id: id,
                remoteId: remoteId,
                userId: userId,
                targetType: targetType,
                targetId: targetId,
                title: title,
                titleKey: titleKey,
                descriptionKey: descriptionKey,
                isCore: isCore,
                canDisable: canDisable,
                deliveryMode: deliveryMode,
                prayerName: prayerName,
                fixedTimeMinutes: fixedTimeMinutes,
                offsetMinutes: offsetMinutes,
                repeatDays: repeatDays,
                snoozePolicy: snoozePolicy,
                vibrationEnabled: vibrationEnabled,
                soundKey: soundKey,
                scheduleType: scheduleType,
                hour: hour,
                minute: minute,
                daysOfWeek: daysOfWeek,
                anchorPrayer: anchorPrayer,
                anchorOffset: anchorOffset,
                tone: tone,
                isEnabled: isEnabled,
                syncStatus: syncStatus,
                note: note,
                categoryId: categoryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> remoteId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                required String targetType,
                required String targetId,
                required String title,
                Value<String?> titleKey = const Value.absent(),
                Value<String?> descriptionKey = const Value.absent(),
                Value<bool> isCore = const Value.absent(),
                Value<bool> canDisable = const Value.absent(),
                Value<String> deliveryMode = const Value.absent(),
                Value<String?> prayerName = const Value.absent(),
                Value<int?> fixedTimeMinutes = const Value.absent(),
                Value<int?> offsetMinutes = const Value.absent(),
                Value<String?> repeatDays = const Value.absent(),
                Value<String> snoozePolicy = const Value.absent(),
                Value<bool> vibrationEnabled = const Value.absent(),
                Value<String?> soundKey = const Value.absent(),
                Value<String> scheduleType = const Value.absent(),
                Value<int?> hour = const Value.absent(),
                Value<int?> minute = const Value.absent(),
                Value<String?> daysOfWeek = const Value.absent(),
                Value<String?> anchorPrayer = const Value.absent(),
                Value<int?> anchorOffset = const Value.absent(),
                Value<String> tone = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderRulesCompanion.insert(
                id: id,
                remoteId: remoteId,
                userId: userId,
                targetType: targetType,
                targetId: targetId,
                title: title,
                titleKey: titleKey,
                descriptionKey: descriptionKey,
                isCore: isCore,
                canDisable: canDisable,
                deliveryMode: deliveryMode,
                prayerName: prayerName,
                fixedTimeMinutes: fixedTimeMinutes,
                offsetMinutes: offsetMinutes,
                repeatDays: repeatDays,
                snoozePolicy: snoozePolicy,
                vibrationEnabled: vibrationEnabled,
                soundKey: soundKey,
                scheduleType: scheduleType,
                hour: hour,
                minute: minute,
                daysOfWeek: daysOfWeek,
                anchorPrayer: anchorPrayer,
                anchorOffset: anchorOffset,
                tone: tone,
                isEnabled: isEnabled,
                syncStatus: syncStatus,
                note: note,
                categoryId: categoryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderRulesTable,
      ReminderRule,
      $$ReminderRulesTableFilterComposer,
      $$ReminderRulesTableOrderingComposer,
      $$ReminderRulesTableAnnotationComposer,
      $$ReminderRulesTableCreateCompanionBuilder,
      $$ReminderRulesTableUpdateCompanionBuilder,
      (
        ReminderRule,
        BaseReferences<_$AppDatabase, $ReminderRulesTable, ReminderRule>,
      ),
      ReminderRule,
      PrefetchHooks Function()
    >;
typedef $$ReminderCategoriesTableCreateCompanionBuilder =
    ReminderCategoriesCompanion Function({
      required String id,
      required String name,
      Value<String?> iconKey,
      Value<String?> colorToken,
      Value<bool> isDefault,
      Value<int> sortOrder,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ReminderCategoriesTableUpdateCompanionBuilder =
    ReminderCategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> iconKey,
      Value<String?> colorToken,
      Value<bool> isDefault,
      Value<int> sortOrder,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$ReminderCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderCategoriesTable> {
  $$ReminderCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReminderCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderCategoriesTable> {
  $$ReminderCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReminderCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderCategoriesTable> {
  $$ReminderCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$ReminderCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderCategoriesTable,
          ReminderCategory,
          $$ReminderCategoriesTableFilterComposer,
          $$ReminderCategoriesTableOrderingComposer,
          $$ReminderCategoriesTableAnnotationComposer,
          $$ReminderCategoriesTableCreateCompanionBuilder,
          $$ReminderCategoriesTableUpdateCompanionBuilder,
          (
            ReminderCategory,
            BaseReferences<
              _$AppDatabase,
              $ReminderCategoriesTable,
              ReminderCategory
            >,
          ),
          ReminderCategory,
          PrefetchHooks Function()
        > {
  $$ReminderCategoriesTableTableManager(
    _$AppDatabase db,
    $ReminderCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> iconKey = const Value.absent(),
                Value<String?> colorToken = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderCategoriesCompanion(
                id: id,
                name: name,
                iconKey: iconKey,
                colorToken: colorToken,
                isDefault: isDefault,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> iconKey = const Value.absent(),
                Value<String?> colorToken = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderCategoriesCompanion.insert(
                id: id,
                name: name,
                iconKey: iconKey,
                colorToken: colorToken,
                isDefault: isDefault,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderCategoriesTable,
      ReminderCategory,
      $$ReminderCategoriesTableFilterComposer,
      $$ReminderCategoriesTableOrderingComposer,
      $$ReminderCategoriesTableAnnotationComposer,
      $$ReminderCategoriesTableCreateCompanionBuilder,
      $$ReminderCategoriesTableUpdateCompanionBuilder,
      (
        ReminderCategory,
        BaseReferences<
          _$AppDatabase,
          $ReminderCategoriesTable,
          ReminderCategory
        >,
      ),
      ReminderCategory,
      PrefetchHooks Function()
    >;
typedef $$KazaTrackersTableCreateCompanionBuilder =
    KazaTrackersCompanion Function({
      required String id,
      required String prayerName,
      Value<int> pendingCount,
      Value<int> completedCount,
      Value<int?> dailyTarget,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$KazaTrackersTableUpdateCompanionBuilder =
    KazaTrackersCompanion Function({
      Value<String> id,
      Value<String> prayerName,
      Value<int> pendingCount,
      Value<int> completedCount,
      Value<int?> dailyTarget,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$KazaTrackersTableFilterComposer
    extends Composer<_$AppDatabase, $KazaTrackersTable> {
  $$KazaTrackersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pendingCount => $composableBuilder(
    column: $table.pendingCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KazaTrackersTableOrderingComposer
    extends Composer<_$AppDatabase, $KazaTrackersTable> {
  $$KazaTrackersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pendingCount => $composableBuilder(
    column: $table.pendingCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KazaTrackersTableAnnotationComposer
    extends Composer<_$AppDatabase, $KazaTrackersTable> {
  $$KazaTrackersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pendingCount => $composableBuilder(
    column: $table.pendingCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedCount => $composableBuilder(
    column: $table.completedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$KazaTrackersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KazaTrackersTable,
          KazaTracker,
          $$KazaTrackersTableFilterComposer,
          $$KazaTrackersTableOrderingComposer,
          $$KazaTrackersTableAnnotationComposer,
          $$KazaTrackersTableCreateCompanionBuilder,
          $$KazaTrackersTableUpdateCompanionBuilder,
          (
            KazaTracker,
            BaseReferences<_$AppDatabase, $KazaTrackersTable, KazaTracker>,
          ),
          KazaTracker,
          PrefetchHooks Function()
        > {
  $$KazaTrackersTableTableManager(_$AppDatabase db, $KazaTrackersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KazaTrackersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KazaTrackersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KazaTrackersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> prayerName = const Value.absent(),
                Value<int> pendingCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                Value<int?> dailyTarget = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KazaTrackersCompanion(
                id: id,
                prayerName: prayerName,
                pendingCount: pendingCount,
                completedCount: completedCount,
                dailyTarget: dailyTarget,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String prayerName,
                Value<int> pendingCount = const Value.absent(),
                Value<int> completedCount = const Value.absent(),
                Value<int?> dailyTarget = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => KazaTrackersCompanion.insert(
                id: id,
                prayerName: prayerName,
                pendingCount: pendingCount,
                completedCount: completedCount,
                dailyTarget: dailyTarget,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KazaTrackersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KazaTrackersTable,
      KazaTracker,
      $$KazaTrackersTableFilterComposer,
      $$KazaTrackersTableOrderingComposer,
      $$KazaTrackersTableAnnotationComposer,
      $$KazaTrackersTableCreateCompanionBuilder,
      $$KazaTrackersTableUpdateCompanionBuilder,
      (
        KazaTracker,
        BaseReferences<_$AppDatabase, $KazaTrackersTable, KazaTracker>,
      ),
      KazaTracker,
      PrefetchHooks Function()
    >;
typedef $$KazaLogsTableCreateCompanionBuilder =
    KazaLogsCompanion Function({
      required String id,
      required String prayerName,
      required DateTime logDate,
      Value<int> count,
      Value<DateTime?> loggedAt,
      Value<String?> note,
      Value<String> syncStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$KazaLogsTableUpdateCompanionBuilder =
    KazaLogsCompanion Function({
      Value<String> id,
      Value<String> prayerName,
      Value<DateTime> logDate,
      Value<int> count,
      Value<DateTime?> loggedAt,
      Value<String?> note,
      Value<String> syncStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$KazaLogsTableFilterComposer
    extends Composer<_$AppDatabase, $KazaLogsTable> {
  $$KazaLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KazaLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $KazaLogsTable> {
  $$KazaLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KazaLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KazaLogsTable> {
  $$KazaLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$KazaLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KazaLogsTable,
          KazaLog,
          $$KazaLogsTableFilterComposer,
          $$KazaLogsTableOrderingComposer,
          $$KazaLogsTableAnnotationComposer,
          $$KazaLogsTableCreateCompanionBuilder,
          $$KazaLogsTableUpdateCompanionBuilder,
          (KazaLog, BaseReferences<_$AppDatabase, $KazaLogsTable, KazaLog>),
          KazaLog,
          PrefetchHooks Function()
        > {
  $$KazaLogsTableTableManager(_$AppDatabase db, $KazaLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KazaLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KazaLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KazaLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> prayerName = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KazaLogsCompanion(
                id: id,
                prayerName: prayerName,
                logDate: logDate,
                count: count,
                loggedAt: loggedAt,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String prayerName,
                required DateTime logDate,
                Value<int> count = const Value.absent(),
                Value<DateTime?> loggedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => KazaLogsCompanion.insert(
                id: id,
                prayerName: prayerName,
                logDate: logDate,
                count: count,
                loggedAt: loggedAt,
                note: note,
                syncStatus: syncStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KazaLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KazaLogsTable,
      KazaLog,
      $$KazaLogsTableFilterComposer,
      $$KazaLogsTableOrderingComposer,
      $$KazaLogsTableAnnotationComposer,
      $$KazaLogsTableCreateCompanionBuilder,
      $$KazaLogsTableUpdateCompanionBuilder,
      (KazaLog, BaseReferences<_$AppDatabase, $KazaLogsTable, KazaLog>),
      KazaLog,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$PrayerTimeCachesTableCreateCompanionBuilder =
    PrayerTimeCachesCompanion Function({
      required DateTime date,
      required double latitude,
      required double longitude,
      required String calculationMethod,
      required String madhab,
      required String highLatitudeRule,
      required String timezone,
      required String methodName,
      required String fajr,
      required String sunrise,
      required String dhuhr,
      required String asr,
      required String maghrib,
      required String isha,
      Value<int> rowid,
    });
typedef $$PrayerTimeCachesTableUpdateCompanionBuilder =
    PrayerTimeCachesCompanion Function({
      Value<DateTime> date,
      Value<double> latitude,
      Value<double> longitude,
      Value<String> calculationMethod,
      Value<String> madhab,
      Value<String> highLatitudeRule,
      Value<String> timezone,
      Value<String> methodName,
      Value<String> fajr,
      Value<String> sunrise,
      Value<String> dhuhr,
      Value<String> asr,
      Value<String> maghrib,
      Value<String> isha,
      Value<int> rowid,
    });

class $$PrayerTimeCachesTableFilterComposer
    extends Composer<_$AppDatabase, $PrayerTimeCachesTable> {
  $$PrayerTimeCachesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get madhab => $composableBuilder(
    column: $table.madhab,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get highLatitudeRule => $composableBuilder(
    column: $table.highLatitudeRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get methodName => $composableBuilder(
    column: $table.methodName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fajr => $composableBuilder(
    column: $table.fajr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sunrise => $composableBuilder(
    column: $table.sunrise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dhuhr => $composableBuilder(
    column: $table.dhuhr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asr => $composableBuilder(
    column: $table.asr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get maghrib => $composableBuilder(
    column: $table.maghrib,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get isha => $composableBuilder(
    column: $table.isha,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerTimeCachesTableOrderingComposer
    extends Composer<_$AppDatabase, $PrayerTimeCachesTable> {
  $$PrayerTimeCachesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get madhab => $composableBuilder(
    column: $table.madhab,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get highLatitudeRule => $composableBuilder(
    column: $table.highLatitudeRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get methodName => $composableBuilder(
    column: $table.methodName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fajr => $composableBuilder(
    column: $table.fajr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sunrise => $composableBuilder(
    column: $table.sunrise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dhuhr => $composableBuilder(
    column: $table.dhuhr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asr => $composableBuilder(
    column: $table.asr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get maghrib => $composableBuilder(
    column: $table.maghrib,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get isha => $composableBuilder(
    column: $table.isha,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerTimeCachesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PrayerTimeCachesTable> {
  $$PrayerTimeCachesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get madhab =>
      $composableBuilder(column: $table.madhab, builder: (column) => column);

  GeneratedColumn<String> get highLatitudeRule => $composableBuilder(
    column: $table.highLatitudeRule,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<String> get methodName => $composableBuilder(
    column: $table.methodName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fajr =>
      $composableBuilder(column: $table.fajr, builder: (column) => column);

  GeneratedColumn<String> get sunrise =>
      $composableBuilder(column: $table.sunrise, builder: (column) => column);

  GeneratedColumn<String> get dhuhr =>
      $composableBuilder(column: $table.dhuhr, builder: (column) => column);

  GeneratedColumn<String> get asr =>
      $composableBuilder(column: $table.asr, builder: (column) => column);

  GeneratedColumn<String> get maghrib =>
      $composableBuilder(column: $table.maghrib, builder: (column) => column);

  GeneratedColumn<String> get isha =>
      $composableBuilder(column: $table.isha, builder: (column) => column);
}

class $$PrayerTimeCachesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrayerTimeCachesTable,
          PrayerTimeCache,
          $$PrayerTimeCachesTableFilterComposer,
          $$PrayerTimeCachesTableOrderingComposer,
          $$PrayerTimeCachesTableAnnotationComposer,
          $$PrayerTimeCachesTableCreateCompanionBuilder,
          $$PrayerTimeCachesTableUpdateCompanionBuilder,
          (
            PrayerTimeCache,
            BaseReferences<
              _$AppDatabase,
              $PrayerTimeCachesTable,
              PrayerTimeCache
            >,
          ),
          PrayerTimeCache,
          PrefetchHooks Function()
        > {
  $$PrayerTimeCachesTableTableManager(
    _$AppDatabase db,
    $PrayerTimeCachesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerTimeCachesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerTimeCachesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayerTimeCachesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> date = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String> calculationMethod = const Value.absent(),
                Value<String> madhab = const Value.absent(),
                Value<String> highLatitudeRule = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<String> methodName = const Value.absent(),
                Value<String> fajr = const Value.absent(),
                Value<String> sunrise = const Value.absent(),
                Value<String> dhuhr = const Value.absent(),
                Value<String> asr = const Value.absent(),
                Value<String> maghrib = const Value.absent(),
                Value<String> isha = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerTimeCachesCompanion(
                date: date,
                latitude: latitude,
                longitude: longitude,
                calculationMethod: calculationMethod,
                madhab: madhab,
                highLatitudeRule: highLatitudeRule,
                timezone: timezone,
                methodName: methodName,
                fajr: fajr,
                sunrise: sunrise,
                dhuhr: dhuhr,
                asr: asr,
                maghrib: maghrib,
                isha: isha,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime date,
                required double latitude,
                required double longitude,
                required String calculationMethod,
                required String madhab,
                required String highLatitudeRule,
                required String timezone,
                required String methodName,
                required String fajr,
                required String sunrise,
                required String dhuhr,
                required String asr,
                required String maghrib,
                required String isha,
                Value<int> rowid = const Value.absent(),
              }) => PrayerTimeCachesCompanion.insert(
                date: date,
                latitude: latitude,
                longitude: longitude,
                calculationMethod: calculationMethod,
                madhab: madhab,
                highLatitudeRule: highLatitudeRule,
                timezone: timezone,
                methodName: methodName,
                fajr: fajr,
                sunrise: sunrise,
                dhuhr: dhuhr,
                asr: asr,
                maghrib: maghrib,
                isha: isha,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerTimeCachesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrayerTimeCachesTable,
      PrayerTimeCache,
      $$PrayerTimeCachesTableFilterComposer,
      $$PrayerTimeCachesTableOrderingComposer,
      $$PrayerTimeCachesTableAnnotationComposer,
      $$PrayerTimeCachesTableCreateCompanionBuilder,
      $$PrayerTimeCachesTableUpdateCompanionBuilder,
      (
        PrayerTimeCache,
        BaseReferences<_$AppDatabase, $PrayerTimeCachesTable, PrayerTimeCache>,
      ),
      PrayerTimeCache,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$PrayerDefinitionsTableTableManager get prayerDefinitions =>
      $$PrayerDefinitionsTableTableManager(_db, _db.prayerDefinitions);
  $$PrayerLogsTableTableManager get prayerLogs =>
      $$PrayerLogsTableTableManager(_db, _db.prayerLogs);
  $$TrackerCategoriesTableTableManager get trackerCategories =>
      $$TrackerCategoriesTableTableManager(_db, _db.trackerCategories);
  $$TrackerItemsTableTableManager get trackerItems =>
      $$TrackerItemsTableTableManager(_db, _db.trackerItems);
  $$DailyAmalLogsTableTableManager get dailyAmalLogs =>
      $$DailyAmalLogsTableTableManager(_db, _db.dailyAmalLogs);
  $$DhikrLogsTableTableManager get dhikrLogs =>
      $$DhikrLogsTableTableManager(_db, _db.dhikrLogs);
  $$ReadingLogsTableTableManager get readingLogs =>
      $$ReadingLogsTableTableManager(_db, _db.readingLogs);
  $$GunahLogsTableTableManager get gunahLogs =>
      $$GunahLogsTableTableManager(_db, _db.gunahLogs);
  $$DuaCategoriesTableTableManager get duaCategories =>
      $$DuaCategoriesTableTableManager(_db, _db.duaCategories);
  $$DuaEntriesTableTableManager get duaEntries =>
      $$DuaEntriesTableTableManager(_db, _db.duaEntries);
  $$DuaUserStatesTableTableManager get duaUserStates =>
      $$DuaUserStatesTableTableManager(_db, _db.duaUserStates);
  $$ReminderRulesTableTableManager get reminderRules =>
      $$ReminderRulesTableTableManager(_db, _db.reminderRules);
  $$ReminderCategoriesTableTableManager get reminderCategories =>
      $$ReminderCategoriesTableTableManager(_db, _db.reminderCategories);
  $$KazaTrackersTableTableManager get kazaTrackers =>
      $$KazaTrackersTableTableManager(_db, _db.kazaTrackers);
  $$KazaLogsTableTableManager get kazaLogs =>
      $$KazaLogsTableTableManager(_db, _db.kazaLogs);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$PrayerTimeCachesTableTableManager get prayerTimeCaches =>
      $$PrayerTimeCachesTableTableManager(_db, _db.prayerTimeCaches);
}
