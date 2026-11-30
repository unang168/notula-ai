import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/actions/follow_up_sheet.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';
import 'package:notula_ai/features/meetings/meeting_detail_screen.dart';

class ActionsTrackerScreen extends ConsumerStatefulWidget {
  const ActionsTrackerScreen({super.key});

  @override
  ConsumerState<ActionsTrackerScreen> createState() =>
      _ActionsTrackerScreenState();
}

class _ActionsTrackerScreenState extends ConsumerState<ActionsTrackerScreen> {
  bool _groupByPic = false;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(actionTabFilterProvider);
    final actionsAsync = ref.watch(allActionsProvider);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tindak Lanjut (Action Tracker)'),
        actions: [
          IconButton(
            tooltip: _groupByPic ? 'Tampilan Daftar' : 'Kelompokkan per PIC',
            icon: Icon(
              _groupByPic ? Icons.view_list_rounded : Icons.groups_rounded,
            ),
            onPressed: () => setState(() => _groupByPic = !_groupByPic),
          ),
          const GuideHelpButton(initialTopic: GuideTopic.actionsAndFollowUp),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChipBtn(
                  label: 'Semua Aktif',
                  selected: filter == 'ALL',
                  onTap: () =>
                      ref.read(actionTabFilterProvider.notifier).setFilter('ALL'),
                ),
                _FilterChipBtn(
                  label: 'Terlambat',
                  selected: filter == 'OVERDUE',
                  accent: AppColors.danger,
                  onTap: () => ref
                      .read(actionTabFilterProvider.notifier)
                      .setFilter('OVERDUE'),
                ),
                _FilterChipBtn(
                  label: 'Tugas Saya',
                  selected: filter == 'MINE',
                  onTap: () => ref
                      .read(actionTabFilterProvider.notifier)
                      .setFilter('MINE'),
                ),
                _FilterChipBtn(
                  label: 'Delegasi (PIC Lain)',
                  selected: filter == 'DELEGATED',
                  onTap: () => ref
                      .read(actionTabFilterProvider.notifier)
                      .setFilter('DELEGATED'),
                ),
                _FilterChipBtn(
                  label: 'Selesai',
                  selected: filter == 'DONE',
                  accent: AppColors.success,
                  onTap: () => ref
                      .read(actionTabFilterProvider.notifier)
                      .setFilter('DONE'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: actionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (all) {
                final filtered = all.where((item) {
                  return switch (filter) {
                    'OVERDUE' => item.isOverdueAt(now),
                    'MINE' => !item.isCompleted && item.action.isMyTask,
                    'DELEGATED' => !item.isCompleted && !item.action.isMyTask,
                    'DONE' => item.isCompleted,
                    _ => !item.isCompleted,
                  };
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 56,
                            color: AppColors.success.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            filter == 'OVERDUE'
                                ? 'Tidak ada tugas yang terlambat!'
                                : 'Tidak ada Action Item di kategori ini.',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (_groupByPic) {
                  final grouped = <String, List<ActionItemWithContext>>{};
                  for (final item in filtered) {
                    final key = item.displayDepartment.isNotEmpty
                        ? '${item.displayPicName} (${item.displayDepartment})'
                        : item.displayPicName;
                    grouped.putIfAbsent(key, () => []).add(item);
                  }
                  final entries = grouped.entries.toList()
                    ..sort((a, b) => b.value.length.compareTo(a.value.length));
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: entries.length,
                    itemBuilder: (_, idx) {
                      final entry = entries[idx];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 6),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.person_rounded,
                                  size: 18,
                                  color: AppColors.primaryAccent(context),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${entry.key} (${entry.value.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...entry.value.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _ActionTrackerCard(item: item),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _ActionTrackerCard(item: filtered[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTrackerCard extends ConsumerWidget {
  const _ActionTrackerCard({required this.item});

  final ActionItemWithContext item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badge = AppFormatters.deadlineBadge(item.action.dueDate);
    final badgeColor = item.isCompleted
        ? AppColors.successAccent(context)
        : (badge.isOverdue
            ? AppColors.dangerAccent(context)
            : (badge.isToday
                ? AppColors.warningAccent(context)
                : AppColors.infoAccent(context)));

    return Dismissible(
      key: ValueKey('action_${item.action.id}_${item.action.status}'),
      direction: item.isCompleted
          ? DismissDirection.none
          : DismissDirection.startToEnd,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Tandai Selesai',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      onDismissed: (_) async {
        await ref
            .read(databaseProvider)
            .updateActionStatus(item.action.id, 'DONE');
        await ref.read(notificationServiceProvider).rescheduleAll();
      },
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.isCompleted ? 'SELESAI' : badge.label,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (item.action.priority == 'HIGH' && !item.isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'HIGH',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onSelected: (st) async {
                      await ref
                          .read(databaseProvider)
                          .updateActionStatus(item.action.id, st);
                      await ref
                          .read(notificationServiceProvider)
                          .rescheduleAll();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'OPEN', child: Text('Terbuka')),
                      PopupMenuItem(
                        value: 'IN_PROGRESS',
                        child: Text('Sedang Dikerjakan'),
                      ),
                      PopupMenuItem(value: 'WAITING', child: Text('Menunggu')),
                      PopupMenuItem(value: 'DONE', child: Text('Selesai')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.action.title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  decoration:
                      item.isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
              if (item.action.detail.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  item.action.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    item.action.isMyTask
                        ? Icons.person_pin_rounded
                        : Icons.person_outline_rounded,
                    size: 15,
                    color: AppColors.primaryAccent(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${item.displayPicName}${item.displayDepartment.isNotEmpty ? ' • ${item.displayDepartment}' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (item.meeting != null) ...[
                const SizedBox(height: 3),
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MeetingDetailScreen(meetingId: item.meeting!.id),
                      ),
                    );
                  },
                  child: Text(
                    'MOM: ${item.meeting!.title} (${AppFormatters.shortDate(item.meeting!.heldAt)}) →',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.infoAccent(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    icon: Icon(
                      item.isCompleted
                          ? Icons.replay_rounded
                          : Icons.check_rounded,
                      size: 16,
                    ),
                    label: Text(item.isCompleted ? 'Buka Lagi' : 'Selesai'),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () async {
                      await ref.read(databaseProvider).updateActionStatus(
                            item.action.id,
                            item.isCompleted ? 'OPEN' : 'DONE',
                          );
                      await ref
                          .read(notificationServiceProvider)
                          .rescheduleAll();
                    },
                  ),
                  const SizedBox(width: 8),
                  if (!item.isCompleted)
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: Text(
                        item.followUpCount > 0
                            ? 'Follow-Up WA (${item.followUpCount}x)'
                            : 'Follow-Up WA',
                      ),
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
                          builder: (_) => FollowUpSheet(item: item),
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
  }
}

class _FilterChipBtn extends StatelessWidget {
  const _FilterChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent,
  });

  final String label;
  final bool selected;
  final Color? accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        selected: selected,
        selectedColor: (accent ?? AppColors.primaryAccent(context))
            .withValues(alpha: 0.22),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
