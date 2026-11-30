import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:notula_ai/core/database/tables.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

class ActionItemWithContext {
  const ActionItemWithContext({
    required this.action,
    this.meeting,
    this.pic,
    this.followUpCount = 0,
    this.lastFollowUpAt,
  });

  final ActionItemsTableData action;
  final MeetingsTableData? meeting;
  final PeopleTableData? pic;
  final int followUpCount;
  final DateTime? lastFollowUpAt;

  String get displayPicName {
    if (pic != null && pic!.name.trim().isNotEmpty) return pic!.name;
    if (action.picFallbackName.trim().isNotEmpty) return action.picFallbackName;
    if (action.isMyTask) return 'Saya';
    return 'Belum ditugaskan';
  }

  String get displayDepartment {
    if (action.department.trim().isNotEmpty) return action.department;
    if (pic != null && pic!.department.trim().isNotEmpty) return pic!.department;
    return '';
  }

  bool get isCompleted =>
      action.status == 'DONE' || action.status == 'CANCELLED';

  bool isOverdueAt(DateTime now) {
    if (isCompleted || action.dueDate == null) return false;
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      action.dueDate!.year,
      action.dueDate!.month,
      action.dueDate!.day,
    );
    return due.isBefore(today);
  }

  bool isDueTodayAt(DateTime now) {
    if (isCompleted || action.dueDate == null) return false;
    return action.dueDate!.year == now.year &&
        action.dueDate!.month == now.month &&
        action.dueDate!.day == now.day;
  }
}

class MeetingWithSummary {
  const MeetingWithSummary({
    required this.meeting,
    this.series,
    this.decisionCount = 0,
    this.totalActionCount = 0,
    this.openActionCount = 0,
    this.overdueActionCount = 0,
    this.audioCount = 0,
    this.imageCount = 0,
  });

  final MeetingsTableData meeting;
  final MeetingSeriesTableData? series;
  final int decisionCount;
  final int totalActionCount;
  final int openActionCount;
  final int overdueActionCount;
  final int audioCount;
  final int imageCount;
}

class MeetingDetailBundle {
  const MeetingDetailBundle({
    required this.meeting,
    this.series,
    required this.participants,
    required this.media,
    required this.bookmarks,
    required this.decisions,
    required this.actions,
  });

  final MeetingsTableData meeting;
  final MeetingSeriesTableData? series;
  final List<PeopleTableData> participants;
  final List<MeetingMediaTableData> media;
  final List<MeetingBookmarksTableData> bookmarks;
  final List<DecisionsTableData> decisions;
  final List<ActionItemWithContext> actions;
}

class DashboardSummary {
  const DashboardSummary({
    required this.overdueCount,
    required this.dueTodayCount,
    required this.myOpenCount,
    required this.waitingOnOthersCount,
    required this.completedCount,
    required this.totalMeetingsCount,
  });

  final int overdueCount;
  final int dueTodayCount;
  final int myOpenCount;
  final int waitingOnOthersCount;
  final int completedCount;
  final int totalMeetingsCount;
}

@DriftDatabase(
  tables: [
    MeetingSeriesTable,
    PeopleTable,
    MeetingsTable,
    MeetingParticipantsTable,
    MeetingMediaTable,
    MeetingBookmarksTable,
    DecisionsTable,
    ActionItemsTable,
    FollowUpLogsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openDefaultConnection());

  static QueryExecutor _openDefaultConnection() {
    return driftDatabase(name: 'notula_ai_db');
  }

  static const _uuid = Uuid();

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(peopleTable, peopleTable.voiceSamplePath);
            await m.addColumn(peopleTable, peopleTable.voiceSampleDurationSec);
            await m.addColumn(meetingsTable, meetingsTable.detectedSpeakerCount);
            await m.addColumn(meetingsTable, meetingsTable.speakerAnalysisJson);
          }
          if (from < 3) {
            await m.addColumn(meetingsTable, meetingsTable.lastPdfPath);
            await m.addColumn(meetingsTable, meetingsTable.lastPdfGeneratedAt);
            await m.addColumn(
              meetingsTable,
              meetingsTable.lastPdfLetterheadVersion,
            );
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static List<String> decodeStringList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  static String encodeStringList(List<String> items) {
    final cleaned =
        items.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return jsonEncode(cleaned);
  }

  Future<void> seedInitialDefaultsIfEmpty() async {
    final existingSeries = await select(meetingSeriesTable).get();
    if (existingSeries.isNotEmpty) return;

    final now = DateTime.now();
    await batch((b) {
      b.insertAll(meetingSeriesTable, [
        MeetingSeriesTableCompanion.insert(
          id: 'series_bod',
          name: 'Rapat BOD (Direksi)',
          category: const Value('BOD'),
          defaultTemplate: const Value('BOD'),
          description: const Value(
            'Rapat strategis, evaluasi kinerja, dan arahan langsung dari Board of Directors.',
          ),
          createdAt: now,
          updatedAt: now,
        ),
        MeetingSeriesTableCompanion.insert(
          id: 'series_cross_dept',
          name: 'Koordinasi Antar-Manager',
          category: const Value('CROSS_DEPT'),
          defaultTemplate: const Value('CROSS_DEPT'),
          description: const Value(
            'Sinkronisasi operasional, proyek lintas departemen, dan eskalasi hambatan.',
          ),
          createdAt: now,
          updatedAt: now,
        ),
        MeetingSeriesTableCompanion.insert(
          id: 'series_internal',
          name: 'Sync Tim Internal',
          category: const Value('INTERNAL'),
          defaultTemplate: const Value('CROSS_DEPT'),
          description: const Value(
            'Koordinasi mingguan departemen dan pemantauan target tim internal.',
          ),
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });
  }

  Future<String> generateNextMomCode(DateTime date) async {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final prefix = 'MOM/$year/$month/';
    final existing = await (select(meetingsTable)
          ..where((m) => m.momCode.like('$prefix%')))
        .get();
    var maxSeq = 0;
    for (final m in existing) {
      final tail = m.momCode.substring(prefix.length);
      final parsed = int.tryParse(tail) ?? 0;
      if (parsed > maxSeq) maxSeq = parsed;
    }
    final nextSeq = (maxSeq + 1).toString().padLeft(3, '0');
    return '$prefix$nextSeq';
  }

  // ===================== SERIES =====================

  Stream<List<MeetingSeriesTableData>> watchAllSeries() {
    return (select(meetingSeriesTable)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<String> upsertSeries({
    String? id,
    required String name,
    required String category,
    required String defaultTemplate,
    String description = '',
  }) async {
    final now = DateTime.now();
    final targetId = id ?? _uuid.v4();
    await into(meetingSeriesTable).insertOnConflictUpdate(
      MeetingSeriesTableCompanion(
        id: Value(targetId),
        name: Value(name.trim()),
        category: Value(category),
        defaultTemplate: Value(defaultTemplate),
        description: Value(description.trim()),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return targetId;
  }

  Future<void> deleteSeries(String seriesId) async {
    await transaction(() async {
      await (update(meetingsTable)..where((m) => m.seriesId.equals(seriesId)))
          .write(const MeetingsTableCompanion(seriesId: Value(null)));
      await (delete(meetingSeriesTable)..where((s) => s.id.equals(seriesId)))
          .go();
    });
  }

  // ===================== PEOPLE / DIRECTORY =====================

  Stream<List<PeopleTableData>> watchAllPeople({bool activeOnly = true}) {
    final query = select(peopleTable)
      ..orderBy([
        (p) => OrderingTerm.desc(p.isSelf),
        (p) => OrderingTerm.asc(p.name),
      ]);
    if (activeOnly) {
      query.where((p) => p.isActive.equals(true));
    }
    return query.watch();
  }

  Future<List<PeopleTableData>> getAllActivePeople() {
    return (select(peopleTable)
          ..where((p) => p.isActive.equals(true))
          ..orderBy([
            (p) => OrderingTerm.desc(p.isSelf),
            (p) => OrderingTerm.asc(p.name),
          ]))
        .get();
  }

  Future<String> upsertPerson({
    String? id,
    required String name,
    String aliases = '',
    String role = 'MANAGER',
    String department = '',
    String phoneWa = '',
    String email = '',
    String? voiceSamplePath,
    int? voiceSampleDurationSec,
    bool isSelf = false,
  }) async {
    final now = DateTime.now();
    final targetId = id ?? _uuid.v4();
    await transaction(() async {
      if (isSelf) {
        await (update(peopleTable)..where((p) => p.isSelf.equals(true)))
            .write(const PeopleTableCompanion(isSelf: Value(false)));
      }
      final existing = await (select(peopleTable)
            ..where((p) => p.id.equals(targetId)))
          .getSingleOrNull();
      await into(peopleTable).insertOnConflictUpdate(
        PeopleTableCompanion(
          id: Value(targetId),
          name: Value(name.trim()),
          aliases: Value(aliases.trim()),
          role: Value(role),
          department: Value(department.trim()),
          phoneWa: Value(phoneWa.trim()),
          email: Value(email.trim()),
          voiceSamplePath: Value(
            voiceSamplePath ?? existing?.voiceSamplePath ?? '',
          ),
          voiceSampleDurationSec: Value(
            voiceSampleDurationSec ?? existing?.voiceSampleDurationSec ?? 0,
          ),
          isSelf: Value(isSelf),
          isActive: const Value(true),
          createdAt: Value(existing?.createdAt ?? now),
          updatedAt: Value(now),
        ),
      );
    });
    return targetId;
  }

  Future<void> softDeletePerson(String personId) async {
    await (update(peopleTable)..where((p) => p.id.equals(personId))).write(
      PeopleTableCompanion(
        isActive: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  PeopleTableData? matchPersonByName(
    String rawName,
    List<PeopleTableData> people,
  ) {
    final needle = rawName.trim().toLowerCase();
    if (needle.isEmpty) return null;
    final cleanNeedle = needle
        .replaceAll(RegExp(r'^(pak|bu|ibu|bapak|mas|mbak|mr\.?|mrs\.?|ms\.?)\s+'), '')
        .trim();

    for (final p in people) {
      final pName = p.name.trim().toLowerCase();
      if (pName == needle || pName == cleanNeedle) return p;
      final aliasList = p.aliases
          .split(RegExp(r'[,;\n]'))
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty);
      for (final a in aliasList) {
        if (a == needle || a == cleanNeedle) return p;
      }
    }

    for (final p in people) {
      final pName = p.name.trim().toLowerCase();
      if (cleanNeedle.length >= 3 &&
          (pName.contains(cleanNeedle) || cleanNeedle.contains(pName))) {
        return p;
      }
      final aliasList = p.aliases
          .split(RegExp(r'[,;\n]'))
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.length >= 3);
      for (final a in aliasList) {
        if (cleanNeedle.contains(a) || a.contains(cleanNeedle)) return p;
      }
    }
    return null;
  }

  // ===================== MEETINGS =====================

  Future<String> createMeeting({
    required String title,
    String? seriesId,
    DateTime? heldAt,
    String location = '',
    String captureMode = 'LIVE',
    String templateType = 'CROSS_DEPT',
    String status = 'DRAFT',
    bool isConfidential = false,
  }) async {
    final now = DateTime.now();
    final date = heldAt ?? now;
    final id = _uuid.v4();
    final code = await generateNextMomCode(date);
    await into(meetingsTable).insert(
      MeetingsTableCompanion.insert(
        id: id,
        momCode: Value(code),
        seriesId: Value(seriesId),
        title: title.trim().isEmpty ? 'Rapat Tanpa Judul' : title.trim(),
        heldAt: date,
        location: Value(location.trim()),
        captureMode: Value(captureMode),
        templateType: Value(templateType),
        status: Value(status),
        isConfidential: Value(isConfidential),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  Future<void> updateMeetingHeader({
    required String meetingId,
    String? title,
    String? seriesId,
    bool clearSeries = false,
    DateTime? heldAt,
    String? location,
    String? templateType,
    String? executiveSummary,
    List<String>? risks,
    List<String>? parkingLot,
    String? internalNotes,
    String? transcriptText,
    int? detectedSpeakerCount,
    String? speakerAnalysisJson,
    String? lastPdfPath,
    DateTime? lastPdfGeneratedAt,
    int? lastPdfLetterheadVersion,
    String? status,
    bool? isConfidential,
    DateTime? audioDeletedAt,
  }) async {
    await (update(meetingsTable)..where((m) => m.id.equals(meetingId))).write(
      MeetingsTableCompanion(
        title: title != null ? Value(title.trim()) : const Value.absent(),
        seriesId: clearSeries
            ? const Value(null)
            : (seriesId != null ? Value(seriesId) : const Value.absent()),
        heldAt: heldAt != null ? Value(heldAt) : const Value.absent(),
        location:
            location != null ? Value(location.trim()) : const Value.absent(),
        templateType:
            templateType != null ? Value(templateType) : const Value.absent(),
        executiveSummary: executiveSummary != null
            ? Value(executiveSummary.trim())
            : const Value.absent(),
        risksJson: risks != null
            ? Value(encodeStringList(risks))
            : const Value.absent(),
        parkingLotJson: parkingLot != null
            ? Value(encodeStringList(parkingLot))
            : const Value.absent(),
        internalNotes: internalNotes != null
            ? Value(internalNotes.trim())
            : const Value.absent(),
        transcriptText: transcriptText != null
            ? Value(transcriptText)
            : const Value.absent(),
        detectedSpeakerCount: detectedSpeakerCount != null
            ? Value(detectedSpeakerCount)
            : const Value.absent(),
        speakerAnalysisJson: speakerAnalysisJson != null
            ? Value(speakerAnalysisJson)
            : const Value.absent(),
        lastPdfPath: lastPdfPath != null
            ? Value(lastPdfPath)
            : const Value.absent(),
        lastPdfGeneratedAt: lastPdfGeneratedAt != null
            ? Value(lastPdfGeneratedAt)
            : const Value.absent(),
        lastPdfLetterheadVersion: lastPdfLetterheadVersion != null
            ? Value(lastPdfLetterheadVersion)
            : const Value.absent(),
        status: status != null ? Value(status) : const Value.absent(),
        isConfidential: isConfidential != null
            ? Value(isConfidential)
            : const Value.absent(),
        audioDeletedAt: audioDeletedAt != null
            ? Value(audioDeletedAt)
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteMeeting(String meetingId) async {
    final mediaRows = await (select(meetingMediaTable)
          ..where((m) => m.meetingId.equals(meetingId)))
        .get();
    for (final media in mediaRows) {
      try {
        final f = File(media.localPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }

    await transaction(() async {
      final actions = await (select(actionItemsTable)
            ..where((a) => a.meetingId.equals(meetingId)))
          .get();
      for (final a in actions) {
        await (delete(followUpLogsTable)
              ..where((l) => l.actionItemId.equals(a.id)))
            .go();
      }
      await (delete(actionItemsTable)
            ..where((a) => a.meetingId.equals(meetingId)))
          .go();
      await (delete(decisionsTable)
            ..where((d) => d.meetingId.equals(meetingId)))
          .go();
      await (delete(meetingBookmarksTable)
            ..where((b) => b.meetingId.equals(meetingId)))
          .go();
      await (delete(meetingMediaTable)
            ..where((m) => m.meetingId.equals(meetingId)))
          .go();
      await (delete(meetingParticipantsTable)
            ..where((p) => p.meetingId.equals(meetingId)))
          .go();
      await (delete(meetingsTable)..where((m) => m.id.equals(meetingId))).go();
    });
  }

  Future<void> setMeetingParticipants(
    String meetingId,
    List<String> personIds,
  ) async {
    await transaction(() async {
      await (delete(meetingParticipantsTable)
            ..where((p) => p.meetingId.equals(meetingId)))
          .go();
      for (final pid in personIds.toSet()) {
        await into(meetingParticipantsTable).insert(
          MeetingParticipantsTableCompanion.insert(
            id: _uuid.v4(),
            meetingId: meetingId,
            personId: pid,
          ),
        );
      }
    });
  }

  Future<String> addMeetingMedia({
    required String meetingId,
    required String mediaType,
    required String localPath,
    String caption = '',
    int durationSec = 0,
    int sizeBytes = 0,
    String mimeType = 'audio/m4a',
  }) async {
    final id = _uuid.v4();
    await into(meetingMediaTable).insert(
      MeetingMediaTableCompanion.insert(
        id: id,
        meetingId: meetingId,
        mediaType: mediaType,
        localPath: localPath,
        caption: Value(caption),
        durationSec: Value(durationSec),
        sizeBytes: Value(sizeBytes),
        mimeType: Value(mimeType),
        createdAt: DateTime.now(),
      ),
    );
    return id;
  }

  Future<void> deleteAudioFilesForMeeting(String meetingId) async {
    final audios = await (select(meetingMediaTable)
          ..where(
            (m) => m.meetingId.equals(meetingId) & m.mediaType.equals('AUDIO'),
          ))
        .get();
    for (final a in audios) {
      try {
        final file = File(a.localPath);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    await transaction(() async {
      await (delete(meetingMediaTable)
            ..where(
              (m) =>
                  m.meetingId.equals(meetingId) & m.mediaType.equals('AUDIO'),
            ))
          .go();
      await (update(meetingsTable)..where((m) => m.id.equals(meetingId))).write(
        MeetingsTableCompanion(
          audioDeletedAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<int> purgeExpiredAudioOlderThanDays(int days) async {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final oldAudios = await (select(meetingMediaTable)
          ..where(
            (m) =>
                m.mediaType.equals('AUDIO') &
                m.createdAt.isSmallerThanValue(cutoff),
          ))
        .get();
    final affectedMeetingIds = <String>{};
    for (final a in oldAudios) {
      affectedMeetingIds.add(a.meetingId);
      try {
        final file = File(a.localPath);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    if (oldAudios.isEmpty) return 0;
    await transaction(() async {
      await (delete(meetingMediaTable)
            ..where(
              (m) =>
                  m.mediaType.equals('AUDIO') &
                  m.createdAt.isSmallerThanValue(cutoff),
            ))
          .go();
      for (final mid in affectedMeetingIds) {
        await (update(meetingsTable)..where((m) => m.id.equals(mid))).write(
          MeetingsTableCompanion(audioDeletedAt: Value(DateTime.now())),
        );
      }
    });
    return oldAudios.length;
  }

  Future<String> addBookmark({
    required String meetingId,
    required int offsetSec,
    required String tag,
    String note = '',
  }) async {
    final id = _uuid.v4();
    await into(meetingBookmarksTable).insert(
      MeetingBookmarksTableCompanion.insert(
        id: id,
        meetingId: meetingId,
        offsetSec: Value(offsetSec),
        tag: Value(tag),
        note: Value(note.trim()),
        createdAt: DateTime.now(),
      ),
    );
    return id;
  }

  // ===================== DECISIONS =====================

  Future<String> upsertDecision({
    String? id,
    required String meetingId,
    required String content,
    String timestampHint = '',
    bool isPrivate = false,
    int sortOrder = 0,
  }) async {
    final targetId = id ?? _uuid.v4();
    await into(decisionsTable).insertOnConflictUpdate(
      DecisionsTableCompanion(
        id: Value(targetId),
        meetingId: Value(meetingId),
        content: Value(content.trim()),
        timestampHint: Value(timestampHint.trim()),
        isPrivate: Value(isPrivate),
        sortOrder: Value(sortOrder),
        createdAt: Value(DateTime.now()),
      ),
    );
    return targetId;
  }

  Future<void> deleteDecision(String id) async {
    await (delete(decisionsTable)..where((d) => d.id.equals(id))).go();
  }

  // ===================== ACTION ITEMS =====================

  Future<String> upsertActionItem({
    String? id,
    required String meetingId,
    String? carriedFromActionId,
    String? picPersonId,
    String picFallbackName = '',
    String department = '',
    required String title,
    String detail = '',
    DateTime? dueDate,
    String priority = 'MEDIUM',
    String status = 'OPEN',
    bool isMyTask = false,
    bool isPrivate = false,
  }) async {
    final now = DateTime.now();
    final targetId = id ?? _uuid.v4();
    final existing = await (select(actionItemsTable)
          ..where((a) => a.id.equals(targetId)))
        .getSingleOrNull();
    final completedAt = status == 'DONE'
        ? (existing?.completedAt ?? now)
        : null;

    await into(actionItemsTable).insertOnConflictUpdate(
      ActionItemsTableCompanion(
        id: Value(targetId),
        meetingId: Value(meetingId),
        carriedFromActionId: Value(
          carriedFromActionId ?? existing?.carriedFromActionId,
        ),
        picPersonId: Value(picPersonId),
        picFallbackName: Value(picFallbackName.trim()),
        department: Value(department.trim()),
        title: Value(title.trim()),
        detail: Value(detail.trim()),
        dueDate: Value(dueDate),
        priority: Value(priority),
        status: Value(status),
        isMyTask: Value(isMyTask),
        isPrivate: Value(isPrivate),
        completedAt: Value(completedAt),
        createdAt: Value(existing?.createdAt ?? now),
        updatedAt: Value(now),
      ),
    );
    return targetId;
  }

  Future<void> updateActionStatus(String actionId, String newStatus) async {
    final now = DateTime.now();
    await (update(actionItemsTable)..where((a) => a.id.equals(actionId))).write(
      ActionItemsTableCompanion(
        status: Value(newStatus),
        completedAt: Value(newStatus == 'DONE' ? now : null),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteActionItem(String actionId) async {
    await transaction(() async {
      await (delete(followUpLogsTable)
            ..where((l) => l.actionItemId.equals(actionId)))
          .go();
      await (delete(actionItemsTable)..where((a) => a.id.equals(actionId)))
          .go();
    });
  }

  Future<String> addFollowUpLog({
    required String actionItemId,
    String channel = 'WHATSAPP',
    String tone = 'PEER',
    String messageSnapshot = '',
  }) async {
    final id = _uuid.v4();
    await into(followUpLogsTable).insert(
      FollowUpLogsTableCompanion.insert(
        id: id,
        actionItemId: actionItemId,
        sentAt: DateTime.now(),
        channel: Value(channel),
        tone: Value(tone),
        messageSnapshot: Value(messageSnapshot),
      ),
    );
    return id;
  }

  Future<List<FollowUpLogsTableData>> getFollowUpLogs(String actionItemId) {
    return (select(followUpLogsTable)
          ..where((l) => l.actionItemId.equals(actionItemId))
          ..orderBy([(l) => OrderingTerm.desc(l.sentAt)]))
        .get();
  }

  /// Replaces AI-generated draft decisions & action items in a single transaction
  /// (keeps any existing carried-over items intact).
  Future<void> saveAiExtractionResult({
    required String meetingId,
    required String title,
    required String templateType,
    required String executiveSummary,
    required List<String> risks,
    required List<String> parkingLot,
    required String transcriptClean,
    int detectedSpeakerCount = 0,
    String speakerAnalysisJson = '',
    List<String> autoMatchedParticipantIds = const [],
    required List<({String content, String timestampHint})> decisions,
    required List<
        ({
          String title,
          String detail,
          String? picPersonId,
          String picFallbackName,
          String department,
          DateTime? dueDate,
          String priority,
          bool isMyTask,
        })> actionItems,
    bool replaceExistingDraftItems = true,
  }) async {
    final now = DateTime.now();
    await transaction(() async {
      await (update(meetingsTable)..where((m) => m.id.equals(meetingId))).write(
        MeetingsTableCompanion(
          title: Value(title.trim()),
          templateType: Value(templateType),
          executiveSummary: Value(executiveSummary.trim()),
          risksJson: Value(encodeStringList(risks)),
          parkingLotJson: Value(encodeStringList(parkingLot)),
          transcriptText: Value(transcriptClean),
          detectedSpeakerCount: Value(detectedSpeakerCount),
          speakerAnalysisJson: Value(speakerAnalysisJson),
          status: const Value('DRAFT'),
          updatedAt: Value(now),
        ),
      );

      if (autoMatchedParticipantIds.isNotEmpty) {
        final existingParts = await (select(meetingParticipantsTable)
              ..where((p) => p.meetingId.equals(meetingId)))
            .get();
        final existingSet = existingParts.map((e) => e.personId).toSet();
        for (final pid in autoMatchedParticipantIds.toSet()) {
          if (existingSet.contains(pid)) continue;
          await into(meetingParticipantsTable).insert(
            MeetingParticipantsTableCompanion.insert(
              id: _uuid.v4(),
              meetingId: meetingId,
              personId: pid,
            ),
          );
        }
      }

      if (replaceExistingDraftItems) {
        await (delete(decisionsTable)
              ..where((d) => d.meetingId.equals(meetingId)))
            .go();
        await (delete(actionItemsTable)
              ..where(
                (a) =>
                    a.meetingId.equals(meetingId) &
                    a.carriedFromActionId.isNull(),
              ))
            .go();
      }

      for (var i = 0; i < decisions.length; i++) {
        final d = decisions[i];
        if (d.content.trim().isEmpty) continue;
        await into(decisionsTable).insert(
          DecisionsTableCompanion.insert(
            id: _uuid.v4(),
            meetingId: meetingId,
            content: d.content.trim(),
            timestampHint: Value(d.timestampHint.trim()),
            sortOrder: Value(i),
            createdAt: now,
          ),
        );
      }

      for (final a in actionItems) {
        if (a.title.trim().isEmpty) continue;
        await into(actionItemsTable).insert(
          ActionItemsTableCompanion.insert(
            id: _uuid.v4(),
            meetingId: meetingId,
            picPersonId: Value(a.picPersonId),
            picFallbackName: Value(a.picFallbackName.trim()),
            department: Value(a.department.trim()),
            title: a.title.trim(),
            detail: Value(a.detail.trim()),
            dueDate: Value(a.dueDate),
            priority: Value(a.priority),
            status: const Value('OPEN'),
            isMyTask: Value(a.isMyTask),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }

  /// Updates a detected speaker's identity in `speakerAnalysisJson`, adds them
  /// to `meeting_participants` if linked to a directory contact, and propagates
  /// their name/ID to any Action Items in this meeting that still reference the
  /// old speaker label (e.g. "Pembicara 3").
  Future<void> relabelDetectedSpeaker({
    required String meetingId,
    required String oldSpeakerLabel,
    required String updatedSpeakerAnalysisJson,
    required String newDisplayName,
    String? personId,
    String department = '',
    bool isSelf = false,
  }) async {
    final now = DateTime.now();
    await transaction(() async {
      await (update(meetingsTable)..where((m) => m.id.equals(meetingId))).write(
        MeetingsTableCompanion(
          speakerAnalysisJson: Value(updatedSpeakerAnalysisJson),
          updatedAt: Value(now),
        ),
      );

      if (personId != null && personId.isNotEmpty) {
        final existing = await (select(meetingParticipantsTable)
              ..where(
                (p) =>
                    p.meetingId.equals(meetingId) &
                    p.personId.equals(personId),
              ))
            .getSingleOrNull();
        if (existing == null) {
          await into(meetingParticipantsTable).insert(
            MeetingParticipantsTableCompanion.insert(
              id: _uuid.v4(),
              meetingId: meetingId,
              personId: personId,
            ),
          );
        }
      }

      final meetingActions = await (select(actionItemsTable)
            ..where((a) => a.meetingId.equals(meetingId)))
          .get();
      final needle = oldSpeakerLabel.trim().toLowerCase();
      for (final a in meetingActions) {
        if (a.picFallbackName.trim().toLowerCase() == needle) {
          await (update(actionItemsTable)..where((t) => t.id.equals(a.id)))
              .write(
            ActionItemsTableCompanion(
              picPersonId: Value(personId),
              picFallbackName: Value(newDisplayName.trim()),
              department: department.trim().isNotEmpty
                  ? Value(department.trim())
                  : const Value.absent(),
              isMyTask: Value(isSelf),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  /// Auto Carry-Over: copies selected open/overdue action items from previous
  /// meetings in a series into [targetMeetingId], linking `carriedFromActionId`.
  Future<int> carryOverActionsToMeeting({
    required String targetMeetingId,
    required List<String> sourceActionIds,
  }) async {
    if (sourceActionIds.isEmpty) return 0;
    final now = DateTime.now();
    var count = 0;
    await transaction(() async {
      final existingCarried = await (select(actionItemsTable)
            ..where(
              (a) =>
                  a.meetingId.equals(targetMeetingId) &
                  a.carriedFromActionId.isNotNull(),
            ))
          .get();
      final alreadyLinked =
          existingCarried.map((e) => e.carriedFromActionId).toSet();

      for (final srcId in sourceActionIds) {
        if (alreadyLinked.contains(srcId)) continue;
        final src = await (select(actionItemsTable)
              ..where((a) => a.id.equals(srcId)))
            .getSingleOrNull();
        if (src == null) continue;
        await into(actionItemsTable).insert(
          ActionItemsTableCompanion.insert(
            id: _uuid.v4(),
            meetingId: targetMeetingId,
            carriedFromActionId: Value(src.id),
            picPersonId: Value(src.picPersonId),
            picFallbackName: Value(src.picFallbackName),
            department: Value(src.department),
            title: src.title,
            detail: Value(src.detail),
            dueDate: Value(src.dueDate),
            priority: Value(src.priority),
            status: Value(src.status),
            isMyTask: Value(src.isMyTask),
            isPrivate: Value(src.isPrivate),
            createdAt: now,
            updatedAt: now,
          ),
        );
        count++;
      }
    });
    return count;
  }

  // ===================== REACTIVE READ QUERIES =====================

  Stream<List<MeetingWithSummary>> watchMeetingsWithSummary() {
    // Watch meetings table and re-aggregate cleanly whenever core tables change.
    return customSelect(
      'SELECT 1',
      readsFrom: {
        meetingsTable,
        meetingSeriesTable,
        decisionsTable,
        actionItemsTable,
        meetingMediaTable,
      },
    ).watch().asyncMap((_) => getMeetingsWithSummary());
  }

  Future<List<MeetingWithSummary>> getMeetingsWithSummary() async {
    final meetings = await (select(meetingsTable)
          ..orderBy([(m) => OrderingTerm.desc(m.heldAt)]))
        .get();
    final seriesList = await select(meetingSeriesTable).get();
    final decisions = await select(decisionsTable).get();
    final actions = await select(actionItemsTable).get();
    final media = await select(meetingMediaTable).get();

    final seriesMap = {for (final s in seriesList) s.id: s};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return meetings.map((m) {
      final mDecisions = decisions.where((d) => d.meetingId == m.id).length;
      final mActions = actions.where((a) => a.meetingId == m.id).toList();
      final openCount = mActions
          .where((a) => a.status != 'DONE' && a.status != 'CANCELLED')
          .length;
      final overdueCount = mActions.where((a) {
        if (a.status == 'DONE' || a.status == 'CANCELLED' || a.dueDate == null) {
          return false;
        }
        final due = DateTime(a.dueDate!.year, a.dueDate!.month, a.dueDate!.day);
        return due.isBefore(today);
      }).length;
      final mMedia = media.where((mm) => mm.meetingId == m.id).toList();
      return MeetingWithSummary(
        meeting: m,
        series: m.seriesId != null ? seriesMap[m.seriesId!] : null,
        decisionCount: mDecisions,
        totalActionCount: mActions.length,
        openActionCount: openCount,
        overdueActionCount: overdueCount,
        audioCount: mMedia.where((mm) => mm.mediaType == 'AUDIO').length,
        imageCount: mMedia.where((mm) => mm.mediaType == 'IMAGE').length,
      );
    }).toList();
  }

  Stream<MeetingDetailBundle?> watchMeetingDetail(String meetingId) {
    return customSelect(
      'SELECT 1',
      readsFrom: {
        meetingsTable,
        meetingSeriesTable,
        meetingParticipantsTable,
        peopleTable,
        meetingMediaTable,
        meetingBookmarksTable,
        decisionsTable,
        actionItemsTable,
        followUpLogsTable,
      },
    ).watch().asyncMap((_) => getMeetingDetail(meetingId));
  }

  Future<MeetingDetailBundle?> getMeetingDetail(String meetingId) async {
    final meeting = await (select(meetingsTable)
          ..where((m) => m.id.equals(meetingId)))
        .getSingleOrNull();
    if (meeting == null) return null;

    final series = meeting.seriesId == null
        ? null
        : await (select(meetingSeriesTable)
              ..where((s) => s.id.equals(meeting.seriesId!)))
            .getSingleOrNull();

    final participantRows = await (select(meetingParticipantsTable)
          ..where((p) => p.meetingId.equals(meetingId)))
        .get();
    final people = await select(peopleTable).get();
    final peopleMap = {for (final p in people) p.id: p};
    final participants = participantRows
        .map((r) => peopleMap[r.personId])
        .whereType<PeopleTableData>()
        .toList();

    final media = await (select(meetingMediaTable)
          ..where((m) => m.meetingId.equals(meetingId))
          ..orderBy([(m) => OrderingTerm.asc(m.createdAt)]))
        .get();

    final bookmarks = await (select(meetingBookmarksTable)
          ..where((b) => b.meetingId.equals(meetingId))
          ..orderBy([(b) => OrderingTerm.asc(b.offsetSec)]))
        .get();

    final decisions = await (select(decisionsTable)
          ..where((d) => d.meetingId.equals(meetingId))
          ..orderBy([
            (d) => OrderingTerm.asc(d.sortOrder),
            (d) => OrderingTerm.asc(d.createdAt),
          ]))
        .get();

    final actions = await (select(actionItemsTable)
          ..where((a) => a.meetingId.equals(meetingId))
          ..orderBy([(a) => OrderingTerm.asc(a.createdAt)]))
        .get();

    final logs = await select(followUpLogsTable).get();
    final actionsWithContext = actions.map((a) {
      final aLogs = logs.where((l) => l.actionItemId == a.id).toList()
        ..sort((x, y) => y.sentAt.compareTo(x.sentAt));
      return ActionItemWithContext(
        action: a,
        meeting: meeting,
        pic: a.picPersonId != null ? peopleMap[a.picPersonId!] : null,
        followUpCount: aLogs.length,
        lastFollowUpAt: aLogs.isNotEmpty ? aLogs.first.sentAt : null,
      );
    }).toList();

    return MeetingDetailBundle(
      meeting: meeting,
      series: series,
      participants: participants,
      media: media,
      bookmarks: bookmarks,
      decisions: decisions,
      actions: actionsWithContext,
    );
  }

  Stream<List<ActionItemWithContext>> watchAllActionItemsWithContext() {
    return customSelect(
      'SELECT 1',
      readsFrom: {
        actionItemsTable,
        meetingsTable,
        peopleTable,
        followUpLogsTable,
      },
    ).watch().asyncMap((_) => getAllActionItemsWithContext());
  }

  Future<List<ActionItemWithContext>> getAllActionItemsWithContext() async {
    final actions = await select(actionItemsTable).get();
    final meetings = await select(meetingsTable).get();
    final people = await select(peopleTable).get();
    final logs = await select(followUpLogsTable).get();

    final meetingMap = {for (final m in meetings) m.id: m};
    final peopleMap = {for (final p in people) p.id: p};

    final list = actions.map((a) {
      final aLogs = logs.where((l) => l.actionItemId == a.id).toList()
        ..sort((x, y) => y.sentAt.compareTo(x.sentAt));
      return ActionItemWithContext(
        action: a,
        meeting: meetingMap[a.meetingId],
        pic: a.picPersonId != null ? peopleMap[a.picPersonId!] : null,
        followUpCount: aLogs.length,
        lastFollowUpAt: aLogs.isNotEmpty ? aLogs.first.sentAt : null,
      );
    }).toList();

    // Sort: Open/Overdue first (earliest due date first), then completed last.
    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final da = a.action.dueDate;
      final db = b.action.dueDate;
      if (da != null && db != null) {
        final cmp = da.compareTo(db);
        if (cmp != 0) return cmp;
      } else if (da != null) {
        return -1;
      } else if (db != null) {
        return 1;
      }
      return b.action.createdAt.compareTo(a.action.createdAt);
    });

    return list;
  }

  Stream<DashboardSummary> watchDashboardSummary() {
    return customSelect(
      'SELECT 1',
      readsFrom: {actionItemsTable, meetingsTable},
    ).watch().asyncMap((_) async {
      final actions = await select(actionItemsTable).get();
      final meetings = await select(meetingsTable).get();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      var overdue = 0;
      var dueToday = 0;
      var myOpen = 0;
      var waiting = 0;
      var completed = 0;

      for (final a in actions) {
        final isDone = a.status == 'DONE' || a.status == 'CANCELLED';
        if (isDone) {
          if (a.status == 'DONE') completed++;
          continue;
        }
        if (a.isMyTask) {
          myOpen++;
        } else {
          waiting++;
        }
        if (a.dueDate != null) {
          final due = DateTime(a.dueDate!.year, a.dueDate!.month, a.dueDate!.day);
          if (due.isBefore(today)) {
            overdue++;
          } else if (due == today) {
            dueToday++;
          }
        }
      }

      return DashboardSummary(
        overdueCount: overdue,
        dueTodayCount: dueToday,
        myOpenCount: myOpen,
        waitingOnOthersCount: waiting,
        completedCount: completed,
        totalMeetingsCount: meetings.length,
      );
    });
  }

  Future<List<ActionItemWithContext>> getOpenActionsForSeries(
    String seriesId, {
    String? excludeMeetingId,
  }) async {
    final all = await getAllActionItemsWithContext();
    return all.where((item) {
      if (item.isCompleted) return false;
      final m = item.meeting;
      if (m == null) return false;
      if (excludeMeetingId != null && m.id == excludeMeetingId) return false;
      return m.seriesId == seriesId;
    }).toList();
  }

  Future<List<MeetingsTableData>> getInterruptedRecordings() {
    return (select(meetingsTable)
          ..where((m) => m.status.equals('RECORDING'))
          ..orderBy([(m) => OrderingTerm.desc(m.updatedAt)]))
        .get();
  }

  // ===================== ENCRYPTED BACKUP EXPORT / RESTORE =====================

  Future<Map<String, dynamic>> exportBackupPayload() async {
    return {
      'schema_version': schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'meeting_series': (await select(meetingSeriesTable).get())
          .map((e) => e.toJson())
          .toList(),
      'people':
          (await select(peopleTable).get()).map((e) => e.toJson()).toList(),
      'meetings':
          (await select(meetingsTable).get()).map((e) => e.toJson()).toList(),
      'meeting_participants': (await select(meetingParticipantsTable).get())
          .map((e) => e.toJson())
          .toList(),
      'meeting_bookmarks': (await select(meetingBookmarksTable).get())
          .map((e) => e.toJson())
          .toList(),
      'decisions':
          (await select(decisionsTable).get()).map((e) => e.toJson()).toList(),
      'action_items': (await select(actionItemsTable).get())
          .map((e) => e.toJson())
          .toList(),
      'follow_up_logs': (await select(followUpLogsTable).get())
          .map((e) => e.toJson())
          .toList(),
    };
  }

  Future<void> importBackupPayload(Map<String, dynamic> payload) async {
    await transaction(() async {
      await delete(followUpLogsTable).go();
      await delete(actionItemsTable).go();
      await delete(decisionsTable).go();
      await delete(meetingBookmarksTable).go();
      await delete(meetingParticipantsTable).go();
      await delete(meetingMediaTable).go();
      await delete(meetingsTable).go();
      await delete(peopleTable).go();
      await delete(meetingSeriesTable).go();

      List<Map<String, dynamic>> readList(String key) {
        final raw = payload[key];
        if (raw is! List) return const [];
        return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }

      for (final row in readList('meeting_series')) {
        await into(meetingSeriesTable).insert(
          MeetingSeriesTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('people')) {
        await into(peopleTable).insert(
          PeopleTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('meetings')) {
        await into(meetingsTable).insert(
          MeetingsTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('meeting_participants')) {
        await into(meetingParticipantsTable).insert(
          MeetingParticipantsTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('meeting_bookmarks')) {
        await into(meetingBookmarksTable).insert(
          MeetingBookmarksTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('decisions')) {
        await into(decisionsTable).insert(
          DecisionsTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('action_items')) {
        await into(actionItemsTable).insert(
          ActionItemsTableData.fromJson(row).toCompanion(true),
        );
      }
      for (final row in readList('follow_up_logs')) {
        await into(followUpLogsTable).insert(
          FollowUpLogsTableData.fromJson(row).toCompanion(true),
        );
      }
    });
  }
}
