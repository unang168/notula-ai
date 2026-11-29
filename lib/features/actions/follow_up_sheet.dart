import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/mom_ai_orchestrator.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';

class FollowUpSheet extends ConsumerStatefulWidget {
  const FollowUpSheet({super.key, required this.item});

  final ActionItemWithContext item;

  @override
  ConsumerState<FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends ConsumerState<FollowUpSheet> {
  String _tone = 'PEER'; // PEER | FIRM | BOD_UPDATE
  final _msgCtrl = TextEditingController();
  bool _generating = false;
  List<FollowUpLogsTableData> _logs = [];

  @override
  void initState() {
    super.initState();
    final isBodPic = widget.item.pic?.role == 'BOD';
    final isOverdue = widget.item.isOverdueAt(DateTime.now());
    _tone = isBodPic ? 'BOD_UPDATE' : (isOverdue ? 'FIRM' : 'PEER');
    _applyOfflineTemplate();
    _loadLogs();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  void _applyOfflineTemplate() {
    final manager =
        ref.read(companyProfileProvider).asData?.value.managerName ?? '';
    _msgCtrl.text = MomAiOrchestrator.buildOfflineFollowUpTemplate(
      item: widget.item,
      tone: _tone,
      managerName: manager,
    );
  }

  Future<void> _loadLogs() async {
    final logs = await ref
        .read(databaseProvider)
        .getFollowUpLogs(widget.item.action.id);
    if (mounted) setState(() => _logs = logs);
  }

  Future<void> _generateWithAi() async {
    setState(() => _generating = true);
    final manager =
        ref.read(companyProfileProvider).asData?.value.managerName ?? '';
    final draft = await ref.read(aiOrchestratorProvider).composeFollowUpMessage(
          item: widget.item,
          tone: _tone,
          managerName: manager,
        );
    if (!mounted) return;
    setState(() {
      _msgCtrl.text = draft;
      _generating = false;
    });
  }

  Future<void> _sendViaWhatsApp() async {
    final msg = _msgCtrl.text.trim();
    if (msg.isEmpty) return;
    await ref.read(databaseProvider).addFollowUpLog(
          actionItemId: widget.item.action.id,
          channel: 'WHATSAPP',
          tone: _tone,
          messageSnapshot: msg,
        );
    await MomExportService.launchWhatsAppDirect(
      phoneWa: widget.item.pic?.phoneWa ?? '',
      message: msg,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final picPhone = widget.item.pic?.phoneWa ?? '';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Follow-Up ke ${widget.item.displayPicName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              widget.item.action.title,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),

            // Tone Selector
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'PEER', label: Text('Rekan Manager')),
                ButtonSegment(value: 'FIRM', label: Text('Tegas H-0')),
                ButtonSegment(value: 'BOD_UPDATE', label: Text('Update BOD')),
              ],
              selected: {_tone},
              onSelectionChanged: (v) {
                setState(() => _tone = v.first);
                _applyOfflineTemplate();
              },
            ),

            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  picPhone.isNotEmpty
                      ? 'WA Tujuan: $picPhone'
                      : 'Nomor WA PIC belum diisi (akan buka Share Sheet)',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton.icon(
                  onPressed: _generating ? null : _generateWithAi,
                  icon: _generating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: const Text('Perhalus AI'),
                ),
              ],
            ),

            TextField(
              controller: _msgCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Draf Pesan WhatsApp',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _msgCtrl.text));
                    await ref.read(databaseProvider).addFollowUpLog(
                          actionItemId: widget.item.action.id,
                          channel: 'WHATSAPP',
                          tone: _tone,
                          messageSnapshot: _msgCtrl.text.trim(),
                        );
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Pesan follow-up disalin & dicatat ke log.'),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      picPhone.isNotEmpty
                          ? 'Buka Chat WhatsApp'
                          : 'Kirim via WhatsApp',
                    ),
                    onPressed: _sendViaWhatsApp,
                  ),
                ),
              ],
            ),

            if (_logs.isNotEmpty) ...[
              const Divider(height: 24),
              Text(
                'Riwayat Penagihan (${_logs.length}x)',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              ..._logs.take(3).map(
                (l) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${AppFormatters.dateTime(l.sentAt)} [${l.channel} • ${l.tone}]',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
