import 'package:drift/drift.dart';

class MeetingSeriesTable extends Table {
  @override
  String get tableName => 'meeting_series';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text().withDefault(const Constant('CROSS_DEPT'))();
  TextColumn get defaultTemplate => text().withDefault(const Constant('CROSS_DEPT'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PeopleTable extends Table {
  @override
  String get tableName => 'people';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get aliases => text().withDefault(const Constant(''))();
  TextColumn get role => text().withDefault(const Constant('MANAGER'))();
  TextColumn get department => text().withDefault(const Constant(''))();
  TextColumn get phoneWa => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get voiceSamplePath => text().withDefault(const Constant(''))();
  IntColumn get voiceSampleDurationSec => integer().withDefault(const Constant(0))();
  BoolColumn get isSelf => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MeetingsTable extends Table {
  @override
  String get tableName => 'meetings';

  TextColumn get id => text()();
  TextColumn get momCode => text().withDefault(const Constant(''))();
  TextColumn get seriesId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get heldAt => dateTime()();
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get captureMode => text().withDefault(const Constant('LIVE'))();
  TextColumn get templateType => text().withDefault(const Constant('CROSS_DEPT'))();
  TextColumn get executiveSummary => text().withDefault(const Constant(''))();
  TextColumn get detailedRevisionsJson => text().withDefault(const Constant('[]'))();
  TextColumn get risksJson => text().withDefault(const Constant('[]'))();
  TextColumn get parkingLotJson => text().withDefault(const Constant('[]'))();
  TextColumn get internalNotes => text().withDefault(const Constant(''))();
  TextColumn get transcriptText => text().withDefault(const Constant(''))();
  IntColumn get detectedSpeakerCount => integer().withDefault(const Constant(0))();
  TextColumn get speakerAnalysisJson => text().withDefault(const Constant(''))();
  TextColumn get lastPdfPath => text().withDefault(const Constant(''))();
  DateTimeColumn get lastPdfGeneratedAt => dateTime().nullable()();
  IntColumn get lastPdfLetterheadVersion => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('DRAFT'))();
  BoolColumn get isConfidential => boolean().withDefault(const Constant(false))();
  DateTimeColumn get audioDeletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MeetingParticipantsTable extends Table {
  @override
  String get tableName => 'meeting_participants';

  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  TextColumn get personId => text()();
  TextColumn get attendanceStatus => text().withDefault(const Constant('PRESENT'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MeetingMediaTable extends Table {
  @override
  String get tableName => 'meeting_media';

  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  TextColumn get mediaType => text()(); // AUDIO | IMAGE
  TextColumn get localPath => text()();
  TextColumn get caption => text().withDefault(const Constant(''))();
  IntColumn get durationSec => integer().withDefault(const Constant(0))();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  TextColumn get mimeType => text().withDefault(const Constant('audio/m4a'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MeetingBookmarksTable extends Table {
  @override
  String get tableName => 'meeting_bookmarks';

  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  IntColumn get offsetSec => integer().withDefault(const Constant(0))();
  TextColumn get tag => text().withDefault(const Constant('IMPORTANT'))(); // DECISION | ACTION | IMPORTANT
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DecisionsTable extends Table {
  @override
  String get tableName => 'decisions';

  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  TextColumn get content => text()();
  TextColumn get timestampHint => text().withDefault(const Constant(''))();
  BoolColumn get isPrivate => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ActionItemsTable extends Table {
  @override
  String get tableName => 'action_items';

  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  TextColumn get carriedFromActionId => text().nullable()();
  TextColumn get picPersonId => text().nullable()();
  TextColumn get picFallbackName => text().withDefault(const Constant(''))();
  TextColumn get department => text().withDefault(const Constant(''))();
  TextColumn get title => text()();
  TextColumn get detail => text().withDefault(const Constant(''))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get priority => text().withDefault(const Constant('MEDIUM'))(); // HIGH | MEDIUM | LOW
  TextColumn get status => text().withDefault(const Constant('OPEN'))(); // OPEN | IN_PROGRESS | WAITING | DONE | CANCELLED
  BoolColumn get isMyTask => boolean().withDefault(const Constant(false))();
  BoolColumn get isPrivate => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class FollowUpLogsTable extends Table {
  @override
  String get tableName => 'follow_up_logs';

  TextColumn get id => text()();
  TextColumn get actionItemId => text()();
  DateTimeColumn get sentAt => dateTime()();
  TextColumn get channel => text().withDefault(const Constant('WHATSAPP'))(); // WHATSAPP | EMAIL | VERBAL
  TextColumn get tone => text().withDefault(const Constant('PEER'))(); // PEER | FIRM | BOD_UPDATE
  TextColumn get messageSnapshot => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
