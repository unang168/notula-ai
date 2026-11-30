import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/notifications/action_notification_service.dart';
import 'package:notula_ai/core/security/app_lock_service.dart';
import 'package:notula_ai/core/security/secure_storage_service.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/mom_ai_orchestrator.dart';
import 'package:notula_ai/features/capture/audio_engine_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final keyStoreProvider = Provider<SecureKeyStore>((ref) {
  return FlutterSecureKeyStore();
});

final audioEngineProvider = Provider<AudioEngineService>((ref) {
  return AudioEngineService();
});

final aiOrchestratorProvider = Provider<MomAiOrchestrator>((ref) {
  return MomAiOrchestrator(keyStore: ref.watch(keyStoreProvider));
});

final notificationServiceProvider = Provider<ActionNotificationService>((ref) {
  return ActionNotificationService(
    db: ref.watch(databaseProvider),
    keyStore: ref.watch(keyStoreProvider),
  );
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService(keyStore: ref.watch(keyStoreProvider));
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final raw = await ref.read(keyStoreProvider).read(StorageKeys.themeMode);
    state = switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await ref.read(keyStoreProvider).write(StorageKeys.themeMode, raw);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class CompanyProfile {
  const CompanyProfile({
    this.companyName = '',
    this.companySubtitle = '',
    this.companyLogoPath = '',
    this.letterheadVersion = 1,
    this.managerName = '',
    this.managerDepartment = '',
    this.autoDeleteAudioPolicy = 'never',
  });

  final String companyName;
  final String companySubtitle;
  final String companyLogoPath;
  final int letterheadVersion;
  final String managerName;
  final String managerDepartment;
  final String autoDeleteAudioPolicy; // never | after_final | after_7_days

  bool hasLetterheadChangedComparedTo(CompanyProfile other) {
    return companyName.trim() != other.companyName.trim() ||
        companySubtitle.trim() != other.companySubtitle.trim() ||
        companyLogoPath.trim() != other.companyLogoPath.trim() ||
        managerName.trim() != other.managerName.trim() ||
        managerDepartment.trim() != other.managerDepartment.trim();
  }
}

class CompanyProfileNotifier extends AsyncNotifier<CompanyProfile> {
  @override
  Future<CompanyProfile> build() async {
    final ks = ref.watch(keyStoreProvider);
    final verRaw = await ks.read(StorageKeys.letterheadVersion);
    return CompanyProfile(
      companyName: await ks.read(StorageKeys.companyName) ?? '',
      companySubtitle: await ks.read(StorageKeys.companySubtitle) ?? '',
      companyLogoPath: await ks.read(StorageKeys.companyLogoPath) ?? '',
      letterheadVersion: int.tryParse(verRaw ?? '') ?? 1,
      managerName: await ks.read(StorageKeys.managerName) ?? '',
      managerDepartment: await ks.read(StorageKeys.managerDepartment) ?? '',
      autoDeleteAudioPolicy:
          await ks.read(StorageKeys.autoDeleteAudioPolicy) ?? 'never',
    );
  }

  /// Saves company & PDF letterhead master data. Automatically increments
  /// `letterheadVersion` whenever letterhead fields change, returning the new
  /// saved [CompanyProfile] and whether letterhead master data changed.
  Future<({CompanyProfile saved, bool letterheadChanged})> save(
    CompanyProfile profile,
  ) async {
    final prev = state.asData?.value ?? const CompanyProfile();
    final changed = profile.hasLetterheadChangedComparedTo(prev);
    final nextVersion =
        changed ? (prev.letterheadVersion + 1) : prev.letterheadVersion;

    final updated = CompanyProfile(
      companyName: profile.companyName.trim(),
      companySubtitle: profile.companySubtitle.trim(),
      companyLogoPath: profile.companyLogoPath.trim(),
      letterheadVersion: nextVersion,
      managerName: profile.managerName.trim(),
      managerDepartment: profile.managerDepartment.trim(),
      autoDeleteAudioPolicy: profile.autoDeleteAudioPolicy,
    );

    final ks = ref.read(keyStoreProvider);
    await ks.write(StorageKeys.companyName, updated.companyName);
    await ks.write(StorageKeys.companySubtitle, updated.companySubtitle);
    await ks.write(StorageKeys.companyLogoPath, updated.companyLogoPath);
    await ks.write(
      StorageKeys.letterheadVersion,
      updated.letterheadVersion.toString(),
    );
    await ks.write(StorageKeys.managerName, updated.managerName);
    await ks.write(StorageKeys.managerDepartment, updated.managerDepartment);
    await ks.write(
      StorageKeys.autoDeleteAudioPolicy,
      updated.autoDeleteAudioPolicy,
    );
    state = AsyncData(updated);
    return (saved: updated, letterheadChanged: changed);
  }
}

final companyProfileProvider =
    AsyncNotifierProvider<CompanyProfileNotifier, CompanyProfile>(
  CompanyProfileNotifier.new,
);

final aiConfigProvider = FutureProvider<AiConfig>((ref) {
  return ref.watch(aiOrchestratorProvider).loadConfig();
});

final seriesListProvider = StreamProvider<List<MeetingSeriesTableData>>((ref) {
  return ref.watch(databaseProvider).watchAllSeries();
});

final peopleListProvider = StreamProvider<List<PeopleTableData>>((ref) {
  return ref.watch(databaseProvider).watchAllPeople();
});

final meetingsSummaryProvider = StreamProvider<List<MeetingWithSummary>>((ref) {
  return ref.watch(databaseProvider).watchMeetingsWithSummary();
});

final allActionsProvider = StreamProvider<List<ActionItemWithContext>>((ref) {
  return ref.watch(databaseProvider).watchAllActionItemsWithContext();
});

final dashboardSummaryProvider = StreamProvider<DashboardSummary>((ref) {
  return ref.watch(databaseProvider).watchDashboardSummary();
});

final meetingDetailProvider =
    StreamProvider.family<MeetingDetailBundle?, String>((ref, meetingId) {
  return ref.watch(databaseProvider).watchMeetingDetail(meetingId);
});

/// Selected filter on the Action Tracker tab (synced when tapping Dashboard cards).
class ActionTabFilterNotifier extends Notifier<String> {
  @override
  String build() => 'ALL'; // ALL | MINE | DELEGATED | OVERDUE | DONE

  void setFilter(String value) => state = value;
}

final actionTabFilterProvider =
    NotifierProvider<ActionTabFilterNotifier, String>(
  ActionTabFilterNotifier.new,
);

class CurrentTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index;
}

final currentTabProvider = NotifierProvider<CurrentTabNotifier, int>(
  CurrentTabNotifier.new,
);

/// Ref-counted lock suppression while recording meetings, picking camera/files,
/// sharing PDFs, or showing native permission prompts so AppLockGate never
/// interrupts active user workflows.
class SuppressAutoLockNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void acquire() => state = state + 1;

  void release() => state = state > 0 ? state - 1 : 0;
}

final suppressAutoLockProvider =
    NotifierProvider<SuppressAutoLockNotifier, int>(
  SuppressAutoLockNotifier.new,
);
