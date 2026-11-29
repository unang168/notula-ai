import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/capture/capture_meeting_screen.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';

class PreMeetingBriefSheet extends ConsumerStatefulWidget {
  const PreMeetingBriefSheet({super.key, required this.series});

  final MeetingSeriesTableData series;

  @override
  ConsumerState<PreMeetingBriefSheet> createState() =>
      _PreMeetingBriefSheetState();
}

class _PreMeetingBriefSheetState extends ConsumerState<PreMeetingBriefSheet> {
  bool _loading = true;
  List<ActionItemWithContext> _openActions = [];
  String _briefText = '';

  @override
  void initState() {
    super.initState();
    _loadBrief();
  }

  Future<void> _loadBrief() async {
    setState(() => _loading = true);
    final db = ref.read(databaseProvider);
    final open = await db.getOpenActionsForSeries(widget.series.id);
    final allMeetings = await db.getMeetingsWithSummary();
    final lastMeeting = allMeetings
        .where((m) => m.meeting.seriesId == widget.series.id)
        .map((m) => m.meeting)
        .firstOrNull;

    final brief = await ref.read(aiOrchestratorProvider).generatePreMeetingBrief(
          seriesName: widget.series.name,
          openActions: open,
          lastMeeting: lastMeeting,
        );

    if (!mounted) return;
    setState(() {
      _openActions = open;
      _briefText = brief;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final overdueCount =
        _openActions.where((a) => a.isOverdueAt(DateTime.now())).length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.tips_and_updates_rounded,
                  color: AppColors.primaryAccent(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pre-Meeting Brief: ${widget.series.name}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_openActions.length} tugas terbuka • $overdueCount terlambat',
                        style: TextStyle(
                          fontSize: 12,
                          color: overdueCount > 0
                              ? AppColors.danger
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Regenerate Brief',
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _loading ? null : _loadBrief,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('Menyiapkan contekan pembuka rapat...'),
                        ],
                      ),
                    )
                  : ListView(
                      controller: scrollCtrl,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: SelectableText(
                            _briefText,
                            style: const TextStyle(fontSize: 13.5, height: 1.5),
                          ),
                        ),
                        if (_openActions.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Checklist Tugas Tertunda:',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          ..._openActions.map((a) {
                            final badge =
                                AppFormatters.deadlineBadge(a.action.dueDate);
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                badge.isOverdue
                                    ? Icons.warning_amber_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: badge.isOverdue
                                    ? AppColors.dangerAccent(context)
                                    : AppColors.infoAccent(context),
                              ),
                              title: Text(
                                a.action.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                'PIC: ${a.displayPicName} • ${badge.label}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin'),
                  onPressed: _loading
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: _briefText),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Pre-Meeting Brief disalin.'),
                              ),
                            );
                          }
                        },
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share'),
                  onPressed: _loading
                      ? null
                      : () => MomExportService.shareWhatsAppText(_briefText),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonBg(context),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.mic_rounded, size: 18),
                    label: const Text('Mulai Rapat Ini'),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CaptureMeetingScreen(
                            initialMode: widget.series.category == 'BOD'
                                ? 'DEBRIEF'
                                : 'LIVE',
                            initialSeriesId: widget.series.id,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
