import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/security/secure_storage_service.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/gemini_mom_client.dart';
import 'package:notula_ai/features/ai_engine/nine_router_mom_client.dart';

class MomAiOrchestrator {
  MomAiOrchestrator({
    required this.keyStore,
    GeminiMomClient? geminiClient,
    NineRouterMomClient? nineRouterClient,
  })  : _gemini = geminiClient ?? GeminiMomClient(),
        _nineRouter = nineRouterClient ?? NineRouterMomClient();

  final SecureKeyStore keyStore;
  final GeminiMomClient _gemini;
  final NineRouterMomClient _nineRouter;

  Future<AiConfig> loadConfig() async {
    final providerRaw = await keyStore.read(StorageKeys.aiProvider);
    final geminiKey = await keyStore.read(StorageKeys.geminiApiKey) ?? '';
    final geminiModel = await keyStore.read(StorageKeys.geminiModel) ??
        GeminiModelOptions.hydrogen;
    final nineUrl = await keyStore.read(StorageKeys.nineRouterBaseUrl) ??
        NineRouterMomClient.defaultBaseUrl;
    final nineKey = await keyStore.read(StorageKeys.nineRouterApiKey) ?? '';
    final nineModel = await keyStore.read(StorageKeys.nineRouterModel) ?? '';
    final nineFastModel =
        await keyStore.read(StorageKeys.nineRouterFastModel) ?? '';
    final audioModeRaw = await keyStore.read(StorageKeys.nineRouterAudioMode);
    final sttModel =
        await keyStore.read(StorageKeys.nineRouterSttModel) ?? 'whisper-1';

    final parsedAudioMode = switch (audioModeRaw) {
      'direct_audio' => NineRouterAudioMode.directAudio,
      'whisper_then_llm' => NineRouterAudioMode.whisperThenLlm,
      _ => NineRouterAudioMode.auto,
    };

    return AiConfig(
      provider: providerRaw == 'nine_router'
          ? AiProviderType.nineRouter
          : AiProviderType.gemini,
      geminiApiKey: geminiKey,
      geminiModel:
          geminiModel.isEmpty ? GeminiModelOptions.hydrogen : geminiModel,
      nineRouterBaseUrl: nineUrl,
      nineRouterApiKey: nineKey,
      nineRouterModel: nineModel,
      nineRouterFastModel: nineFastModel,
      nineRouterAudioMode: parsedAudioMode,
      nineRouterSttModel: sttModel.isEmpty ? 'whisper-1' : sttModel,
    );
  }

  Future<void> saveConfig(AiConfig config) async {
    await keyStore.write(
      StorageKeys.aiProvider,
      config.provider == AiProviderType.nineRouter ? 'nine_router' : 'gemini',
    );
    await keyStore.write(StorageKeys.geminiApiKey, config.geminiApiKey.trim());
    await keyStore.write(StorageKeys.geminiModel, config.geminiModel.trim());
    await keyStore.write(
      StorageKeys.nineRouterBaseUrl,
      config.nineRouterBaseUrl.trim(),
    );
    await keyStore.write(
      StorageKeys.nineRouterApiKey,
      config.nineRouterApiKey.trim(),
    );
    await keyStore.write(
      StorageKeys.nineRouterModel,
      config.nineRouterModel.trim(),
    );
    await keyStore.write(
      StorageKeys.nineRouterFastModel,
      config.nineRouterFastModel.trim(),
    );
    final audioModeStr = switch (config.nineRouterAudioMode) {
      NineRouterAudioMode.directAudio => 'direct_audio',
      NineRouterAudioMode.whisperThenLlm => 'whisper_then_llm',
      NineRouterAudioMode.auto => 'auto',
    };
    await keyStore.write(StorageKeys.nineRouterAudioMode, audioModeStr);
    await keyStore.write(
      StorageKeys.nineRouterSttModel,
      config.nineRouterSttModel.trim().isEmpty
          ? 'whisper-1'
          : config.nineRouterSttModel.trim(),
    );
  }

  Future<List<String>> listNineRouterModels({
    required String baseUrl,
    required String apiKey,
  }) {
    return _nineRouter.fetchAvailableModels(baseUrl: baseUrl, apiKey: apiKey);
  }

  Future<String> testConnection(AiConfig config) {
    if (config.provider == AiProviderType.gemini) {
      return _gemini.testConnection(
        apiKey: config.geminiApiKey,
        model: config.geminiModel,
      );
    }
    return _nineRouter.testConnection(
      baseUrl: config.nineRouterBaseUrl,
      apiKey: config.nineRouterApiKey,
      model: config.nineRouterModel,
    );
  }

  Future<ExtractedMomResult> extractMom({
    required DateTime heldAt,
    required String initialTitle,
    required String templateType,
    required String captureMode,
    required List<PeopleTableData> directoryPeople,
    List<String> selectedParticipantIds = const [],
    List<MeetingBookmarksTableData> bookmarks = const [],
    List<MeetingMediaTableData> audioMedia = const [],
    List<MeetingMediaTableData> imageMedia = const [],
    String manualNotes = '',
    String regenerationInstruction = '',
    String previousMomContext = '',
    void Function(String stepMessage)? onProgress,
  }) async {
    final config = await loadConfig();
    if (!config.isConfigured) {
      throw const AiException(
        'Konfigurasi AI belum diatur. Buka tab Pengaturan → Pengaturan AI untuk memasukkan Gemini API Key atau 9Router.',
      );
    }

    final voiceRefs = await _loadVoiceReferenceSamples(
      directoryPeople: directoryPeople,
      selectedParticipantIds: selectedParticipantIds,
    );

    final systemPrompt = buildMomSystemInstruction(templateType);
    final textPrompt = buildMomUserPrompt(
      heldAt: heldAt,
      initialTitle: initialTitle,
      templateType: templateType,
      captureMode: captureMode,
      directoryPeople: directoryPeople,
      voiceRefNames: voiceRefs.map((v) => v.person.name).toList(),
      bookmarks: bookmarks,
      manualNotes: manualNotes,
      regenerationInstruction: regenerationInstruction,
      previousMomContext: previousMomContext,
    );

    if (config.provider == AiProviderType.gemini) {
      return _extractViaGemini(
        config: config,
        systemPrompt: systemPrompt,
        textPrompt: textPrompt,
        voiceRefs: voiceRefs,
        audioMedia: audioMedia,
        imageMedia: imageMedia,
        fallbackTitle: initialTitle,
        fallbackCategory: templateType,
        onProgress: onProgress,
      );
    }

    return _extractViaNineRouter(
      config: config,
      systemPrompt: systemPrompt,
      textPrompt: textPrompt,
      voiceRefs: voiceRefs,
      audioMedia: audioMedia,
      imageMedia: imageMedia,
      fallbackTitle: initialTitle,
      fallbackCategory: templateType,
      onProgress: onProgress,
    );
  }

  /// Loads up to 8 short reference voice clips (max 650 KB each) from Directory
  /// contacts so multimodal AI can match speakers by voiceprint timbre.
  Future<List<({PeopleTableData person, Uint8List bytes, String mimeType})>>
      _loadVoiceReferenceSamples({
    required List<PeopleTableData> directoryPeople,
    required List<String> selectedParticipantIds,
  }) async {
    final selectedSet = selectedParticipantIds.toSet();
    final withSamples = directoryPeople
        .where((p) => p.voiceSamplePath.trim().isNotEmpty)
        .toList()
      ..sort((a, b) {
        final aSel = selectedSet.contains(a.id) ? 0 : 1;
        final bSel = selectedSet.contains(b.id) ? 0 : 1;
        if (aSel != bSel) return aSel.compareTo(bSel);
        if (a.isSelf != b.isSelf) return a.isSelf ? -1 : 1;
        final aBod = a.role == 'BOD' ? 0 : 1;
        final bBod = b.role == 'BOD' ? 0 : 1;
        return aBod.compareTo(bBod);
      });

    final refs =
        <({PeopleTableData person, Uint8List bytes, String mimeType})>[];
    for (final p in withSamples.take(8)) {
      try {
        final f = File(p.voiceSamplePath);
        if (!await f.exists()) continue;
        final len = await f.length();
        if (len <= 0 || len > 700 * 1024) continue;
        final ext = f.path.split('.').last.toLowerCase();
        final mime = switch (ext) {
          'mp3' => 'audio/mp3',
          'wav' => 'audio/wav',
          'ogg' || 'opus' => 'audio/ogg',
          'aac' => 'audio/aac',
          _ => 'audio/m4a',
        };
        refs.add((person: p, bytes: await f.readAsBytes(), mimeType: mime));
      } catch (_) {}
    }
    return refs;
  }

  Future<ExtractedMomResult> _extractViaGemini({
    required AiConfig config,
    required String systemPrompt,
    required String textPrompt,
    List<({PeopleTableData person, Uint8List bytes, String mimeType})> voiceRefs =
        const [],
    required List<MeetingMediaTableData> audioMedia,
    required List<MeetingMediaTableData> imageMedia,
    required String fallbackTitle,
    required String fallbackCategory,
    void Function(String stepMessage)? onProgress,
  }) async {
    final inputParts = <Map<String, dynamic>>[
      {'type': 'text', 'text': textPrompt},
    ];
    final uploadedFileNames = <String>[];

    try {
      // Interleave tiny voiceprint reference clips before the main meeting audio
      if (voiceRefs.isNotEmpty && audioMedia.isNotEmpty) {
        onProgress?.call(
          'Memuat ${voiceRefs.length} profil suara peserta untuk pengenalan pembicara...',
        );
        inputParts.add({
          'type': 'text',
          'text':
              '=== REFERENSI PROFIL SUARA PESERTA (Gunakan warna/karakter suara ini untuk mengenali siapa yang berbicara di audio rapat utama) ===',
        });
        for (var i = 0; i < voiceRefs.length; i++) {
          final v = voiceRefs[i];
          inputParts.add({
            'type': 'text',
            'text':
                'Contoh Suara #${i + 1}: Nama="${v.person.name}", Peran="${AppFormatters.roleLabel(v.person.role)}", Dept="${v.person.department}"${v.person.isSelf ? ' [PENGGUNA APP / SAYA]' : ''}',
          });
          inputParts.add({
            'type': 'audio',
            'data': base64Encode(v.bytes),
            'mime_type': v.mimeType,
          });
        }
        inputParts.add({
          'type': 'text',
          'text':
              '=== AKHIR REFERENSI SUARA. BERIKUT ADALAH REKAMAN AUDIO RAPAT UTAMA ===',
        });
      }

      for (var i = 0; i < audioMedia.length; i++) {
        final media = audioMedia[i];
        final file = File(media.localPath);
        if (!await file.exists()) continue;
        final size = await file.length();
        final mime = media.mimeType.isEmpty ? 'audio/m4a' : media.mimeType;
        final audioLabel = media.caption.trim().isNotEmpty
            ? '=== AUDIO #${i + 1}: ${media.caption.trim()} ==='
            : (i == 0
                ? '=== AUDIO #1: REKAMAN UTAMA RAPAT ==='
                : '=== AUDIO #${i + 1}: REKAMAN / VOICE NOTE TAMBAHAN ===');
        inputParts.add({'type': 'text', 'text': audioLabel});

        if (size > GeminiMomClient.inlineAudioLimitBytes) {
          onProgress?.call(
            'Mengunggah rekaman audio #${i + 1} (${AppFormatters.fileSize(size)}) ke Gemini Files API...',
          );
          final uploaded = await _gemini.uploadFile(
            apiKey: config.geminiApiKey,
            file: file,
            mimeType: mime,
            displayName: 'notula_meeting_${media.id}',
          );
          if (uploaded.name.isNotEmpty) {
            uploadedFileNames.add(uploaded.name);
          }
          inputParts.add({
            'type': 'audio',
            'uri': uploaded.uri,
            'mime_type': uploaded.mimeType,
          });
        } else {
          onProgress?.call('Menyiapkan audio #${i + 1} untuk analisa detail & MOM...');
          final bytes = await file.readAsBytes();
          inputParts.add({
            'type': 'audio',
            'data': base64Encode(bytes),
            'mime_type': mime,
          });
        }
      }

      for (var i = 0; i < imageMedia.length; i++) {
        final media = imageMedia[i];
        final file = File(media.localPath);
        if (!await file.exists()) continue;
        final bytes = await file.readAsBytes();
        if (media.caption.trim().isNotEmpty) {
          inputParts.add({
            'type': 'text',
            'text': '=== FOTO LAMPIRAN #${i + 1}: ${media.caption.trim()} ===',
          });
        }
        inputParts.add({
          'type': 'image',
          'data': base64Encode(bytes),
          'mime_type': media.mimeType.isEmpty ? 'image/jpeg' : media.mimeType,
        });
      }

      onProgress?.call(
        'AI sedang menganalisa detail revisi, suara peserta & menyusun MOM...',
      );
      final raw = await _gemini.createInteraction(
        apiKey: config.geminiApiKey,
        model: config.geminiModel,
        input: inputParts,
        systemInstruction: systemPrompt,
        jsonSchema: MomJsonSchemas.momExtractionSchema,
        maxOutputTokens: 12000,
      );

      return ExtractedMomResult.parseFromModelText(
        raw,
        fallbackTitle: fallbackTitle,
        fallbackCategory: fallbackCategory,
      );
    } finally {
      for (final fileName in uploadedFileNames) {
        await _gemini.deleteUploadedFile(
          apiKey: config.geminiApiKey,
          fileName: fileName,
        );
      }
    }
  }

  Future<ExtractedMomResult> _extractViaNineRouter({
    required AiConfig config,
    required String systemPrompt,
    required String textPrompt,
    List<({PeopleTableData person, Uint8List bytes, String mimeType})> voiceRefs =
        const [],
    required List<MeetingMediaTableData> audioMedia,
    required List<MeetingMediaTableData> imageMedia,
    required String fallbackTitle,
    required String fallbackCategory,
    void Function(String stepMessage)? onProgress,
  }) async {
    final images = <({Uint8List bytes, String mimeType})>[];
    for (final media in imageMedia) {
      final file = File(media.localPath);
      if (!await file.exists()) continue;
      images.add((
        bytes: await file.readAsBytes(),
        mimeType: media.mimeType.isEmpty ? 'image/jpeg' : media.mimeType,
      ));
    }

    Future<ExtractedMomResult> runDirectAudio(
      List<MeetingMediaTableData> validAudios,
    ) async {
      onProgress?.call(
        'Mengirim ${validAudios.length} audio langsung ke model 9Router (${config.nineRouterModel})...',
      );
      final attachments =
          <({Uint8List bytes, String format, String label})>[];
      for (var i = 0; i < validAudios.length; i++) {
        final media = validAudios[i];
        final audioFile = File(media.localPath);
        final ext = audioFile.path.split('.').last.toLowerCase();
        final fmt = switch (ext) {
          'mp3' => 'mp3',
          'wav' => 'wav',
          'aac' => 'aac',
          'ogg' => 'ogg',
          'flac' => 'flac',
          _ => 'm4a',
        };
        final label = media.caption.trim().isNotEmpty
            ? 'Audio #${i + 1} (${media.caption.trim()}):'
            : (i == 0
                ? 'Audio #1 (Rekaman Utama Rapat):'
                : 'Audio #${i + 1} (Voice Note Tambahan):');
        attachments.add((
          bytes: await audioFile.readAsBytes(),
          format: fmt,
          label: label,
        ));
      }
      final startAt = DateTime.now();
      var lastReportedChars = 0;
      final raw = await _nineRouter.createChatCompletion(
        baseUrl: config.nineRouterBaseUrl,
        apiKey: config.nineRouterApiKey,
        model: config.nineRouterModel,
        userText: textPrompt,
        systemInstruction: systemPrompt,
        images: images,
        audioAttachments: attachments,
        jsonSchema: MomJsonSchemas.momExtractionSchema,
        maxTokens: 6144,
        reasoningEffort: 'low',
        onPartialText: (partial) {
          if (partial.length - lastReportedChars >= 240) {
            lastReportedChars = partial.length;
            final sec = DateTime.now().difference(startAt).inSeconds;
            onProgress?.call(
              'AI menyusun MOM... (${partial.length} karakter • ${sec}d)',
            );
          }
        },
      );
      return ExtractedMomResult.parseFromModelText(
        raw,
        fallbackTitle: fallbackTitle,
        fallbackCategory: fallbackCategory,
      );
    }

    Future<ExtractedMomResult> runWhisperThenLlm(
      List<MeetingMediaTableData> validAudios,
    ) async {
      onProgress?.call('Mentranskripsi audio lewat endpoint STT 9Router...');
      final transcriptBuffer = StringBuffer();
      for (var i = 0; i < validAudios.length; i++) {
        final media = validAudios[i];
        final f = File(media.localPath);
        final text = await _nineRouter.transcribeAudio(
          baseUrl: config.nineRouterBaseUrl,
          apiKey: config.nineRouterApiKey,
          audioFile: f,
          sttModel: config.nineRouterSttModel,
          mimeType: media.mimeType.isEmpty ? 'audio/mp4' : media.mimeType,
        );
        if (text.isNotEmpty) {
          final label = media.caption.trim().isNotEmpty
              ? '[Audio #${i + 1} — ${media.caption.trim()}]'
              : (i == 0
                  ? '[Audio #1 — Rekaman Utama Rapat]'
                  : '[Audio #${i + 1} — Voice Note Tambahan]');
          transcriptBuffer.writeln(label);
          transcriptBuffer.writeln(text);
          transcriptBuffer.writeln();
        }
      }
      final effectivePrompt = transcriptBuffer.isNotEmpty
          ? '$textPrompt\n\n=== TRANSKRIP AUDIO RAPAT ===\n${transcriptBuffer.toString().trim()}'
          : textPrompt;

      onProgress?.call('AI 9Router sedang menyusun MOM & rincian revisi...');
      final startAt = DateTime.now();
      var lastReportedChars = 0;
      final raw = await _nineRouter.createChatCompletion(
        baseUrl: config.nineRouterBaseUrl,
        apiKey: config.nineRouterApiKey,
        model: config.nineRouterModel,
        userText: effectivePrompt,
        systemInstruction: systemPrompt,
        images: images,
        jsonSchema: MomJsonSchemas.momExtractionSchema,
        maxTokens: 6144,
        reasoningEffort: 'low',
        onPartialText: (partial) {
          if (partial.length - lastReportedChars >= 240) {
            lastReportedChars = partial.length;
            final sec = DateTime.now().difference(startAt).inSeconds;
            onProgress?.call(
              'AI menyusun MOM... (${partial.length} karakter • ${sec}d)',
            );
          }
        },
      );
      return ExtractedMomResult.parseFromModelText(
        raw,
        fallbackTitle: fallbackTitle,
        fallbackCategory: fallbackCategory,
      );
    }

    final validAudios = <MeetingMediaTableData>[];
    for (final media in audioMedia) {
      if (await File(media.localPath).exists()) {
        validAudios.add(media);
      }
    }

    // No audio attached (photos or text notes only)
    if (validAudios.isEmpty) {
      onProgress?.call('AI 9Router sedang menyusun MOM & Action Items...');
      final startAt = DateTime.now();
      var lastReportedChars = 0;
      final raw = await _nineRouter.createChatCompletion(
        baseUrl: config.nineRouterBaseUrl,
        apiKey: config.nineRouterApiKey,
        model: config.nineRouterModel,
        userText: textPrompt,
        systemInstruction: systemPrompt,
        images: images,
        jsonSchema: MomJsonSchemas.momExtractionSchema,
        maxTokens: 6144,
        reasoningEffort: 'low',
        onPartialText: (partial) {
          if (partial.length - lastReportedChars >= 240) {
            lastReportedChars = partial.length;
            final sec = DateTime.now().difference(startAt).inSeconds;
            onProgress?.call(
              'AI menyusun MOM... (${partial.length} karakter • ${sec}d)',
            );
          }
        },
      );
      return ExtractedMomResult.parseFromModelText(
        raw,
        fallbackTitle: fallbackTitle,
        fallbackCategory: fallbackCategory,
      );
    }

    if (config.nineRouterAudioMode == NineRouterAudioMode.directAudio) {
      return runDirectAudio(validAudios);
    }

    if (config.nineRouterAudioMode == NineRouterAudioMode.whisperThenLlm) {
      return runWhisperThenLlm(validAudios);
    }

    // AUTO mode (default): try direct `input_audio` on user's chosen model first
    // (works with Gemini/GPT-4o-audio Combos without needing a separate Whisper key!).
    // If rejected, fall back to `/v1/audio/transcriptions` -> LLM, and if Gemini API Key
    // is also configured as backup, inform clearly!
    try {
      return await runDirectAudio(validAudios);
    } on AiException catch (directErr) {
      onProgress?.call(
        'Model chat menolak input_audio, mencoba transkripsi STT 9Router...',
      );
      try {
        return await runWhisperThenLlm(validAudios);
      } on AiException catch (sttErr) {
        // Optional seamless backup: if user also saved a Gemini API Key, use it for audio!
        if (config.geminiApiKey.trim().isNotEmpty) {
          onProgress?.call(
            '9Router tidak mendukung audio — beralih otomatis ke Gemini Multimodal...',
          );
          return _extractViaGemini(
            config: config,
            systemPrompt: systemPrompt,
            textPrompt: textPrompt,
            voiceRefs: voiceRefs,
            audioMedia: audioMedia,
            imageMedia: imageMedia,
            fallbackTitle: fallbackTitle,
            fallbackCategory: fallbackCategory,
            onProgress: onProgress,
          );
        }
        throw AiException(
          '9Router tidak dapat memproses audio langsung maupun via STT.\n'
          '• Direct audio (${config.nineRouterModel}): ${directErr.message}\n'
          '• STT (${config.nineRouterSttModel}): ${sttErr.message}\n\n'
          'Solusi cepat: Pilih model multimodal audio (mis. Gemini) di 9Router, atau isi juga Gemini API Key di Pengaturan AI agar audio otomatis diproses dengan Gemini.',
          statusCode: sttErr.statusCode ?? directErr.statusCode,
        );
      }
    }
  }

  Future<String> composeFollowUpMessage({
    required ActionItemWithContext item,
    required String tone,
    String managerName = '',
    CancelToken? cancelToken,
    void Function(String partialText)? onPartialText,
    void Function(String errorMessage)? onErrorFallback,
  }) async {
    final config = await loadConfig();
    if (!config.isConfigured) {
      return buildOfflineFollowUpTemplate(
        item: item,
        tone: tone,
        managerName: managerName,
      );
    }

    final meetingTitle = item.meeting?.title ?? 'rapat sebelumnya';
    final meetingDate = item.meeting != null
        ? AppFormatters.shortDate(item.meeting!.heldAt)
        : '';
    final dueLabel = item.action.dueDate != null
        ? AppFormatters.fullDate(item.action.dueDate!)
        : 'segera';
    final toneDesc = switch (tone) {
      'FIRM' =>
        'Tegas, lugas, dan profesional (deadline dekat/terlambat), tetap sopan antar-manager.',
      'BOD_UPDATE' =>
        'Update eksekutif sangat ringkas & sopan untuk level BOD/Direksi.',
      _ =>
        'Kolaboratif, hangat, dan profesional untuk rekan sesama Manager.',
    };

    final prompt = '''
Tulis 1 pesan WhatsApp singkat (maks. 4-5 baris) Bahasa Indonesia korporat siap kirim. Tanpa subjek, tanpa tanda kutip pembungkus, langsung isi pesannya saja.
Nada: $toneDesc
PIC: ${item.displayPicName}${item.displayDepartment.isNotEmpty ? ' (${item.displayDepartment})' : ''}
Rapat: "$meetingTitle"${meetingDate.isNotEmpty ? ' ($meetingDate)' : ''}
Tugas: ${item.action.title}${item.action.detail.isNotEmpty ? ' — ${item.action.detail}' : ''}
Tenggat: $dueLabel | Status: ${AppFormatters.statusLabel(item.action.status)} | Follow-up ke-${item.followUpCount + 1}${managerName.isNotEmpty ? '\nPengirim: $managerName' : ''}
''';

    try {
      return await _runSimpleTextPrompt(
        config: config,
        prompt: prompt,
        maxTokens: 450,
        reasoningEffort: 'none',
        receiveTimeout: const Duration(seconds: 30),
        cancelToken: cancelToken,
        onPartialText: onPartialText,
      );
    } catch (e) {
      if (cancelToken?.isCancelled == true) {
        rethrow;
      }
      onErrorFallback?.call(e.toString());
      return buildOfflineFollowUpTemplate(
        item: item,
        tone: tone,
        managerName: managerName,
      );
    }
  }

  static String buildOfflineFollowUpTemplate({
    required ActionItemWithContext item,
    required String tone,
    String managerName = '',
  }) {
    final pic = item.displayPicName;
    final meetingTitle = item.meeting?.title ?? 'rapat kita';
    final meetingDate = item.meeting != null
        ? ' (${AppFormatters.shortDate(item.meeting!.heldAt)})'
        : '';
    final dueText = item.action.dueDate != null
        ? AppFormatters.shortDate(item.action.dueDate!)
        : 'sesuai kesepakatan';
    final badge = AppFormatters.deadlineBadge(item.action.dueDate);

    if (tone == 'BOD_UPDATE') {
      return 'Selamat pagi/siang Bapak/Ibu $pic,\n\n'
          'Izin menyampaikan update terkait arahan pada *$meetingTitle*$meetingDate mengenai:\n'
          '• *${item.action.title}* (Target: $dueText)\n\n'
          'Mohon arahan lebih lanjut apabila ada penyesuaian sebelum tenggat tersebut. Terima kasih.'
          '${managerName.isNotEmpty ? '\n— $managerName' : ''}';
    }

    if (tone == 'FIRM') {
      final urgency = badge.isOverdue
          ? 'yang saat ini telah melewati tenggat ($dueText)'
          : 'dengan target *$dueText*';
      return 'Halo $pic,\n\n'
          'Izin follow-up kembali hasil *$meetingTitle*$meetingDate untuk poin:\n'
          '• *${item.action.title}* $urgency.\n\n'
          'Mohon update progres terkininya hari ini agar bisa kami laporkan/sinkronkan sebelum rapat berikutnya. Terima kasih.';
    }

    return 'Halo $pic,\n\n'
        'Izin follow-up santai hasil *$meetingTitle*$meetingDate terkait:\n'
        '• *${item.action.title}* (target: $dueText).\n\n'
        'Bagaimana progresnya sejauh ini? Kabari jika ada hal dari tim kami yang perlu dibantu agar lancar. Terima kasih!';
  }

  Future<String> generatePreMeetingBrief({
    required String seriesName,
    required List<ActionItemWithContext> openActions,
    MeetingsTableData? lastMeeting,
  }) async {
    if (openActions.isEmpty && lastMeeting == null) {
      return 'Belum ada riwayat rapat atau Action Item terbuka di seri "$seriesName". Siap memulai rapat baru dengan bersih!';
    }

    final lines = StringBuffer();
    if (lastMeeting != null) {
      lines.writeln(
        'Rapat terakhir: ${lastMeeting.title} (${AppFormatters.shortDate(lastMeeting.heldAt)})',
      );
      if (lastMeeting.executiveSummary.isNotEmpty) {
        lines.writeln('Ringkasan terakhir: ${lastMeeting.executiveSummary}');
      }
    }
    lines.writeln('Action Item yang MASIH TERBUKA / TERLAMBAT:');
    for (final a in openActions) {
      final badge = AppFormatters.deadlineBadge(a.action.dueDate);
      lines.writeln(
        '- [${badge.label}] ${a.action.title} | PIC: ${a.displayPicName} (${a.displayDepartment}) | Status: ${a.action.status} | Follow-up: ${a.followUpCount}x',
      );
    }

    final config = await loadConfig();
    if (!config.isConfigured) {
      return _offlinePreMeetingBrief(seriesName, openActions, lastMeeting);
    }

    final prompt = '''
Anda adalah asisten eksekutif seorang Manager yang akan segera masuk ke ruang rapat "$seriesName".
Susun "Contekan Pembuka Rapat (Pre-Meeting Brief)" dalam Bahasa Indonesia yang tajam, singkat, dan langsung bisa dibacakan di 5 menit pertama rapat:
1. Ringkasan singkat status tindak lanjut sebelumnya.
2. Daftar poin prioritas yang WAJIB ditagih (urutkan dari yang paling terlambat / berdampak tinggi).
3. 3-5 pertanyaan tindak lanjut yang sopan namun tegas untuk tiap PIC/Departemen.

Data historis:
${lines.toString()}
''';

    try {
      return await _runSimpleTextPrompt(config: config, prompt: prompt);
    } catch (_) {
      return _offlinePreMeetingBrief(seriesName, openActions, lastMeeting);
    }
  }

  String _offlinePreMeetingBrief(
    String seriesName,
    List<ActionItemWithContext> openActions,
    MeetingsTableData? lastMeeting,
  ) {
    final buf = StringBuffer();
    buf.writeln('PRE-MEETING BRIEF — $seriesName');
    if (lastMeeting != null) {
      buf.writeln(
        'Rapat terakhir: ${lastMeeting.title} (${AppFormatters.shortDate(lastMeeting.heldAt)})',
      );
    }
    final overdue =
        openActions.where((a) => a.isOverdueAt(DateTime.now())).toList();
    buf.writeln(
      '\nRingkasan: ${openActions.length} tugas masih terbuka (${overdue.length} terlambat).',
    );
    buf.writeln('\nPoin wajib ditagih di awal rapat:');
    for (var i = 0; i < openActions.length; i++) {
      final a = openActions[i];
      final badge = AppFormatters.deadlineBadge(a.action.dueDate);
      buf.writeln(
        '${i + 1}. ${a.action.title} — PIC: ${a.displayPicName} [${badge.label}]',
      );
    }
    return buf.toString().trim();
  }

  Future<String> askMeetingMemory({
    required String question,
    required List<MeetingDetailBundle> meetings,
  }) async {
    final config = await loadConfig();
    if (!config.isConfigured) {
      throw const AiException(
        'Atur Gemini API Key atau 9Router di Pengaturan AI untuk menggunakan fitur Tanya Riwayat Rapat.',
      );
    }
    if (meetings.isEmpty) {
      return 'Belum ada data rapat tersimpan. Rekam atau buat MOM pertama Anda terlebih dahulu.';
    }

    final contextBuf = StringBuffer();
    for (final b in meetings.take(30)) {
      contextBuf.writeln(
        '=== [${b.meeting.momCode}] ${b.meeting.title} | ${AppFormatters.shortDate(b.meeting.heldAt)} | Kategori: ${b.meeting.templateType} ===',
      );
      if (b.meeting.executiveSummary.isNotEmpty) {
        contextBuf.writeln('Ringkasan: ${b.meeting.executiveSummary}');
      }
      final speakerData = SpeakerAnalysisResult.tryParseJsonString(
        b.meeting.speakerAnalysisJson,
      );
      if (speakerData != null && speakerData.speakers.isNotEmpty) {
        contextBuf.writeln(
          'Peserta Terdeteksi (${speakerData.effectiveCount} suara):',
        );
        for (final s in speakerData.speakers) {
          final dept = s.department.isNotEmpty ? ' (${s.department})' : '';
          contextBuf.writeln(
            '- ${s.displayName}$dept [${s.talkSharePercent}% bicara]: ${s.keyPoints.join('; ')}',
          );
        }
      }
      if (b.decisions.isNotEmpty) {
        contextBuf.writeln('Keputusan:');
        for (final d in b.decisions) {
          contextBuf.writeln('- ${d.content}');
        }
      }
      final revisions = DetailedRevisionItem.parseJsonString(
        b.meeting.detailedRevisionsJson,
      );
      if (revisions.isNotEmpty) {
        contextBuf.writeln('Rincian Revisi & Perubahan:');
        for (final r in revisions) {
          final before =
              r.beforeState.isNotEmpty ? ' (Sebelum: ${r.beforeState})' : '';
          contextBuf.writeln('- ${r.displayHeader}$before -> ${r.afterState}');
        }
      }
      if (b.actions.isNotEmpty) {
        contextBuf.writeln('Action Items:');
        for (final a in b.actions) {
          final due = a.action.dueDate != null
              ? AppFormatters.isoDate(a.action.dueDate!)
              : 'tanpa tenggat';
          contextBuf.writeln(
            '- ${a.action.title} | PIC: ${a.displayPicName} (${a.displayDepartment}) | Tenggat: $due | Status: ${a.action.status}',
          );
        }
      }
      contextBuf.writeln();
    }

    final prompt = '''
Jawab pertanyaan Manager berikut BERDASARKAN HANYA data riwayat rapat di bawah ini.
- Selalu sertakan sitasi kode & tanggal rapat (contoh: [MOM/2026/11/001 — 28 Nov 2026]).
- Jika informasi tidak ditemukan di riwayat rapat, katakan terus terang bahwa belum tercatat di MOM mana pun.
- Jawab padat, terstruktur dengan poin, dalam Bahasa Indonesia profesional.

Pertanyaan: $question

=== RIWAYAT MOM PERUSAHAAN ===
${contextBuf.toString()}
''';

    return _runSimpleTextPrompt(config: config, prompt: prompt);
  }

  Future<String> _runSimpleTextPrompt({
    required AiConfig config,
    required String prompt,
    int maxTokens = 1536,
    String reasoningEffort = 'low',
    Duration? receiveTimeout,
    CancelToken? cancelToken,
    void Function(String partialText)? onPartialText,
  }) async {
    if (config.provider == AiProviderType.gemini) {
      final res = await _gemini.createInteraction(
        apiKey: config.geminiApiKey,
        model: config.geminiModel,
        input: prompt,
        maxOutputTokens: maxTokens,
      );
      onPartialText?.call(res);
      return res;
    }
    return _nineRouter.createChatCompletion(
      baseUrl: config.nineRouterBaseUrl,
      apiKey: config.nineRouterApiKey,
      model: config.effectiveNineRouterFastModel,
      userText: prompt,
      maxTokens: maxTokens,
      reasoningEffort: reasoningEffort,
      receiveTimeout: receiveTimeout ?? const Duration(seconds: 45),
      cancelToken: cancelToken,
      onPartialText: onPartialText,
    );
  }

  static String buildMomSystemInstruction(String templateType) {
    final styleFocus = templateType == 'BOD'
        ? '''Gaya Template: RAPAT BOD (DIREKSI).
- Ringkasan eksekutif sangat padat, strategis, menyorot angka, keputusan, dan arahan BOD.
- Pisahkan jelas antara Keputusan Final (hal yang sudah disetujui BOD), Rincian Revisi/Perubahan (detail spesifikasi perubahan item per item), dan Action Item (tugas pelaksanaannya).'''
        : '''Gaya Template: KOORDINASI ANTAR-MANAGER (CROSS-DEPARTMENT).
- Soroti kesepakatan operasional antar-departemen, ketergantungan/handover, rincian revisi operasional item per item, dan PIC tunggal untuk setiap tugas.
- Catat isu lintas tim yang belum tuntas ke dalam risks_and_blockers atau parking_lot.''';

    return '''
Anda adalah Chief-of-Staff & Notulis Eksekutif profesional di perusahaan Indonesia yang sangat teliti dan presisi dalam menyusun Minutes of Meeting (MOM) dari rekaman audio rapat (Bahasa Indonesia, Inggris, maupun campuran keduanya), voice debrief, voice note tambahan, atau foto papan tulis/dokumen/form.

$styleFocus

ATURAN KETAT GRANULARITAS & DETAIL REVISI (WAJIB DIPATUHI — DILARANG TERLALU RINGKAS!):
1. JANGAN PERNAH menggeneralisasi atau merangkum poin revisi secara dangkal jika peserta menyebutkan rincian spesifik!
   - Contoh SALAH (terlalu umum): "Perbaikan Google Form" atau "Revisi SOP".
   - Contoh BENAR (granular & dapat langsung dieksekusi):
     • topic: "Google Form", item_ref: "Soal No. 1", before_state: "Format pertanyaan lama / isian biasa", after_state: "Diedit menjadi soal skala rating 1 s/d 10"
     • topic: "Google Form", item_ref: "Soal No. 2", before_state: "Menanyakan seluruh poin", after_state: "Dibuat hanya menanyakan terkait hal yang belum lengkap saja"
2. WAJIB pecah SETIAP butir revisi, koreksi, penambahan/penghapusan kolom, perubahan nomor soal/pasal/halaman, perubahan formulir, UI/UX, aturan, nominal, target, rentang skala (mis. 1 s/d 10), atau perubahan "dari X menjadi Y" ke dalam array `detailed_revisions` (1 objek per item/nomor yang direvisi!).
   - `topic`: Nama objek/dokumen/form/fitur/SOP yang direvisi (mis. "Google Form", "SOP QC", "RAB Server").
   - `item_ref`: Nomor/bagian spesifik (mis. "Soal No. 1", "Soal No. 2", "Halaman 4", "Kolom Status", "Pasal 5").
   - `before_state`: Kondisi/isi sebelumnya jika disebutkan (kosongkan `""` jika merupakan poin baru atau tidak disebut).
   - `after_state`: Perubahan menjadi apa / ketentuan final yang diminta secara lengkap dan persis.
   - `notes`: Alasan perubahan, syarat, atau pengecualian jika ada.
   - `pic_name`: PIC pelaksana revisi jika disebutkan.
3. Selain di `detailed_revisions`, pertahankan juga detail konkret tersebut di:
   - `action_items[].detail`: WAJIB tuliskan rincian spesifik butir apa saja yang harus dikerjakan/diubah (mis. "1) Soal no.1 ubah jadi rating 1-10; 2) Soal no.2 fokus pada hal yang belum lengkap"), JANGAN dibiarkan kosong bila pembicaraan memuat detail!
   - `key_decisions`: Sertakan ketentuan, angka, rentang, atau syarat konkret yang disepakati.
   - `speaker_analysis.speakers[].key_points`: Catat usulan/koreksi spesifik yang disampaikan tiap pembicara.

Aturan Ketat Ekstraksi & Pengenalan Suara Peserta (Speaker Diarization):
4. ANALISA SUARA PESERTA (`speaker_analysis`):
   - Dengarkan perbedaan warna suara, nada, gender, intonasi, dan pola bicara di audio rapat utama untuk menghitung jumlah peserta unik (`estimated_participant_count`).
   - Jika diberikan **Referensi Profil Suara Peserta**, cocokkan karakter suara pembicara di rapat utama dengan referensi tersebut (`match_confidence: "HIGH"` jika sangat cocok dari suara atau penyebutan nama jelas, `"MEDIUM"` jika diduga dari konteks/jabatan, `"LOW"` jika belum teridentifikasi).
   - Untuk pembicara yang tidak teridentifikasi namanya, beri label konsisten `"Pembicara 1"`, `"Pembicara 2"`, dst. dan jelaskan singkat karakter suaranya di `voice_characteristics` (mis. "Suara pria, membahas logistik gudang") agar Manager mudah memberi nama nanti.
   - Hitung estimasi persentase porsi bicara tiap peserta (`estimated_talk_share_percent`, total mendekati 100%).
   - Rangkum poin-poin pembahasan utama (`key_points`) dan sikap/komitmen (`stances_or_commitments`) masing-masing peserta secara objektif.
   - Pada `transcript_clean`, JANGAN menulis ulang transkrip penuh kata-per-kata agar respons cepat; cukup buat ringkasan kronologis padat per segmen topik (maksimal 8-12 poin singkat ber-timestamp, mis. `[00:03:12] Budi Santoso (IT): Memaparkan revisi Google Form soal no.1 & no.2`).
5. Setiap Action Item WAJIB konkret (dimulai kata kerja aksi, mis. "Revisi Google Form Evaluasi...", "Finalisasi RAB...").
6. Cocokkan nama PIC ke daftar Direktori Peserta yang diberikan bila cocok atau mirip (termasuk panggilan Pak/Bu/Mas/Mbak, alias, atau hasil pengenalan suara). Jika tugas adalah tanggung jawab pengguna ("Saya"), set `is_my_task: true`.
7. Konversikan tenggat waktu relatif ("Jumat depan", "akhir bulan", "H+3", "lusa", "besok") menjadi tanggal ISO pasti `YYYY-MM-DD` berdasarkan tanggal rapat yang diberikan. Jika benar-benar tidak disebut, isi string kosong `""`.
8. Bila terdapat **Instruksi Regenerate / Catatan / Foto / Voice Note Tambahan dari Manager**, ikuti instruksi tersebut sebagai PRIORITAS TINGGI dan gabungkan semua detail baru dengan informasi rapat yang sudah ada tanpa menghilangkan poin valid sebelumnya.
9. Jangan mengarang fakta, angka, jumlah pembicara, atau tenggat yang tidak ada di input.
10. Gunakan Bahasa Indonesia bisnis yang rapi, bersih, presisi, dan siap dibagikan ke BOD dan sesama Manager.
''';
  }

  static String buildMomUserPrompt({
    required DateTime heldAt,
    required String initialTitle,
    required String templateType,
    required String captureMode,
    required List<PeopleTableData> directoryPeople,
    List<String> voiceRefNames = const [],
    required List<MeetingBookmarksTableData> bookmarks,
    required String manualNotes,
    String regenerationInstruction = '',
    String previousMomContext = '',
  }) {
    final buf = StringBuffer();
    buf.writeln('=== METADATA RAPAT ===');
    buf.writeln(
      'Tanggal Rapat: ${AppFormatters.fullDate(heldAt)} (ISO: ${AppFormatters.isoDate(heldAt)})',
    );
    buf.writeln('Judul Awal: $initialTitle');
    buf.writeln('Mode Tangkap: ${AppFormatters.captureModeLabel(captureMode)}');
    buf.writeln('Template Target: $templateType');
    if (voiceRefNames.isNotEmpty) {
      buf.writeln(
        'Profil Suara Terlampir (${voiceRefNames.length} orang): ${voiceRefNames.join(', ')}',
      );
    }

    if (directoryPeople.isNotEmpty) {
      buf.writeln(
        '\n=== KAMUS DIREKTORI PESERTA / PIC (Gunakan nama persis ini jika cocok) ===',
      );
      for (final p in directoryPeople) {
        final selfTag = p.isSelf ? ' [INI SAYA / PENGGUNA APP]' : '';
        final aliasText = p.aliases.isNotEmpty ? ' | Alias: ${p.aliases}' : '';
        buf.writeln(
          '- ${p.name} | Jabatan: ${AppFormatters.roleLabel(p.role)} | Dept: ${p.department}$aliasText$selfTag',
        );
      }
    }

    if (bookmarks.isNotEmpty) {
      buf.writeln('\n=== PENANDA MOMEN PENTING (BOOKMARKS SAAT RAPAT) ===');
      for (final b in bookmarks) {
        buf.writeln(
          '- Menit ${AppFormatters.duration(b.offsetSec)} [${b.tag}] ${b.note}',
        );
      }
    }

    if (manualNotes.trim().isNotEmpty) {
      buf.writeln('\n=== CATATAN / TEKS RAPAT ===');
      buf.writeln(manualNotes.trim());
    }

    if (previousMomContext.trim().isNotEmpty) {
      buf.writeln(
        '\n=== KONTEKS MOM SEBELUMNYA (Pertahankan poin valid & sempurnakan dengan detail/lampiran baru) ===',
      );
      buf.writeln(previousMomContext.trim());
    }

    if (regenerationInstruction.trim().isNotEmpty) {
      buf.writeln(
        '\n=== INSTRUKSI KHUSUS REGENERATE MOM DARI MANAGER (PRIORITAS TINGGI) ===',
      );
      buf.writeln(regenerationInstruction.trim());
    }

    buf.writeln(
      '\nAnalisa SELURUH input (semua audio, foto whiteboard/dokumen, catatan, dan instruksi di atas) lalu hasilkan JSON MOM terstruktur sesuai skema. Pastikan setiap poin revisi spesifik ("dari apa menjadi apa", nomor soal/pasal/item, rentang angka, syarat) tercatat lengkap di `detailed_revisions` dan `action_items[].detail`.',
    );
    return buf.toString();
  }
}
