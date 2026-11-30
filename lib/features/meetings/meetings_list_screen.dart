import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';
import 'package:notula_ai/features/meetings/ai_memory_qa_screen.dart';
import 'package:notula_ai/features/meetings/meeting_detail_screen.dart';
import 'package:notula_ai/features/meetings/pre_meeting_brief_sheet.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_screen.dart';

class MeetingsListScreen extends ConsumerStatefulWidget {
  const MeetingsListScreen({super.key});

  @override
  ConsumerState<MeetingsListScreen> createState() => _MeetingsListScreenState();
}

class _MeetingsListScreenState extends ConsumerState<MeetingsListScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'ALL'; // ALL | BOD | CROSS_DEPT | INTERNAL | series:<id>

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddSeriesDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'CROSS_DEPT';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Tambah Seri Rapat Rutin'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Seri Rapat',
                  hintText: 'Contoh: Weekly Ops–Finance Sync',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: const [
                  DropdownMenuItem(value: 'BOD', child: Text('Rapat BOD')),
                  DropdownMenuItem(
                    value: 'CROSS_DEPT',
                    child: Text('Antar-Manager'),
                  ),
                  DropdownMenuItem(
                    value: 'INTERNAL',
                    child: Text('Tim Internal'),
                  ),
                  DropdownMenuItem(value: 'ONE_ON_ONE', child: Text('1-on-1')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Singkat (Opsional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertSeries(
            name: nameCtrl.text.trim(),
            category: category,
            defaultTemplate: category == 'BOD' ? 'BOD' : 'CROSS_DEPT',
            description: descCtrl.text.trim(),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meetingsAsync = ref.watch(meetingsSummaryProvider);
    final seriesAsync = ref.watch(seriesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip Rapat & MOM'),
        actions: [
          IconButton(
            tooltip: 'Sync Rapat & Audio via Wi-Fi Lokal',
            icon: const Icon(Icons.wifi_tethering_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WifiSyncScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Tanya AI Riwayat Rapat',
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AiMemoryQaScreen(),
                ),
              );
            },
          ),
          const GuideHelpButton(initialTopic: GuideTopic.captureAndMom),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari judul, kode MOM, ringkasan, atau transkrip...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
            ),
          ),

          // Filter Chips (Categories + Series)
          SizedBox(
            height: 44,
            child: seriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (seriesList) {
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: _selectedFilter == 'ALL',
                        onSelected: (_) =>
                            setState(() => _selectedFilter = 'ALL'),
                      ),
                    ),
                    ...seriesList.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(s.name),
                          selected: _selectedFilter == 'series:${s.id}',
                          onSelected: (_) =>
                              setState(() => _selectedFilter = 'series:${s.id}'),
                        ),
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Seri Baru'),
                      onPressed: _showAddSeriesDialog,
                    ),
                  ],
                );
              },
            ),
          ),

          // If filtering a specific series, show 1-tap Pre-Meeting Brief banner
          if (_selectedFilter.startsWith('series:'))
            seriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (seriesList) {
                final sid = _selectedFilter.substring('series:'.length);
                final matched =
                    seriesList.where((s) => s.id == sid).firstOrNull;
                if (matched == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: Card(
                    color: AppColors.primaryAccent(context).withValues(alpha: 0.12),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.tips_and_updates_rounded,
                        color: AppColors.primaryAccent(context),
                      ),
                      title: Text(
                        'Pre-Meeting Brief: ${matched.name}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: const Text(
                        'Lihat contekan tugas belum selesai sebelum rapat berikutnya',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                          builder: (_) => PreMeetingBriefSheet(series: matched),
                        );
                      },
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 4),

          Expanded(
            child: meetingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (all) {
                final filtered = all.where((item) {
                  if (_selectedFilter.startsWith('series:')) {
                    final sid = _selectedFilter.substring('series:'.length);
                    if (item.meeting.seriesId != sid) return false;
                  }
                  if (_searchQuery.isNotEmpty) {
                    final haystack = [
                      item.meeting.title,
                      item.meeting.momCode,
                      item.meeting.executiveSummary,
                      item.meeting.detailedRevisionsJson,
                      item.meeting.transcriptText,
                      item.series?.name ?? '',
                    ].join(' ').toLowerCase();
                    if (!haystack.contains(_searchQuery)) return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.description_outlined,
                            size: 56,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant
                                .withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada catatan rapat di sini',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tekan tombol "Catat Rapat" untuk mulai merekam live, Voice Debrief BOD, atau scan papan tulis.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) => _MeetingCard(item: filtered[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MeetingCard extends StatelessWidget {
  const _MeetingCard({required this.item});

  final MeetingWithSummary item;

  @override
  Widget build(BuildContext context) {
    final m = item.meeting;
    final isBod = m.templateType == 'BOD';
    final isFinal = m.status == 'FINAL';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MeetingDetailScreen(meetingId: m.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                      color: (isBod
                              ? AppColors.bodAccent(context)
                              : AppColors.primaryAccent(context))
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.series?.name ??
                          AppFormatters.categoryLabel(m.templateType),
                      style: TextStyle(
                        color: isBod
                            ? AppColors.bodAccent(context)
                            : AppColors.primaryAccent(context),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (m.isConfidential)
                    const Icon(
                      Icons.lock_rounded,
                      size: 14,
                      color: AppColors.danger,
                    ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isFinal ? AppColors.success : AppColors.warning)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isFinal ? 'FINAL' : 'DRAFT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isFinal ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                m.title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${m.momCode.isNotEmpty ? '${m.momCode} • ' : ''}${AppFormatters.dateTime(m.heldAt)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (m.executiveSummary.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  m.executiveSummary.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _MiniBadge(
                    icon: Icons.gavel_rounded,
                    label: '${item.decisionCount} keputusan',
                    color: AppColors.infoAccent(context),
                  ),
                  _MiniBadge(
                    icon: Icons.task_alt_rounded,
                    label:
                        '${item.totalActionCount - item.openActionCount}/${item.totalActionCount} selesai',
                    color: item.openActionCount == 0 && item.totalActionCount > 0
                        ? AppColors.successAccent(context)
                        : AppColors.tealAccent(context),
                  ),
                  if (item.overdueActionCount > 0)
                    _MiniBadge(
                      icon: Icons.warning_amber_rounded,
                      label: '${item.overdueActionCount} terlambat',
                      color: AppColors.dangerAccent(context),
                    ),
                  if (m.detectedSpeakerCount > 0)
                    _MiniBadge(
                      icon: Icons.record_voice_over_rounded,
                      label: '${m.detectedSpeakerCount} peserta',
                      color: AppColors.bodAccent(context),
                    ),
                  if (item.audioCount > 0)
                    _MiniBadge(
                      icon: Icons.graphic_eq_rounded,
                      label: '${item.audioCount} audio',
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
