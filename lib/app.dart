import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/security/app_lock_gate.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/home/home_shell_screen.dart';

class NotulaAiApp extends ConsumerStatefulWidget {
  const NotulaAiApp({super.key});

  @override
  ConsumerState<NotulaAiApp> createState() => _NotulaAiAppState();
}

class _NotulaAiAppState extends ConsumerState<NotulaAiApp> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final db = ref.read(databaseProvider);
    await db.seedInitialDefaultsIfEmpty();

    final profile = await ref.read(companyProfileProvider.future);
    if (profile.autoDeleteAudioPolicy == 'after_7_days') {
      await db.purgeExpiredAudioOlderThanDays(7);
    }

    final notif = ref.read(notificationServiceProvider);
    await notif.initialize();
    await notif.rescheduleAll();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'NotulaAI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const AppLockGate(
        child: HomeShellScreen(),
      ),
    );
  }
}
