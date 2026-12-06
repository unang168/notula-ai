import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/gemini_mom_client.dart';
import 'package:notula_ai/features/ai_engine/nine_router_mom_client.dart';

class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  AiProviderType _provider = AiProviderType.gemini;
  final _geminiKeyCtrl = TextEditingController();
  String _geminiModel = GeminiModelOptions.hydrogen;

  final _nineUrlCtrl =
      TextEditingController(text: NineRouterMomClient.defaultBaseUrl);
  final _nineKeyCtrl = TextEditingController();
  final _nineModelCtrl = TextEditingController();
  final _nineFastModelCtrl = TextEditingController();
  final _nineSttModelCtrl = TextEditingController(text: 'whisper-1');
  NineRouterAudioMode _nineAudioMode = NineRouterAudioMode.auto;

  bool _obscureKey = true;
  bool _loading = true;
  bool _testing = false;
  bool _loadingModels = false;
  List<String> _fetchedNineModels = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _geminiKeyCtrl.dispose();
    _nineUrlCtrl.dispose();
    _nineKeyCtrl.dispose();
    _nineModelCtrl.dispose();
    _nineFastModelCtrl.dispose();
    _nineSttModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cfg = await ref.read(aiOrchestratorProvider).loadConfig();
    if (!mounted) return;
    setState(() {
      _provider = cfg.provider;
      _geminiKeyCtrl.text = cfg.geminiApiKey;
      _geminiModel = cfg.geminiModel;
      _nineUrlCtrl.text = cfg.nineRouterBaseUrl;
      _nineKeyCtrl.text = cfg.nineRouterApiKey;
      _nineModelCtrl.text = cfg.nineRouterModel;
      _nineFastModelCtrl.text = cfg.nineRouterFastModel;
      _nineSttModelCtrl.text = cfg.nineRouterSttModel;
      _nineAudioMode = cfg.nineRouterAudioMode;
      _loading = false;
    });
  }

  AiConfig _buildConfig() {
    return AiConfig(
      provider: _provider,
      geminiApiKey: _geminiKeyCtrl.text.trim(),
      geminiModel: _geminiModel,
      nineRouterBaseUrl: _nineUrlCtrl.text.trim(),
      nineRouterApiKey: _nineKeyCtrl.text.trim(),
      nineRouterModel: _nineModelCtrl.text.trim(),
      nineRouterFastModel: _nineFastModelCtrl.text.trim(),
      nineRouterAudioMode: _nineAudioMode,
      nineRouterSttModel: _nineSttModelCtrl.text.trim().isEmpty
          ? 'whisper-1'
          : _nineSttModelCtrl.text.trim(),
    );
  }

  Future<void> _save() async {
    await ref.read(aiOrchestratorProvider).saveConfig(_buildConfig());
    ref.invalidate(aiConfigProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Konfigurasi AI berhasil disimpan.')),
    );
  }

  Future<void> _testConnection() async {
    setState(() => _testing = true);
    try {
      final cfg = _buildConfig();
      await ref.read(aiOrchestratorProvider).saveConfig(cfg);
      ref.invalidate(aiConfigProvider);
      final reply = await ref.read(aiOrchestratorProvider).testConnection(cfg);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Terhubung! Respon AI: "$reply"'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('$e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _fetchNineModels() async {
    setState(() => _loadingModels = true);
    try {
      final models = await ref.read(aiOrchestratorProvider).listNineRouterModels(
            baseUrl: _nineUrlCtrl.text.trim(),
            apiKey: _nineKeyCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _fetchedNineModels = models;
        if (models.isNotEmpty && _nineModelCtrl.text.trim().isEmpty) {
          _nineModelCtrl.text = models.first;
        }
        if (models.length > 1 && _nineFastModelCtrl.text.trim().isEmpty) {
          final fastCandidate = models.where((m) {
            final lower = m.toLowerCase();
            return lower.contains('fast') ||
                lower.contains('flash') ||
                lower.contains('lite') ||
                lower.contains('low');
          }).firstOrNull;
          if (fastCandidate != null) {
            _nineFastModelCtrl.text = fastCandidate;
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berhasil memuat ${models.length} model dari 9Router.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _loadingModels = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan AI (BYOK)'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Simpan'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          const Text(
            'Pilih Provider AI Utama',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 8),
          SegmentedButton<AiProviderType>(
            segments: const [
              ButtonSegment(
                value: AiProviderType.gemini,
                icon: Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text('Gemini API'),
              ),
              ButtonSegment(
                value: AiProviderType.nineRouter,
                icon: Icon(Icons.hub_rounded, size: 18),
                label: Text('9Router / OpenAI'),
              ),
            ],
            selected: {_provider},
            onSelectionChanged: (v) => setState(() => _provider = v.first),
          ),

          const SizedBox(height: 16),

          if (_provider == AiProviderType.gemini) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Google AI Studio (Gemini Multimodal)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mendukung audio rapat panjang (.m4a) + foto whiteboard langsung dalam 1 panggilan. File audio yang diunggah lewat Files API otomatis langsung dihapus begitu MOM selesai diekstrak.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _geminiKeyCtrl,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        labelText: 'Gemini API Key',
                        hintText: 'AIzaSy...',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureKey
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Pilih Model Gemini:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...GeminiModelOptions.available.map(
                      (m) {
                        final selected = _geminiModel == m.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: selected
                              ? AppColors.primaryAccent(context)
                                  .withValues(alpha: 0.14)
                              : null,
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected
                                  ? AppColors.primaryAccent(context)
                                  : null,
                            ),
                            title: Text(
                              m.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              m.subtitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () => setState(() => _geminiModel = m.id),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '9Router / OpenAI-Compatible Gateway',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cocok untuk gateway lokal 9Router atau server LLM internal perusahaan.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nineUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Base URL Server',
                        hintText: 'http://192.168.1.10:20128/v1',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nineKeyCtrl,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        labelText: 'API Key / Token (Opsional jika lokal)',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureKey
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nineModelCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Nama Model / Combo',
                              hintText: 'contoh: gemini-4-hydrogen / gpt-4o',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _loadingModels ? null : _fetchNineModels,
                          icon: _loadingModels
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.cloud_download_outlined, size: 18),
                          label: const Text('Muat'),
                        ),
                      ],
                    ),
                    if (_fetchedNineModels.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _fetchedNineModels.take(16).map((m) {
                          return ChoiceChip(
                            label: Text(m, style: const TextStyle(fontSize: 11.5)),
                            selected: _nineModelCtrl.text.trim() == m,
                            onSelected: (_) =>
                                setState(() => _nineModelCtrl.text = m),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nineFastModelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Model Cepat — Follow-Up WA & Brief (Opsional)',
                        hintText: 'Kosongkan untuk sama dgn model utama (mis. sihemat-fast)',
                      ),
                    ),
                    if (_fetchedNineModels.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text(
                              'Sama dgn Utama',
                              style: TextStyle(fontSize: 11),
                            ),
                            selected: _nineFastModelCtrl.text.trim().isEmpty,
                            onSelected: (_) =>
                                setState(() => _nineFastModelCtrl.clear()),
                          ),
                          ..._fetchedNineModels.take(12).map((m) {
                            return ChoiceChip(
                              label: Text(m, style: const TextStyle(fontSize: 11)),
                              selected: _nineFastModelCtrl.text.trim() == m,
                              onSelected: (_) =>
                                  setState(() => _nineFastModelCtrl.text = m),
                            );
                          }),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Mode Pemrosesan Audio di 9Router:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<NineRouterAudioMode>(
                      initialValue: _nineAudioMode,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: NineRouterAudioMode.auto,
                          child: Text('Otomatis: input_audio → STT (Rekomendasi)'),
                        ),
                        DropdownMenuItem(
                          value: NineRouterAudioMode.directAudio,
                          child: Text('Langsung: input_audio multimodal'),
                        ),
                        DropdownMenuItem(
                          value: NineRouterAudioMode.whisperThenLlm,
                          child: Text('2 Tahap: /audio/transcriptions → LLM'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _nineAudioMode = v);
                      },
                    ),
                    if (_nineAudioMode != NineRouterAudioMode.directAudio) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _nineSttModelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Model STT (Endpoint /audio/transcriptions)',
                          hintText: 'whisper-1 atau groq/whisper-large-v3',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Tip: Jika Anda juga mengisi Gemini API Key di tab Gemini API, mode Otomatis akan otomatis memakai Gemini sebagai cadangan bila model 9Router tidak mendukung audio.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _testing ? null : _testConnection,
                  icon: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering_rounded),
                  label: const Text('Tes Koneksi'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Simpan Setelan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
