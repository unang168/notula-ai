import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/security/secure_storage_service.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum ActionReminderKind {
  twoDaysBefore, // H-2
  oneDayBefore, // H-1
  dueToday, // Hari-H
  morningBrief, // Ringkasan pagi 08:00
}

class PlannedActionReminder {
  const PlannedActionReminder({
    required this.notificationId,
    required this.actionId,
    required this.kind,
    required this.scheduledAt,
    required this.title,
    required this.body,
  });

  final int notificationId;
  final String actionId;
  final ActionReminderKind kind;
  final DateTime scheduledAt;
  final String title;
  final String body;
}

class ActionNotificationSettings {
  const ActionNotificationSettings({
    required this.enabled,
    required this.reminderHour,
    required this.morningBriefEnabled,
    this.exactAlarmAllowed = true,
  });

  final bool enabled;
  final int reminderHour;
  final bool morningBriefEnabled;
  final bool exactAlarmAllowed;
}

/// Pure, deterministic reminder planner (easily unit-tested without Android runtime).
class ActionNotificationPlanner {
  ActionNotificationPlanner._();

  static int stableId(String seed) {
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return (hash % 2000000000) + 1000;
  }

  static List<PlannedActionReminder> planReminders({
    required List<ActionItemWithContext> actions,
    required DateTime now,
    int reminderHour = 8,
    bool morningBriefEnabled = true,
  }) {
    final planned = <PlannedActionReminder>[];
    final clampedHour = reminderHour.clamp(0, 23);
    final today = DateTime(now.year, now.month, now.day);

    var overdueNow = 0;
    var dueTodayCount = 0;

    for (final item in actions) {
      if (item.isCompleted) continue;
      final due = item.action.dueDate;
      if (due == null) continue;

      final dueDay = DateTime(due.year, due.month, due.day);
      if (dueDay.isBefore(today)) {
        overdueNow++;
        continue;
      }
      if (dueDay == today) {
        dueTodayCount++;
      }

      final picLabel = item.action.isMyTask
          ? 'Tugas Anda'
          : 'PIC: ${item.displayPicName}';
      final meetingHint = item.meeting != null ? ' (${item.meeting!.title})' : '';

      final specs = <({
        int daysBefore,
        ActionReminderKind kind,
        String tag,
        int minute,
      })>[
        (
          daysBefore: 2,
          kind: ActionReminderKind.twoDaysBefore,
          tag: 'H-2',
          minute: 0,
        ),
        (
          daysBefore: 1,
          kind: ActionReminderKind.oneDayBefore,
          tag: 'H-1',
          minute: 0,
        ),
        (
          daysBefore: 0,
          kind: ActionReminderKind.dueToday,
          tag: 'HARI INI',
          minute: 30,
        ),
      ];

      for (final spec in specs) {
        final targetDay = dueDay.subtract(Duration(days: spec.daysBefore));
        final fireAt = DateTime(
          targetDay.year,
          targetDay.month,
          targetDay.day,
          clampedHour,
          spec.minute,
        );
        if (!fireAt.isAfter(now)) continue;

        final actionPrefix = item.action.isMyTask ? 'Deadline' : 'Follow-Up';
        planned.add(
          PlannedActionReminder(
            notificationId: stableId('${item.action.id}:${spec.kind.name}'),
            actionId: item.action.id,
            kind: spec.kind,
            scheduledAt: fireAt,
            title: '$actionPrefix [${spec.tag}]: ${item.action.title}',
            body:
                '$picLabel • Tenggat ${AppFormatters.shortDate(dueDay)}$meetingHint',
          ),
        );
      }
    }

    if (morningBriefEnabled &&
        (overdueNow > 0 || dueTodayCount > 0 || planned.isNotEmpty)) {
      for (var offset = 1; offset <= 3; offset++) {
        final day = today.add(Duration(days: offset));
        if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
          continue;
        }
        final fireAt = DateTime(day.year, day.month, day.day, clampedHour, 0);
        if (!fireAt.isAfter(now)) continue;
        final dueOnThatDay = actions.where((a) {
          if (a.isCompleted || a.action.dueDate == null) return false;
          final d = DateTime(
            a.action.dueDate!.year,
            a.action.dueDate!.month,
            a.action.dueDate!.day,
          );
          return d == day;
        }).length;
        final overdueByThatDay = actions.where((a) {
          if (a.isCompleted || a.action.dueDate == null) return false;
          final d = DateTime(
            a.action.dueDate!.year,
            a.action.dueDate!.month,
            a.action.dueDate!.day,
          );
          return d.isBefore(day);
        }).length;
        if (dueOnThatDay == 0 && overdueByThatDay == 0) continue;

        planned.add(
          PlannedActionReminder(
            notificationId: stableId('morning_brief:${AppFormatters.isoDate(day)}'),
            actionId: 'morning_brief',
            kind: ActionReminderKind.morningBrief,
            scheduledAt: fireAt,
            title: 'Morning Briefing NotulaAI',
            body:
                'Hari ini: $dueOnThatDay jatuh tempo, $overdueByThatDay terlambat. Ketuk untuk cek & follow-up PIC.',
          ),
        );
      }
    }

    planned.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    if (planned.length > 60) {
      return planned.sublist(0, 60);
    }
    return planned;
  }
}

class ActionNotificationService {
  ActionNotificationService({
    required this.db,
    required this.keyStore,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final AppDatabase db;
  final SecureKeyStore keyStore;
  final FlutterLocalNotificationsPlugin _plugin;

  bool _initialized = false;
  static bool _tzInitialized = false;

  static const String _channelId = 'notula_ai_action_reminders';
  static const String _channelName = 'Pengingat Tindak Lanjut Rapat';
  static const String _channelDesc =
      'Notifikasi pengingat H-2, H-1, Hari-H, dan Morning Briefing untuk Action Item rapat.';

  Future<bool> initialize() async {
    if (_initialized) return true;
    _ensureTimezoneConfigured();
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(settings: initSettings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      _initialized = true;
      return true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  void _ensureTimezoneConfigured() {
    if (_tzInitialized) return;
    try {
      tz_data.initializeTimeZones();
      final localOffset = DateTime.now().timeZoneOffset;
      tz.Location? matched;
      for (final name in const ['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura']) {
        final loc = tz.timeZoneDatabase.locations[name];
        if (loc != null && loc.currentTimeZone.offset == localOffset) {
          matched = loc;
          break;
        }
      }
      matched ??= tz.timeZoneDatabase.locations.values
          .where((loc) => loc.currentTimeZone.offset == localOffset)
          .firstOrNull;
      if (matched != null) {
        tz.setLocalLocation(matched);
      }
      _tzInitialized = true;
    } catch (_) {}
  }

  Future<ActionNotificationSettings> loadSettings() async {
    final enabledRaw = await keyStore.read(StorageKeys.notificationsEnabled);
    final hourRaw = await keyStore.read(StorageKeys.reminderHour);
    final briefRaw = await keyStore.read(StorageKeys.morningBriefEnabled);
    final exactAllowed = await canScheduleExactAlarms();
    return ActionNotificationSettings(
      enabled: enabledRaw != 'false',
      reminderHour: (int.tryParse(hourRaw ?? '') ?? 8).clamp(0, 23),
      morningBriefEnabled: briefRaw != 'false',
      exactAlarmAllowed: exactAllowed,
    );
  }

  Future<bool> canScheduleExactAlarms() async {
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidImpl?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestPermissions() async {
    final ok = await initialize();
    if (!ok) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidImpl?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelAll() async {
    final ok = await initialize();
    if (!ok) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}
  }

  Future<int> rescheduleAll() async {
    final settings = await loadSettings();
    final ok = await initialize();
    if (!ok) return 0;

    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      return 0;
    }
    if (!settings.enabled) return 0;

    final allActions = await db.getAllActionItemsWithContext();
    final reminders = ActionNotificationPlanner.planReminders(
      actions: allActions,
      now: DateTime.now(),
      reminderHour: settings.reminderHour,
      morningBriefEnabled: settings.morningBriefEnabled,
    );

    var mode = settings.exactAlarmAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        enableVibration: true,
      ),
    );

    var scheduled = 0;
    for (final r in reminders) {
      final tzDate = tz.TZDateTime.from(r.scheduledAt.toUtc(), tz.local);
      try {
        await _plugin.zonedSchedule(
          id: r.notificationId,
          title: r.title,
          body: r.body,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: mode,
          payload: 'action:${r.actionId}',
        );
        scheduled++;
      } catch (_) {
        if (mode != AndroidScheduleMode.inexactAllowWhileIdle) {
          mode = AndroidScheduleMode.inexactAllowWhileIdle;
          try {
            await _plugin.zonedSchedule(
              id: r.notificationId,
              title: r.title,
              body: r.body,
              scheduledDate: tzDate,
              notificationDetails: details,
              androidScheduleMode: mode,
              payload: 'action:${r.actionId}',
            );
            scheduled++;
          } catch (_) {}
        }
      }
    }
    return scheduled;
  }

  Future<DateTime> scheduleTestInSeconds({int seconds = 10}) async {
    await requestPermissions();
    final fireAt = DateTime.now().add(Duration(seconds: seconds));
    final tzDate = tz.TZDateTime.from(fireAt.toUtc(), tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );
    await _plugin.zonedSchedule(
      id: 999901,
      title: 'Tes Notifikasi NotulaAI',
      body: 'Pengingat tindak lanjut rapat aktif dan siap menjaga komitmen tim.',
      scheduledDate: tzDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return fireAt;
  }
}
