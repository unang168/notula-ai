import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';

class AiMemoryQaScreen extends ConsumerStatefulWidget {
  const AiMemoryQaScreen({super.key});

  @override
  ConsumerState<AiMemoryQaScreen> createState() => _AiMemoryQaScreenState();
}

class _AiMemoryQaScreenState extends ConsumerState<AiMemoryQaScreen> {
  final _inputCtrl = TextEditingController();
  final _messages = <({bool isUser, String text})>[];
  bool _sending = false;

  static const _quickPrompts = [
    'Tugas apa saja yang masih terlambat lintas departemen?',
    'Ringkas seluruh keputusan penting dari rapat BOD terakhir.',
    'Apa saja komitmen yang masih menunggu (Waiting On) dari Manager lain?',
    'Apa risiko atau blocker yang paling sering muncul di rapat kita?',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _sending) return;
    _inputCtrl.clear();
    setState(() {
      _messages.add((isUser: true, text: trimmed));
      _sending = true;
    });

    try {
      final db = ref.read(databaseProvider);
      final summaries = await db.getMeetingsWithSummary();
      final bundles = <MeetingDetailBundle>[];
      for (final s in summaries.take(30)) {
        final b = await db.getMeetingDetail(s.meeting.id);
        if (b != null) bundles.add(b);
      }
      final answer = await ref.read(aiOrchestratorProvider).askMeetingMemory(
            question: trimmed,
            meetings: bundles,
          );
      if (!mounted) return;
      setState(() {
        _messages.add((isUser: false, text: answer));
        _sending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add((isUser: false, text: 'Gagal memproses: $e'));
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tanya Memori Rapat (AI)'),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 48,
                        color: AppColors.primaryAccent(context),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Tanyakan Apapun Tentang Riwayat Rapat Anda',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'AI membaca seluruh keputusan & Action Item dari arsip MOM lokal Anda lengkap dengan sitasi tanggal & nomor dokumen.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Contoh Pertanyaan Cepat:',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ..._quickPrompts.map(
                        (q) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              title: Text(q, style: const TextStyle(fontSize: 13.5)),
                              trailing: const Icon(Icons.north_east_rounded, size: 18),
                              onTap: () => _ask(q),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_sending ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 10),
                              Text('AI sedang menelusuri arsip MOM...'),
                            ],
                          ),
                        );
                      }
                      final msg = _messages[i];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(13),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.84,
                          ),
                          decoration: BoxDecoration(
                            color: msg.isUser
                                ? AppColors.primaryButtonBg(context)
                                : Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: msg.isUser
                                ? null
                                : Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                  ),
                          ),
                          child: SelectableText(
                            msg.text,
                            style: TextStyle(
                              color: msg.isUser ? Colors.white : null,
                              fontSize: 13.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(
                        hintText: 'Tanya keputusan BOD, tunggakan PIC, dll...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonBg(context),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _sending ? null : () => _ask(_inputCtrl.text),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
