import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/actions/actions_tracker_screen.dart';
import 'package:notula_ai/features/capture/capture_meeting_screen.dart';
import 'package:notula_ai/features/dashboard/dashboard_screen.dart';
import 'package:notula_ai/features/meetings/meetings_list_screen.dart';
import 'package:notula_ai/features/settings/settings_screen.dart';

class HomeShellScreen extends ConsumerWidget {
  const HomeShellScreen({super.key});

  static const _screens = [
    DashboardScreen(),
    MeetingsListScreen(),
    ActionsTrackerScreen(),
    SettingsScreen(),
  ];

  void _openCaptureSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tangkap Rapat Baru',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih cara tercepat sesuai situasi rapat BOD atau antar-manager Anda.',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                _CaptureModeTile(
                  icon: Icons.mic_rounded,
                  accentColor: AppColors.dangerAccent(ctx),
                  title: 'Rekam Live Rapat',
                  subtitle:
                      'Rekam penuh di latar belakang (layar terkunci aman) + tombol cepat tandai Keputusan & Action.',
                  badge: 'UTAMA',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const CaptureMeetingScreen(initialMode: 'LIVE'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _CaptureModeTile(
                  icon: Icons.record_voice_over_rounded,
                  accentColor: AppColors.bodAccent(ctx),
                  title: 'Voice Debrief Pasca-Rapat (BOD Sensitif)',
                  subtitle:
                      'Tanpa merekam rapat langsung — cukup cerita 1–2 menit seusai rapat, AI rapikan jadi MOM formal.',
                  badge: 'PRIVAT',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const CaptureMeetingScreen(initialMode: 'DEBRIEF'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _CaptureModeTile(
                  icon: Icons.document_scanner_rounded,
                  accentColor: AppColors.tealAccent(ctx),
                  title: 'Foto Whiteboard / Catatan / Import Audio',
                  subtitle:
                      'Foto papan tulis, slide presentasi, catatan kertas, atau import rekaman Zoom/Teams.',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const CaptureMeetingScreen(initialMode: 'SCAN'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabIndex = ref.watch(currentTabProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final overdueBadge = summaryAsync.asData?.value.overdueCount ?? 0;

    return Scaffold(
      body: IndexedStack(
        index: tabIndex,
        children: _screens,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCaptureSheet(context),
        backgroundColor: AppColors.primaryButtonBg(context),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.mic_rounded),
        label: const Text(
          'Catat Rapat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (i) =>
            ref.read(currentTabProvider.notifier).setTab(i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description_rounded),
            label: 'Rapat',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: overdueBadge > 0,
              label: Text('$overdueBadge'),
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.task_alt_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: overdueBadge > 0,
              label: Text('$overdueBadge'),
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.task_alt_rounded),
            ),
            label: 'Tindak Lanjut',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Setelan',
          ),
        ],
      ),
    );
  }
}

class _CaptureModeTile extends StatelessWidget {
  const _CaptureModeTile({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
