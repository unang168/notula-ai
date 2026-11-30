import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/security/backup_crypto_service.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

enum WifiSyncTransferMode {
  momAndAudio,
  audioOnly,
  momOnly;

  String get wireValue => switch (this) {
        WifiSyncTransferMode.momAndAudio => 'mom_and_audio',
        WifiSyncTransferMode.audioOnly => 'audio_only',
        WifiSyncTransferMode.momOnly => 'mom_only',
      };

  static WifiSyncTransferMode fromWire(dynamic raw) {
    return switch (raw?.toString()) {
      'audio_only' => WifiSyncTransferMode.audioOnly,
      'mom_only' => WifiSyncTransferMode.momOnly,
      _ => WifiSyncTransferMode.momAndAudio,
    };
  }

  String get shortLabel => switch (this) {
        WifiSyncTransferMode.momAndAudio => 'MOM + Audio',
        WifiSyncTransferMode.audioOnly => 'Audio Saja',
        WifiSyncTransferMode.momOnly => 'MOM Saja',
      };
}

class WifiSyncException implements Exception {
  const WifiSyncException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class WifiSyncPeer {
  const WifiSyncPeer({
    required this.sessionId,
    required this.senderName,
    required this.companyName,
    required this.host,
    required this.port,
    required this.meetingCount,
    required this.appVersion,
    required this.lastSeen,
  });

  final String sessionId;
  final String senderName;
  final String companyName;
  final String host;
  final int port;
  final int meetingCount;
  final String appVersion;
  final DateTime lastSeen;

  String get addressLabel => '$host:$port';
  String get displaySender =>
      senderName.trim().isNotEmpty ? senderName.trim() : 'Pengguna NotulaAI';
}

class WifiSyncManifestItem {
  const WifiSyncManifestItem({
    required this.id,
    required this.momCode,
    required this.title,
    required this.heldAt,
    required this.templateType,
    required this.decisionCount,
    required this.actionCount,
    required this.revisionCount,
    required this.imageCount,
    required this.audioCount,
    required this.totalMediaBytes,
    this.audioBytes = 0,
    this.photoBytes = 0,
    required this.isConfidential,
  });

  final String id;
  final String momCode;
  final String title;
  final DateTime heldAt;
  final String templateType;
  final int decisionCount;
  final int actionCount;
  final int revisionCount;
  final int imageCount;
  final int audioCount;
  final int totalMediaBytes;
  final int audioBytes;
  final int photoBytes;
  final bool isConfidential;

  Map<String, dynamic> toJson() => {
        'id': id,
        'momCode': momCode,
        'title': title,
        'heldAt': heldAt.toIso8601String(),
        'templateType': templateType,
        'decisionCount': decisionCount,
        'actionCount': actionCount,
        'revisionCount': revisionCount,
        'imageCount': imageCount,
        'audioCount': audioCount,
        'totalMediaBytes': totalMediaBytes,
        'audioBytes': audioBytes,
        'photoBytes': photoBytes,
        'isConfidential': isConfidential,
      };

  static WifiSyncManifestItem fromJson(Map<String, dynamic> json) {
    return WifiSyncManifestItem(
      id: (json['id'] ?? '').toString(),
      momCode: (json['momCode'] ?? '').toString(),
      title: (json['title'] ?? 'Rapat').toString(),
      heldAt: DateTime.tryParse((json['heldAt'] ?? '').toString()) ??
          DateTime.now(),
      templateType: (json['templateType'] ?? 'CROSS_DEPT').toString(),
      decisionCount: (json['decisionCount'] as num?)?.toInt() ?? 0,
      actionCount: (json['actionCount'] as num?)?.toInt() ?? 0,
      revisionCount: (json['revisionCount'] as num?)?.toInt() ?? 0,
      imageCount: (json['imageCount'] as num?)?.toInt() ?? 0,
      audioCount: (json['audioCount'] as num?)?.toInt() ?? 0,
      totalMediaBytes: (json['totalMediaBytes'] as num?)?.toInt() ?? 0,
      audioBytes: (json['audioBytes'] as num?)?.toInt() ?? 0,
      photoBytes: (json['photoBytes'] as num?)?.toInt() ?? 0,
      isConfidential: json['isConfidential'] == true,
    );
  }
}

class WifiNetworkHelper {
  WifiNetworkHelper._();

  static const int discoveryPort = 45831;
  static const int defaultHttpPort = 45832;
  static const String discoveryMagic = 'NOTULA_WIFI_SYNC_V1';
  static const String appSyncVersion = '1.4.0';

  /// Returns candidate LAN IPv4 addresses sorted with Wi-Fi/Hotspot interfaces first.
  static Future<List<String>> detectLocalIpv4Addresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );

      final scored = <({int score, String ip})>[];
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (!_isPrivateIpv4(ip)) continue;
          var score = 10;
          if (name.startsWith('wlan') ||
              name.startsWith('en') ||
              name.startsWith('wifi')) {
            score = 100;
          } else if (name.startsWith('ap') ||
              name.startsWith('swlan') ||
              name.startsWith('bridge')) {
            score = 90;
          } else if (name.contains('tun') ||
              name.contains('rmnet') ||
              name.contains('ccmni') ||
              name.contains('pdp')) {
            score = 1;
          }
          if (ip.startsWith('192.168.')) score += 15;
          scored.add((score: score, ip: ip));
        }
      }
      scored.sort((a, b) => b.score.compareTo(a.score));
      return scored.map((e) => e.ip).toSet().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> detectPrimaryLanIp() async {
    final ips = await detectLocalIpv4Addresses();
    return ips.isNotEmpty ? ips.first : null;
  }

  static List<InternetAddress> computeBroadcastTargets(List<String> localIps) {
    final targets = <String>{'255.255.255.255'};
    for (final ip in localIps) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
      }
    }
    return targets
        .map((t) => InternetAddress.tryParse(t))
        .whereType<InternetAddress>()
        .toList();
  }

  static bool _isPrivateIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final a = int.tryParse(parts[0]) ?? -1;
    final b = int.tryParse(parts[1]) ?? -1;
    if (a == 192 && b == 168) return true;
    if (a == 10) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  static String generateSixDigitPin() {
    final rng = Random.secure();
    final value = 100000 + rng.nextInt(900000);
    return value.toString();
  }

  static ({String host, int port})? parseManualAddress(String raw) {
    var clean = raw.trim();
    if (clean.isEmpty) return null;
    clean = clean.replaceFirst(RegExp(r'^https?://'), '');
    clean = clean.split('/').first.trim();
    final colonIdx = clean.lastIndexOf(':');
    if (colonIdx == -1) {
      return (host: clean, port: defaultHttpPort);
    }
    final host = clean.substring(0, colonIdx).trim();
    final port = int.tryParse(clean.substring(colonIdx + 1).trim());
    if (host.isEmpty || port == null || port <= 0 || port > 65535) return null;
    return (host: host, port: port);
  }
}

/// Hosts selected NotulaAI meetings on the local Wi-Fi network with:
/// - Automatic UDP LAN discovery beacons + probe responses
/// - 6-digit PIN verification with brute-force backoff
/// - End-to-end AES-256-GCM encryption for manifests, meeting bundles & media
class WifiSyncHostServer {
  WifiSyncHostServer({
    required this.db,
    this.senderName = '',
    this.companyName = '',
    List<String> sharedMeetingIds = const [],
    this.transferMode = WifiSyncTransferMode.momAndAudio,
    this.includePrivateItems = false,
    bool? includePhotos,
    bool? includeAudios,
    String? pin,
    this.enableUdpDiscovery = true,
  })  : _sharedMeetingIds = sharedMeetingIds.toSet(),
        includePhotos =
            includePhotos ?? (transferMode != WifiSyncTransferMode.audioOnly),
        includeAudios =
            includeAudios ?? (transferMode != WifiSyncTransferMode.momOnly),
        _pin = pin ?? WifiNetworkHelper.generateSixDigitPin(),
        sessionId = const Uuid().v4();

  final AppDatabase db;
  final String senderName;
  final String companyName;
  final String sessionId;
  final bool enableUdpDiscovery;

  Set<String> _sharedMeetingIds;
  WifiSyncTransferMode transferMode;
  bool includePrivateItems;
  bool includePhotos;
  bool includeAudios;
  String _pin;

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  List<String> _localIps = const [];

  int _failedPinAttempts = 0;
  DateTime? _pinBlockedUntil;

  final _logCtrl = StreamController<String>.broadcast();
  Stream<String> get logs => _logCtrl.stream;

  String get pin => _pin;
  bool get isRunning => _httpServer != null;
  int get port => _httpServer?.port ?? 0;
  String get primaryIp => _localIps.isNotEmpty ? _localIps.first : '127.0.0.1';
  List<String> get localIps => List.unmodifiable(_localIps);
  Set<String> get sharedMeetingIds => Set.unmodifiable(_sharedMeetingIds);

  void updateConfig({
    Set<String>? sharedMeetingIds,
    bool? includePrivateItems,
    bool? includePhotos,
    bool? includeAudios,
  }) {
    if (sharedMeetingIds != null) {
      _sharedMeetingIds = Set<String>.from(sharedMeetingIds);
    }
    if (includePrivateItems != null) {
      this.includePrivateItems = includePrivateItems;
    }
    if (includePhotos != null) this.includePhotos = includePhotos;
    if (includeAudios != null) this.includeAudios = includeAudios;
  }

  String regeneratePin() {
    _pin = WifiNetworkHelper.generateSixDigitPin();
    _failedPinAttempts = 0;
    _pinBlockedUntil = null;
    _emitLog('PIN keamanan baru dibuat.');
    return _pin;
  }

  Future<void> start({
    InternetAddress? bindAddress,
    int preferredPort = WifiNetworkHelper.defaultHttpPort,
  }) async {
    if (_httpServer != null) return;

    _localIps = await WifiNetworkHelper.detectLocalIpv4Addresses();
    final addr = bindAddress ?? InternetAddress.anyIPv4;

    try {
      _httpServer = await HttpServer.bind(
        addr,
        preferredPort,
        shared: true,
      );
    } catch (_) {
      _httpServer = await HttpServer.bind(addr, 0, shared: true);
    }

    _httpServer!.listen(
      _handleHttpRequest,
      onError: (_) {},
    );

    if (enableUdpDiscovery) {
      await _startUdpBeacon();
    }

    _emitLog(
      'Host Wi-Fi aktif di $primaryIp:$port (${_sharedMeetingIds.length} rapat dibagikan).',
    );
  }

  Future<void> _startUdpBeacon() async {
    try {
      try {
        _udpSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          WifiNetworkHelper.discoveryPort,
          reuseAddress: true,
        );
      } catch (_) {
        _udpSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
      }
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = _udpSocket?.receive();
        if (dg == null) return;
        try {
          final text = utf8.decode(dg.data, allowMalformed: true);
          final map = jsonDecode(text);
          if (map is Map &&
              map['magic'] == WifiNetworkHelper.discoveryMagic &&
              map['type'] == 'DISCOVER') {
            _sendAnnounceTo(dg.address, dg.port);
            _broadcastAnnounce();
          }
        } catch (_) {}
      });

      _broadcastAnnounce();
      _beaconTimer?.cancel();
      _beaconTimer = Timer.periodic(
        const Duration(milliseconds: 1600),
        (_) => _broadcastAnnounce(),
      );
    } catch (_) {
      // Discovery socket failed (e.g. restricted OS); manual IP:Port still works!
    }
  }

  List<int> _buildAnnounceBytes() {
    final msg = {
      'magic': WifiNetworkHelper.discoveryMagic,
      'type': 'ANNOUNCE',
      'sessionId': sessionId,
      'senderName': senderName.trim(),
      'companyName': companyName.trim(),
      'host': primaryIp,
      'port': port,
      'meetingCount': _sharedMeetingIds.length,
      'appVersion': WifiNetworkHelper.appSyncVersion,
    };
    return utf8.encode(jsonEncode(msg));
  }

  void _sendAnnounceTo(InternetAddress address, int targetPort) {
    final sock = _udpSocket;
    if (sock == null || !isRunning) return;
    try {
      sock.send(_buildAnnounceBytes(), address, targetPort);
    } catch (_) {}
  }

  void _broadcastAnnounce() {
    final sock = _udpSocket;
    if (sock == null || !isRunning) return;
    final bytes = _buildAnnounceBytes();
    for (final target in WifiNetworkHelper.computeBroadcastTargets(_localIps)) {
      try {
        sock.send(bytes, target, WifiNetworkHelper.discoveryPort);
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _udpSocket?.close();
    _udpSocket = null;
    final server = _httpServer;
    _httpServer = null;
    if (server != null) {
      await server.close(force: true);
    }
    _emitLog('Berbagi via Wi-Fi dihentikan.');
  }

  Future<void> dispose() async {
    await stop();
    await _logCtrl.close();
  }

  void _emitLog(String message) {
    if (_logCtrl.isClosed) return;
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    _logCtrl.add('[$hh:$mm:$ss] $message');
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    final path = req.uri.path;
    final method = req.method.toUpperCase();

    try {
      if (method == 'GET' && path == '/api/v1/ping') {
        await _sendJson(req, HttpStatus.ok, {
          'magic': WifiNetworkHelper.discoveryMagic,
          'sessionId': sessionId,
          'senderName': senderName.trim(),
          'companyName': companyName.trim(),
          'meetingCount': _sharedMeetingIds.length,
          'appVersion': WifiNetworkHelper.appSyncVersion,
        });
        return;
      }

      if (method != 'POST') {
        await _sendJson(req, HttpStatus.methodNotAllowed, {
          'error': 'Metode tidak didukung.',
        });
        return;
      }

      final bodyText = await utf8.decoder.bind(req).join();
      final decoded = bodyText.trim().isEmpty
          ? <String, dynamic>{}
          : jsonDecode(bodyText);
      if (decoded is! Map) {
        await _sendJson(req, HttpStatus.badRequest, {'error': 'Body tidak valid.'});
        return;
      }
      final body = Map<String, dynamic>.from(decoded);
      final providedPin = (body['pin'] ?? '').toString().trim();
      final receiverName = (body['receiverName'] ?? 'Perangkat Rekan')
          .toString()
          .trim();

      if (!_verifyPin(providedPin)) {
        final blocked =
            _pinBlockedUntil != null && DateTime.now().isBefore(_pinBlockedUntil!);
        await _sendJson(
          req,
          blocked ? HttpStatus.tooManyRequests : HttpStatus.unauthorized,
          {
            'error': blocked
                ? 'Terlalu banyak percobaan PIN salah. Tunggu 15 detik.'
                : 'PIN 6 digit tidak cocok.',
          },
        );
        return;
      }

      if (path == '/api/v1/manifest') {
        final items = await _buildManifestItems();
        final isAudioOnly = transferMode == WifiSyncTransferMode.audioOnly;
        final encrypted = await BackupCryptoService.encryptPayload(
          payload: {
            'meetings': items.map((e) => e.toJson()).toList(),
            'transferMode': transferMode.wireValue,
            'includePhotos': !isAudioOnly && includePhotos,
            'includeAudios': isAudioOnly || includeAudios,
            'includePrivateItems': !isAudioOnly && includePrivateItems,
          },
          password: _pin,
        );
        _emitLog(
          '$receiverName terhubung dan membuka daftar ${items.length} rapat (${transferMode.shortLabel}).',
        );
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.binary;
        req.response.add(encrypted);
        await req.response.close();
        return;
      }

      if (path == '/api/v1/pull') {
        final rawIds = body['meetingIds'];
        final requestedIds = rawIds is List
            ? rawIds.map((e) => e.toString()).where(_sharedMeetingIds.contains).toList()
            : _sharedMeetingIds.toList();
        if (requestedIds.isEmpty) {
          await _sendJson(req, HttpStatus.badRequest, {
            'error': 'Tidak ada rapat valid yang dipilih.',
          });
          return;
        }
        final isAudioOnly = transferMode == WifiSyncTransferMode.audioOnly;
        final reqPhotos =
            !isAudioOnly && includePhotos && (body['includePhotos'] != false);
        final reqAudios =
            isAudioOnly || (includeAudios && (body['includeAudios'] != false));

        final payload = await db.exportMeetingsForSync(
          meetingIds: requestedIds,
          includePrivateItems: !isAudioOnly && includePrivateItems,
          includePhotos: reqPhotos,
          includeAudios: reqAudios,
          audioOnly: isAudioOnly,
          senderName: senderName,
          companyName: companyName,
        );
        final encrypted = await BackupCryptoService.encryptPayload(
          payload: payload,
          password: _pin,
        );
        _emitLog(
          '$receiverName menyinkronkan ${requestedIds.length} rapat (${transferMode.shortLabel}).',
        );
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.binary;
        req.response.add(encrypted);
        await req.response.close();
        return;
      }

      if (path.startsWith('/api/v1/media/')) {
        final mediaId = Uri.decodeComponent(path.substring('/api/v1/media/'.length));
        final file = await _resolveAllowedMediaFile(mediaId);
        if (file == null) {
          await _sendJson(req, HttpStatus.notFound, {
            'error': 'Lampiran media tidak tersedia atau tidak dibagikan.',
          });
          return;
        }
        final rawBytes = await file.readAsBytes();
        final encryptedBytes = await BackupCryptoService.encryptBytes(
          data: rawBytes,
          password: _pin,
        );
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.binary;
        req.response.add(encryptedBytes);
        await req.response.close();
        return;
      }

      await _sendJson(req, HttpStatus.notFound, {'error': 'Endpoint tidak ditemukan.'});
    } catch (e) {
      try {
        await _sendJson(req, HttpStatus.internalServerError, {
          'error': 'Kesalahan server sync: $e',
        });
      } catch (_) {}
    }
  }

  bool _verifyPin(String candidate) {
    final now = DateTime.now();
    if (_pinBlockedUntil != null && now.isBefore(_pinBlockedUntil!)) {
      return false;
    }
    if (candidate == _pin) {
      _failedPinAttempts = 0;
      _pinBlockedUntil = null;
      return true;
    }
    _failedPinAttempts++;
    if (_failedPinAttempts >= 10) {
      _pinBlockedUntil = now.add(const Duration(seconds: 15));
      _failedPinAttempts = 0;
    }
    return false;
  }

  Future<List<WifiSyncManifestItem>> _buildManifestItems() async {
    final items = <WifiSyncManifestItem>[];
    for (final mid in _sharedMeetingIds) {
      final detail = await db.getMeetingDetail(mid);
      if (detail == null) continue;
      final m = detail.meeting;
      final decisions = includePrivateItems
          ? detail.decisions
          : detail.decisions.where((d) => !d.isPrivate).toList();
      final actions = includePrivateItems
          ? detail.actions
          : detail.actions.where((a) => !a.action.isPrivate).toList();
      final revisions = DetailedRevisionItem.parseJsonString(
        m.detailedRevisionsJson,
      );
      final visibleRevisions = includePrivateItems
          ? revisions
          : revisions.where((r) => !r.isPrivate).toList();

      var imgCount = 0;
      var audCount = 0;
      var photoBytes = 0;
      var audioBytes = 0;
      final isAudioOnly = transferMode == WifiSyncTransferMode.audioOnly;
      for (final mm in detail.media) {
        if (mm.mediaType == 'IMAGE' && !isAudioOnly && includePhotos) {
          final f = File(mm.localPath);
          if (await f.exists()) {
            imgCount++;
            photoBytes += await f.length();
          }
        } else if (mm.mediaType == 'AUDIO' && (isAudioOnly || includeAudios)) {
          final f = File(mm.localPath);
          if (await f.exists()) {
            audCount++;
            audioBytes += await f.length();
          }
        }
      }

      items.add(
        WifiSyncManifestItem(
          id: m.id,
          momCode: m.momCode,
          title: m.title,
          heldAt: m.heldAt,
          templateType: m.templateType,
          decisionCount: isAudioOnly ? 0 : decisions.length,
          actionCount: isAudioOnly ? 0 : actions.length,
          revisionCount: isAudioOnly ? 0 : visibleRevisions.length,
          imageCount: imgCount,
          audioCount: audCount,
          totalMediaBytes: photoBytes + audioBytes,
          audioBytes: audioBytes,
          photoBytes: photoBytes,
          isConfidential: m.isConfidential,
        ),
      );
    }
    items.sort((a, b) => b.heldAt.compareTo(a.heldAt));
    return items;
  }

  Future<File?> _resolveAllowedMediaFile(String mediaId) async {
    final isAudioOnly = transferMode == WifiSyncTransferMode.audioOnly;
    for (final mid in _sharedMeetingIds) {
      final detail = await db.getMeetingDetail(mid);
      if (detail == null) continue;
      for (final mm in detail.media) {
        if (mm.id != mediaId) continue;
        final allowed =
            (mm.mediaType == 'IMAGE' && !isAudioOnly && includePhotos) ||
                (mm.mediaType == 'AUDIO' && (isAudioOnly || includeAudios));
        if (!allowed) return null;
        final f = File(mm.localPath);
        if (await f.exists()) return f;
      }
    }
    return null;
  }

  Future<void> _sendJson(
    HttpRequest req,
    int statusCode,
    Map<String, dynamic> body,
  ) async {
    req.response.statusCode = statusCode;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(body));
    await req.response.close();
  }
}

/// Scans the same local Wi-Fi network for active [WifiSyncHostServer] devices.
class WifiSyncDiscoveryScanner {
  WifiSyncDiscoveryScanner({this.ignoreSessionId});

  final String? ignoreSessionId;

  RawDatagramSocket? _socket;
  Timer? _probeTimer;
  Timer? _pruneTimer;
  final Map<String, WifiSyncPeer> _peers = {};
  final _peersCtrl = StreamController<List<WifiSyncPeer>>.broadcast();

  Stream<List<WifiSyncPeer>> get peersStream => _peersCtrl.stream;
  List<WifiSyncPeer> get currentPeers => _sortedPeers();

  Future<void> start() async {
    await stop();
    final localIps = await WifiNetworkHelper.detectLocalIpv4Addresses();

    try {
      try {
        _socket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          WifiNetworkHelper.discoveryPort,
          reuseAddress: true,
        );
      } catch (_) {
        _socket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
      }
      _socket!.broadcastEnabled = true;
      _socket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = _socket?.receive();
        if (dg == null) return;
        _handlePacket(dg);
      });

      _sendDiscoverProbe(localIps);
      _probeTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => _sendDiscoverProbe(localIps),
      );
      _pruneTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _pruneStalePeers(),
      );
    } catch (_) {
      // Fallback to manual IP:Port if UDP bind fails on device
    }
  }

  Future<void> scanNow() async {
    final localIps = await WifiNetworkHelper.detectLocalIpv4Addresses();
    _sendDiscoverProbe(localIps);
  }

  void _sendDiscoverProbe(List<String> localIps) {
    final sock = _socket;
    if (sock == null) return;
    final bytes = utf8.encode(
      jsonEncode({
        'magic': WifiNetworkHelper.discoveryMagic,
        'type': 'DISCOVER',
      }),
    );
    for (final target in WifiNetworkHelper.computeBroadcastTargets(localIps)) {
      try {
        sock.send(bytes, target, WifiNetworkHelper.discoveryPort);
      } catch (_) {}
    }
  }

  void _handlePacket(Datagram dg) {
    try {
      final text = utf8.decode(dg.data, allowMalformed: true);
      final map = jsonDecode(text);
      if (map is! Map) return;
      if (map['magic'] != WifiNetworkHelper.discoveryMagic) return;
      if (map['type'] != 'ANNOUNCE') return;

      final sid = (map['sessionId'] ?? '').toString();
      if (sid.isEmpty || sid == ignoreSessionId) return;

      final announcedHost = (map['host'] ?? '').toString().trim();
      final sourceIp = dg.address.address;
      final resolvedHost =
          sourceIp.isNotEmpty && sourceIp != '0.0.0.0' ? sourceIp : announcedHost;
      final port = (map['port'] as num?)?.toInt() ?? 0;
      if (resolvedHost.isEmpty || port <= 0) return;

      _peers[sid] = WifiSyncPeer(
        sessionId: sid,
        senderName: (map['senderName'] ?? '').toString(),
        companyName: (map['companyName'] ?? '').toString(),
        host: resolvedHost,
        port: port,
        meetingCount: (map['meetingCount'] as num?)?.toInt() ?? 0,
        appVersion: (map['appVersion'] ?? '').toString(),
        lastSeen: DateTime.now(),
      );
      _emitPeers();
    } catch (_) {}
  }

  void _pruneStalePeers() {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 8));
    final before = _peers.length;
    _peers.removeWhere((_, peer) => peer.lastSeen.isBefore(cutoff));
    if (_peers.length != before) {
      _emitPeers();
    }
  }

  List<WifiSyncPeer> _sortedPeers() {
    final list = _peers.values.toList()
      ..sort((a, b) => a.displaySender.compareTo(b.displaySender));
    return list;
  }

  void _emitPeers() {
    if (!_peersCtrl.isClosed) {
      _peersCtrl.add(_sortedPeers());
    }
  }

  Future<void> stop() async {
    _probeTimer?.cancel();
    _probeTimer = null;
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _socket?.close();
    _socket = null;
  }

  Future<void> dispose() async {
    await stop();
    await _peersCtrl.close();
  }
}

class WifiSyncManifestResponse {
  const WifiSyncManifestResponse({
    required this.meetings,
    this.transferMode = WifiSyncTransferMode.momAndAudio,
    required this.hostAllowsPhotos,
    required this.hostAllowsAudios,
    required this.hostIncludesPrivate,
  });

  final List<WifiSyncManifestItem> meetings;
  final WifiSyncTransferMode transferMode;
  final bool hostAllowsPhotos;
  final bool hostAllowsAudios;
  final bool hostIncludesPrivate;
}

/// Client that connects to a [WifiSyncHostServer] over local Wi-Fi, decrypts
/// AES-256-GCM bundles & media using the 6-digit PIN, and imports into Drift DB.
class WifiSyncClient {
  WifiSyncClient({HttpClient? httpClient})
      : _http = httpClient ??
            (HttpClient()..connectionTimeout = const Duration(seconds: 8));

  final HttpClient _http;
  static const _uuid = Uuid();

  Future<WifiSyncPeer> pingHost({
    required String host,
    required int port,
  }) async {
    final uri = Uri(scheme: 'http', host: host, port: port, path: '/api/v1/ping');
    try {
      final req = await _http.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 8));
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode != HttpStatus.ok) {
        throw WifiSyncException(
          'Perangkat tidak merespons dengan benar (HTTP ${resp.statusCode}).',
          statusCode: resp.statusCode,
        );
      }
      final map = jsonDecode(body);
      if (map is! Map || map['magic'] != WifiNetworkHelper.discoveryMagic) {
        throw const WifiSyncException(
          'Alamat ini bukan perangkat NotulaAI yang sedang berbagi.',
        );
      }
      return WifiSyncPeer(
        sessionId: (map['sessionId'] ?? '$host:$port').toString(),
        senderName: (map['senderName'] ?? '').toString(),
        companyName: (map['companyName'] ?? '').toString(),
        host: host,
        port: port,
        meetingCount: (map['meetingCount'] as num?)?.toInt() ?? 0,
        appVersion: (map['appVersion'] ?? '').toString(),
        lastSeen: DateTime.now(),
      );
    } on WifiSyncException {
      rethrow;
    } catch (e) {
      throw WifiSyncException(
        'Tidak dapat terhubung ke $host:$port. Pastikan kedua HP berada di jaringan Wi-Fi yang sama dan pengirim sedang aktif berbagi.\nDetail: $e',
      );
    }
  }

  Future<WifiSyncManifestResponse> fetchManifest({
    required WifiSyncPeer peer,
    required String pin,
    String receiverName = '',
  }) async {
    final bytes = await _postAndReadBytes(
      host: peer.host,
      port: peer.port,
      path: '/api/v1/manifest',
      body: {
        'pin': pin.trim(),
        'receiverName': receiverName.trim(),
      },
    );
    try {
      final map = await BackupCryptoService.decryptPayload(
        encryptedBytes: bytes,
        password: pin.trim(),
      );
      final rawMeetings = map['meetings'];
      final list = rawMeetings is List
          ? rawMeetings
              .whereType<Map>()
              .map((m) => WifiSyncManifestItem.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : const <WifiSyncManifestItem>[];
      return WifiSyncManifestResponse(
        meetings: list,
        transferMode: WifiSyncTransferMode.fromWire(map['transferMode']),
        hostAllowsPhotos: map['includePhotos'] != false,
        hostAllowsAudios: map['includeAudios'] == true,
        hostIncludesPrivate: map['includePrivateItems'] == true,
      );
    } catch (_) {
      throw const WifiSyncException(
        'Gagal mendekripsi daftar rapat. Pastikan PIN 6 digit benar.',
      );
    }
  }

  Future<WifiSyncImportSummary> pullAndImportMeetings({
    required WifiSyncPeer peer,
    required String pin,
    required List<String> selectedMeetingIds,
    required AppDatabase db,
    WifiSyncConflictMode conflictMode = WifiSyncConflictMode.updateExisting,
    bool includePhotos = true,
    bool includeAudios = true,
    String receiverName = '',
    Directory? mediaTargetDir,
    void Function(String step)? onProgress,
  }) async {
    onProgress?.call('Mengunduh & mendekripsi data MOM terenkripsi...');
    final encryptedPayload = await _postAndReadBytes(
      host: peer.host,
      port: peer.port,
      path: '/api/v1/pull',
      body: {
        'pin': pin.trim(),
        'meetingIds': selectedMeetingIds,
        'includePhotos': includePhotos,
        'includeAudios': includeAudios,
        'receiverName': receiverName.trim(),
      },
      timeout: const Duration(seconds: 45),
    );

    final Map<String, dynamic> payload;
    try {
      payload = await BackupCryptoService.decryptPayload(
        encryptedBytes: encryptedPayload,
        password: pin.trim(),
      );
    } catch (_) {
      throw const WifiSyncException(
        'Gagal mendekripsi paket MOM. Periksa kembali PIN 6 digit.',
      );
    }

    // Download encrypted media files referenced by bundles
    final mediaDescriptors = <Map<String, dynamic>>[];
    final rawBundles = payload['bundles'];
    if (rawBundles is List) {
      for (final b in rawBundles.whereType<Map>()) {
        final rawMedia = b['media'];
        if (rawMedia is List) {
          for (final m in rawMedia.whereType<Map>()) {
            mediaDescriptors.add(Map<String, dynamic>.from(m));
          }
        }
      }
    }

    final savedMediaPaths = <String, String>{};
    if (mediaDescriptors.isNotEmpty) {
      final dir = mediaTargetDir ?? await _ensureMediaDir();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      for (var i = 0; i < mediaDescriptors.length; i++) {
        final desc = mediaDescriptors[i];
        final mediaId = (desc['id'] ?? '').toString();
        final mediaType = (desc['mediaType'] ?? 'IMAGE').toString();
        final origName = (desc['fileName'] ?? '').toString();
        if (mediaId.isEmpty) continue;

        final kindLabel = mediaType == 'AUDIO' ? 'Rekaman Audio' : 'Foto';
        final expectedSize = (desc['sizeBytes'] as num?)?.toInt() ?? 0;
        onProgress?.call(
          'Mengunduh $kindLabel ${i + 1}/${mediaDescriptors.length}${expectedSize > 0 ? ' (${AppFormatters.fileSize(expectedSize)})' : ''}...',
        );
        try {
          final encMedia = await _postAndReadBytes(
            host: peer.host,
            port: peer.port,
            path: '/api/v1/media/${Uri.encodeComponent(mediaId)}',
            body: {'pin': pin.trim()},
            timeout: const Duration(minutes: 5),
            onBytesReceived: (received, total) {
              if (expectedSize <= 256 * 1024) return;
              final denom = total > 0 ? total : expectedSize;
              final pct = denom > 0
                  ? ((received / denom) * 100).clamp(0, 100).round()
                  : 0;
              onProgress?.call(
                'Mengunduh $kindLabel ${i + 1}/${mediaDescriptors.length} (${AppFormatters.fileSize(received)} • $pct%)...',
              );
            },
          );
          onProgress?.call(
            'Mendekripsi $kindLabel ${i + 1}/${mediaDescriptors.length}...',
          );
          final clearBytes = await BackupCryptoService.decryptBytes(
            encryptedBytes: encMedia,
            password: pin.trim(),
          );
          final ext = p.extension(origName).isNotEmpty
              ? p.extension(origName)
              : (mediaType == 'AUDIO' ? '.m4a' : '.jpg');
          final targetFile = File(
            p.join(
              dir.path,
              'sync_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 6)}$ext',
            ),
          );
          await targetFile.writeAsBytes(clearBytes, flush: true);
          savedMediaPaths[mediaId] = targetFile.path;
        } catch (_) {
          // Continue syncing remaining media & MOM cleanly if one file is unavailable
        }
      }
    }

    onProgress?.call('Menyimpan & menyinkronkan rapat ke database lokal...');
    return db.importSyncedMeetings(
      payload: payload,
      mediaLocalPathsById: savedMediaPaths,
      conflictMode: conflictMode,
    );
  }

  Future<Directory> _ensureMediaDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'notula_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Uint8List> _postAndReadBytes({
    required String host,
    required int port,
    required String path,
    required Map<String, dynamic> body,
    Duration timeout = const Duration(seconds: 20),
    void Function(int receivedBytes, int totalBytes)? onBytesReceived,
  }) async {
    final uri = Uri(scheme: 'http', host: host, port: port, path: path);
    try {
      final req = await _http.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final resp = await req.close().timeout(timeout);
      final totalLen = resp.contentLength;
      final builder = BytesBuilder(copy: false);
      var received = 0;
      var lastReported = 0;
      await for (final chunk in resp) {
        builder.add(chunk);
        received += chunk.length;
        if (onBytesReceived != null && received - lastReported >= 128 * 1024) {
          lastReported = received;
          onBytesReceived(received, totalLen);
        }
      }
      final bytes = builder.takeBytes();
      if (resp.statusCode != HttpStatus.ok) {
        var msg = 'Gagal terhubung (HTTP ${resp.statusCode}).';
        try {
          final errMap = jsonDecode(utf8.decode(bytes));
          if (errMap is Map && errMap['error'] is String) {
            msg = errMap['error'] as String;
          }
        } catch (_) {}
        throw WifiSyncException(msg, statusCode: resp.statusCode);
      }
      return bytes;
    } on WifiSyncException {
      rethrow;
    } catch (e) {
      throw WifiSyncException('Koneksi Wi-Fi terputus saat sync: $e');
    }
  }

  void close() {
    _http.close(force: true);
  }
}
