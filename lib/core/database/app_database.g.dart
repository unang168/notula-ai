// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MeetingSeriesTableTable extends MeetingSeriesTable
    with TableInfo<$MeetingSeriesTableTable, MeetingSeriesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeetingSeriesTableTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('CROSS_DEPT'),
  );
  static const VerificationMeta _defaultTemplateMeta = const VerificationMeta(
    'defaultTemplate',
  );
  @override
  late final GeneratedColumn<String> defaultTemplate = GeneratedColumn<String>(
    'default_template',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('CROSS_DEPT'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
    category,
    defaultTemplate,
    description,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meeting_series';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeetingSeriesTableData> instance, {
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
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('default_template')) {
      context.handle(
        _defaultTemplateMeta,
        defaultTemplate.isAcceptableOrUnknown(
          data['default_template']!,
          _defaultTemplateMeta,
        ),
      );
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
  MeetingSeriesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeetingSeriesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      defaultTemplate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_template'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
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
  $MeetingSeriesTableTable createAlias(String alias) {
    return $MeetingSeriesTableTable(attachedDatabase, alias);
  }
}

class MeetingSeriesTableData extends DataClass
    implements Insertable<MeetingSeriesTableData> {
  final String id;
  final String name;
  final String category;
  final String defaultTemplate;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;
  const MeetingSeriesTableData({
    required this.id,
    required this.name,
    required this.category,
    required this.defaultTemplate,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['default_template'] = Variable<String>(defaultTemplate);
    map['description'] = Variable<String>(description);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MeetingSeriesTableCompanion toCompanion(bool nullToAbsent) {
    return MeetingSeriesTableCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      defaultTemplate: Value(defaultTemplate),
      description: Value(description),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MeetingSeriesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeetingSeriesTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      defaultTemplate: serializer.fromJson<String>(json['defaultTemplate']),
      description: serializer.fromJson<String>(json['description']),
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
      'category': serializer.toJson<String>(category),
      'defaultTemplate': serializer.toJson<String>(defaultTemplate),
      'description': serializer.toJson<String>(description),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MeetingSeriesTableData copyWith({
    String? id,
    String? name,
    String? category,
    String? defaultTemplate,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => MeetingSeriesTableData(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    defaultTemplate: defaultTemplate ?? this.defaultTemplate,
    description: description ?? this.description,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MeetingSeriesTableData copyWithCompanion(MeetingSeriesTableCompanion data) {
    return MeetingSeriesTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      defaultTemplate: data.defaultTemplate.present
          ? data.defaultTemplate.value
          : this.defaultTemplate,
      description: data.description.present
          ? data.description.value
          : this.description,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeetingSeriesTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('defaultTemplate: $defaultTemplate, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    defaultTemplate,
    description,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeetingSeriesTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.defaultTemplate == this.defaultTemplate &&
          other.description == this.description &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MeetingSeriesTableCompanion
    extends UpdateCompanion<MeetingSeriesTableData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<String> defaultTemplate;
  final Value<String> description;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MeetingSeriesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.defaultTemplate = const Value.absent(),
    this.description = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeetingSeriesTableCompanion.insert({
    required String id,
    required String name,
    this.category = const Value.absent(),
    this.defaultTemplate = const Value.absent(),
    this.description = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MeetingSeriesTableData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? defaultTemplate,
    Expression<String>? description,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (defaultTemplate != null) 'default_template': defaultTemplate,
      if (description != null) 'description': description,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeetingSeriesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<String>? defaultTemplate,
    Value<String>? description,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MeetingSeriesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      defaultTemplate: defaultTemplate ?? this.defaultTemplate,
      description: description ?? this.description,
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
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (defaultTemplate.present) {
      map['default_template'] = Variable<String>(defaultTemplate.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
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
    return (StringBuffer('MeetingSeriesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('defaultTemplate: $defaultTemplate, ')
          ..write('description: $description, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTableTable extends PeopleTable
    with TableInfo<$PeopleTableTable, PeopleTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTableTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _aliasesMeta = const VerificationMeta(
    'aliases',
  );
  @override
  late final GeneratedColumn<String> aliases = GeneratedColumn<String>(
    'aliases',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('MANAGER'),
  );
  static const VerificationMeta _departmentMeta = const VerificationMeta(
    'department',
  );
  @override
  late final GeneratedColumn<String> department = GeneratedColumn<String>(
    'department',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _phoneWaMeta = const VerificationMeta(
    'phoneWa',
  );
  @override
  late final GeneratedColumn<String> phoneWa = GeneratedColumn<String>(
    'phone_wa',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _voiceSamplePathMeta = const VerificationMeta(
    'voiceSamplePath',
  );
  @override
  late final GeneratedColumn<String> voiceSamplePath = GeneratedColumn<String>(
    'voice_sample_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _voiceSampleDurationSecMeta =
      const VerificationMeta('voiceSampleDurationSec');
  @override
  late final GeneratedColumn<int> voiceSampleDurationSec = GeneratedColumn<int>(
    'voice_sample_duration_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isSelfMeta = const VerificationMeta('isSelf');
  @override
  late final GeneratedColumn<bool> isSelf = GeneratedColumn<bool>(
    'is_self',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_self" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    name,
    aliases,
    role,
    department,
    phoneWa,
    email,
    voiceSamplePath,
    voiceSampleDurationSec,
    isSelf,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeopleTableData> instance, {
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
    if (data.containsKey('aliases')) {
      context.handle(
        _aliasesMeta,
        aliases.isAcceptableOrUnknown(data['aliases']!, _aliasesMeta),
      );
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('department')) {
      context.handle(
        _departmentMeta,
        department.isAcceptableOrUnknown(data['department']!, _departmentMeta),
      );
    }
    if (data.containsKey('phone_wa')) {
      context.handle(
        _phoneWaMeta,
        phoneWa.isAcceptableOrUnknown(data['phone_wa']!, _phoneWaMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('voice_sample_path')) {
      context.handle(
        _voiceSamplePathMeta,
        voiceSamplePath.isAcceptableOrUnknown(
          data['voice_sample_path']!,
          _voiceSamplePathMeta,
        ),
      );
    }
    if (data.containsKey('voice_sample_duration_sec')) {
      context.handle(
        _voiceSampleDurationSecMeta,
        voiceSampleDurationSec.isAcceptableOrUnknown(
          data['voice_sample_duration_sec']!,
          _voiceSampleDurationSecMeta,
        ),
      );
    }
    if (data.containsKey('is_self')) {
      context.handle(
        _isSelfMeta,
        isSelf.isAcceptableOrUnknown(data['is_self']!, _isSelfMeta),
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
  PeopleTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeopleTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      aliases: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aliases'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      department: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department'],
      )!,
      phoneWa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone_wa'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      voiceSamplePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}voice_sample_path'],
      )!,
      voiceSampleDurationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}voice_sample_duration_sec'],
      )!,
      isSelf: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_self'],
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
  $PeopleTableTable createAlias(String alias) {
    return $PeopleTableTable(attachedDatabase, alias);
  }
}

class PeopleTableData extends DataClass implements Insertable<PeopleTableData> {
  final String id;
  final String name;
  final String aliases;
  final String role;
  final String department;
  final String phoneWa;
  final String email;
  final String voiceSamplePath;
  final int voiceSampleDurationSec;
  final bool isSelf;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  const PeopleTableData({
    required this.id,
    required this.name,
    required this.aliases,
    required this.role,
    required this.department,
    required this.phoneWa,
    required this.email,
    required this.voiceSamplePath,
    required this.voiceSampleDurationSec,
    required this.isSelf,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['aliases'] = Variable<String>(aliases);
    map['role'] = Variable<String>(role);
    map['department'] = Variable<String>(department);
    map['phone_wa'] = Variable<String>(phoneWa);
    map['email'] = Variable<String>(email);
    map['voice_sample_path'] = Variable<String>(voiceSamplePath);
    map['voice_sample_duration_sec'] = Variable<int>(voiceSampleDurationSec);
    map['is_self'] = Variable<bool>(isSelf);
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PeopleTableCompanion toCompanion(bool nullToAbsent) {
    return PeopleTableCompanion(
      id: Value(id),
      name: Value(name),
      aliases: Value(aliases),
      role: Value(role),
      department: Value(department),
      phoneWa: Value(phoneWa),
      email: Value(email),
      voiceSamplePath: Value(voiceSamplePath),
      voiceSampleDurationSec: Value(voiceSampleDurationSec),
      isSelf: Value(isSelf),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PeopleTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeopleTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      aliases: serializer.fromJson<String>(json['aliases']),
      role: serializer.fromJson<String>(json['role']),
      department: serializer.fromJson<String>(json['department']),
      phoneWa: serializer.fromJson<String>(json['phoneWa']),
      email: serializer.fromJson<String>(json['email']),
      voiceSamplePath: serializer.fromJson<String>(json['voiceSamplePath']),
      voiceSampleDurationSec: serializer.fromJson<int>(
        json['voiceSampleDurationSec'],
      ),
      isSelf: serializer.fromJson<bool>(json['isSelf']),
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
      'name': serializer.toJson<String>(name),
      'aliases': serializer.toJson<String>(aliases),
      'role': serializer.toJson<String>(role),
      'department': serializer.toJson<String>(department),
      'phoneWa': serializer.toJson<String>(phoneWa),
      'email': serializer.toJson<String>(email),
      'voiceSamplePath': serializer.toJson<String>(voiceSamplePath),
      'voiceSampleDurationSec': serializer.toJson<int>(voiceSampleDurationSec),
      'isSelf': serializer.toJson<bool>(isSelf),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PeopleTableData copyWith({
    String? id,
    String? name,
    String? aliases,
    String? role,
    String? department,
    String? phoneWa,
    String? email,
    String? voiceSamplePath,
    int? voiceSampleDurationSec,
    bool? isSelf,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => PeopleTableData(
    id: id ?? this.id,
    name: name ?? this.name,
    aliases: aliases ?? this.aliases,
    role: role ?? this.role,
    department: department ?? this.department,
    phoneWa: phoneWa ?? this.phoneWa,
    email: email ?? this.email,
    voiceSamplePath: voiceSamplePath ?? this.voiceSamplePath,
    voiceSampleDurationSec:
        voiceSampleDurationSec ?? this.voiceSampleDurationSec,
    isSelf: isSelf ?? this.isSelf,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PeopleTableData copyWithCompanion(PeopleTableCompanion data) {
    return PeopleTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      aliases: data.aliases.present ? data.aliases.value : this.aliases,
      role: data.role.present ? data.role.value : this.role,
      department: data.department.present
          ? data.department.value
          : this.department,
      phoneWa: data.phoneWa.present ? data.phoneWa.value : this.phoneWa,
      email: data.email.present ? data.email.value : this.email,
      voiceSamplePath: data.voiceSamplePath.present
          ? data.voiceSamplePath.value
          : this.voiceSamplePath,
      voiceSampleDurationSec: data.voiceSampleDurationSec.present
          ? data.voiceSampleDurationSec.value
          : this.voiceSampleDurationSec,
      isSelf: data.isSelf.present ? data.isSelf.value : this.isSelf,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeopleTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('role: $role, ')
          ..write('department: $department, ')
          ..write('phoneWa: $phoneWa, ')
          ..write('email: $email, ')
          ..write('voiceSamplePath: $voiceSamplePath, ')
          ..write('voiceSampleDurationSec: $voiceSampleDurationSec, ')
          ..write('isSelf: $isSelf, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    aliases,
    role,
    department,
    phoneWa,
    email,
    voiceSamplePath,
    voiceSampleDurationSec,
    isSelf,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeopleTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.aliases == this.aliases &&
          other.role == this.role &&
          other.department == this.department &&
          other.phoneWa == this.phoneWa &&
          other.email == this.email &&
          other.voiceSamplePath == this.voiceSamplePath &&
          other.voiceSampleDurationSec == this.voiceSampleDurationSec &&
          other.isSelf == this.isSelf &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PeopleTableCompanion extends UpdateCompanion<PeopleTableData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> aliases;
  final Value<String> role;
  final Value<String> department;
  final Value<String> phoneWa;
  final Value<String> email;
  final Value<String> voiceSamplePath;
  final Value<int> voiceSampleDurationSec;
  final Value<bool> isSelf;
  final Value<bool> isActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PeopleTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.aliases = const Value.absent(),
    this.role = const Value.absent(),
    this.department = const Value.absent(),
    this.phoneWa = const Value.absent(),
    this.email = const Value.absent(),
    this.voiceSamplePath = const Value.absent(),
    this.voiceSampleDurationSec = const Value.absent(),
    this.isSelf = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleTableCompanion.insert({
    required String id,
    required String name,
    this.aliases = const Value.absent(),
    this.role = const Value.absent(),
    this.department = const Value.absent(),
    this.phoneWa = const Value.absent(),
    this.email = const Value.absent(),
    this.voiceSamplePath = const Value.absent(),
    this.voiceSampleDurationSec = const Value.absent(),
    this.isSelf = const Value.absent(),
    this.isActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PeopleTableData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? aliases,
    Expression<String>? role,
    Expression<String>? department,
    Expression<String>? phoneWa,
    Expression<String>? email,
    Expression<String>? voiceSamplePath,
    Expression<int>? voiceSampleDurationSec,
    Expression<bool>? isSelf,
    Expression<bool>? isActive,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (aliases != null) 'aliases': aliases,
      if (role != null) 'role': role,
      if (department != null) 'department': department,
      if (phoneWa != null) 'phone_wa': phoneWa,
      if (email != null) 'email': email,
      if (voiceSamplePath != null) 'voice_sample_path': voiceSamplePath,
      if (voiceSampleDurationSec != null)
        'voice_sample_duration_sec': voiceSampleDurationSec,
      if (isSelf != null) 'is_self': isSelf,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? aliases,
    Value<String>? role,
    Value<String>? department,
    Value<String>? phoneWa,
    Value<String>? email,
    Value<String>? voiceSamplePath,
    Value<int>? voiceSampleDurationSec,
    Value<bool>? isSelf,
    Value<bool>? isActive,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PeopleTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      aliases: aliases ?? this.aliases,
      role: role ?? this.role,
      department: department ?? this.department,
      phoneWa: phoneWa ?? this.phoneWa,
      email: email ?? this.email,
      voiceSamplePath: voiceSamplePath ?? this.voiceSamplePath,
      voiceSampleDurationSec:
          voiceSampleDurationSec ?? this.voiceSampleDurationSec,
      isSelf: isSelf ?? this.isSelf,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (aliases.present) {
      map['aliases'] = Variable<String>(aliases.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (department.present) {
      map['department'] = Variable<String>(department.value);
    }
    if (phoneWa.present) {
      map['phone_wa'] = Variable<String>(phoneWa.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (voiceSamplePath.present) {
      map['voice_sample_path'] = Variable<String>(voiceSamplePath.value);
    }
    if (voiceSampleDurationSec.present) {
      map['voice_sample_duration_sec'] = Variable<int>(
        voiceSampleDurationSec.value,
      );
    }
    if (isSelf.present) {
      map['is_self'] = Variable<bool>(isSelf.value);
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
    return (StringBuffer('PeopleTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('role: $role, ')
          ..write('department: $department, ')
          ..write('phoneWa: $phoneWa, ')
          ..write('email: $email, ')
          ..write('voiceSamplePath: $voiceSamplePath, ')
          ..write('voiceSampleDurationSec: $voiceSampleDurationSec, ')
          ..write('isSelf: $isSelf, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MeetingsTableTable extends MeetingsTable
    with TableInfo<$MeetingsTableTable, MeetingsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeetingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _momCodeMeta = const VerificationMeta(
    'momCode',
  );
  @override
  late final GeneratedColumn<String> momCode = GeneratedColumn<String>(
    'mom_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _heldAtMeta = const VerificationMeta('heldAt');
  @override
  late final GeneratedColumn<DateTime> heldAt = GeneratedColumn<DateTime>(
    'held_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _captureModeMeta = const VerificationMeta(
    'captureMode',
  );
  @override
  late final GeneratedColumn<String> captureMode = GeneratedColumn<String>(
    'capture_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('LIVE'),
  );
  static const VerificationMeta _templateTypeMeta = const VerificationMeta(
    'templateType',
  );
  @override
  late final GeneratedColumn<String> templateType = GeneratedColumn<String>(
    'template_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('CROSS_DEPT'),
  );
  static const VerificationMeta _executiveSummaryMeta = const VerificationMeta(
    'executiveSummary',
  );
  @override
  late final GeneratedColumn<String> executiveSummary = GeneratedColumn<String>(
    'executive_summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _detailedRevisionsJsonMeta =
      const VerificationMeta('detailedRevisionsJson');
  @override
  late final GeneratedColumn<String> detailedRevisionsJson =
      GeneratedColumn<String>(
        'detailed_revisions_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _risksJsonMeta = const VerificationMeta(
    'risksJson',
  );
  @override
  late final GeneratedColumn<String> risksJson = GeneratedColumn<String>(
    'risks_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _parkingLotJsonMeta = const VerificationMeta(
    'parkingLotJson',
  );
  @override
  late final GeneratedColumn<String> parkingLotJson = GeneratedColumn<String>(
    'parking_lot_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _internalNotesMeta = const VerificationMeta(
    'internalNotes',
  );
  @override
  late final GeneratedColumn<String> internalNotes = GeneratedColumn<String>(
    'internal_notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _transcriptTextMeta = const VerificationMeta(
    'transcriptText',
  );
  @override
  late final GeneratedColumn<String> transcriptText = GeneratedColumn<String>(
    'transcript_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _detectedSpeakerCountMeta =
      const VerificationMeta('detectedSpeakerCount');
  @override
  late final GeneratedColumn<int> detectedSpeakerCount = GeneratedColumn<int>(
    'detected_speaker_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _speakerAnalysisJsonMeta =
      const VerificationMeta('speakerAnalysisJson');
  @override
  late final GeneratedColumn<String> speakerAnalysisJson =
      GeneratedColumn<String>(
        'speaker_analysis_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _lastPdfPathMeta = const VerificationMeta(
    'lastPdfPath',
  );
  @override
  late final GeneratedColumn<String> lastPdfPath = GeneratedColumn<String>(
    'last_pdf_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastPdfGeneratedAtMeta =
      const VerificationMeta('lastPdfGeneratedAt');
  @override
  late final GeneratedColumn<DateTime> lastPdfGeneratedAt =
      GeneratedColumn<DateTime>(
        'last_pdf_generated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastPdfLetterheadVersionMeta =
      const VerificationMeta('lastPdfLetterheadVersion');
  @override
  late final GeneratedColumn<int> lastPdfLetterheadVersion =
      GeneratedColumn<int>(
        'last_pdf_letterhead_version',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('DRAFT'),
  );
  static const VerificationMeta _isConfidentialMeta = const VerificationMeta(
    'isConfidential',
  );
  @override
  late final GeneratedColumn<bool> isConfidential = GeneratedColumn<bool>(
    'is_confidential',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_confidential" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _audioDeletedAtMeta = const VerificationMeta(
    'audioDeletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> audioDeletedAt =
      GeneratedColumn<DateTime>(
        'audio_deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    momCode,
    seriesId,
    title,
    heldAt,
    location,
    captureMode,
    templateType,
    executiveSummary,
    detailedRevisionsJson,
    risksJson,
    parkingLotJson,
    internalNotes,
    transcriptText,
    detectedSpeakerCount,
    speakerAnalysisJson,
    lastPdfPath,
    lastPdfGeneratedAt,
    lastPdfLetterheadVersion,
    status,
    isConfidential,
    audioDeletedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meetings';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeetingsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('mom_code')) {
      context.handle(
        _momCodeMeta,
        momCode.isAcceptableOrUnknown(data['mom_code']!, _momCodeMeta),
      );
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('held_at')) {
      context.handle(
        _heldAtMeta,
        heldAt.isAcceptableOrUnknown(data['held_at']!, _heldAtMeta),
      );
    } else if (isInserting) {
      context.missing(_heldAtMeta);
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('capture_mode')) {
      context.handle(
        _captureModeMeta,
        captureMode.isAcceptableOrUnknown(
          data['capture_mode']!,
          _captureModeMeta,
        ),
      );
    }
    if (data.containsKey('template_type')) {
      context.handle(
        _templateTypeMeta,
        templateType.isAcceptableOrUnknown(
          data['template_type']!,
          _templateTypeMeta,
        ),
      );
    }
    if (data.containsKey('executive_summary')) {
      context.handle(
        _executiveSummaryMeta,
        executiveSummary.isAcceptableOrUnknown(
          data['executive_summary']!,
          _executiveSummaryMeta,
        ),
      );
    }
    if (data.containsKey('detailed_revisions_json')) {
      context.handle(
        _detailedRevisionsJsonMeta,
        detailedRevisionsJson.isAcceptableOrUnknown(
          data['detailed_revisions_json']!,
          _detailedRevisionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('risks_json')) {
      context.handle(
        _risksJsonMeta,
        risksJson.isAcceptableOrUnknown(data['risks_json']!, _risksJsonMeta),
      );
    }
    if (data.containsKey('parking_lot_json')) {
      context.handle(
        _parkingLotJsonMeta,
        parkingLotJson.isAcceptableOrUnknown(
          data['parking_lot_json']!,
          _parkingLotJsonMeta,
        ),
      );
    }
    if (data.containsKey('internal_notes')) {
      context.handle(
        _internalNotesMeta,
        internalNotes.isAcceptableOrUnknown(
          data['internal_notes']!,
          _internalNotesMeta,
        ),
      );
    }
    if (data.containsKey('transcript_text')) {
      context.handle(
        _transcriptTextMeta,
        transcriptText.isAcceptableOrUnknown(
          data['transcript_text']!,
          _transcriptTextMeta,
        ),
      );
    }
    if (data.containsKey('detected_speaker_count')) {
      context.handle(
        _detectedSpeakerCountMeta,
        detectedSpeakerCount.isAcceptableOrUnknown(
          data['detected_speaker_count']!,
          _detectedSpeakerCountMeta,
        ),
      );
    }
    if (data.containsKey('speaker_analysis_json')) {
      context.handle(
        _speakerAnalysisJsonMeta,
        speakerAnalysisJson.isAcceptableOrUnknown(
          data['speaker_analysis_json']!,
          _speakerAnalysisJsonMeta,
        ),
      );
    }
    if (data.containsKey('last_pdf_path')) {
      context.handle(
        _lastPdfPathMeta,
        lastPdfPath.isAcceptableOrUnknown(
          data['last_pdf_path']!,
          _lastPdfPathMeta,
        ),
      );
    }
    if (data.containsKey('last_pdf_generated_at')) {
      context.handle(
        _lastPdfGeneratedAtMeta,
        lastPdfGeneratedAt.isAcceptableOrUnknown(
          data['last_pdf_generated_at']!,
          _lastPdfGeneratedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_pdf_letterhead_version')) {
      context.handle(
        _lastPdfLetterheadVersionMeta,
        lastPdfLetterheadVersion.isAcceptableOrUnknown(
          data['last_pdf_letterhead_version']!,
          _lastPdfLetterheadVersionMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('is_confidential')) {
      context.handle(
        _isConfidentialMeta,
        isConfidential.isAcceptableOrUnknown(
          data['is_confidential']!,
          _isConfidentialMeta,
        ),
      );
    }
    if (data.containsKey('audio_deleted_at')) {
      context.handle(
        _audioDeletedAtMeta,
        audioDeletedAt.isAcceptableOrUnknown(
          data['audio_deleted_at']!,
          _audioDeletedAtMeta,
        ),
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
  MeetingsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeetingsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      momCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mom_code'],
      )!,
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      heldAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}held_at'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      )!,
      captureMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_mode'],
      )!,
      templateType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_type'],
      )!,
      executiveSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}executive_summary'],
      )!,
      detailedRevisionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detailed_revisions_json'],
      )!,
      risksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}risks_json'],
      )!,
      parkingLotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parking_lot_json'],
      )!,
      internalNotes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}internal_notes'],
      )!,
      transcriptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript_text'],
      )!,
      detectedSpeakerCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}detected_speaker_count'],
      )!,
      speakerAnalysisJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speaker_analysis_json'],
      )!,
      lastPdfPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_pdf_path'],
      )!,
      lastPdfGeneratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_pdf_generated_at'],
      ),
      lastPdfLetterheadVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_pdf_letterhead_version'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isConfidential: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_confidential'],
      )!,
      audioDeletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}audio_deleted_at'],
      ),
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
  $MeetingsTableTable createAlias(String alias) {
    return $MeetingsTableTable(attachedDatabase, alias);
  }
}

class MeetingsTableData extends DataClass
    implements Insertable<MeetingsTableData> {
  final String id;
  final String momCode;
  final String? seriesId;
  final String title;
  final DateTime heldAt;
  final String location;
  final String captureMode;
  final String templateType;
  final String executiveSummary;
  final String detailedRevisionsJson;
  final String risksJson;
  final String parkingLotJson;
  final String internalNotes;
  final String transcriptText;
  final int detectedSpeakerCount;
  final String speakerAnalysisJson;
  final String lastPdfPath;
  final DateTime? lastPdfGeneratedAt;
  final int lastPdfLetterheadVersion;
  final String status;
  final bool isConfidential;
  final DateTime? audioDeletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const MeetingsTableData({
    required this.id,
    required this.momCode,
    this.seriesId,
    required this.title,
    required this.heldAt,
    required this.location,
    required this.captureMode,
    required this.templateType,
    required this.executiveSummary,
    required this.detailedRevisionsJson,
    required this.risksJson,
    required this.parkingLotJson,
    required this.internalNotes,
    required this.transcriptText,
    required this.detectedSpeakerCount,
    required this.speakerAnalysisJson,
    required this.lastPdfPath,
    this.lastPdfGeneratedAt,
    required this.lastPdfLetterheadVersion,
    required this.status,
    required this.isConfidential,
    this.audioDeletedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['mom_code'] = Variable<String>(momCode);
    if (!nullToAbsent || seriesId != null) {
      map['series_id'] = Variable<String>(seriesId);
    }
    map['title'] = Variable<String>(title);
    map['held_at'] = Variable<DateTime>(heldAt);
    map['location'] = Variable<String>(location);
    map['capture_mode'] = Variable<String>(captureMode);
    map['template_type'] = Variable<String>(templateType);
    map['executive_summary'] = Variable<String>(executiveSummary);
    map['detailed_revisions_json'] = Variable<String>(detailedRevisionsJson);
    map['risks_json'] = Variable<String>(risksJson);
    map['parking_lot_json'] = Variable<String>(parkingLotJson);
    map['internal_notes'] = Variable<String>(internalNotes);
    map['transcript_text'] = Variable<String>(transcriptText);
    map['detected_speaker_count'] = Variable<int>(detectedSpeakerCount);
    map['speaker_analysis_json'] = Variable<String>(speakerAnalysisJson);
    map['last_pdf_path'] = Variable<String>(lastPdfPath);
    if (!nullToAbsent || lastPdfGeneratedAt != null) {
      map['last_pdf_generated_at'] = Variable<DateTime>(lastPdfGeneratedAt);
    }
    map['last_pdf_letterhead_version'] = Variable<int>(
      lastPdfLetterheadVersion,
    );
    map['status'] = Variable<String>(status);
    map['is_confidential'] = Variable<bool>(isConfidential);
    if (!nullToAbsent || audioDeletedAt != null) {
      map['audio_deleted_at'] = Variable<DateTime>(audioDeletedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MeetingsTableCompanion toCompanion(bool nullToAbsent) {
    return MeetingsTableCompanion(
      id: Value(id),
      momCode: Value(momCode),
      seriesId: seriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesId),
      title: Value(title),
      heldAt: Value(heldAt),
      location: Value(location),
      captureMode: Value(captureMode),
      templateType: Value(templateType),
      executiveSummary: Value(executiveSummary),
      detailedRevisionsJson: Value(detailedRevisionsJson),
      risksJson: Value(risksJson),
      parkingLotJson: Value(parkingLotJson),
      internalNotes: Value(internalNotes),
      transcriptText: Value(transcriptText),
      detectedSpeakerCount: Value(detectedSpeakerCount),
      speakerAnalysisJson: Value(speakerAnalysisJson),
      lastPdfPath: Value(lastPdfPath),
      lastPdfGeneratedAt: lastPdfGeneratedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPdfGeneratedAt),
      lastPdfLetterheadVersion: Value(lastPdfLetterheadVersion),
      status: Value(status),
      isConfidential: Value(isConfidential),
      audioDeletedAt: audioDeletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(audioDeletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MeetingsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeetingsTableData(
      id: serializer.fromJson<String>(json['id']),
      momCode: serializer.fromJson<String>(json['momCode']),
      seriesId: serializer.fromJson<String?>(json['seriesId']),
      title: serializer.fromJson<String>(json['title']),
      heldAt: serializer.fromJson<DateTime>(json['heldAt']),
      location: serializer.fromJson<String>(json['location']),
      captureMode: serializer.fromJson<String>(json['captureMode']),
      templateType: serializer.fromJson<String>(json['templateType']),
      executiveSummary: serializer.fromJson<String>(json['executiveSummary']),
      detailedRevisionsJson: serializer.fromJson<String>(
        json['detailedRevisionsJson'],
      ),
      risksJson: serializer.fromJson<String>(json['risksJson']),
      parkingLotJson: serializer.fromJson<String>(json['parkingLotJson']),
      internalNotes: serializer.fromJson<String>(json['internalNotes']),
      transcriptText: serializer.fromJson<String>(json['transcriptText']),
      detectedSpeakerCount: serializer.fromJson<int>(
        json['detectedSpeakerCount'],
      ),
      speakerAnalysisJson: serializer.fromJson<String>(
        json['speakerAnalysisJson'],
      ),
      lastPdfPath: serializer.fromJson<String>(json['lastPdfPath']),
      lastPdfGeneratedAt: serializer.fromJson<DateTime?>(
        json['lastPdfGeneratedAt'],
      ),
      lastPdfLetterheadVersion: serializer.fromJson<int>(
        json['lastPdfLetterheadVersion'],
      ),
      status: serializer.fromJson<String>(json['status']),
      isConfidential: serializer.fromJson<bool>(json['isConfidential']),
      audioDeletedAt: serializer.fromJson<DateTime?>(json['audioDeletedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'momCode': serializer.toJson<String>(momCode),
      'seriesId': serializer.toJson<String?>(seriesId),
      'title': serializer.toJson<String>(title),
      'heldAt': serializer.toJson<DateTime>(heldAt),
      'location': serializer.toJson<String>(location),
      'captureMode': serializer.toJson<String>(captureMode),
      'templateType': serializer.toJson<String>(templateType),
      'executiveSummary': serializer.toJson<String>(executiveSummary),
      'detailedRevisionsJson': serializer.toJson<String>(detailedRevisionsJson),
      'risksJson': serializer.toJson<String>(risksJson),
      'parkingLotJson': serializer.toJson<String>(parkingLotJson),
      'internalNotes': serializer.toJson<String>(internalNotes),
      'transcriptText': serializer.toJson<String>(transcriptText),
      'detectedSpeakerCount': serializer.toJson<int>(detectedSpeakerCount),
      'speakerAnalysisJson': serializer.toJson<String>(speakerAnalysisJson),
      'lastPdfPath': serializer.toJson<String>(lastPdfPath),
      'lastPdfGeneratedAt': serializer.toJson<DateTime?>(lastPdfGeneratedAt),
      'lastPdfLetterheadVersion': serializer.toJson<int>(
        lastPdfLetterheadVersion,
      ),
      'status': serializer.toJson<String>(status),
      'isConfidential': serializer.toJson<bool>(isConfidential),
      'audioDeletedAt': serializer.toJson<DateTime?>(audioDeletedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MeetingsTableData copyWith({
    String? id,
    String? momCode,
    Value<String?> seriesId = const Value.absent(),
    String? title,
    DateTime? heldAt,
    String? location,
    String? captureMode,
    String? templateType,
    String? executiveSummary,
    String? detailedRevisionsJson,
    String? risksJson,
    String? parkingLotJson,
    String? internalNotes,
    String? transcriptText,
    int? detectedSpeakerCount,
    String? speakerAnalysisJson,
    String? lastPdfPath,
    Value<DateTime?> lastPdfGeneratedAt = const Value.absent(),
    int? lastPdfLetterheadVersion,
    String? status,
    bool? isConfidential,
    Value<DateTime?> audioDeletedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => MeetingsTableData(
    id: id ?? this.id,
    momCode: momCode ?? this.momCode,
    seriesId: seriesId.present ? seriesId.value : this.seriesId,
    title: title ?? this.title,
    heldAt: heldAt ?? this.heldAt,
    location: location ?? this.location,
    captureMode: captureMode ?? this.captureMode,
    templateType: templateType ?? this.templateType,
    executiveSummary: executiveSummary ?? this.executiveSummary,
    detailedRevisionsJson: detailedRevisionsJson ?? this.detailedRevisionsJson,
    risksJson: risksJson ?? this.risksJson,
    parkingLotJson: parkingLotJson ?? this.parkingLotJson,
    internalNotes: internalNotes ?? this.internalNotes,
    transcriptText: transcriptText ?? this.transcriptText,
    detectedSpeakerCount: detectedSpeakerCount ?? this.detectedSpeakerCount,
    speakerAnalysisJson: speakerAnalysisJson ?? this.speakerAnalysisJson,
    lastPdfPath: lastPdfPath ?? this.lastPdfPath,
    lastPdfGeneratedAt: lastPdfGeneratedAt.present
        ? lastPdfGeneratedAt.value
        : this.lastPdfGeneratedAt,
    lastPdfLetterheadVersion:
        lastPdfLetterheadVersion ?? this.lastPdfLetterheadVersion,
    status: status ?? this.status,
    isConfidential: isConfidential ?? this.isConfidential,
    audioDeletedAt: audioDeletedAt.present
        ? audioDeletedAt.value
        : this.audioDeletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MeetingsTableData copyWithCompanion(MeetingsTableCompanion data) {
    return MeetingsTableData(
      id: data.id.present ? data.id.value : this.id,
      momCode: data.momCode.present ? data.momCode.value : this.momCode,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      title: data.title.present ? data.title.value : this.title,
      heldAt: data.heldAt.present ? data.heldAt.value : this.heldAt,
      location: data.location.present ? data.location.value : this.location,
      captureMode: data.captureMode.present
          ? data.captureMode.value
          : this.captureMode,
      templateType: data.templateType.present
          ? data.templateType.value
          : this.templateType,
      executiveSummary: data.executiveSummary.present
          ? data.executiveSummary.value
          : this.executiveSummary,
      detailedRevisionsJson: data.detailedRevisionsJson.present
          ? data.detailedRevisionsJson.value
          : this.detailedRevisionsJson,
      risksJson: data.risksJson.present ? data.risksJson.value : this.risksJson,
      parkingLotJson: data.parkingLotJson.present
          ? data.parkingLotJson.value
          : this.parkingLotJson,
      internalNotes: data.internalNotes.present
          ? data.internalNotes.value
          : this.internalNotes,
      transcriptText: data.transcriptText.present
          ? data.transcriptText.value
          : this.transcriptText,
      detectedSpeakerCount: data.detectedSpeakerCount.present
          ? data.detectedSpeakerCount.value
          : this.detectedSpeakerCount,
      speakerAnalysisJson: data.speakerAnalysisJson.present
          ? data.speakerAnalysisJson.value
          : this.speakerAnalysisJson,
      lastPdfPath: data.lastPdfPath.present
          ? data.lastPdfPath.value
          : this.lastPdfPath,
      lastPdfGeneratedAt: data.lastPdfGeneratedAt.present
          ? data.lastPdfGeneratedAt.value
          : this.lastPdfGeneratedAt,
      lastPdfLetterheadVersion: data.lastPdfLetterheadVersion.present
          ? data.lastPdfLetterheadVersion.value
          : this.lastPdfLetterheadVersion,
      status: data.status.present ? data.status.value : this.status,
      isConfidential: data.isConfidential.present
          ? data.isConfidential.value
          : this.isConfidential,
      audioDeletedAt: data.audioDeletedAt.present
          ? data.audioDeletedAt.value
          : this.audioDeletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeetingsTableData(')
          ..write('id: $id, ')
          ..write('momCode: $momCode, ')
          ..write('seriesId: $seriesId, ')
          ..write('title: $title, ')
          ..write('heldAt: $heldAt, ')
          ..write('location: $location, ')
          ..write('captureMode: $captureMode, ')
          ..write('templateType: $templateType, ')
          ..write('executiveSummary: $executiveSummary, ')
          ..write('detailedRevisionsJson: $detailedRevisionsJson, ')
          ..write('risksJson: $risksJson, ')
          ..write('parkingLotJson: $parkingLotJson, ')
          ..write('internalNotes: $internalNotes, ')
          ..write('transcriptText: $transcriptText, ')
          ..write('detectedSpeakerCount: $detectedSpeakerCount, ')
          ..write('speakerAnalysisJson: $speakerAnalysisJson, ')
          ..write('lastPdfPath: $lastPdfPath, ')
          ..write('lastPdfGeneratedAt: $lastPdfGeneratedAt, ')
          ..write('lastPdfLetterheadVersion: $lastPdfLetterheadVersion, ')
          ..write('status: $status, ')
          ..write('isConfidential: $isConfidential, ')
          ..write('audioDeletedAt: $audioDeletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    momCode,
    seriesId,
    title,
    heldAt,
    location,
    captureMode,
    templateType,
    executiveSummary,
    detailedRevisionsJson,
    risksJson,
    parkingLotJson,
    internalNotes,
    transcriptText,
    detectedSpeakerCount,
    speakerAnalysisJson,
    lastPdfPath,
    lastPdfGeneratedAt,
    lastPdfLetterheadVersion,
    status,
    isConfidential,
    audioDeletedAt,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeetingsTableData &&
          other.id == this.id &&
          other.momCode == this.momCode &&
          other.seriesId == this.seriesId &&
          other.title == this.title &&
          other.heldAt == this.heldAt &&
          other.location == this.location &&
          other.captureMode == this.captureMode &&
          other.templateType == this.templateType &&
          other.executiveSummary == this.executiveSummary &&
          other.detailedRevisionsJson == this.detailedRevisionsJson &&
          other.risksJson == this.risksJson &&
          other.parkingLotJson == this.parkingLotJson &&
          other.internalNotes == this.internalNotes &&
          other.transcriptText == this.transcriptText &&
          other.detectedSpeakerCount == this.detectedSpeakerCount &&
          other.speakerAnalysisJson == this.speakerAnalysisJson &&
          other.lastPdfPath == this.lastPdfPath &&
          other.lastPdfGeneratedAt == this.lastPdfGeneratedAt &&
          other.lastPdfLetterheadVersion == this.lastPdfLetterheadVersion &&
          other.status == this.status &&
          other.isConfidential == this.isConfidential &&
          other.audioDeletedAt == this.audioDeletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MeetingsTableCompanion extends UpdateCompanion<MeetingsTableData> {
  final Value<String> id;
  final Value<String> momCode;
  final Value<String?> seriesId;
  final Value<String> title;
  final Value<DateTime> heldAt;
  final Value<String> location;
  final Value<String> captureMode;
  final Value<String> templateType;
  final Value<String> executiveSummary;
  final Value<String> detailedRevisionsJson;
  final Value<String> risksJson;
  final Value<String> parkingLotJson;
  final Value<String> internalNotes;
  final Value<String> transcriptText;
  final Value<int> detectedSpeakerCount;
  final Value<String> speakerAnalysisJson;
  final Value<String> lastPdfPath;
  final Value<DateTime?> lastPdfGeneratedAt;
  final Value<int> lastPdfLetterheadVersion;
  final Value<String> status;
  final Value<bool> isConfidential;
  final Value<DateTime?> audioDeletedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MeetingsTableCompanion({
    this.id = const Value.absent(),
    this.momCode = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.title = const Value.absent(),
    this.heldAt = const Value.absent(),
    this.location = const Value.absent(),
    this.captureMode = const Value.absent(),
    this.templateType = const Value.absent(),
    this.executiveSummary = const Value.absent(),
    this.detailedRevisionsJson = const Value.absent(),
    this.risksJson = const Value.absent(),
    this.parkingLotJson = const Value.absent(),
    this.internalNotes = const Value.absent(),
    this.transcriptText = const Value.absent(),
    this.detectedSpeakerCount = const Value.absent(),
    this.speakerAnalysisJson = const Value.absent(),
    this.lastPdfPath = const Value.absent(),
    this.lastPdfGeneratedAt = const Value.absent(),
    this.lastPdfLetterheadVersion = const Value.absent(),
    this.status = const Value.absent(),
    this.isConfidential = const Value.absent(),
    this.audioDeletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeetingsTableCompanion.insert({
    required String id,
    this.momCode = const Value.absent(),
    this.seriesId = const Value.absent(),
    required String title,
    required DateTime heldAt,
    this.location = const Value.absent(),
    this.captureMode = const Value.absent(),
    this.templateType = const Value.absent(),
    this.executiveSummary = const Value.absent(),
    this.detailedRevisionsJson = const Value.absent(),
    this.risksJson = const Value.absent(),
    this.parkingLotJson = const Value.absent(),
    this.internalNotes = const Value.absent(),
    this.transcriptText = const Value.absent(),
    this.detectedSpeakerCount = const Value.absent(),
    this.speakerAnalysisJson = const Value.absent(),
    this.lastPdfPath = const Value.absent(),
    this.lastPdfGeneratedAt = const Value.absent(),
    this.lastPdfLetterheadVersion = const Value.absent(),
    this.status = const Value.absent(),
    this.isConfidential = const Value.absent(),
    this.audioDeletedAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       heldAt = Value(heldAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MeetingsTableData> custom({
    Expression<String>? id,
    Expression<String>? momCode,
    Expression<String>? seriesId,
    Expression<String>? title,
    Expression<DateTime>? heldAt,
    Expression<String>? location,
    Expression<String>? captureMode,
    Expression<String>? templateType,
    Expression<String>? executiveSummary,
    Expression<String>? detailedRevisionsJson,
    Expression<String>? risksJson,
    Expression<String>? parkingLotJson,
    Expression<String>? internalNotes,
    Expression<String>? transcriptText,
    Expression<int>? detectedSpeakerCount,
    Expression<String>? speakerAnalysisJson,
    Expression<String>? lastPdfPath,
    Expression<DateTime>? lastPdfGeneratedAt,
    Expression<int>? lastPdfLetterheadVersion,
    Expression<String>? status,
    Expression<bool>? isConfidential,
    Expression<DateTime>? audioDeletedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (momCode != null) 'mom_code': momCode,
      if (seriesId != null) 'series_id': seriesId,
      if (title != null) 'title': title,
      if (heldAt != null) 'held_at': heldAt,
      if (location != null) 'location': location,
      if (captureMode != null) 'capture_mode': captureMode,
      if (templateType != null) 'template_type': templateType,
      if (executiveSummary != null) 'executive_summary': executiveSummary,
      if (detailedRevisionsJson != null)
        'detailed_revisions_json': detailedRevisionsJson,
      if (risksJson != null) 'risks_json': risksJson,
      if (parkingLotJson != null) 'parking_lot_json': parkingLotJson,
      if (internalNotes != null) 'internal_notes': internalNotes,
      if (transcriptText != null) 'transcript_text': transcriptText,
      if (detectedSpeakerCount != null)
        'detected_speaker_count': detectedSpeakerCount,
      if (speakerAnalysisJson != null)
        'speaker_analysis_json': speakerAnalysisJson,
      if (lastPdfPath != null) 'last_pdf_path': lastPdfPath,
      if (lastPdfGeneratedAt != null)
        'last_pdf_generated_at': lastPdfGeneratedAt,
      if (lastPdfLetterheadVersion != null)
        'last_pdf_letterhead_version': lastPdfLetterheadVersion,
      if (status != null) 'status': status,
      if (isConfidential != null) 'is_confidential': isConfidential,
      if (audioDeletedAt != null) 'audio_deleted_at': audioDeletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeetingsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? momCode,
    Value<String?>? seriesId,
    Value<String>? title,
    Value<DateTime>? heldAt,
    Value<String>? location,
    Value<String>? captureMode,
    Value<String>? templateType,
    Value<String>? executiveSummary,
    Value<String>? detailedRevisionsJson,
    Value<String>? risksJson,
    Value<String>? parkingLotJson,
    Value<String>? internalNotes,
    Value<String>? transcriptText,
    Value<int>? detectedSpeakerCount,
    Value<String>? speakerAnalysisJson,
    Value<String>? lastPdfPath,
    Value<DateTime?>? lastPdfGeneratedAt,
    Value<int>? lastPdfLetterheadVersion,
    Value<String>? status,
    Value<bool>? isConfidential,
    Value<DateTime?>? audioDeletedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MeetingsTableCompanion(
      id: id ?? this.id,
      momCode: momCode ?? this.momCode,
      seriesId: seriesId ?? this.seriesId,
      title: title ?? this.title,
      heldAt: heldAt ?? this.heldAt,
      location: location ?? this.location,
      captureMode: captureMode ?? this.captureMode,
      templateType: templateType ?? this.templateType,
      executiveSummary: executiveSummary ?? this.executiveSummary,
      detailedRevisionsJson:
          detailedRevisionsJson ?? this.detailedRevisionsJson,
      risksJson: risksJson ?? this.risksJson,
      parkingLotJson: parkingLotJson ?? this.parkingLotJson,
      internalNotes: internalNotes ?? this.internalNotes,
      transcriptText: transcriptText ?? this.transcriptText,
      detectedSpeakerCount: detectedSpeakerCount ?? this.detectedSpeakerCount,
      speakerAnalysisJson: speakerAnalysisJson ?? this.speakerAnalysisJson,
      lastPdfPath: lastPdfPath ?? this.lastPdfPath,
      lastPdfGeneratedAt: lastPdfGeneratedAt ?? this.lastPdfGeneratedAt,
      lastPdfLetterheadVersion:
          lastPdfLetterheadVersion ?? this.lastPdfLetterheadVersion,
      status: status ?? this.status,
      isConfidential: isConfidential ?? this.isConfidential,
      audioDeletedAt: audioDeletedAt ?? this.audioDeletedAt,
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
    if (momCode.present) {
      map['mom_code'] = Variable<String>(momCode.value);
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (heldAt.present) {
      map['held_at'] = Variable<DateTime>(heldAt.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (captureMode.present) {
      map['capture_mode'] = Variable<String>(captureMode.value);
    }
    if (templateType.present) {
      map['template_type'] = Variable<String>(templateType.value);
    }
    if (executiveSummary.present) {
      map['executive_summary'] = Variable<String>(executiveSummary.value);
    }
    if (detailedRevisionsJson.present) {
      map['detailed_revisions_json'] = Variable<String>(
        detailedRevisionsJson.value,
      );
    }
    if (risksJson.present) {
      map['risks_json'] = Variable<String>(risksJson.value);
    }
    if (parkingLotJson.present) {
      map['parking_lot_json'] = Variable<String>(parkingLotJson.value);
    }
    if (internalNotes.present) {
      map['internal_notes'] = Variable<String>(internalNotes.value);
    }
    if (transcriptText.present) {
      map['transcript_text'] = Variable<String>(transcriptText.value);
    }
    if (detectedSpeakerCount.present) {
      map['detected_speaker_count'] = Variable<int>(detectedSpeakerCount.value);
    }
    if (speakerAnalysisJson.present) {
      map['speaker_analysis_json'] = Variable<String>(
        speakerAnalysisJson.value,
      );
    }
    if (lastPdfPath.present) {
      map['last_pdf_path'] = Variable<String>(lastPdfPath.value);
    }
    if (lastPdfGeneratedAt.present) {
      map['last_pdf_generated_at'] = Variable<DateTime>(
        lastPdfGeneratedAt.value,
      );
    }
    if (lastPdfLetterheadVersion.present) {
      map['last_pdf_letterhead_version'] = Variable<int>(
        lastPdfLetterheadVersion.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isConfidential.present) {
      map['is_confidential'] = Variable<bool>(isConfidential.value);
    }
    if (audioDeletedAt.present) {
      map['audio_deleted_at'] = Variable<DateTime>(audioDeletedAt.value);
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
    return (StringBuffer('MeetingsTableCompanion(')
          ..write('id: $id, ')
          ..write('momCode: $momCode, ')
          ..write('seriesId: $seriesId, ')
          ..write('title: $title, ')
          ..write('heldAt: $heldAt, ')
          ..write('location: $location, ')
          ..write('captureMode: $captureMode, ')
          ..write('templateType: $templateType, ')
          ..write('executiveSummary: $executiveSummary, ')
          ..write('detailedRevisionsJson: $detailedRevisionsJson, ')
          ..write('risksJson: $risksJson, ')
          ..write('parkingLotJson: $parkingLotJson, ')
          ..write('internalNotes: $internalNotes, ')
          ..write('transcriptText: $transcriptText, ')
          ..write('detectedSpeakerCount: $detectedSpeakerCount, ')
          ..write('speakerAnalysisJson: $speakerAnalysisJson, ')
          ..write('lastPdfPath: $lastPdfPath, ')
          ..write('lastPdfGeneratedAt: $lastPdfGeneratedAt, ')
          ..write('lastPdfLetterheadVersion: $lastPdfLetterheadVersion, ')
          ..write('status: $status, ')
          ..write('isConfidential: $isConfidential, ')
          ..write('audioDeletedAt: $audioDeletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MeetingParticipantsTableTable extends MeetingParticipantsTable
    with
        TableInfo<
          $MeetingParticipantsTableTable,
          MeetingParticipantsTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeetingParticipantsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingIdMeta = const VerificationMeta(
    'meetingId',
  );
  @override
  late final GeneratedColumn<String> meetingId = GeneratedColumn<String>(
    'meeting_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attendanceStatusMeta = const VerificationMeta(
    'attendanceStatus',
  );
  @override
  late final GeneratedColumn<String> attendanceStatus = GeneratedColumn<String>(
    'attendance_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PRESENT'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    meetingId,
    personId,
    attendanceStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meeting_participants';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeetingParticipantsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('meeting_id')) {
      context.handle(
        _meetingIdMeta,
        meetingId.isAcceptableOrUnknown(data['meeting_id']!, _meetingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_meetingIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('attendance_status')) {
      context.handle(
        _attendanceStatusMeta,
        attendanceStatus.isAcceptableOrUnknown(
          data['attendance_status']!,
          _attendanceStatusMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeetingParticipantsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeetingParticipantsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      meetingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      attendanceStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attendance_status'],
      )!,
    );
  }

  @override
  $MeetingParticipantsTableTable createAlias(String alias) {
    return $MeetingParticipantsTableTable(attachedDatabase, alias);
  }
}

class MeetingParticipantsTableData extends DataClass
    implements Insertable<MeetingParticipantsTableData> {
  final String id;
  final String meetingId;
  final String personId;
  final String attendanceStatus;
  const MeetingParticipantsTableData({
    required this.id,
    required this.meetingId,
    required this.personId,
    required this.attendanceStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['meeting_id'] = Variable<String>(meetingId);
    map['person_id'] = Variable<String>(personId);
    map['attendance_status'] = Variable<String>(attendanceStatus);
    return map;
  }

  MeetingParticipantsTableCompanion toCompanion(bool nullToAbsent) {
    return MeetingParticipantsTableCompanion(
      id: Value(id),
      meetingId: Value(meetingId),
      personId: Value(personId),
      attendanceStatus: Value(attendanceStatus),
    );
  }

  factory MeetingParticipantsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeetingParticipantsTableData(
      id: serializer.fromJson<String>(json['id']),
      meetingId: serializer.fromJson<String>(json['meetingId']),
      personId: serializer.fromJson<String>(json['personId']),
      attendanceStatus: serializer.fromJson<String>(json['attendanceStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'meetingId': serializer.toJson<String>(meetingId),
      'personId': serializer.toJson<String>(personId),
      'attendanceStatus': serializer.toJson<String>(attendanceStatus),
    };
  }

  MeetingParticipantsTableData copyWith({
    String? id,
    String? meetingId,
    String? personId,
    String? attendanceStatus,
  }) => MeetingParticipantsTableData(
    id: id ?? this.id,
    meetingId: meetingId ?? this.meetingId,
    personId: personId ?? this.personId,
    attendanceStatus: attendanceStatus ?? this.attendanceStatus,
  );
  MeetingParticipantsTableData copyWithCompanion(
    MeetingParticipantsTableCompanion data,
  ) {
    return MeetingParticipantsTableData(
      id: data.id.present ? data.id.value : this.id,
      meetingId: data.meetingId.present ? data.meetingId.value : this.meetingId,
      personId: data.personId.present ? data.personId.value : this.personId,
      attendanceStatus: data.attendanceStatus.present
          ? data.attendanceStatus.value
          : this.attendanceStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeetingParticipantsTableData(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('personId: $personId, ')
          ..write('attendanceStatus: $attendanceStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, meetingId, personId, attendanceStatus);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeetingParticipantsTableData &&
          other.id == this.id &&
          other.meetingId == this.meetingId &&
          other.personId == this.personId &&
          other.attendanceStatus == this.attendanceStatus);
}

class MeetingParticipantsTableCompanion
    extends UpdateCompanion<MeetingParticipantsTableData> {
  final Value<String> id;
  final Value<String> meetingId;
  final Value<String> personId;
  final Value<String> attendanceStatus;
  final Value<int> rowid;
  const MeetingParticipantsTableCompanion({
    this.id = const Value.absent(),
    this.meetingId = const Value.absent(),
    this.personId = const Value.absent(),
    this.attendanceStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeetingParticipantsTableCompanion.insert({
    required String id,
    required String meetingId,
    required String personId,
    this.attendanceStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       meetingId = Value(meetingId),
       personId = Value(personId);
  static Insertable<MeetingParticipantsTableData> custom({
    Expression<String>? id,
    Expression<String>? meetingId,
    Expression<String>? personId,
    Expression<String>? attendanceStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meetingId != null) 'meeting_id': meetingId,
      if (personId != null) 'person_id': personId,
      if (attendanceStatus != null) 'attendance_status': attendanceStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeetingParticipantsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? meetingId,
    Value<String>? personId,
    Value<String>? attendanceStatus,
    Value<int>? rowid,
  }) {
    return MeetingParticipantsTableCompanion(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      personId: personId ?? this.personId,
      attendanceStatus: attendanceStatus ?? this.attendanceStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (meetingId.present) {
      map['meeting_id'] = Variable<String>(meetingId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (attendanceStatus.present) {
      map['attendance_status'] = Variable<String>(attendanceStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeetingParticipantsTableCompanion(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('personId: $personId, ')
          ..write('attendanceStatus: $attendanceStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MeetingMediaTableTable extends MeetingMediaTable
    with TableInfo<$MeetingMediaTableTable, MeetingMediaTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeetingMediaTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingIdMeta = const VerificationMeta(
    'meetingId',
  );
  @override
  late final GeneratedColumn<String> meetingId = GeneratedColumn<String>(
    'meeting_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _captionMeta = const VerificationMeta(
    'caption',
  );
  @override
  late final GeneratedColumn<String> caption = GeneratedColumn<String>(
    'caption',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta(
    'durationSec',
  );
  @override
  late final GeneratedColumn<int> durationSec = GeneratedColumn<int>(
    'duration_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('audio/m4a'),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    meetingId,
    mediaType,
    localPath,
    caption,
    durationSec,
    sizeBytes,
    mimeType,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meeting_media';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeetingMediaTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('meeting_id')) {
      context.handle(
        _meetingIdMeta,
        meetingId.isAcceptableOrUnknown(data['meeting_id']!, _meetingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_meetingIdMeta);
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('caption')) {
      context.handle(
        _captionMeta,
        caption.isAcceptableOrUnknown(data['caption']!, _captionMeta),
      );
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(
          data['duration_sec']!,
          _durationSecMeta,
        ),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeetingMediaTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeetingMediaTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      meetingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_id'],
      )!,
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      caption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caption'],
      )!,
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_sec'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MeetingMediaTableTable createAlias(String alias) {
    return $MeetingMediaTableTable(attachedDatabase, alias);
  }
}

class MeetingMediaTableData extends DataClass
    implements Insertable<MeetingMediaTableData> {
  final String id;
  final String meetingId;
  final String mediaType;
  final String localPath;
  final String caption;
  final int durationSec;
  final int sizeBytes;
  final String mimeType;
  final DateTime createdAt;
  const MeetingMediaTableData({
    required this.id,
    required this.meetingId,
    required this.mediaType,
    required this.localPath,
    required this.caption,
    required this.durationSec,
    required this.sizeBytes,
    required this.mimeType,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['meeting_id'] = Variable<String>(meetingId);
    map['media_type'] = Variable<String>(mediaType);
    map['local_path'] = Variable<String>(localPath);
    map['caption'] = Variable<String>(caption);
    map['duration_sec'] = Variable<int>(durationSec);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['mime_type'] = Variable<String>(mimeType);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MeetingMediaTableCompanion toCompanion(bool nullToAbsent) {
    return MeetingMediaTableCompanion(
      id: Value(id),
      meetingId: Value(meetingId),
      mediaType: Value(mediaType),
      localPath: Value(localPath),
      caption: Value(caption),
      durationSec: Value(durationSec),
      sizeBytes: Value(sizeBytes),
      mimeType: Value(mimeType),
      createdAt: Value(createdAt),
    );
  }

  factory MeetingMediaTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeetingMediaTableData(
      id: serializer.fromJson<String>(json['id']),
      meetingId: serializer.fromJson<String>(json['meetingId']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      localPath: serializer.fromJson<String>(json['localPath']),
      caption: serializer.fromJson<String>(json['caption']),
      durationSec: serializer.fromJson<int>(json['durationSec']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'meetingId': serializer.toJson<String>(meetingId),
      'mediaType': serializer.toJson<String>(mediaType),
      'localPath': serializer.toJson<String>(localPath),
      'caption': serializer.toJson<String>(caption),
      'durationSec': serializer.toJson<int>(durationSec),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'mimeType': serializer.toJson<String>(mimeType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MeetingMediaTableData copyWith({
    String? id,
    String? meetingId,
    String? mediaType,
    String? localPath,
    String? caption,
    int? durationSec,
    int? sizeBytes,
    String? mimeType,
    DateTime? createdAt,
  }) => MeetingMediaTableData(
    id: id ?? this.id,
    meetingId: meetingId ?? this.meetingId,
    mediaType: mediaType ?? this.mediaType,
    localPath: localPath ?? this.localPath,
    caption: caption ?? this.caption,
    durationSec: durationSec ?? this.durationSec,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    mimeType: mimeType ?? this.mimeType,
    createdAt: createdAt ?? this.createdAt,
  );
  MeetingMediaTableData copyWithCompanion(MeetingMediaTableCompanion data) {
    return MeetingMediaTableData(
      id: data.id.present ? data.id.value : this.id,
      meetingId: data.meetingId.present ? data.meetingId.value : this.meetingId,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      caption: data.caption.present ? data.caption.value : this.caption,
      durationSec: data.durationSec.present
          ? data.durationSec.value
          : this.durationSec,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeetingMediaTableData(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('mediaType: $mediaType, ')
          ..write('localPath: $localPath, ')
          ..write('caption: $caption, ')
          ..write('durationSec: $durationSec, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    meetingId,
    mediaType,
    localPath,
    caption,
    durationSec,
    sizeBytes,
    mimeType,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeetingMediaTableData &&
          other.id == this.id &&
          other.meetingId == this.meetingId &&
          other.mediaType == this.mediaType &&
          other.localPath == this.localPath &&
          other.caption == this.caption &&
          other.durationSec == this.durationSec &&
          other.sizeBytes == this.sizeBytes &&
          other.mimeType == this.mimeType &&
          other.createdAt == this.createdAt);
}

class MeetingMediaTableCompanion
    extends UpdateCompanion<MeetingMediaTableData> {
  final Value<String> id;
  final Value<String> meetingId;
  final Value<String> mediaType;
  final Value<String> localPath;
  final Value<String> caption;
  final Value<int> durationSec;
  final Value<int> sizeBytes;
  final Value<String> mimeType;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MeetingMediaTableCompanion({
    this.id = const Value.absent(),
    this.meetingId = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.localPath = const Value.absent(),
    this.caption = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeetingMediaTableCompanion.insert({
    required String id,
    required String meetingId,
    required String mediaType,
    required String localPath,
    this.caption = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mimeType = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       meetingId = Value(meetingId),
       mediaType = Value(mediaType),
       localPath = Value(localPath),
       createdAt = Value(createdAt);
  static Insertable<MeetingMediaTableData> custom({
    Expression<String>? id,
    Expression<String>? meetingId,
    Expression<String>? mediaType,
    Expression<String>? localPath,
    Expression<String>? caption,
    Expression<int>? durationSec,
    Expression<int>? sizeBytes,
    Expression<String>? mimeType,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meetingId != null) 'meeting_id': meetingId,
      if (mediaType != null) 'media_type': mediaType,
      if (localPath != null) 'local_path': localPath,
      if (caption != null) 'caption': caption,
      if (durationSec != null) 'duration_sec': durationSec,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (mimeType != null) 'mime_type': mimeType,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeetingMediaTableCompanion copyWith({
    Value<String>? id,
    Value<String>? meetingId,
    Value<String>? mediaType,
    Value<String>? localPath,
    Value<String>? caption,
    Value<int>? durationSec,
    Value<int>? sizeBytes,
    Value<String>? mimeType,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MeetingMediaTableCompanion(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      mediaType: mediaType ?? this.mediaType,
      localPath: localPath ?? this.localPath,
      caption: caption ?? this.caption,
      durationSec: durationSec ?? this.durationSec,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (meetingId.present) {
      map['meeting_id'] = Variable<String>(meetingId.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (caption.present) {
      map['caption'] = Variable<String>(caption.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<int>(durationSec.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeetingMediaTableCompanion(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('mediaType: $mediaType, ')
          ..write('localPath: $localPath, ')
          ..write('caption: $caption, ')
          ..write('durationSec: $durationSec, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MeetingBookmarksTableTable extends MeetingBookmarksTable
    with TableInfo<$MeetingBookmarksTableTable, MeetingBookmarksTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeetingBookmarksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingIdMeta = const VerificationMeta(
    'meetingId',
  );
  @override
  late final GeneratedColumn<String> meetingId = GeneratedColumn<String>(
    'meeting_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetSecMeta = const VerificationMeta(
    'offsetSec',
  );
  @override
  late final GeneratedColumn<int> offsetSec = GeneratedColumn<int>(
    'offset_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('IMPORTANT'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    meetingId,
    offsetSec,
    tag,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meeting_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeetingBookmarksTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('meeting_id')) {
      context.handle(
        _meetingIdMeta,
        meetingId.isAcceptableOrUnknown(data['meeting_id']!, _meetingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_meetingIdMeta);
    }
    if (data.containsKey('offset_sec')) {
      context.handle(
        _offsetSecMeta,
        offsetSec.isAcceptableOrUnknown(data['offset_sec']!, _offsetSecMeta),
      );
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeetingBookmarksTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeetingBookmarksTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      meetingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_id'],
      )!,
      offsetSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_sec'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MeetingBookmarksTableTable createAlias(String alias) {
    return $MeetingBookmarksTableTable(attachedDatabase, alias);
  }
}

class MeetingBookmarksTableData extends DataClass
    implements Insertable<MeetingBookmarksTableData> {
  final String id;
  final String meetingId;
  final int offsetSec;
  final String tag;
  final String note;
  final DateTime createdAt;
  const MeetingBookmarksTableData({
    required this.id,
    required this.meetingId,
    required this.offsetSec,
    required this.tag,
    required this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['meeting_id'] = Variable<String>(meetingId);
    map['offset_sec'] = Variable<int>(offsetSec);
    map['tag'] = Variable<String>(tag);
    map['note'] = Variable<String>(note);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MeetingBookmarksTableCompanion toCompanion(bool nullToAbsent) {
    return MeetingBookmarksTableCompanion(
      id: Value(id),
      meetingId: Value(meetingId),
      offsetSec: Value(offsetSec),
      tag: Value(tag),
      note: Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory MeetingBookmarksTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeetingBookmarksTableData(
      id: serializer.fromJson<String>(json['id']),
      meetingId: serializer.fromJson<String>(json['meetingId']),
      offsetSec: serializer.fromJson<int>(json['offsetSec']),
      tag: serializer.fromJson<String>(json['tag']),
      note: serializer.fromJson<String>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'meetingId': serializer.toJson<String>(meetingId),
      'offsetSec': serializer.toJson<int>(offsetSec),
      'tag': serializer.toJson<String>(tag),
      'note': serializer.toJson<String>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MeetingBookmarksTableData copyWith({
    String? id,
    String? meetingId,
    int? offsetSec,
    String? tag,
    String? note,
    DateTime? createdAt,
  }) => MeetingBookmarksTableData(
    id: id ?? this.id,
    meetingId: meetingId ?? this.meetingId,
    offsetSec: offsetSec ?? this.offsetSec,
    tag: tag ?? this.tag,
    note: note ?? this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  MeetingBookmarksTableData copyWithCompanion(
    MeetingBookmarksTableCompanion data,
  ) {
    return MeetingBookmarksTableData(
      id: data.id.present ? data.id.value : this.id,
      meetingId: data.meetingId.present ? data.meetingId.value : this.meetingId,
      offsetSec: data.offsetSec.present ? data.offsetSec.value : this.offsetSec,
      tag: data.tag.present ? data.tag.value : this.tag,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeetingBookmarksTableData(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('offsetSec: $offsetSec, ')
          ..write('tag: $tag, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, meetingId, offsetSec, tag, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeetingBookmarksTableData &&
          other.id == this.id &&
          other.meetingId == this.meetingId &&
          other.offsetSec == this.offsetSec &&
          other.tag == this.tag &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class MeetingBookmarksTableCompanion
    extends UpdateCompanion<MeetingBookmarksTableData> {
  final Value<String> id;
  final Value<String> meetingId;
  final Value<int> offsetSec;
  final Value<String> tag;
  final Value<String> note;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MeetingBookmarksTableCompanion({
    this.id = const Value.absent(),
    this.meetingId = const Value.absent(),
    this.offsetSec = const Value.absent(),
    this.tag = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeetingBookmarksTableCompanion.insert({
    required String id,
    required String meetingId,
    this.offsetSec = const Value.absent(),
    this.tag = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       meetingId = Value(meetingId),
       createdAt = Value(createdAt);
  static Insertable<MeetingBookmarksTableData> custom({
    Expression<String>? id,
    Expression<String>? meetingId,
    Expression<int>? offsetSec,
    Expression<String>? tag,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meetingId != null) 'meeting_id': meetingId,
      if (offsetSec != null) 'offset_sec': offsetSec,
      if (tag != null) 'tag': tag,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeetingBookmarksTableCompanion copyWith({
    Value<String>? id,
    Value<String>? meetingId,
    Value<int>? offsetSec,
    Value<String>? tag,
    Value<String>? note,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MeetingBookmarksTableCompanion(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      offsetSec: offsetSec ?? this.offsetSec,
      tag: tag ?? this.tag,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (meetingId.present) {
      map['meeting_id'] = Variable<String>(meetingId.value);
    }
    if (offsetSec.present) {
      map['offset_sec'] = Variable<int>(offsetSec.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeetingBookmarksTableCompanion(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('offsetSec: $offsetSec, ')
          ..write('tag: $tag, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DecisionsTableTable extends DecisionsTable
    with TableInfo<$DecisionsTableTable, DecisionsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecisionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingIdMeta = const VerificationMeta(
    'meetingId',
  );
  @override
  late final GeneratedColumn<String> meetingId = GeneratedColumn<String>(
    'meeting_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampHintMeta = const VerificationMeta(
    'timestampHint',
  );
  @override
  late final GeneratedColumn<String> timestampHint = GeneratedColumn<String>(
    'timestamp_hint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    meetingId,
    content,
    timestampHint,
    isPrivate,
    sortOrder,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecisionsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('meeting_id')) {
      context.handle(
        _meetingIdMeta,
        meetingId.isAcceptableOrUnknown(data['meeting_id']!, _meetingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_meetingIdMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('timestamp_hint')) {
      context.handle(
        _timestampHintMeta,
        timestampHint.isAcceptableOrUnknown(
          data['timestamp_hint']!,
          _timestampHintMeta,
        ),
      );
    }
    if (data.containsKey('is_private')) {
      context.handle(
        _isPrivateMeta,
        isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecisionsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecisionsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      meetingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      timestampHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timestamp_hint'],
      )!,
      isPrivate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_private'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DecisionsTableTable createAlias(String alias) {
    return $DecisionsTableTable(attachedDatabase, alias);
  }
}

class DecisionsTableData extends DataClass
    implements Insertable<DecisionsTableData> {
  final String id;
  final String meetingId;
  final String content;
  final String timestampHint;
  final bool isPrivate;
  final int sortOrder;
  final DateTime createdAt;
  const DecisionsTableData({
    required this.id,
    required this.meetingId,
    required this.content,
    required this.timestampHint,
    required this.isPrivate,
    required this.sortOrder,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['meeting_id'] = Variable<String>(meetingId);
    map['content'] = Variable<String>(content);
    map['timestamp_hint'] = Variable<String>(timestampHint);
    map['is_private'] = Variable<bool>(isPrivate);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DecisionsTableCompanion toCompanion(bool nullToAbsent) {
    return DecisionsTableCompanion(
      id: Value(id),
      meetingId: Value(meetingId),
      content: Value(content),
      timestampHint: Value(timestampHint),
      isPrivate: Value(isPrivate),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
    );
  }

  factory DecisionsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecisionsTableData(
      id: serializer.fromJson<String>(json['id']),
      meetingId: serializer.fromJson<String>(json['meetingId']),
      content: serializer.fromJson<String>(json['content']),
      timestampHint: serializer.fromJson<String>(json['timestampHint']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'meetingId': serializer.toJson<String>(meetingId),
      'content': serializer.toJson<String>(content),
      'timestampHint': serializer.toJson<String>(timestampHint),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DecisionsTableData copyWith({
    String? id,
    String? meetingId,
    String? content,
    String? timestampHint,
    bool? isPrivate,
    int? sortOrder,
    DateTime? createdAt,
  }) => DecisionsTableData(
    id: id ?? this.id,
    meetingId: meetingId ?? this.meetingId,
    content: content ?? this.content,
    timestampHint: timestampHint ?? this.timestampHint,
    isPrivate: isPrivate ?? this.isPrivate,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
  );
  DecisionsTableData copyWithCompanion(DecisionsTableCompanion data) {
    return DecisionsTableData(
      id: data.id.present ? data.id.value : this.id,
      meetingId: data.meetingId.present ? data.meetingId.value : this.meetingId,
      content: data.content.present ? data.content.value : this.content,
      timestampHint: data.timestampHint.present
          ? data.timestampHint.value
          : this.timestampHint,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecisionsTableData(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('content: $content, ')
          ..write('timestampHint: $timestampHint, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    meetingId,
    content,
    timestampHint,
    isPrivate,
    sortOrder,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecisionsTableData &&
          other.id == this.id &&
          other.meetingId == this.meetingId &&
          other.content == this.content &&
          other.timestampHint == this.timestampHint &&
          other.isPrivate == this.isPrivate &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt);
}

class DecisionsTableCompanion extends UpdateCompanion<DecisionsTableData> {
  final Value<String> id;
  final Value<String> meetingId;
  final Value<String> content;
  final Value<String> timestampHint;
  final Value<bool> isPrivate;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DecisionsTableCompanion({
    this.id = const Value.absent(),
    this.meetingId = const Value.absent(),
    this.content = const Value.absent(),
    this.timestampHint = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecisionsTableCompanion.insert({
    required String id,
    required String meetingId,
    required String content,
    this.timestampHint = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       meetingId = Value(meetingId),
       content = Value(content),
       createdAt = Value(createdAt);
  static Insertable<DecisionsTableData> custom({
    Expression<String>? id,
    Expression<String>? meetingId,
    Expression<String>? content,
    Expression<String>? timestampHint,
    Expression<bool>? isPrivate,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meetingId != null) 'meeting_id': meetingId,
      if (content != null) 'content': content,
      if (timestampHint != null) 'timestamp_hint': timestampHint,
      if (isPrivate != null) 'is_private': isPrivate,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecisionsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? meetingId,
    Value<String>? content,
    Value<String>? timestampHint,
    Value<bool>? isPrivate,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DecisionsTableCompanion(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      content: content ?? this.content,
      timestampHint: timestampHint ?? this.timestampHint,
      isPrivate: isPrivate ?? this.isPrivate,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (meetingId.present) {
      map['meeting_id'] = Variable<String>(meetingId.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (timestampHint.present) {
      map['timestamp_hint'] = Variable<String>(timestampHint.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecisionsTableCompanion(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('content: $content, ')
          ..write('timestampHint: $timestampHint, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActionItemsTableTable extends ActionItemsTable
    with TableInfo<$ActionItemsTableTable, ActionItemsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionItemsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meetingIdMeta = const VerificationMeta(
    'meetingId',
  );
  @override
  late final GeneratedColumn<String> meetingId = GeneratedColumn<String>(
    'meeting_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carriedFromActionIdMeta =
      const VerificationMeta('carriedFromActionId');
  @override
  late final GeneratedColumn<String> carriedFromActionId =
      GeneratedColumn<String>(
        'carried_from_action_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _picPersonIdMeta = const VerificationMeta(
    'picPersonId',
  );
  @override
  late final GeneratedColumn<String> picPersonId = GeneratedColumn<String>(
    'pic_person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _picFallbackNameMeta = const VerificationMeta(
    'picFallbackName',
  );
  @override
  late final GeneratedColumn<String> picFallbackName = GeneratedColumn<String>(
    'pic_fallback_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _departmentMeta = const VerificationMeta(
    'department',
  );
  @override
  late final GeneratedColumn<String> department = GeneratedColumn<String>(
    'department',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('MEDIUM'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('OPEN'),
  );
  static const VerificationMeta _isMyTaskMeta = const VerificationMeta(
    'isMyTask',
  );
  @override
  late final GeneratedColumn<bool> isMyTask = GeneratedColumn<bool>(
    'is_my_task',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_my_task" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    defaultValue: const Constant(false),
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
    meetingId,
    carriedFromActionId,
    picPersonId,
    picFallbackName,
    department,
    title,
    detail,
    dueDate,
    priority,
    status,
    isMyTask,
    isPrivate,
    completedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'action_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionItemsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('meeting_id')) {
      context.handle(
        _meetingIdMeta,
        meetingId.isAcceptableOrUnknown(data['meeting_id']!, _meetingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_meetingIdMeta);
    }
    if (data.containsKey('carried_from_action_id')) {
      context.handle(
        _carriedFromActionIdMeta,
        carriedFromActionId.isAcceptableOrUnknown(
          data['carried_from_action_id']!,
          _carriedFromActionIdMeta,
        ),
      );
    }
    if (data.containsKey('pic_person_id')) {
      context.handle(
        _picPersonIdMeta,
        picPersonId.isAcceptableOrUnknown(
          data['pic_person_id']!,
          _picPersonIdMeta,
        ),
      );
    }
    if (data.containsKey('pic_fallback_name')) {
      context.handle(
        _picFallbackNameMeta,
        picFallbackName.isAcceptableOrUnknown(
          data['pic_fallback_name']!,
          _picFallbackNameMeta,
        ),
      );
    }
    if (data.containsKey('department')) {
      context.handle(
        _departmentMeta,
        department.isAcceptableOrUnknown(data['department']!, _departmentMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('is_my_task')) {
      context.handle(
        _isMyTaskMeta,
        isMyTask.isAcceptableOrUnknown(data['is_my_task']!, _isMyTaskMeta),
      );
    }
    if (data.containsKey('is_private')) {
      context.handle(
        _isPrivateMeta,
        isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta),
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
  ActionItemsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionItemsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      meetingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meeting_id'],
      )!,
      carriedFromActionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}carried_from_action_id'],
      ),
      picPersonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pic_person_id'],
      ),
      picFallbackName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pic_fallback_name'],
      )!,
      department: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isMyTask: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_my_task'],
      )!,
      isPrivate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_private'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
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
  $ActionItemsTableTable createAlias(String alias) {
    return $ActionItemsTableTable(attachedDatabase, alias);
  }
}

class ActionItemsTableData extends DataClass
    implements Insertable<ActionItemsTableData> {
  final String id;
  final String meetingId;
  final String? carriedFromActionId;
  final String? picPersonId;
  final String picFallbackName;
  final String department;
  final String title;
  final String detail;
  final DateTime? dueDate;
  final String priority;
  final String status;
  final bool isMyTask;
  final bool isPrivate;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ActionItemsTableData({
    required this.id,
    required this.meetingId,
    this.carriedFromActionId,
    this.picPersonId,
    required this.picFallbackName,
    required this.department,
    required this.title,
    required this.detail,
    this.dueDate,
    required this.priority,
    required this.status,
    required this.isMyTask,
    required this.isPrivate,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['meeting_id'] = Variable<String>(meetingId);
    if (!nullToAbsent || carriedFromActionId != null) {
      map['carried_from_action_id'] = Variable<String>(carriedFromActionId);
    }
    if (!nullToAbsent || picPersonId != null) {
      map['pic_person_id'] = Variable<String>(picPersonId);
    }
    map['pic_fallback_name'] = Variable<String>(picFallbackName);
    map['department'] = Variable<String>(department);
    map['title'] = Variable<String>(title);
    map['detail'] = Variable<String>(detail);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    map['priority'] = Variable<String>(priority);
    map['status'] = Variable<String>(status);
    map['is_my_task'] = Variable<bool>(isMyTask);
    map['is_private'] = Variable<bool>(isPrivate);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ActionItemsTableCompanion toCompanion(bool nullToAbsent) {
    return ActionItemsTableCompanion(
      id: Value(id),
      meetingId: Value(meetingId),
      carriedFromActionId: carriedFromActionId == null && nullToAbsent
          ? const Value.absent()
          : Value(carriedFromActionId),
      picPersonId: picPersonId == null && nullToAbsent
          ? const Value.absent()
          : Value(picPersonId),
      picFallbackName: Value(picFallbackName),
      department: Value(department),
      title: Value(title),
      detail: Value(detail),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      priority: Value(priority),
      status: Value(status),
      isMyTask: Value(isMyTask),
      isPrivate: Value(isPrivate),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ActionItemsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionItemsTableData(
      id: serializer.fromJson<String>(json['id']),
      meetingId: serializer.fromJson<String>(json['meetingId']),
      carriedFromActionId: serializer.fromJson<String?>(
        json['carriedFromActionId'],
      ),
      picPersonId: serializer.fromJson<String?>(json['picPersonId']),
      picFallbackName: serializer.fromJson<String>(json['picFallbackName']),
      department: serializer.fromJson<String>(json['department']),
      title: serializer.fromJson<String>(json['title']),
      detail: serializer.fromJson<String>(json['detail']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      priority: serializer.fromJson<String>(json['priority']),
      status: serializer.fromJson<String>(json['status']),
      isMyTask: serializer.fromJson<bool>(json['isMyTask']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'meetingId': serializer.toJson<String>(meetingId),
      'carriedFromActionId': serializer.toJson<String?>(carriedFromActionId),
      'picPersonId': serializer.toJson<String?>(picPersonId),
      'picFallbackName': serializer.toJson<String>(picFallbackName),
      'department': serializer.toJson<String>(department),
      'title': serializer.toJson<String>(title),
      'detail': serializer.toJson<String>(detail),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'priority': serializer.toJson<String>(priority),
      'status': serializer.toJson<String>(status),
      'isMyTask': serializer.toJson<bool>(isMyTask),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ActionItemsTableData copyWith({
    String? id,
    String? meetingId,
    Value<String?> carriedFromActionId = const Value.absent(),
    Value<String?> picPersonId = const Value.absent(),
    String? picFallbackName,
    String? department,
    String? title,
    String? detail,
    Value<DateTime?> dueDate = const Value.absent(),
    String? priority,
    String? status,
    bool? isMyTask,
    bool? isPrivate,
    Value<DateTime?> completedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ActionItemsTableData(
    id: id ?? this.id,
    meetingId: meetingId ?? this.meetingId,
    carriedFromActionId: carriedFromActionId.present
        ? carriedFromActionId.value
        : this.carriedFromActionId,
    picPersonId: picPersonId.present ? picPersonId.value : this.picPersonId,
    picFallbackName: picFallbackName ?? this.picFallbackName,
    department: department ?? this.department,
    title: title ?? this.title,
    detail: detail ?? this.detail,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    priority: priority ?? this.priority,
    status: status ?? this.status,
    isMyTask: isMyTask ?? this.isMyTask,
    isPrivate: isPrivate ?? this.isPrivate,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ActionItemsTableData copyWithCompanion(ActionItemsTableCompanion data) {
    return ActionItemsTableData(
      id: data.id.present ? data.id.value : this.id,
      meetingId: data.meetingId.present ? data.meetingId.value : this.meetingId,
      carriedFromActionId: data.carriedFromActionId.present
          ? data.carriedFromActionId.value
          : this.carriedFromActionId,
      picPersonId: data.picPersonId.present
          ? data.picPersonId.value
          : this.picPersonId,
      picFallbackName: data.picFallbackName.present
          ? data.picFallbackName.value
          : this.picFallbackName,
      department: data.department.present
          ? data.department.value
          : this.department,
      title: data.title.present ? data.title.value : this.title,
      detail: data.detail.present ? data.detail.value : this.detail,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      priority: data.priority.present ? data.priority.value : this.priority,
      status: data.status.present ? data.status.value : this.status,
      isMyTask: data.isMyTask.present ? data.isMyTask.value : this.isMyTask,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionItemsTableData(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('carriedFromActionId: $carriedFromActionId, ')
          ..write('picPersonId: $picPersonId, ')
          ..write('picFallbackName: $picFallbackName, ')
          ..write('department: $department, ')
          ..write('title: $title, ')
          ..write('detail: $detail, ')
          ..write('dueDate: $dueDate, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('isMyTask: $isMyTask, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    meetingId,
    carriedFromActionId,
    picPersonId,
    picFallbackName,
    department,
    title,
    detail,
    dueDate,
    priority,
    status,
    isMyTask,
    isPrivate,
    completedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionItemsTableData &&
          other.id == this.id &&
          other.meetingId == this.meetingId &&
          other.carriedFromActionId == this.carriedFromActionId &&
          other.picPersonId == this.picPersonId &&
          other.picFallbackName == this.picFallbackName &&
          other.department == this.department &&
          other.title == this.title &&
          other.detail == this.detail &&
          other.dueDate == this.dueDate &&
          other.priority == this.priority &&
          other.status == this.status &&
          other.isMyTask == this.isMyTask &&
          other.isPrivate == this.isPrivate &&
          other.completedAt == this.completedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ActionItemsTableCompanion extends UpdateCompanion<ActionItemsTableData> {
  final Value<String> id;
  final Value<String> meetingId;
  final Value<String?> carriedFromActionId;
  final Value<String?> picPersonId;
  final Value<String> picFallbackName;
  final Value<String> department;
  final Value<String> title;
  final Value<String> detail;
  final Value<DateTime?> dueDate;
  final Value<String> priority;
  final Value<String> status;
  final Value<bool> isMyTask;
  final Value<bool> isPrivate;
  final Value<DateTime?> completedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ActionItemsTableCompanion({
    this.id = const Value.absent(),
    this.meetingId = const Value.absent(),
    this.carriedFromActionId = const Value.absent(),
    this.picPersonId = const Value.absent(),
    this.picFallbackName = const Value.absent(),
    this.department = const Value.absent(),
    this.title = const Value.absent(),
    this.detail = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.isMyTask = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActionItemsTableCompanion.insert({
    required String id,
    required String meetingId,
    this.carriedFromActionId = const Value.absent(),
    this.picPersonId = const Value.absent(),
    this.picFallbackName = const Value.absent(),
    this.department = const Value.absent(),
    required String title,
    this.detail = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.isMyTask = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.completedAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       meetingId = Value(meetingId),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ActionItemsTableData> custom({
    Expression<String>? id,
    Expression<String>? meetingId,
    Expression<String>? carriedFromActionId,
    Expression<String>? picPersonId,
    Expression<String>? picFallbackName,
    Expression<String>? department,
    Expression<String>? title,
    Expression<String>? detail,
    Expression<DateTime>? dueDate,
    Expression<String>? priority,
    Expression<String>? status,
    Expression<bool>? isMyTask,
    Expression<bool>? isPrivate,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (meetingId != null) 'meeting_id': meetingId,
      if (carriedFromActionId != null)
        'carried_from_action_id': carriedFromActionId,
      if (picPersonId != null) 'pic_person_id': picPersonId,
      if (picFallbackName != null) 'pic_fallback_name': picFallbackName,
      if (department != null) 'department': department,
      if (title != null) 'title': title,
      if (detail != null) 'detail': detail,
      if (dueDate != null) 'due_date': dueDate,
      if (priority != null) 'priority': priority,
      if (status != null) 'status': status,
      if (isMyTask != null) 'is_my_task': isMyTask,
      if (isPrivate != null) 'is_private': isPrivate,
      if (completedAt != null) 'completed_at': completedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActionItemsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? meetingId,
    Value<String?>? carriedFromActionId,
    Value<String?>? picPersonId,
    Value<String>? picFallbackName,
    Value<String>? department,
    Value<String>? title,
    Value<String>? detail,
    Value<DateTime?>? dueDate,
    Value<String>? priority,
    Value<String>? status,
    Value<bool>? isMyTask,
    Value<bool>? isPrivate,
    Value<DateTime?>? completedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ActionItemsTableCompanion(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      carriedFromActionId: carriedFromActionId ?? this.carriedFromActionId,
      picPersonId: picPersonId ?? this.picPersonId,
      picFallbackName: picFallbackName ?? this.picFallbackName,
      department: department ?? this.department,
      title: title ?? this.title,
      detail: detail ?? this.detail,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      isMyTask: isMyTask ?? this.isMyTask,
      isPrivate: isPrivate ?? this.isPrivate,
      completedAt: completedAt ?? this.completedAt,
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
    if (meetingId.present) {
      map['meeting_id'] = Variable<String>(meetingId.value);
    }
    if (carriedFromActionId.present) {
      map['carried_from_action_id'] = Variable<String>(
        carriedFromActionId.value,
      );
    }
    if (picPersonId.present) {
      map['pic_person_id'] = Variable<String>(picPersonId.value);
    }
    if (picFallbackName.present) {
      map['pic_fallback_name'] = Variable<String>(picFallbackName.value);
    }
    if (department.present) {
      map['department'] = Variable<String>(department.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isMyTask.present) {
      map['is_my_task'] = Variable<bool>(isMyTask.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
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
    return (StringBuffer('ActionItemsTableCompanion(')
          ..write('id: $id, ')
          ..write('meetingId: $meetingId, ')
          ..write('carriedFromActionId: $carriedFromActionId, ')
          ..write('picPersonId: $picPersonId, ')
          ..write('picFallbackName: $picFallbackName, ')
          ..write('department: $department, ')
          ..write('title: $title, ')
          ..write('detail: $detail, ')
          ..write('dueDate: $dueDate, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('isMyTask: $isMyTask, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FollowUpLogsTableTable extends FollowUpLogsTable
    with TableInfo<$FollowUpLogsTableTable, FollowUpLogsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FollowUpLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionItemIdMeta = const VerificationMeta(
    'actionItemId',
  );
  @override
  late final GeneratedColumn<String> actionItemId = GeneratedColumn<String>(
    'action_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentAtMeta = const VerificationMeta('sentAt');
  @override
  late final GeneratedColumn<DateTime> sentAt = GeneratedColumn<DateTime>(
    'sent_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelMeta = const VerificationMeta(
    'channel',
  );
  @override
  late final GeneratedColumn<String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('WHATSAPP'),
  );
  static const VerificationMeta _toneMeta = const VerificationMeta('tone');
  @override
  late final GeneratedColumn<String> tone = GeneratedColumn<String>(
    'tone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PEER'),
  );
  static const VerificationMeta _messageSnapshotMeta = const VerificationMeta(
    'messageSnapshot',
  );
  @override
  late final GeneratedColumn<String> messageSnapshot = GeneratedColumn<String>(
    'message_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actionItemId,
    sentAt,
    channel,
    tone,
    messageSnapshot,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'follow_up_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FollowUpLogsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('action_item_id')) {
      context.handle(
        _actionItemIdMeta,
        actionItemId.isAcceptableOrUnknown(
          data['action_item_id']!,
          _actionItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actionItemIdMeta);
    }
    if (data.containsKey('sent_at')) {
      context.handle(
        _sentAtMeta,
        sentAt.isAcceptableOrUnknown(data['sent_at']!, _sentAtMeta),
      );
    } else if (isInserting) {
      context.missing(_sentAtMeta);
    }
    if (data.containsKey('channel')) {
      context.handle(
        _channelMeta,
        channel.isAcceptableOrUnknown(data['channel']!, _channelMeta),
      );
    }
    if (data.containsKey('tone')) {
      context.handle(
        _toneMeta,
        tone.isAcceptableOrUnknown(data['tone']!, _toneMeta),
      );
    }
    if (data.containsKey('message_snapshot')) {
      context.handle(
        _messageSnapshotMeta,
        messageSnapshot.isAcceptableOrUnknown(
          data['message_snapshot']!,
          _messageSnapshotMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FollowUpLogsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FollowUpLogsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actionItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_item_id'],
      )!,
      sentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sent_at'],
      )!,
      channel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}channel'],
      )!,
      tone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tone'],
      )!,
      messageSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_snapshot'],
      )!,
    );
  }

  @override
  $FollowUpLogsTableTable createAlias(String alias) {
    return $FollowUpLogsTableTable(attachedDatabase, alias);
  }
}

class FollowUpLogsTableData extends DataClass
    implements Insertable<FollowUpLogsTableData> {
  final String id;
  final String actionItemId;
  final DateTime sentAt;
  final String channel;
  final String tone;
  final String messageSnapshot;
  const FollowUpLogsTableData({
    required this.id,
    required this.actionItemId,
    required this.sentAt,
    required this.channel,
    required this.tone,
    required this.messageSnapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['action_item_id'] = Variable<String>(actionItemId);
    map['sent_at'] = Variable<DateTime>(sentAt);
    map['channel'] = Variable<String>(channel);
    map['tone'] = Variable<String>(tone);
    map['message_snapshot'] = Variable<String>(messageSnapshot);
    return map;
  }

  FollowUpLogsTableCompanion toCompanion(bool nullToAbsent) {
    return FollowUpLogsTableCompanion(
      id: Value(id),
      actionItemId: Value(actionItemId),
      sentAt: Value(sentAt),
      channel: Value(channel),
      tone: Value(tone),
      messageSnapshot: Value(messageSnapshot),
    );
  }

  factory FollowUpLogsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FollowUpLogsTableData(
      id: serializer.fromJson<String>(json['id']),
      actionItemId: serializer.fromJson<String>(json['actionItemId']),
      sentAt: serializer.fromJson<DateTime>(json['sentAt']),
      channel: serializer.fromJson<String>(json['channel']),
      tone: serializer.fromJson<String>(json['tone']),
      messageSnapshot: serializer.fromJson<String>(json['messageSnapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actionItemId': serializer.toJson<String>(actionItemId),
      'sentAt': serializer.toJson<DateTime>(sentAt),
      'channel': serializer.toJson<String>(channel),
      'tone': serializer.toJson<String>(tone),
      'messageSnapshot': serializer.toJson<String>(messageSnapshot),
    };
  }

  FollowUpLogsTableData copyWith({
    String? id,
    String? actionItemId,
    DateTime? sentAt,
    String? channel,
    String? tone,
    String? messageSnapshot,
  }) => FollowUpLogsTableData(
    id: id ?? this.id,
    actionItemId: actionItemId ?? this.actionItemId,
    sentAt: sentAt ?? this.sentAt,
    channel: channel ?? this.channel,
    tone: tone ?? this.tone,
    messageSnapshot: messageSnapshot ?? this.messageSnapshot,
  );
  FollowUpLogsTableData copyWithCompanion(FollowUpLogsTableCompanion data) {
    return FollowUpLogsTableData(
      id: data.id.present ? data.id.value : this.id,
      actionItemId: data.actionItemId.present
          ? data.actionItemId.value
          : this.actionItemId,
      sentAt: data.sentAt.present ? data.sentAt.value : this.sentAt,
      channel: data.channel.present ? data.channel.value : this.channel,
      tone: data.tone.present ? data.tone.value : this.tone,
      messageSnapshot: data.messageSnapshot.present
          ? data.messageSnapshot.value
          : this.messageSnapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FollowUpLogsTableData(')
          ..write('id: $id, ')
          ..write('actionItemId: $actionItemId, ')
          ..write('sentAt: $sentAt, ')
          ..write('channel: $channel, ')
          ..write('tone: $tone, ')
          ..write('messageSnapshot: $messageSnapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actionItemId, sentAt, channel, tone, messageSnapshot);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FollowUpLogsTableData &&
          other.id == this.id &&
          other.actionItemId == this.actionItemId &&
          other.sentAt == this.sentAt &&
          other.channel == this.channel &&
          other.tone == this.tone &&
          other.messageSnapshot == this.messageSnapshot);
}

class FollowUpLogsTableCompanion
    extends UpdateCompanion<FollowUpLogsTableData> {
  final Value<String> id;
  final Value<String> actionItemId;
  final Value<DateTime> sentAt;
  final Value<String> channel;
  final Value<String> tone;
  final Value<String> messageSnapshot;
  final Value<int> rowid;
  const FollowUpLogsTableCompanion({
    this.id = const Value.absent(),
    this.actionItemId = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.channel = const Value.absent(),
    this.tone = const Value.absent(),
    this.messageSnapshot = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FollowUpLogsTableCompanion.insert({
    required String id,
    required String actionItemId,
    required DateTime sentAt,
    this.channel = const Value.absent(),
    this.tone = const Value.absent(),
    this.messageSnapshot = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       actionItemId = Value(actionItemId),
       sentAt = Value(sentAt);
  static Insertable<FollowUpLogsTableData> custom({
    Expression<String>? id,
    Expression<String>? actionItemId,
    Expression<DateTime>? sentAt,
    Expression<String>? channel,
    Expression<String>? tone,
    Expression<String>? messageSnapshot,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actionItemId != null) 'action_item_id': actionItemId,
      if (sentAt != null) 'sent_at': sentAt,
      if (channel != null) 'channel': channel,
      if (tone != null) 'tone': tone,
      if (messageSnapshot != null) 'message_snapshot': messageSnapshot,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FollowUpLogsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? actionItemId,
    Value<DateTime>? sentAt,
    Value<String>? channel,
    Value<String>? tone,
    Value<String>? messageSnapshot,
    Value<int>? rowid,
  }) {
    return FollowUpLogsTableCompanion(
      id: id ?? this.id,
      actionItemId: actionItemId ?? this.actionItemId,
      sentAt: sentAt ?? this.sentAt,
      channel: channel ?? this.channel,
      tone: tone ?? this.tone,
      messageSnapshot: messageSnapshot ?? this.messageSnapshot,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actionItemId.present) {
      map['action_item_id'] = Variable<String>(actionItemId.value);
    }
    if (sentAt.present) {
      map['sent_at'] = Variable<DateTime>(sentAt.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>(channel.value);
    }
    if (tone.present) {
      map['tone'] = Variable<String>(tone.value);
    }
    if (messageSnapshot.present) {
      map['message_snapshot'] = Variable<String>(messageSnapshot.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FollowUpLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('actionItemId: $actionItemId, ')
          ..write('sentAt: $sentAt, ')
          ..write('channel: $channel, ')
          ..write('tone: $tone, ')
          ..write('messageSnapshot: $messageSnapshot, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MeetingSeriesTableTable meetingSeriesTable =
      $MeetingSeriesTableTable(this);
  late final $PeopleTableTable peopleTable = $PeopleTableTable(this);
  late final $MeetingsTableTable meetingsTable = $MeetingsTableTable(this);
  late final $MeetingParticipantsTableTable meetingParticipantsTable =
      $MeetingParticipantsTableTable(this);
  late final $MeetingMediaTableTable meetingMediaTable =
      $MeetingMediaTableTable(this);
  late final $MeetingBookmarksTableTable meetingBookmarksTable =
      $MeetingBookmarksTableTable(this);
  late final $DecisionsTableTable decisionsTable = $DecisionsTableTable(this);
  late final $ActionItemsTableTable actionItemsTable = $ActionItemsTableTable(
    this,
  );
  late final $FollowUpLogsTableTable followUpLogsTable =
      $FollowUpLogsTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    meetingSeriesTable,
    peopleTable,
    meetingsTable,
    meetingParticipantsTable,
    meetingMediaTable,
    meetingBookmarksTable,
    decisionsTable,
    actionItemsTable,
    followUpLogsTable,
  ];
}

typedef $$MeetingSeriesTableTableCreateCompanionBuilder =
    MeetingSeriesTableCompanion Function({
      required String id,
      required String name,
      Value<String> category,
      Value<String> defaultTemplate,
      Value<String> description,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MeetingSeriesTableTableUpdateCompanionBuilder =
    MeetingSeriesTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> category,
      Value<String> defaultTemplate,
      Value<String> description,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MeetingSeriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $MeetingSeriesTableTable> {
  $$MeetingSeriesTableTableFilterComposer({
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

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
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

class $$MeetingSeriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MeetingSeriesTableTable> {
  $$MeetingSeriesTableTableOrderingComposer({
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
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

class $$MeetingSeriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeetingSeriesTableTable> {
  $$MeetingSeriesTableTableAnnotationComposer({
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

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MeetingSeriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MeetingSeriesTableTable,
          MeetingSeriesTableData,
          $$MeetingSeriesTableTableFilterComposer,
          $$MeetingSeriesTableTableOrderingComposer,
          $$MeetingSeriesTableTableAnnotationComposer,
          $$MeetingSeriesTableTableCreateCompanionBuilder,
          $$MeetingSeriesTableTableUpdateCompanionBuilder,
          (
            MeetingSeriesTableData,
            BaseReferences<
              _$AppDatabase,
              $MeetingSeriesTableTable,
              MeetingSeriesTableData
            >,
          ),
          MeetingSeriesTableData,
          PrefetchHooks Function()
        > {
  $$MeetingSeriesTableTableTableManager(
    _$AppDatabase db,
    $MeetingSeriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeetingSeriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeetingSeriesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeetingSeriesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> defaultTemplate = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingSeriesTableCompanion(
                id: id,
                name: name,
                category: category,
                defaultTemplate: defaultTemplate,
                description: description,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> category = const Value.absent(),
                Value<String> defaultTemplate = const Value.absent(),
                Value<String> description = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MeetingSeriesTableCompanion.insert(
                id: id,
                name: name,
                category: category,
                defaultTemplate: defaultTemplate,
                description: description,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MeetingSeriesTableTable, MeetingSeriesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MeetingSeriesTableTable,
                    MeetingSeriesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeetingSeriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MeetingSeriesTableTable,
      MeetingSeriesTableData,
      $$MeetingSeriesTableTableFilterComposer,
      $$MeetingSeriesTableTableOrderingComposer,
      $$MeetingSeriesTableTableAnnotationComposer,
      $$MeetingSeriesTableTableCreateCompanionBuilder,
      $$MeetingSeriesTableTableUpdateCompanionBuilder,
      (
        MeetingSeriesTableData,
        BaseReferences<
          _$AppDatabase,
          $MeetingSeriesTableTable,
          MeetingSeriesTableData
        >,
      ),
      MeetingSeriesTableData,
      PrefetchHooks Function()
    >;
typedef $$PeopleTableTableCreateCompanionBuilder =
    PeopleTableCompanion Function({
      required String id,
      required String name,
      Value<String> aliases,
      Value<String> role,
      Value<String> department,
      Value<String> phoneWa,
      Value<String> email,
      Value<String> voiceSamplePath,
      Value<int> voiceSampleDurationSec,
      Value<bool> isSelf,
      Value<bool> isActive,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$PeopleTableTableUpdateCompanionBuilder =
    PeopleTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> aliases,
      Value<String> role,
      Value<String> department,
      Value<String> phoneWa,
      Value<String> email,
      Value<String> voiceSamplePath,
      Value<int> voiceSampleDurationSec,
      Value<bool> isSelf,
      Value<bool> isActive,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PeopleTableTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTableTable> {
  $$PeopleTableTableFilterComposer({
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

  ColumnFilters<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phoneWa => $composableBuilder(
    column: $table.phoneWa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voiceSamplePath => $composableBuilder(
    column: $table.voiceSamplePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get voiceSampleDurationSec => $composableBuilder(
    column: $table.voiceSampleDurationSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSelf => $composableBuilder(
    column: $table.isSelf,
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

class $$PeopleTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTableTable> {
  $$PeopleTableTableOrderingComposer({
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

  ColumnOrderings<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phoneWa => $composableBuilder(
    column: $table.phoneWa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voiceSamplePath => $composableBuilder(
    column: $table.voiceSamplePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get voiceSampleDurationSec => $composableBuilder(
    column: $table.voiceSampleDurationSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSelf => $composableBuilder(
    column: $table.isSelf,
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

class $$PeopleTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTableTable> {
  $$PeopleTableTableAnnotationComposer({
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

  GeneratedColumn<String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phoneWa =>
      $composableBuilder(column: $table.phoneWa, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get voiceSamplePath => $composableBuilder(
    column: $table.voiceSamplePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get voiceSampleDurationSec => $composableBuilder(
    column: $table.voiceSampleDurationSec,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSelf =>
      $composableBuilder(column: $table.isSelf, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PeopleTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTableTable,
          PeopleTableData,
          $$PeopleTableTableFilterComposer,
          $$PeopleTableTableOrderingComposer,
          $$PeopleTableTableAnnotationComposer,
          $$PeopleTableTableCreateCompanionBuilder,
          $$PeopleTableTableUpdateCompanionBuilder,
          (
            PeopleTableData,
            BaseReferences<_$AppDatabase, $PeopleTableTable, PeopleTableData>,
          ),
          PeopleTableData,
          PrefetchHooks Function()
        > {
  $$PeopleTableTableTableManager(_$AppDatabase db, $PeopleTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> aliases = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> department = const Value.absent(),
                Value<String> phoneWa = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> voiceSamplePath = const Value.absent(),
                Value<int> voiceSampleDurationSec = const Value.absent(),
                Value<bool> isSelf = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleTableCompanion(
                id: id,
                name: name,
                aliases: aliases,
                role: role,
                department: department,
                phoneWa: phoneWa,
                email: email,
                voiceSamplePath: voiceSamplePath,
                voiceSampleDurationSec: voiceSampleDurationSec,
                isSelf: isSelf,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> aliases = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> department = const Value.absent(),
                Value<String> phoneWa = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> voiceSamplePath = const Value.absent(),
                Value<int> voiceSampleDurationSec = const Value.absent(),
                Value<bool> isSelf = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PeopleTableCompanion.insert(
                id: id,
                name: name,
                aliases: aliases,
                role: role,
                department: department,
                phoneWa: phoneWa,
                email: email,
                voiceSamplePath: voiceSamplePath,
                voiceSampleDurationSec: voiceSampleDurationSec,
                isSelf: isSelf,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTableTable, PeopleTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PeopleTableTable,
                    PeopleTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeopleTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTableTable,
      PeopleTableData,
      $$PeopleTableTableFilterComposer,
      $$PeopleTableTableOrderingComposer,
      $$PeopleTableTableAnnotationComposer,
      $$PeopleTableTableCreateCompanionBuilder,
      $$PeopleTableTableUpdateCompanionBuilder,
      (
        PeopleTableData,
        BaseReferences<_$AppDatabase, $PeopleTableTable, PeopleTableData>,
      ),
      PeopleTableData,
      PrefetchHooks Function()
    >;
typedef $$MeetingsTableTableCreateCompanionBuilder =
    MeetingsTableCompanion Function({
      required String id,
      Value<String> momCode,
      Value<String?> seriesId,
      required String title,
      required DateTime heldAt,
      Value<String> location,
      Value<String> captureMode,
      Value<String> templateType,
      Value<String> executiveSummary,
      Value<String> detailedRevisionsJson,
      Value<String> risksJson,
      Value<String> parkingLotJson,
      Value<String> internalNotes,
      Value<String> transcriptText,
      Value<int> detectedSpeakerCount,
      Value<String> speakerAnalysisJson,
      Value<String> lastPdfPath,
      Value<DateTime?> lastPdfGeneratedAt,
      Value<int> lastPdfLetterheadVersion,
      Value<String> status,
      Value<bool> isConfidential,
      Value<DateTime?> audioDeletedAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MeetingsTableTableUpdateCompanionBuilder =
    MeetingsTableCompanion Function({
      Value<String> id,
      Value<String> momCode,
      Value<String?> seriesId,
      Value<String> title,
      Value<DateTime> heldAt,
      Value<String> location,
      Value<String> captureMode,
      Value<String> templateType,
      Value<String> executiveSummary,
      Value<String> detailedRevisionsJson,
      Value<String> risksJson,
      Value<String> parkingLotJson,
      Value<String> internalNotes,
      Value<String> transcriptText,
      Value<int> detectedSpeakerCount,
      Value<String> speakerAnalysisJson,
      Value<String> lastPdfPath,
      Value<DateTime?> lastPdfGeneratedAt,
      Value<int> lastPdfLetterheadVersion,
      Value<String> status,
      Value<bool> isConfidential,
      Value<DateTime?> audioDeletedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MeetingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $MeetingsTableTable> {
  $$MeetingsTableTableFilterComposer({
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

  ColumnFilters<String> get momCode => $composableBuilder(
    column: $table.momCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seriesId => $composableBuilder(
    column: $table.seriesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get heldAt => $composableBuilder(
    column: $table.heldAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureMode => $composableBuilder(
    column: $table.captureMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get executiveSummary => $composableBuilder(
    column: $table.executiveSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailedRevisionsJson => $composableBuilder(
    column: $table.detailedRevisionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get risksJson => $composableBuilder(
    column: $table.risksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parkingLotJson => $composableBuilder(
    column: $table.parkingLotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get internalNotes => $composableBuilder(
    column: $table.internalNotes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcriptText => $composableBuilder(
    column: $table.transcriptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get detectedSpeakerCount => $composableBuilder(
    column: $table.detectedSpeakerCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speakerAnalysisJson => $composableBuilder(
    column: $table.speakerAnalysisJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPdfPath => $composableBuilder(
    column: $table.lastPdfPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPdfGeneratedAt => $composableBuilder(
    column: $table.lastPdfGeneratedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPdfLetterheadVersion => $composableBuilder(
    column: $table.lastPdfLetterheadVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isConfidential => $composableBuilder(
    column: $table.isConfidential,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get audioDeletedAt => $composableBuilder(
    column: $table.audioDeletedAt,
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

class $$MeetingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MeetingsTableTable> {
  $$MeetingsTableTableOrderingComposer({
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

  ColumnOrderings<String> get momCode => $composableBuilder(
    column: $table.momCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seriesId => $composableBuilder(
    column: $table.seriesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get heldAt => $composableBuilder(
    column: $table.heldAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureMode => $composableBuilder(
    column: $table.captureMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get executiveSummary => $composableBuilder(
    column: $table.executiveSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailedRevisionsJson => $composableBuilder(
    column: $table.detailedRevisionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get risksJson => $composableBuilder(
    column: $table.risksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parkingLotJson => $composableBuilder(
    column: $table.parkingLotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get internalNotes => $composableBuilder(
    column: $table.internalNotes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcriptText => $composableBuilder(
    column: $table.transcriptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get detectedSpeakerCount => $composableBuilder(
    column: $table.detectedSpeakerCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speakerAnalysisJson => $composableBuilder(
    column: $table.speakerAnalysisJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPdfPath => $composableBuilder(
    column: $table.lastPdfPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPdfGeneratedAt => $composableBuilder(
    column: $table.lastPdfGeneratedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPdfLetterheadVersion => $composableBuilder(
    column: $table.lastPdfLetterheadVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isConfidential => $composableBuilder(
    column: $table.isConfidential,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get audioDeletedAt => $composableBuilder(
    column: $table.audioDeletedAt,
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

class $$MeetingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeetingsTableTable> {
  $$MeetingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get momCode =>
      $composableBuilder(column: $table.momCode, builder: (column) => column);

  GeneratedColumn<String> get seriesId =>
      $composableBuilder(column: $table.seriesId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get heldAt =>
      $composableBuilder(column: $table.heldAt, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get captureMode => $composableBuilder(
    column: $table.captureMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateType => $composableBuilder(
    column: $table.templateType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get executiveSummary => $composableBuilder(
    column: $table.executiveSummary,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detailedRevisionsJson => $composableBuilder(
    column: $table.detailedRevisionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get risksJson =>
      $composableBuilder(column: $table.risksJson, builder: (column) => column);

  GeneratedColumn<String> get parkingLotJson => $composableBuilder(
    column: $table.parkingLotJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get internalNotes => $composableBuilder(
    column: $table.internalNotes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transcriptText => $composableBuilder(
    column: $table.transcriptText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get detectedSpeakerCount => $composableBuilder(
    column: $table.detectedSpeakerCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get speakerAnalysisJson => $composableBuilder(
    column: $table.speakerAnalysisJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastPdfPath => $composableBuilder(
    column: $table.lastPdfPath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastPdfGeneratedAt => $composableBuilder(
    column: $table.lastPdfGeneratedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPdfLetterheadVersion => $composableBuilder(
    column: $table.lastPdfLetterheadVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isConfidential => $composableBuilder(
    column: $table.isConfidential,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get audioDeletedAt => $composableBuilder(
    column: $table.audioDeletedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MeetingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MeetingsTableTable,
          MeetingsTableData,
          $$MeetingsTableTableFilterComposer,
          $$MeetingsTableTableOrderingComposer,
          $$MeetingsTableTableAnnotationComposer,
          $$MeetingsTableTableCreateCompanionBuilder,
          $$MeetingsTableTableUpdateCompanionBuilder,
          (
            MeetingsTableData,
            BaseReferences<
              _$AppDatabase,
              $MeetingsTableTable,
              MeetingsTableData
            >,
          ),
          MeetingsTableData,
          PrefetchHooks Function()
        > {
  $$MeetingsTableTableTableManager(_$AppDatabase db, $MeetingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeetingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeetingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeetingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> momCode = const Value.absent(),
                Value<String?> seriesId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> heldAt = const Value.absent(),
                Value<String> location = const Value.absent(),
                Value<String> captureMode = const Value.absent(),
                Value<String> templateType = const Value.absent(),
                Value<String> executiveSummary = const Value.absent(),
                Value<String> detailedRevisionsJson = const Value.absent(),
                Value<String> risksJson = const Value.absent(),
                Value<String> parkingLotJson = const Value.absent(),
                Value<String> internalNotes = const Value.absent(),
                Value<String> transcriptText = const Value.absent(),
                Value<int> detectedSpeakerCount = const Value.absent(),
                Value<String> speakerAnalysisJson = const Value.absent(),
                Value<String> lastPdfPath = const Value.absent(),
                Value<DateTime?> lastPdfGeneratedAt = const Value.absent(),
                Value<int> lastPdfLetterheadVersion = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isConfidential = const Value.absent(),
                Value<DateTime?> audioDeletedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingsTableCompanion(
                id: id,
                momCode: momCode,
                seriesId: seriesId,
                title: title,
                heldAt: heldAt,
                location: location,
                captureMode: captureMode,
                templateType: templateType,
                executiveSummary: executiveSummary,
                detailedRevisionsJson: detailedRevisionsJson,
                risksJson: risksJson,
                parkingLotJson: parkingLotJson,
                internalNotes: internalNotes,
                transcriptText: transcriptText,
                detectedSpeakerCount: detectedSpeakerCount,
                speakerAnalysisJson: speakerAnalysisJson,
                lastPdfPath: lastPdfPath,
                lastPdfGeneratedAt: lastPdfGeneratedAt,
                lastPdfLetterheadVersion: lastPdfLetterheadVersion,
                status: status,
                isConfidential: isConfidential,
                audioDeletedAt: audioDeletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> momCode = const Value.absent(),
                Value<String?> seriesId = const Value.absent(),
                required String title,
                required DateTime heldAt,
                Value<String> location = const Value.absent(),
                Value<String> captureMode = const Value.absent(),
                Value<String> templateType = const Value.absent(),
                Value<String> executiveSummary = const Value.absent(),
                Value<String> detailedRevisionsJson = const Value.absent(),
                Value<String> risksJson = const Value.absent(),
                Value<String> parkingLotJson = const Value.absent(),
                Value<String> internalNotes = const Value.absent(),
                Value<String> transcriptText = const Value.absent(),
                Value<int> detectedSpeakerCount = const Value.absent(),
                Value<String> speakerAnalysisJson = const Value.absent(),
                Value<String> lastPdfPath = const Value.absent(),
                Value<DateTime?> lastPdfGeneratedAt = const Value.absent(),
                Value<int> lastPdfLetterheadVersion = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isConfidential = const Value.absent(),
                Value<DateTime?> audioDeletedAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MeetingsTableCompanion.insert(
                id: id,
                momCode: momCode,
                seriesId: seriesId,
                title: title,
                heldAt: heldAt,
                location: location,
                captureMode: captureMode,
                templateType: templateType,
                executiveSummary: executiveSummary,
                detailedRevisionsJson: detailedRevisionsJson,
                risksJson: risksJson,
                parkingLotJson: parkingLotJson,
                internalNotes: internalNotes,
                transcriptText: transcriptText,
                detectedSpeakerCount: detectedSpeakerCount,
                speakerAnalysisJson: speakerAnalysisJson,
                lastPdfPath: lastPdfPath,
                lastPdfGeneratedAt: lastPdfGeneratedAt,
                lastPdfLetterheadVersion: lastPdfLetterheadVersion,
                status: status,
                isConfidential: isConfidential,
                audioDeletedAt: audioDeletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MeetingsTableTable, MeetingsTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MeetingsTableTable,
                    MeetingsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeetingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MeetingsTableTable,
      MeetingsTableData,
      $$MeetingsTableTableFilterComposer,
      $$MeetingsTableTableOrderingComposer,
      $$MeetingsTableTableAnnotationComposer,
      $$MeetingsTableTableCreateCompanionBuilder,
      $$MeetingsTableTableUpdateCompanionBuilder,
      (
        MeetingsTableData,
        BaseReferences<_$AppDatabase, $MeetingsTableTable, MeetingsTableData>,
      ),
      MeetingsTableData,
      PrefetchHooks Function()
    >;
typedef $$MeetingParticipantsTableTableCreateCompanionBuilder =
    MeetingParticipantsTableCompanion Function({
      required String id,
      required String meetingId,
      required String personId,
      Value<String> attendanceStatus,
      Value<int> rowid,
    });
typedef $$MeetingParticipantsTableTableUpdateCompanionBuilder =
    MeetingParticipantsTableCompanion Function({
      Value<String> id,
      Value<String> meetingId,
      Value<String> personId,
      Value<String> attendanceStatus,
      Value<int> rowid,
    });

class $$MeetingParticipantsTableTableFilterComposer
    extends Composer<_$AppDatabase, $MeetingParticipantsTableTable> {
  $$MeetingParticipantsTableTableFilterComposer({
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

  ColumnFilters<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attendanceStatus => $composableBuilder(
    column: $table.attendanceStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MeetingParticipantsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MeetingParticipantsTableTable> {
  $$MeetingParticipantsTableTableOrderingComposer({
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

  ColumnOrderings<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attendanceStatus => $composableBuilder(
    column: $table.attendanceStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MeetingParticipantsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeetingParticipantsTableTable> {
  $$MeetingParticipantsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get meetingId =>
      $composableBuilder(column: $table.meetingId, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get attendanceStatus => $composableBuilder(
    column: $table.attendanceStatus,
    builder: (column) => column,
  );
}

class $$MeetingParticipantsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MeetingParticipantsTableTable,
          MeetingParticipantsTableData,
          $$MeetingParticipantsTableTableFilterComposer,
          $$MeetingParticipantsTableTableOrderingComposer,
          $$MeetingParticipantsTableTableAnnotationComposer,
          $$MeetingParticipantsTableTableCreateCompanionBuilder,
          $$MeetingParticipantsTableTableUpdateCompanionBuilder,
          (
            MeetingParticipantsTableData,
            BaseReferences<
              _$AppDatabase,
              $MeetingParticipantsTableTable,
              MeetingParticipantsTableData
            >,
          ),
          MeetingParticipantsTableData,
          PrefetchHooks Function()
        > {
  $$MeetingParticipantsTableTableTableManager(
    _$AppDatabase db,
    $MeetingParticipantsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeetingParticipantsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MeetingParticipantsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MeetingParticipantsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> meetingId = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<String> attendanceStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingParticipantsTableCompanion(
                id: id,
                meetingId: meetingId,
                personId: personId,
                attendanceStatus: attendanceStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String meetingId,
                required String personId,
                Value<String> attendanceStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingParticipantsTableCompanion.insert(
                id: id,
                meetingId: meetingId,
                personId: personId,
                attendanceStatus: attendanceStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $MeetingParticipantsTableTable,
                    MeetingParticipantsTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MeetingParticipantsTableTable,
                    MeetingParticipantsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeetingParticipantsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MeetingParticipantsTableTable,
      MeetingParticipantsTableData,
      $$MeetingParticipantsTableTableFilterComposer,
      $$MeetingParticipantsTableTableOrderingComposer,
      $$MeetingParticipantsTableTableAnnotationComposer,
      $$MeetingParticipantsTableTableCreateCompanionBuilder,
      $$MeetingParticipantsTableTableUpdateCompanionBuilder,
      (
        MeetingParticipantsTableData,
        BaseReferences<
          _$AppDatabase,
          $MeetingParticipantsTableTable,
          MeetingParticipantsTableData
        >,
      ),
      MeetingParticipantsTableData,
      PrefetchHooks Function()
    >;
typedef $$MeetingMediaTableTableCreateCompanionBuilder =
    MeetingMediaTableCompanion Function({
      required String id,
      required String meetingId,
      required String mediaType,
      required String localPath,
      Value<String> caption,
      Value<int> durationSec,
      Value<int> sizeBytes,
      Value<String> mimeType,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MeetingMediaTableTableUpdateCompanionBuilder =
    MeetingMediaTableCompanion Function({
      Value<String> id,
      Value<String> meetingId,
      Value<String> mediaType,
      Value<String> localPath,
      Value<String> caption,
      Value<int> durationSec,
      Value<int> sizeBytes,
      Value<String> mimeType,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$MeetingMediaTableTableFilterComposer
    extends Composer<_$AppDatabase, $MeetingMediaTableTable> {
  $$MeetingMediaTableTableFilterComposer({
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

  ColumnFilters<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MeetingMediaTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MeetingMediaTableTable> {
  $$MeetingMediaTableTableOrderingComposer({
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

  ColumnOrderings<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caption => $composableBuilder(
    column: $table.caption,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MeetingMediaTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeetingMediaTableTable> {
  $$MeetingMediaTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get meetingId =>
      $composableBuilder(column: $table.meetingId, builder: (column) => column);

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get caption =>
      $composableBuilder(column: $table.caption, builder: (column) => column);

  GeneratedColumn<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MeetingMediaTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MeetingMediaTableTable,
          MeetingMediaTableData,
          $$MeetingMediaTableTableFilterComposer,
          $$MeetingMediaTableTableOrderingComposer,
          $$MeetingMediaTableTableAnnotationComposer,
          $$MeetingMediaTableTableCreateCompanionBuilder,
          $$MeetingMediaTableTableUpdateCompanionBuilder,
          (
            MeetingMediaTableData,
            BaseReferences<
              _$AppDatabase,
              $MeetingMediaTableTable,
              MeetingMediaTableData
            >,
          ),
          MeetingMediaTableData,
          PrefetchHooks Function()
        > {
  $$MeetingMediaTableTableTableManager(
    _$AppDatabase db,
    $MeetingMediaTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeetingMediaTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeetingMediaTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeetingMediaTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> meetingId = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> localPath = const Value.absent(),
                Value<String> caption = const Value.absent(),
                Value<int> durationSec = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingMediaTableCompanion(
                id: id,
                meetingId: meetingId,
                mediaType: mediaType,
                localPath: localPath,
                caption: caption,
                durationSec: durationSec,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String meetingId,
                required String mediaType,
                required String localPath,
                Value<String> caption = const Value.absent(),
                Value<int> durationSec = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MeetingMediaTableCompanion.insert(
                id: id,
                meetingId: meetingId,
                mediaType: mediaType,
                localPath: localPath,
                caption: caption,
                durationSec: durationSec,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MeetingMediaTableTable, MeetingMediaTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MeetingMediaTableTable,
                    MeetingMediaTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeetingMediaTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MeetingMediaTableTable,
      MeetingMediaTableData,
      $$MeetingMediaTableTableFilterComposer,
      $$MeetingMediaTableTableOrderingComposer,
      $$MeetingMediaTableTableAnnotationComposer,
      $$MeetingMediaTableTableCreateCompanionBuilder,
      $$MeetingMediaTableTableUpdateCompanionBuilder,
      (
        MeetingMediaTableData,
        BaseReferences<
          _$AppDatabase,
          $MeetingMediaTableTable,
          MeetingMediaTableData
        >,
      ),
      MeetingMediaTableData,
      PrefetchHooks Function()
    >;
typedef $$MeetingBookmarksTableTableCreateCompanionBuilder =
    MeetingBookmarksTableCompanion Function({
      required String id,
      required String meetingId,
      Value<int> offsetSec,
      Value<String> tag,
      Value<String> note,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MeetingBookmarksTableTableUpdateCompanionBuilder =
    MeetingBookmarksTableCompanion Function({
      Value<String> id,
      Value<String> meetingId,
      Value<int> offsetSec,
      Value<String> tag,
      Value<String> note,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$MeetingBookmarksTableTableFilterComposer
    extends Composer<_$AppDatabase, $MeetingBookmarksTableTable> {
  $$MeetingBookmarksTableTableFilterComposer({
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

  ColumnFilters<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetSec => $composableBuilder(
    column: $table.offsetSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MeetingBookmarksTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MeetingBookmarksTableTable> {
  $$MeetingBookmarksTableTableOrderingComposer({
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

  ColumnOrderings<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetSec => $composableBuilder(
    column: $table.offsetSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MeetingBookmarksTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeetingBookmarksTableTable> {
  $$MeetingBookmarksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get meetingId =>
      $composableBuilder(column: $table.meetingId, builder: (column) => column);

  GeneratedColumn<int> get offsetSec =>
      $composableBuilder(column: $table.offsetSec, builder: (column) => column);

  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MeetingBookmarksTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MeetingBookmarksTableTable,
          MeetingBookmarksTableData,
          $$MeetingBookmarksTableTableFilterComposer,
          $$MeetingBookmarksTableTableOrderingComposer,
          $$MeetingBookmarksTableTableAnnotationComposer,
          $$MeetingBookmarksTableTableCreateCompanionBuilder,
          $$MeetingBookmarksTableTableUpdateCompanionBuilder,
          (
            MeetingBookmarksTableData,
            BaseReferences<
              _$AppDatabase,
              $MeetingBookmarksTableTable,
              MeetingBookmarksTableData
            >,
          ),
          MeetingBookmarksTableData,
          PrefetchHooks Function()
        > {
  $$MeetingBookmarksTableTableTableManager(
    _$AppDatabase db,
    $MeetingBookmarksTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeetingBookmarksTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MeetingBookmarksTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MeetingBookmarksTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> meetingId = const Value.absent(),
                Value<int> offsetSec = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MeetingBookmarksTableCompanion(
                id: id,
                meetingId: meetingId,
                offsetSec: offsetSec,
                tag: tag,
                note: note,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String meetingId,
                Value<int> offsetSec = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<String> note = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MeetingBookmarksTableCompanion.insert(
                id: id,
                meetingId: meetingId,
                offsetSec: offsetSec,
                tag: tag,
                note: note,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $MeetingBookmarksTableTable,
                    MeetingBookmarksTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MeetingBookmarksTableTable,
                    MeetingBookmarksTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeetingBookmarksTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MeetingBookmarksTableTable,
      MeetingBookmarksTableData,
      $$MeetingBookmarksTableTableFilterComposer,
      $$MeetingBookmarksTableTableOrderingComposer,
      $$MeetingBookmarksTableTableAnnotationComposer,
      $$MeetingBookmarksTableTableCreateCompanionBuilder,
      $$MeetingBookmarksTableTableUpdateCompanionBuilder,
      (
        MeetingBookmarksTableData,
        BaseReferences<
          _$AppDatabase,
          $MeetingBookmarksTableTable,
          MeetingBookmarksTableData
        >,
      ),
      MeetingBookmarksTableData,
      PrefetchHooks Function()
    >;
typedef $$DecisionsTableTableCreateCompanionBuilder =
    DecisionsTableCompanion Function({
      required String id,
      required String meetingId,
      required String content,
      Value<String> timestampHint,
      Value<bool> isPrivate,
      Value<int> sortOrder,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$DecisionsTableTableUpdateCompanionBuilder =
    DecisionsTableCompanion Function({
      Value<String> id,
      Value<String> meetingId,
      Value<String> content,
      Value<String> timestampHint,
      Value<bool> isPrivate,
      Value<int> sortOrder,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$DecisionsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DecisionsTableTable> {
  $$DecisionsTableTableFilterComposer({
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

  ColumnFilters<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timestampHint => $composableBuilder(
    column: $table.timestampHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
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
}

class $$DecisionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DecisionsTableTable> {
  $$DecisionsTableTableOrderingComposer({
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

  ColumnOrderings<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timestampHint => $composableBuilder(
    column: $table.timestampHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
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
}

class $$DecisionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecisionsTableTable> {
  $$DecisionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get meetingId =>
      $composableBuilder(column: $table.meetingId, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get timestampHint => $composableBuilder(
    column: $table.timestampHint,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DecisionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecisionsTableTable,
          DecisionsTableData,
          $$DecisionsTableTableFilterComposer,
          $$DecisionsTableTableOrderingComposer,
          $$DecisionsTableTableAnnotationComposer,
          $$DecisionsTableTableCreateCompanionBuilder,
          $$DecisionsTableTableUpdateCompanionBuilder,
          (
            DecisionsTableData,
            BaseReferences<
              _$AppDatabase,
              $DecisionsTableTable,
              DecisionsTableData
            >,
          ),
          DecisionsTableData,
          PrefetchHooks Function()
        > {
  $$DecisionsTableTableTableManager(
    _$AppDatabase db,
    $DecisionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecisionsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecisionsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecisionsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> meetingId = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> timestampHint = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DecisionsTableCompanion(
                id: id,
                meetingId: meetingId,
                content: content,
                timestampHint: timestampHint,
                isPrivate: isPrivate,
                sortOrder: sortOrder,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String meetingId,
                required String content,
                Value<String> timestampHint = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DecisionsTableCompanion.insert(
                id: id,
                meetingId: meetingId,
                content: content,
                timestampHint: timestampHint,
                isPrivate: isPrivate,
                sortOrder: sortOrder,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecisionsTableTable, DecisionsTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DecisionsTableTable,
                    DecisionsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DecisionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecisionsTableTable,
      DecisionsTableData,
      $$DecisionsTableTableFilterComposer,
      $$DecisionsTableTableOrderingComposer,
      $$DecisionsTableTableAnnotationComposer,
      $$DecisionsTableTableCreateCompanionBuilder,
      $$DecisionsTableTableUpdateCompanionBuilder,
      (
        DecisionsTableData,
        BaseReferences<_$AppDatabase, $DecisionsTableTable, DecisionsTableData>,
      ),
      DecisionsTableData,
      PrefetchHooks Function()
    >;
typedef $$ActionItemsTableTableCreateCompanionBuilder =
    ActionItemsTableCompanion Function({
      required String id,
      required String meetingId,
      Value<String?> carriedFromActionId,
      Value<String?> picPersonId,
      Value<String> picFallbackName,
      Value<String> department,
      required String title,
      Value<String> detail,
      Value<DateTime?> dueDate,
      Value<String> priority,
      Value<String> status,
      Value<bool> isMyTask,
      Value<bool> isPrivate,
      Value<DateTime?> completedAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ActionItemsTableTableUpdateCompanionBuilder =
    ActionItemsTableCompanion Function({
      Value<String> id,
      Value<String> meetingId,
      Value<String?> carriedFromActionId,
      Value<String?> picPersonId,
      Value<String> picFallbackName,
      Value<String> department,
      Value<String> title,
      Value<String> detail,
      Value<DateTime?> dueDate,
      Value<String> priority,
      Value<String> status,
      Value<bool> isMyTask,
      Value<bool> isPrivate,
      Value<DateTime?> completedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ActionItemsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ActionItemsTableTable> {
  $$ActionItemsTableTableFilterComposer({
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

  ColumnFilters<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get carriedFromActionId => $composableBuilder(
    column: $table.carriedFromActionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get picPersonId => $composableBuilder(
    column: $table.picPersonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get picFallbackName => $composableBuilder(
    column: $table.picFallbackName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMyTask => $composableBuilder(
    column: $table.isMyTask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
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

class $$ActionItemsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ActionItemsTableTable> {
  $$ActionItemsTableTableOrderingComposer({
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

  ColumnOrderings<String> get meetingId => $composableBuilder(
    column: $table.meetingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get carriedFromActionId => $composableBuilder(
    column: $table.carriedFromActionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get picPersonId => $composableBuilder(
    column: $table.picPersonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get picFallbackName => $composableBuilder(
    column: $table.picFallbackName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMyTask => $composableBuilder(
    column: $table.isMyTask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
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

class $$ActionItemsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActionItemsTableTable> {
  $$ActionItemsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get meetingId =>
      $composableBuilder(column: $table.meetingId, builder: (column) => column);

  GeneratedColumn<String> get carriedFromActionId => $composableBuilder(
    column: $table.carriedFromActionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get picPersonId => $composableBuilder(
    column: $table.picPersonId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get picFallbackName => $composableBuilder(
    column: $table.picFallbackName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isMyTask =>
      $composableBuilder(column: $table.isMyTask, builder: (column) => column);

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ActionItemsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActionItemsTableTable,
          ActionItemsTableData,
          $$ActionItemsTableTableFilterComposer,
          $$ActionItemsTableTableOrderingComposer,
          $$ActionItemsTableTableAnnotationComposer,
          $$ActionItemsTableTableCreateCompanionBuilder,
          $$ActionItemsTableTableUpdateCompanionBuilder,
          (
            ActionItemsTableData,
            BaseReferences<
              _$AppDatabase,
              $ActionItemsTableTable,
              ActionItemsTableData
            >,
          ),
          ActionItemsTableData,
          PrefetchHooks Function()
        > {
  $$ActionItemsTableTableTableManager(
    _$AppDatabase db,
    $ActionItemsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActionItemsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActionItemsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionItemsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> meetingId = const Value.absent(),
                Value<String?> carriedFromActionId = const Value.absent(),
                Value<String?> picPersonId = const Value.absent(),
                Value<String> picFallbackName = const Value.absent(),
                Value<String> department = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> detail = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isMyTask = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionItemsTableCompanion(
                id: id,
                meetingId: meetingId,
                carriedFromActionId: carriedFromActionId,
                picPersonId: picPersonId,
                picFallbackName: picFallbackName,
                department: department,
                title: title,
                detail: detail,
                dueDate: dueDate,
                priority: priority,
                status: status,
                isMyTask: isMyTask,
                isPrivate: isPrivate,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String meetingId,
                Value<String?> carriedFromActionId = const Value.absent(),
                Value<String?> picPersonId = const Value.absent(),
                Value<String> picFallbackName = const Value.absent(),
                Value<String> department = const Value.absent(),
                required String title,
                Value<String> detail = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isMyTask = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ActionItemsTableCompanion.insert(
                id: id,
                meetingId: meetingId,
                carriedFromActionId: carriedFromActionId,
                picPersonId: picPersonId,
                picFallbackName: picFallbackName,
                department: department,
                title: title,
                detail: detail,
                dueDate: dueDate,
                priority: priority,
                status: status,
                isMyTask: isMyTask,
                isPrivate: isPrivate,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionItemsTableTable, ActionItemsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ActionItemsTableTable,
                    ActionItemsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActionItemsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActionItemsTableTable,
      ActionItemsTableData,
      $$ActionItemsTableTableFilterComposer,
      $$ActionItemsTableTableOrderingComposer,
      $$ActionItemsTableTableAnnotationComposer,
      $$ActionItemsTableTableCreateCompanionBuilder,
      $$ActionItemsTableTableUpdateCompanionBuilder,
      (
        ActionItemsTableData,
        BaseReferences<
          _$AppDatabase,
          $ActionItemsTableTable,
          ActionItemsTableData
        >,
      ),
      ActionItemsTableData,
      PrefetchHooks Function()
    >;
typedef $$FollowUpLogsTableTableCreateCompanionBuilder =
    FollowUpLogsTableCompanion Function({
      required String id,
      required String actionItemId,
      required DateTime sentAt,
      Value<String> channel,
      Value<String> tone,
      Value<String> messageSnapshot,
      Value<int> rowid,
    });
typedef $$FollowUpLogsTableTableUpdateCompanionBuilder =
    FollowUpLogsTableCompanion Function({
      Value<String> id,
      Value<String> actionItemId,
      Value<DateTime> sentAt,
      Value<String> channel,
      Value<String> tone,
      Value<String> messageSnapshot,
      Value<int> rowid,
    });

class $$FollowUpLogsTableTableFilterComposer
    extends Composer<_$AppDatabase, $FollowUpLogsTableTable> {
  $$FollowUpLogsTableTableFilterComposer({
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

  ColumnFilters<String> get actionItemId => $composableBuilder(
    column: $table.actionItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tone => $composableBuilder(
    column: $table.tone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageSnapshot => $composableBuilder(
    column: $table.messageSnapshot,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FollowUpLogsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FollowUpLogsTableTable> {
  $$FollowUpLogsTableTableOrderingComposer({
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

  ColumnOrderings<String> get actionItemId => $composableBuilder(
    column: $table.actionItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get channel => $composableBuilder(
    column: $table.channel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tone => $composableBuilder(
    column: $table.tone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageSnapshot => $composableBuilder(
    column: $table.messageSnapshot,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FollowUpLogsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FollowUpLogsTableTable> {
  $$FollowUpLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actionItemId => $composableBuilder(
    column: $table.actionItemId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get sentAt =>
      $composableBuilder(column: $table.sentAt, builder: (column) => column);

  GeneratedColumn<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<String> get tone =>
      $composableBuilder(column: $table.tone, builder: (column) => column);

  GeneratedColumn<String> get messageSnapshot => $composableBuilder(
    column: $table.messageSnapshot,
    builder: (column) => column,
  );
}

class $$FollowUpLogsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FollowUpLogsTableTable,
          FollowUpLogsTableData,
          $$FollowUpLogsTableTableFilterComposer,
          $$FollowUpLogsTableTableOrderingComposer,
          $$FollowUpLogsTableTableAnnotationComposer,
          $$FollowUpLogsTableTableCreateCompanionBuilder,
          $$FollowUpLogsTableTableUpdateCompanionBuilder,
          (
            FollowUpLogsTableData,
            BaseReferences<
              _$AppDatabase,
              $FollowUpLogsTableTable,
              FollowUpLogsTableData
            >,
          ),
          FollowUpLogsTableData,
          PrefetchHooks Function()
        > {
  $$FollowUpLogsTableTableTableManager(
    _$AppDatabase db,
    $FollowUpLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FollowUpLogsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FollowUpLogsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FollowUpLogsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> actionItemId = const Value.absent(),
                Value<DateTime> sentAt = const Value.absent(),
                Value<String> channel = const Value.absent(),
                Value<String> tone = const Value.absent(),
                Value<String> messageSnapshot = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FollowUpLogsTableCompanion(
                id: id,
                actionItemId: actionItemId,
                sentAt: sentAt,
                channel: channel,
                tone: tone,
                messageSnapshot: messageSnapshot,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String actionItemId,
                required DateTime sentAt,
                Value<String> channel = const Value.absent(),
                Value<String> tone = const Value.absent(),
                Value<String> messageSnapshot = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FollowUpLogsTableCompanion.insert(
                id: id,
                actionItemId: actionItemId,
                sentAt: sentAt,
                channel: channel,
                tone: tone,
                messageSnapshot: messageSnapshot,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FollowUpLogsTableTable, FollowUpLogsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $FollowUpLogsTableTable,
                    FollowUpLogsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FollowUpLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FollowUpLogsTableTable,
      FollowUpLogsTableData,
      $$FollowUpLogsTableTableFilterComposer,
      $$FollowUpLogsTableTableOrderingComposer,
      $$FollowUpLogsTableTableAnnotationComposer,
      $$FollowUpLogsTableTableCreateCompanionBuilder,
      $$FollowUpLogsTableTableUpdateCompanionBuilder,
      (
        FollowUpLogsTableData,
        BaseReferences<
          _$AppDatabase,
          $FollowUpLogsTableTable,
          FollowUpLogsTableData
        >,
      ),
      FollowUpLogsTableData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MeetingSeriesTableTableTableManager get meetingSeriesTable =>
      $$MeetingSeriesTableTableTableManager(_db, _db.meetingSeriesTable);
  $$PeopleTableTableTableManager get peopleTable =>
      $$PeopleTableTableTableManager(_db, _db.peopleTable);
  $$MeetingsTableTableTableManager get meetingsTable =>
      $$MeetingsTableTableTableManager(_db, _db.meetingsTable);
  $$MeetingParticipantsTableTableTableManager get meetingParticipantsTable =>
      $$MeetingParticipantsTableTableTableManager(
        _db,
        _db.meetingParticipantsTable,
      );
  $$MeetingMediaTableTableTableManager get meetingMediaTable =>
      $$MeetingMediaTableTableTableManager(_db, _db.meetingMediaTable);
  $$MeetingBookmarksTableTableTableManager get meetingBookmarksTable =>
      $$MeetingBookmarksTableTableTableManager(_db, _db.meetingBookmarksTable);
  $$DecisionsTableTableTableManager get decisionsTable =>
      $$DecisionsTableTableTableManager(_db, _db.decisionsTable);
  $$ActionItemsTableTableTableManager get actionItemsTable =>
      $$ActionItemsTableTableTableManager(_db, _db.actionItemsTable);
  $$FollowUpLogsTableTableTableManager get followUpLogsTable =>
      $$FollowUpLogsTableTableTableManager(_db, _db.followUpLogsTable);
}
