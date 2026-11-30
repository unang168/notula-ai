import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';
import 'package:notula_ai/features/meetings/meeting_detail_screen.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_service.dart';

class WifiSyncScreen extends ConsumerStatefulWidget {
  const WifiSyncScreen({
    super.key,
    this.initialTab = 0,
    this.preselectedMeetingIds = const {},
    this.initialTransferMode = WifiSyncTransferMode.momAndAudio,
  });

  final int initialTab;
  final Set<String> preselectedMeetingIds;
  final WifiSyncTransferMode initialTransferMode;

  @override
  ConsumerState<WifiSyncScreen> createState() => _WifiSyncScreenState();
}

class _WifiSyncScreenState extends ConsumerState<WifiSyncScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Network state
  List<String> _localIps = const [];
  bool _checkingWifi = true;

  // Host (Send) state
  late final Set<String> _selectedSendIds;
  late WifiSyncTransferMode _transferMode;
  bool _includePhotos = true;
  bool _includePrivateItems = false;
  WifiSyncHostServer? _hostServer;
  StreamSubscription<String>? _hostLogSub;
  final List<String> _hostLogs = [];
  bool _hasLockSuppression = false;

  // Client (Receive) state
  WifiSyncDiscoveryScanner? _scanner;
  StreamSubscription<List<WifiSyncPeer>>? _peersSub;
  List<WifiSyncPeer> _discoveredPeers = const [];
  final _manualAddressCtrl = TextEditingController();
  final _syncClient = WifiSyncClient();
  bool _isConnectingPeer = false;
  bool _isPulling = false;
  String _pullStatus = '';

  @override
  void initState() {
    super.initState();
    _selectedSendIds = Set<String>.from(widget.preselectedMeetingIds);
    _transferMode = widget.initialTransferMode;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _tabController.addListener(_onTabChanged);
    _refreshLocalWifi();
    if (_tabController.index == 1) {
      _startScanning();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _hostLogSub?.cancel();
    _peersSub?.cancel();
    _hostServer?.dispose();
    _scanner?.dispose();
    _syncClient.close();
    _manualAddressCtrl.dispose();
    _setLockSuppression(false);
    super.dispose();
  }

  void _setLockSuppression(bool active) {
    if (active == _hasLockSuppression) return;
    _hasLockSuppression = active;
    final notifier = ref.read(suppressAutoLockProvider.notifier);
    if (active) {
      notifier.acquire();
    } else {
      notifier.release();
    }
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    if (_tabController.index == 1) {
      _startScanning();
    } else {
      _stopScanning();
    }
  }

  Future<void> _refreshLocalWifi() async {
    setState(() => _checkingWifi = true);
    final ips = await WifiNetworkHelper.detectLocalIpv4Addresses();
    if (!mounted) return;
    setState(() {
      _localIps = ips;
      _checkingWifi = false;
    });
  }

  // ===================== HOST (SEND) ACTIONS =====================

  Future<void> _startHosting(List<MeetingWithSummary> allMeetings) async {
    if (_selectedSendIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 1 rapat yang ingin dibagikan.'),
        ),
      );
      return;
    }

    if (_transferMode == WifiSyncTransferMode.audioOnly) {
      final hasAnyAudio = allMeetings.any(
        (m) => _selectedSendIds.contains(m.meeting.id) && m.audioCount > 0,
      );
      if (!hasAnyAudio) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Rapat yang dipilih tidak memiliki rekaman audio. Pilih rapat yang punya audio atau ganti ke mode MOM + Audio.',
            ),
          ),
        );
        return;
      }
    }

    await _refreshLocalWifi();
    if (!mounted) return;

    final profile = ref.read(companyProfileProvider).asData?.value ??
        const CompanyProfile();
    final isAudioOnly = _transferMode == WifiSyncTransferMode.audioOnly;
    final includeAudios = _transferMode != WifiSyncTransferMode.momOnly;

    final server = WifiSyncHostServer(
      db: ref.read(databaseProvider),
      senderName: profile.managerName.isNotEmpty
          ? profile.managerName
          : 'Pengguna NotulaAI',
      companyName: profile.companyName,
      sharedMeetingIds: _selectedSendIds.toList(),
      transferMode: _transferMode,
      includePrivateItems: !isAudioOnly && _includePrivateItems,
      includePhotos: !isAudioOnly && _includePhotos,
      includeAudios: includeAudios,
    );

    try {
      await server.start();
      _hostLogs.clear();
      _hostLogSub?.cancel();
      _hostLogSub = server.logs.listen((line) {
        if (!mounted) return;
        setState(() {
          _hostLogs.insert(0, line);
          if (_hostLogs.length > 30) _hostLogs.removeLast();
        });
      });
      _setLockSuppression(true);
      setState(() {
        _hostServer = server;
        _hostLogs.insert(
          0,
          'Berbagi aktif [${_transferMode.shortLabel}] di ${server.primaryIp}:${server.port} (${_selectedSendIds.length} rapat)',
        );
      });
    } catch (e) {
      await server.dispose();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengaktifkan host Wi-Fi: $e')),
      );
    }
  }

  Future<void> _stopHosting() async {
    final server = _hostServer;
    _hostServer = null;
    await _hostLogSub?.cancel();
    _hostLogSub = null;
    await server?.dispose();
    _setLockSuppression(false);
    if (mounted) setState(() {});
  }

  // ===================== CLIENT (RECEIVE) ACTIONS =====================

  Future<void> _startScanning() async {
    await _stopScanning();
    final scanner = WifiSyncDiscoveryScanner(
      ignoreSessionId: _hostServer?.sessionId,
    );
    _scanner = scanner;
    _peersSub = scanner.peersStream.listen((peers) {
      if (!mounted) return;
      setState(() => _discoveredPeers = peers);
    });
    await scanner.start();
  }

  Future<void> _stopScanning() async {
    await _peersSub?.cancel();
    _peersSub = null;
    await _scanner?.dispose();
    _scanner = null;
  }

  Future<void> _connectManualAddress() async {
    final parsed = WifiNetworkHelper.parseManualAddress(_manualAddressCtrl.text);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Format alamat tidak valid. Contoh: 192.168.1.25:45832',
          ),
        ),
      );
      return;
    }

    setState(() => _isConnectingPeer = true);
    try {
      final peer = await _syncClient.pingHost(
        host: parsed.host,
        port: parsed.port,
      );
      if (!mounted) return;
      setState(() => _isConnectingPeer = false);
      await _promptPinAndOpenPeerSheet(peer);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConnectingPeer = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('$e'),
        ),
      );
    }
  }

  Future<void> _promptPinAndOpenPeerSheet(WifiSyncPeer peer) async {
    final pinCtrl = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hubungkan ke ${peer.displaySender}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${peer.companyName.isNotEmpty ? '${peer.companyName} • ' : ''}${peer.addressLabel}',
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Masukkan PIN 6 Digit dari Pengirim',
                hintText: 'Contoh: 482917',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryButtonBg(ctx),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim()),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );

    if (pin == null || pin.length < 4 || !mounted) return;

    setState(() {
      _isConnectingPeer = true;
    });
    try {
      final profile = ref.read(companyProfileProvider).asData?.value ??
          const CompanyProfile();
      final manifest = await _syncClient.fetchManifest(
        peer: peer,
        pin: pin,
        receiverName: profile.managerName.isNotEmpty
            ? profile.managerName
            : 'Pengguna NotulaAI',
      );
      final localMeetings =
          await ref.read(databaseProvider).getMeetingsWithSummary();
      final existingIds = localMeetings.map((e) => e.meeting.id).toSet();

      if (!mounted) return;
      setState(() => _isConnectingPeer = false);

      if (manifest.meetings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada rapat yang sedang dibagikan pengirim ini.'),
          ),
        );
        return;
      }

      await _showReceiveSelectionSheet(
        peer: peer,
        pin: pin,
        manifest: manifest,
        existingLocalIds: existingIds,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConnectingPeer = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('$e'),
        ),
      );
    }
  }

  Future<void> _showReceiveSelectionSheet({
    required WifiSyncPeer peer,
    required String pin,
    required WifiSyncManifestResponse manifest,
    required Set<String> existingLocalIds,
  }) async {
    final chosenIds = manifest.meetings.map((e) => e.id).toSet();
    final isAudioOnly = manifest.transferMode == WifiSyncTransferMode.audioOnly;
    var conflictMode = WifiSyncConflictMode.updateExisting;
    var downloadPhotos = !isAudioOnly && manifest.hostAllowsPhotos;
    var downloadAudios = isAudioOnly || manifest.hostAllowsAudios;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.84,
          maxChildSize: 0.94,
          minChildSize: 0.55,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isAudioOnly
                            ? 'Terima Rekaman Audio dari ${peer.displaySender}'
                            : 'Pilih Rapat dari ${peer.displaySender}',
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bodAccent(ctx).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        manifest.transferMode.shortLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.bodAccent(ctx),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isAudioOnly
                      ? 'Mode Audio Saja: rekaman suara akan disimpan lokal dan siap diputar atau diproses AI.'
                      : '${manifest.meetings.length} rapat tersedia • Terenkripsi AES-256-GCM',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    children: [
                      ...manifest.meetings.map((m) {
                        final existsLocally = existingLocalIds.contains(m.id);
                        final checked = chosenIds.contains(m.id);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: CheckboxListTile(
                            value: checked,
                            onChanged: (v) {
                              setModalState(() {
                                if (v == true) {
                                  chosenIds.add(m.id);
                                } else {
                                  chosenIds.remove(m.id);
                                }
                              });
                            },
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (existsLocally
                                            ? AppColors.warningAccent(ctx)
                                            : AppColors.successAccent(ctx))
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    existsLocally
                                        ? (isAudioOnly ? 'GABUNG AUDIO' : 'SUDAH ADA')
                                        : 'BARU',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: existsLocally
                                          ? AppColors.warningAccent(ctx)
                                          : AppColors.successAccent(ctx),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                [
                                  if (m.momCode.isNotEmpty) m.momCode,
                                  AppFormatters.shortDate(m.heldAt),
                                  if (!isAudioOnly) '${m.decisionCount} keputusan',
                                  if (!isAudioOnly) '${m.actionCount} action',
                                  if (!isAudioOnly && m.revisionCount > 0)
                                    '${m.revisionCount} revisi',
                                  if (m.imageCount > 0) '${m.imageCount} foto',
                                  if (m.audioCount > 0)
                                    '${m.audioCount} audio (${AppFormatters.fileSize(m.audioBytes)})',
                                ].join(' • '),
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<WifiSyncConflictMode>(
                        initialValue: conflictMode,
                        decoration: const InputDecoration(
                          labelText: 'Jika Rapat Sudah Ada di HP Ini',
                        ),
                        items: [
                          DropdownMenuItem(
                            value: WifiSyncConflictMode.updateExisting,
                            child: Text(
                              isAudioOnly
                                  ? 'Gabungkan audio ke rapat yang ada (MOM aman)'
                                  : 'Sinkronkan & perbarui yang ada',
                            ),
                          ),
                          const DropdownMenuItem(
                            value: WifiSyncConflictMode.skipExisting,
                            child: Text('Lewati rapat yang sudah ada'),
                          ),
                          const DropdownMenuItem(
                            value: WifiSyncConflictMode.keepAsCopy,
                            child: Text('Simpan sebagai salinan baru'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => conflictMode = v);
                        },
                      ),
                      if (!isAudioOnly && manifest.hostAllowsPhotos)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Unduh Foto Whiteboard & Lampiran'),
                          value: downloadPhotos,
                          onChanged: (v) =>
                              setModalState(() => downloadPhotos = v),
                        ),
                      if (!isAudioOnly && manifest.hostAllowsAudios)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Unduh File Rekaman Suara'),
                          subtitle: const Text(
                            'Rekaman suara ikut disalin agar bisa diputar ulang',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: downloadAudios,
                          onChanged: (v) =>
                              setModalState(() => downloadAudios = v),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryButtonBg(ctx),
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          isAudioOnly
                              ? Icons.graphic_eq_rounded
                              : Icons.sync_rounded,
                        ),
                        label: Text(
                          isAudioOnly
                              ? 'Unduh Audio (${chosenIds.length} Rapat)'
                              : 'Sync ${chosenIds.length} Rapat',
                        ),
                        onPressed: chosenIds.isEmpty
                            ? null
                            : () => Navigator.pop(ctx, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || chosenIds.isEmpty || !mounted) return;

    _setLockSuppression(true);
    setState(() {
      _isPulling = true;
      _pullStatus = isAudioOnly
          ? 'Menghubungkan & mengunduh rekaman suara terenkripsi...'
          : 'Menghubungkan & mendekripsi paket MOM...';
    });

    try {
      final profile = ref.read(companyProfileProvider).asData?.value ??
          const CompanyProfile();
      final summary = await _syncClient.pullAndImportMeetings(
        peer: peer,
        pin: pin,
        selectedMeetingIds: chosenIds.toList(),
        db: ref.read(databaseProvider),
        conflictMode: conflictMode,
        includePhotos: downloadPhotos,
        includeAudios: downloadAudios,
        receiverName: profile.managerName.isNotEmpty
            ? profile.managerName
            : 'Pengguna NotulaAI',
        onProgress: (step) {
          if (mounted) setState(() => _pullStatus = step);
        },
      );
      await ref.read(notificationServiceProvider).rescheduleAll();
      if (!mounted) return;
      setState(() => _isPulling = false);

      final msg = isAudioOnly
          ? 'Rekaman audio selesai diterima! (${summary.mediaSavedCount} file audio siap diputar)'
          : 'Sync selesai! ${summary.importedCount} baru, ${summary.updatedCount} diperbarui'
              '${summary.skippedCount > 0 ? ', ${summary.skippedCount} dilewati' : ''}'
              '${summary.mediaSavedCount > 0 ? ' (${summary.mediaSavedCount} media)' : ''}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 5),
          content: Text(msg),
          action: summary.importedMeetingIds.isNotEmpty
              ? SnackBarAction(
                  label: 'Buka',
                  textColor: Colors.white,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MeetingDetailScreen(
                          meetingId: summary.importedMeetingIds.first,
                        ),
                      ),
                    );
                  },
                )
              : null,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPulling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal sinkronisasi Wi-Fi: $e'),
        ),
      );
    } finally {
      if (_hostServer == null) {
        _setLockSuppression(false);
      }
    }
  }

  String _formatPinSpaced(String pin) {
    if (pin.length == 6) {
      return '${pin.substring(0, 3)} ${pin.substring(3)}';
    }
    return pin;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Wi-Fi Lokal'),
        actions: [
          IconButton(
            tooltip: 'Periksa Jaringan Wi-Fi',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              _refreshLocalWifi();
              if (_tabController.index == 1) {
                _scanner?.scanNow();
              }
            },
          ),
          const GuideHelpButton(initialTopic: GuideTopic.wifiSync),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.wifi_tethering_rounded), text: 'Kirim'),
            Tab(icon: Icon(Icons.download_for_offline_outlined), text: 'Terima / Sync'),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildWifiStatusBanner(context),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSendTab(context),
                    _buildReceiveTab(context),
                  ],
                ),
              ),
            ],
          ),
          if (_isConnectingPeer || _isPulling)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(32),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          _isPulling
                              ? _pullStatus
                              : 'Menghubungkan & memverifikasi PIN...',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWifiStatusBanner(BuildContext context) {
    final hasIp = _localIps.isNotEmpty;
    final color = hasIp
        ? AppColors.successAccent(context)
        : AppColors.warningAccent(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: color.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(
            hasIp ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _checkingWifi
                  ? 'Memeriksa jaringan Wi-Fi lokal...'
                  : (hasIp
                      ? 'Wi-Fi / Hotspot aktif • IP Lokal: ${_localIps.first} (offline & terenkripsi)'
                      : 'Sambungkan kedua HP ke jaringan Wi-Fi / Hotspot yang sama.'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendTab(BuildContext context) {
    final host = _hostServer;
    if (host != null && host.isRunning) {
      return _buildActiveHostingView(context, host);
    }

    final meetingsAsync = ref.watch(meetingsSummaryProvider);

    return meetingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (meetings) {
        if (meetings.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Belum ada catatan rapat untuk dibagikan.\nRekam atau buat MOM terlebih dahulu.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final isAudioOnly = _transferMode == WifiSyncTransferMode.audioOnly;
        final visibleMeetings = isAudioOnly
            ? meetings.where((m) => m.audioCount > 0).toList()
            : meetings;

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  // Prominent Transfer Mode Selector (MOM + Audio | Audio Saja | MOM Saja)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pilih Apa yang Ingin Dibagikan',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<WifiSyncTransferMode>(
                              segments: const [
                                ButtonSegment(
                                  value: WifiSyncTransferMode.momAndAudio,
                                  icon: Icon(Icons.layers_rounded, size: 16),
                                  label: Text(
                                    'MOM + Audio',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                ButtonSegment(
                                  value: WifiSyncTransferMode.audioOnly,
                                  icon: Icon(Icons.graphic_eq_rounded, size: 16),
                                  label: Text(
                                    'Audio Saja',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                ButtonSegment(
                                  value: WifiSyncTransferMode.momOnly,
                                  icon: Icon(Icons.description_outlined, size: 16),
                                  label: Text(
                                    'MOM Saja',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                              selected: {_transferMode},
                              onSelectionChanged: (v) {
                                setState(() => _transferMode = v.first);
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            switch (_transferMode) {
                              WifiSyncTransferMode.momAndAudio =>
                                'Kirim lengkap: hasil MOM, keputusan, rincian revisi, action item, foto, dan rekaman suara asli.',
                              WifiSyncTransferMode.audioOnly =>
                                'Kirim langsung file rekaman suara saja (tanpa teks MOM) agar rekan bisa memutar ulang atau memproses AI sendiri.',
                              WifiSyncTransferMode.momOnly =>
                                'Kirim cepat & ringan: hanya hasil MOM & foto tanpa file rekaman audio.',
                            },
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAudioOnly
                            ? 'Pilih Rekaman Audio (${_selectedSendIds.where((id) => visibleMeetings.any((m) => m.meeting.id == id)).length}/${visibleMeetings.length})'
                            : 'Pilih Rapat (${_selectedSendIds.length}/${visibleMeetings.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _selectedSendIds
                                  ..clear()
                                  ..addAll(
                                    visibleMeetings.map((e) => e.meeting.id),
                                  );
                              });
                            },
                            child: const Text('Pilih Semua'),
                          ),
                          if (_selectedSendIds.isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _selectedSendIds.clear()),
                              child: const Text('Reset'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (visibleMeetings.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'Belum ada rapat yang memiliki file rekaman audio di perangkat ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    ...visibleMeetings.map((item) {
                      final m = item.meeting;
                      final checked = _selectedSendIds.contains(m.id);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: CheckboxListTile(
                          value: checked,
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _selectedSendIds.add(m.id);
                              } else {
                                _selectedSendIds.remove(m.id);
                              }
                            });
                          },
                          title: Text(
                            m.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${AppFormatters.shortDate(m.heldAt)} • ${item.decisionCount} keputusan • ${item.totalActionCount} action',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                if (item.audioCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.bodAccent(context)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '🎙 ${item.audioCount} audio',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.bodAccent(context),
                                      ),
                                    ),
                                  ),
                                if (item.imageCount > 0 && !isAudioOnly)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.tealAccent(context)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '🖼 ${item.imageCount} foto',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.tealAccent(context),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  if (!isAudioOnly) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              'Opsi Lampiran & Privasi',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          SwitchListTile(
                            title: const Text('Sertakan Foto Whiteboard'),
                            subtitle: const Text(
                              'Ikut kirim foto papan tulis / dokumen terlampir',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: _includePhotos,
                            onChanged: (v) => setState(() => _includePhotos = v),
                          ),
                          SwitchListTile(
                            title: const Text('Sertakan Catatan & Item Privat'),
                            subtitle: const Text(
                              'Nonaktif secara default agar catatan pribadi Manager tetap aman',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: _includePrivateItems,
                            onChanged: (v) =>
                                setState(() => _includePrivateItems = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonBg(context),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: Icon(
                      isAudioOnly
                          ? Icons.graphic_eq_rounded
                          : Icons.wifi_tethering_rounded,
                    ),
                    label: Text(
                      _selectedSendIds.isEmpty
                          ? 'Pilih Rapat Terlebih Dahulu'
                          : 'Aktifkan Berbagi ${_transferMode.shortLabel} (${_selectedSendIds.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onPressed: _selectedSendIds.isEmpty
                        ? null
                        : () => _startHosting(meetings),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActiveHostingView(BuildContext context, WifiSyncHostServer host) {
    final addr = '${host.primaryIp}:${host.port}';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppColors.primaryAccent(context).withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.wifi_tethering_rounded,
                      color: AppColors.successAccent(context),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Aktif: ${host.transferMode.shortLabel} (${host.sharedMeetingIds.length} Rapat)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Minta rekan kerja membuka tab "Terima / Sync" di aplikasi NotulaAI pada jaringan Wi-Fi yang sama, lalu masukkan PIN ini:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primaryAccent(context),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'PIN KEAMANAN (AES-256-GCM)',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        _formatPinSpaced(host.pin),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: AppColors.primaryAccent(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Salin PIN'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: host.pin));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('PIN disalin.')),
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.password_rounded, size: 16),
                      label: const Text('Ganti PIN'),
                      onPressed: () {
                        setState(() => host.regeneratePin());
                      },
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lan_outlined, size: 16),
                    const SizedBox(width: 6),
                    Flexible(
                      child: SelectableText(
                        'Alamat Manual: $addr',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Salin Alamat IP:Port',
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: addr));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Alamat $addr disalin.')),
                        );
                      },
                    ),
                  ],
                ),
                Text(
                  'Jika Wi-Fi kantor memblokir penemuan otomatis, rekan cukup ketik alamat manual di atas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Log Aktivitas Transfer',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (_hostLogs.isEmpty)
                  Text(
                    'Menunggu perangkat rekan terhubung...',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  ..._hostLogs.map(
                    (log) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(log, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Hentikan Berbagi via Wi-Fi'),
            onPressed: _stopHosting,
          ),
        ),
      ],
    );
  }

  Widget _buildReceiveTab(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primaryAccent(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mencari Perangkat NotulaAI di Wi-Fi Sama...',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        'Pastikan pengirim sudah menekan "Aktifkan Berbagi".',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _scanner?.scanNow(),
                  child: const Text('Scan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_discoveredPeers.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.devices_other_rounded,
                    size: 40,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada perangkat pengirim terdeteksi otomatis',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Beberapa Wi-Fi kantor membatasi broadcast otomatis. Gunakan koneksi IP manual di bawah jika perangkat rekan tidak muncul.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          )
        else
          ..._discoveredPeers.map((peer) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      AppColors.primaryAccent(context).withValues(alpha: 0.16),
                  child: Icon(
                    Icons.smartphone_rounded,
                    color: AppColors.primaryAccent(context),
                  ),
                ),
                title: Text(
                  peer.displaySender,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  [
                    if (peer.companyName.isNotEmpty) peer.companyName,
                    '${peer.meetingCount} rapat siap sync',
                    peer.addressLabel,
                  ].join(' • '),
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryButtonBg(context),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _promptPinAndOpenPeerSheet(peer),
                  child: const Text('Sync'),
                ),
              ),
            );
          }),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hubungkan Manual via Alamat IP Wi-Fi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketik Alamat Manual yang tampil di layar pengirim (mis. 192.168.1.25:45832).',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manualAddressCtrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'IP:Port Pengirim',
                          hintText: '192.168.1.25:45832',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryButtonBg(context),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _connectManualAddress,
                      child: const Text('Hubungkan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
