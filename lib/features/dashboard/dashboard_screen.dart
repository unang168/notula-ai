import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/actions/follow_up_sheet.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';
import 'package:notula_ai/features/meetings/ai_memory_qa_screen.dart';
import 'package:notula_ai/features/meetings/meeting_detail_screen.dart';
import 'package:notula_ai/features/meetings/pre_meeting_brief_sheet.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final actionsAsync = ref.watch(allActionsProvider);
    final meetingsAsync = ref.watch(meetingsSummaryProvider);
    final seriesAsync = ref.watch(seriesListProvider);
    final aiConfigAsync = ref.watch(aiConfigProvider);
    final profileAsync = ref.watch(companyProfileProvider);

    final managerName = profileAsync.asData?.value.managerName ?? '';
    final greeting = _greetingForHour(DateTime.now().hour);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              managerName.isNotEmpty ? '$greeting, $managerName' : 'NotulaAI',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            Text(
              AppFormatters.fullDate(DateTime.now()),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: const [
          GuideHelpButton(initialTopic: GuideTopic.overview),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(aiConfigProvider);
          await ref.read(notificationServiceProvider).rescheduleAll();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            // AI Setup Banner if BYOK key not configured yet
            if (aiConfigAsync.asData?.value.isConfigured == false)
              Card(
                color: AppColors.primaryAccent(context).withValues(alpha: 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.key_rounded,
                        color: AppColors.primaryAccent(context),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aktifkan AI Notulen (BYOK)',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Masukkan Gemini API Key atau 9Router di Setelan agar audio & foto otomatis jadi MOM.',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(currentTabProvider.notifier).setTab(3),
                        child: const Text('Atur'),
                      ),
                    ],
                  ),
                ),
              ),
            if (aiConfigAsync.asData?.value.isConfigured == false)
              const SizedBox(height: 12),

            // 2x2 Executive Radar Metrics
            summaryAsync.when(
              loading: () => const SizedBox(
                height: 140,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Gagal memuat ringkasan: $e'),
              data: (summary) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  _MetricCard(
                    title: 'Terlambat (Overdue)',
                    value: '${summary.overdueCount}',
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.dangerAccent(context),
                    onTap: () {
                      ref
                          .read(actionTabFilterProvider.notifier)
                          .setFilter('OVERDUE');
                      ref.read(currentTabProvider.notifier).setTab(2);
                    },
                  ),
                  _MetricCard(
                    title: 'Jatuh Tempo Hari Ini',
                    value: '${summary.dueTodayCount}',
                    icon: Icons.today_rounded,
                    color: AppColors.warningAccent(context),
                    onTap: () {
                      ref
                          .read(actionTabFilterProvider.notifier)
                          .setFilter('ALL');
                      ref.read(currentTabProvider.notifier).setTab(2);
                    },
                  ),
                  _MetricCard(
                    title: 'Tugas Saya (Open)',
                    value: '${summary.myOpenCount}',
                    icon: Icons.person_pin_circle_rounded,
                    color: AppColors.infoAccent(context),
                    onTap: () {
                      ref
                          .read(actionTabFilterProvider.notifier)
                          .setFilter('MINE');
                      ref.read(currentTabProvider.notifier).setTab(2);
                    },
                  ),
                  _MetricCard(
                    title: 'Dipantau (PIC Lain)',
                    value: '${summary.waitingOnOthersCount}',
                    icon: Icons.groups_rounded,
                    color: AppColors.tealAccent(context),
                    onTap: () {
                      ref
                          .read(actionTabFilterProvider.notifier)
                          .setFilter('DELEGATED');
                      ref.read(currentTabProvider.notifier).setTab(2);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Functional 1-Tap Quick Shortcuts Strip
            Row(
              children: [
                Expanded(
                  child: _QuickShortcutCard(
                    icon: Icons.wifi_tethering_rounded,
                    label: 'Sync Wi-Fi',
                    subtitle: 'MOM & Audio',
                    color: AppColors.infoAccent(context),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WifiSyncScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickShortcutCard(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Tanya AI',
                    subtitle: 'Memori MOM',
                    color: AppColors.bodAccent(context),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AiMemoryQaScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickShortcutCard(
                    icon: Icons.help_outline_rounded,
                    label: 'Panduan',
                    subtitle: 'Cara Pakai',
                    color: AppColors.tealAccent(context),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AppGuideScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Pre-Meeting Brief Shortcut
            _SectionHeader(
              title: 'Contekan Sebelum Rapat (Pre-Meeting Brief)',
              subtitle: 'Cek tugas tertunda sebelum masuk ruang BOD / Manager',
            ),
            const SizedBox(height: 8),
            seriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (seriesList) {
                if (seriesList.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: seriesList.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (ctx, i) {
                      final s = seriesList[i];
                      final isBod = s.category == 'BOD';
                      return ActionChip(
                        avatar: Icon(
                          isBod
                              ? Icons.workspace_premium_rounded
                              : Icons.forum_rounded,
                          size: 18,
                          color: isBod
                              ? AppColors.bodAccent(context)
                              : AppColors.primaryAccent(context),
                        ),
                        label: Text(
                          'Brief: ${s.name}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            showDragHandle: true,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(24),
                              ),
                            ),
                            builder: (_) => PreMeetingBriefSheet(series: s),
                          );
                        },
                      );
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Urgent Actions Radar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _SectionHeader(
                  title: 'Perlu Tindak Lanjut Segera',
                  subtitle: 'Urutan tenggat paling dekat & overdue',
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(currentTabProvider.notifier).setTab(2),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            actionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Gagal memuat tugas: $e'),
              data: (actions) {
                final open = actions.where((a) => !a.isCompleted).take(4).toList();
                if (open.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: AppColors.success,
                            size: 32,
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Semua tindak lanjut terkendali!',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tekan "Catat Rapat" di bawah untuk merekam rapat BOD atau antar-manager berikutnya.',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: open.map((item) {
                    final badge = AppFormatters.deadlineBadge(item.action.dueDate);
                    final badgeColor = badge.isOverdue
                        ? AppColors.dangerAccent(context)
                        : (badge.isToday
                            ? AppColors.warningAccent(context)
                            : AppColors.infoAccent(context));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      badge.label,
                                      style: TextStyle(
                                        color: badgeColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.action.isMyTask
                                          ? 'Tugas Saya'
                                          : 'PIC: ${item.displayPicName}',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.action.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              if (item.meeting != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Dari: ${item.meeting!.title}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Selesai'),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () async {
                                      await ref
                                          .read(databaseProvider)
                                          .updateActionStatus(
                                            item.action.id,
                                            'DONE',
                                          );
                                      await ref
                                          .read(notificationServiceProvider)
                                          .rescheduleAll();
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonalIcon(
                                    icon: const Icon(
                                      Icons.chat_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Follow-Up WA'),
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () {
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        showDragHandle: true,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(24),
                                          ),
                                        ),
                                        builder: (_) =>
                                            FollowUpSheet(item: item),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 18),

            // Recent Meetings
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _SectionHeader(
                  title: 'Rapat Terbaru',
                  subtitle: 'Riwayat MOM & status tindak lanjut',
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(currentTabProvider.notifier).setTab(1),
                  child: const Text('Semua Rapat'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            meetingsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (meetings) {
                final recent = meetings.take(3).toList();
                if (recent.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'Belum ada MOM tersimpan. Mulai rapat pertama Anda dengan tombol "Catat Rapat".',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }
                return Column(
                  children: recent.map((m) {
                    final isBod = m.meeting.templateType == 'BOD';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: (isBod
                                    ? AppColors.bodAccent(context)
                                    : AppColors.primaryAccent(context))
                                .withValues(alpha: 0.16),
                            child: Icon(
                              isBod
                                  ? Icons.workspace_premium_rounded
                                  : Icons.description_rounded,
                              color: isBod
                                  ? AppColors.bodAccent(context)
                                  : AppColors.primaryAccent(context),
                            ),
                          ),
                          title: Text(
                            m.meeting.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${AppFormatters.shortDate(m.meeting.heldAt)} • ${m.decisionCount} keputusan • ${m.openActionCount}/${m.totalActionCount} tugas terbuka',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: m.overdueActionCount > 0
                              ? Chip(
                                  label: Text(
                                    '${m.overdueActionCount} telat',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  backgroundColor: AppColors.danger,
                                  visualDensity: VisualDensity.compact,
                                )
                              : const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MeetingDetailScreen(
                                  meetingId: m.meeting.id,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _greetingForHour(int hour) {
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 19) return 'Selamat Sore';
    return 'Selamat Malam';
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ],
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickShortcutCard extends StatelessWidget {
  const _QuickShortcutCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
