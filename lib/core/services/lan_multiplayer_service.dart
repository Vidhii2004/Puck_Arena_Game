import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:puckarena/core/services/user_manager.dart';

class LanDevice {
  final String id;
  final String hostName;
  final String deviceName;
  final String ipAddress;
  final int port;
  final int entryFee;
  final int trophies;
  final String roomCode;
  DateTime lastSeen;
  final bool isHost;

  LanDevice({
    required this.id,
    required this.hostName,
    required this.deviceName,
    required this.ipAddress,
    this.port = 45454,
    this.entryFee = 100,
    this.trophies = 450,
    required this.roomCode,
    required this.lastSeen,
    this.isHost = true,
  });

  factory LanDevice.fromJson(Map<String, dynamic> json, String remoteIp) {
    return LanDevice(
      id: json['id']?.toString() ?? remoteIp,
      hostName: json['hostName']?.toString() ?? 'REAL_PLAYER',
      deviceName: json['deviceName']?.toString() ?? 'Nearby Mobile Device',
      ipAddress: (json['ip'] != null && json['ip'].toString().isNotEmpty)
          ? json['ip'].toString()
          : remoteIp,
      port: (json['port'] as num?)?.toInt() ?? 45454,
      entryFee: (json['entryFee'] as num?)?.toInt() ?? 100,
      trophies: (json['trophies'] as num?)?.toInt() ?? 450,
      roomCode: json['roomCode']?.toString() ?? 'HOTSPOT_ROOM',
      lastSeen: DateTime.now(),
      isHost: json['isHost'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hostName': hostName,
        'deviceName': deviceName,
        'ip': ipAddress,
        'port': port,
        'entryFee': entryFee,
        'trophies': trophies,
        'roomCode': roomCode,
        'isHost': isHost,
      };
}

class LanMultiplayerService {
  LanMultiplayerService._();
  static final LanMultiplayerService instance = LanMultiplayerService._();

  static const MethodChannel _nativeChannel =
      MethodChannel('com.example.puckarena/device_info');

  static const int discoveryPort = 45455;
  static const int gamePort = 45454;

  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  Timer? _gatewayProbeTimer;
  Timer? _cleanupTimer;

  ServerSocket? _tcpServer;
  Socket? _tcpSocket;
  StreamSubscription<String>? _socketLineSubscription;

  final ValueNotifier<List<LanDevice>> discoveredDevicesNotifier =
      ValueNotifier<List<LanDevice>>([]);

  final ValueNotifier<LanDevice?> connectedDeviceNotifier =
      ValueNotifier<LanDevice?>(null);

  final ValueNotifier<bool> isHostingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isSearchingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int?> syncedSecondsNotifier = ValueNotifier<int?>(null);

  final StreamController<Map<String, dynamic>> _shotStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get shotStream => _shotStreamController.stream;

  final StreamController<Map<String, dynamic>> _dragStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get dragStream => _dragStreamController.stream;

  final StreamController<List<dynamic>> _syncStreamController =
      StreamController<List<dynamic>>.broadcast();
  Stream<List<dynamic>> get syncStream => _syncStreamController.stream;

  final StreamController<String> _gameOverStreamController =
      StreamController<String>.broadcast();
  Stream<String> get gameOverStream => _gameOverStreamController.stream;

  final StreamController<int> _playAgainStreamController =
      StreamController<int>.broadcast();
  Stream<int> get playAgainStream => _playAgainStreamController.stream;

  bool get isLanConnected => _tcpSocket != null;
  bool isHost = false;
  String currentRoomCode = '';
  String _myDeviceId = '';

  void _stopDiscoveryTimers() {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _gatewayProbeTimer?.cancel();
    _gatewayProbeTimer = null;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    isSearchingNotifier.value = false;
    isHostingNotifier.value = false;
  }

  String? _cachedDeviceName;

  /// Fetches the REAL device name from the Android hardware / iOS / Hostname
  Future<String> getDeviceName() async {
    if (_cachedDeviceName != null && _cachedDeviceName!.isNotEmpty) {
      return _cachedDeviceName!;
    }

    if (kIsWeb) {
      _cachedDeviceName = 'Chrome Web Browser';
      return _cachedDeviceName!;
    }

    try {
      if (Platform.isAndroid) {
        final realName =
            await _nativeChannel.invokeMethod<String>('getRealDeviceName');
        if (realName != null && realName.trim().isNotEmpty) {
          _cachedDeviceName = realName.trim();
          return _cachedDeviceName!;
        }
      }
    } catch (e) {
      debugPrint('Error getting native device name: $e');
    }

    try {
      final host = Platform.localHostname;
      if (host.isNotEmpty && host != 'localhost') {
        _cachedDeviceName = host;
        return host;
      }
    } catch (_) {}

    try {
      if (Platform.isAndroid) {
        _cachedDeviceName = 'Android Device';
      } else if (Platform.isIOS) {
        _cachedDeviceName = 'iPhone';
      } else if (Platform.isWindows) {
        _cachedDeviceName = 'Windows PC';
      } else {
        _cachedDeviceName = 'Mobile Device';
      }
    } catch (_) {
      _cachedDeviceName = 'Mobile Device';
    }
    return _cachedDeviceName!;
  }

  String? _cachedPersistentDeviceId;

  /// Fetches a persistent hardware device identifier that remains identical across app reinstalls
  Future<String> getPersistentDeviceId() async {
    if (_cachedPersistentDeviceId != null &&
        _cachedPersistentDeviceId!.isNotEmpty) {
      return _cachedPersistentDeviceId!;
    }

    if (kIsWeb) {
      _cachedPersistentDeviceId = 'web_client_browser';
      return _cachedPersistentDeviceId!;
    }

    try {
      if (Platform.isAndroid) {
        final id = await _nativeChannel
            .invokeMethod<String>('getPersistentDeviceId');
        if (id != null && id.trim().isNotEmpty) {
          _cachedPersistentDeviceId = id.trim();
          return _cachedPersistentDeviceId!;
        }
      }
    } catch (e) {
      debugPrint('Error getting native persistent device id: $e');
    }

    try {
      final host = Platform.localHostname;
      if (host.isNotEmpty && host != 'localhost') {
        _cachedPersistentDeviceId = host;
        return host;
      }
    } catch (_) {}

    try {
      _cachedPersistentDeviceId = 'device_${Platform.operatingSystem}';
    } catch (_) {
      _cachedPersistentDeviceId = 'device_unknown';
    }
    return _cachedPersistentDeviceId!;
  }

  Future<String?> getGatewayIp() async {
    if (kIsWeb) return null;
    try {
      if (Platform.isAndroid) {
        final gw = await _nativeChannel.invokeMethod<String>('getGatewayIp');
        if (gw != null && gw.isNotEmpty && gw != '0.0.0.0') {
          return gw;
        }
      }
    } catch (_) {}
    return null;
  }

  final Set<String> _knownBroadcastIps = {
    '255.255.255.255',
    '192.168.43.255',
    '192.168.49.255',
    '172.20.10.255',
    '127.0.0.1',
  };

  bool _isConnecting = false;

  Future<List<String>> getLocalIps() async {
    final List<String> ips = [];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && !addr.isMulticast) {
            ips.add(addr.address);
            final parts = addr.address.split('.');
            if (parts.length == 4) {
              _knownBroadcastIps.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting local IPs: $e');
    }
    return ips;
  }

  /// Start as Hotspot Host (Mini Militia Mode: Player 1 creates room on Hotspot)
  Future<void> startHosting({
    required String roomCode,
    int entryFee = 100,
  }) async {
    _myDeviceId = await getPersistentDeviceId();
    isHost = true;
    currentRoomCode = roomCode;
    isHostingNotifier.value = true;

    // 1. Bind TCP server for incoming game connections
    if (_tcpServer == null) {
      try {
        _tcpServer = await ServerSocket.bind(
          InternetAddress.anyIPv4,
          gamePort,
          shared: true,
        );
        debugPrint('LanServer listening on port $gamePort');
        _tcpServer!.listen(_handleIncomingClient);
      } catch (e) {
        debugPrint('Could not bind TCP server on $gamePort: $e');
      }
    }

    // 2. Start UDP beacon
    await _initUdpSocket();
    _startBroadcastingBeacon(roomCode: roomCode, entryFee: entryFee);
  }

  /// Start as Wi-Fi Client or Peer Finder (Mini Militia Mode: Player 2 scans Hotspot)
  Future<void> startDiscovery({int entryFee = 100}) async {
    _myDeviceId = await getPersistentDeviceId();
    isSearchingNotifier.value = true;

    // Refresh local IPs & subnet broadcasts
    await getLocalIps();

    // Start UDP socket for receiving beacons & querying
    await _initUdpSocket();

    // Send immediate burst for instant discovery
    _sendDiscoveryQuery();
    Future.delayed(const Duration(milliseconds: 120), () {
      if (isSearchingNotifier.value) _sendDiscoveryQuery();
    });
    Future.delayed(const Duration(milliseconds: 260), () {
      if (isSearchingNotifier.value) _sendDiscoveryQuery();
    });

    // Start TCP server too so if another phone connects to us, we are ready
    if (_tcpServer == null) {
      try {
        _tcpServer = await ServerSocket.bind(
          InternetAddress.anyIPv4,
          gamePort,
          shared: true,
        );
        _tcpServer!.listen(_handleIncomingClient);
      } catch (_) {}
    }

    // Periodic UDP broadcast probe
    _beaconTimer?.cancel();
    _beaconTimer = Timer.periodic(const Duration(milliseconds: 550), (_) {
      _sendDiscoveryQuery();
    });

    // Active Hotspot Gateway Prober (Connects directly to Hotspot host at 192.168.43.1 or DHCP gateway)
    _startGatewayProber();

    // Cleanup stale devices
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final now = DateTime.now();
      final current = List<LanDevice>.from(discoveredDevicesNotifier.value);
      final active = current
          .where((d) => now.difference(d.lastSeen).inSeconds < 5)
          .toList();
      if (active.length != current.length) {
        discoveredDevicesNotifier.value = active;
      }
    });
  }

  /// Probes the Hotspot gateway directly (Instant connection on Hotspot)
  void _startGatewayProber() {
    _gatewayProbeTimer?.cancel();
    _gatewayProbeTimer =
        Timer.periodic(const Duration(milliseconds: 650), (_) async {
      if (isLanConnected || connectedDeviceNotifier.value != null || _isConnecting) return;
      _isConnecting = true;
      try {
        final Set<String> targetIps = {
          '192.168.43.1',
          '192.168.49.1',
          '172.20.10.1',
        };

        final nativeGw = await getGatewayIp();
        if (nativeGw != null && nativeGw.isNotEmpty && nativeGw != '0.0.0.0') {
          targetIps.add(nativeGw);
        }

        final myIps = await getLocalIps();
        targetIps.removeWhere((ip) => myIps.contains(ip));

        for (final ip in targetIps) {
          if (isLanConnected || connectedDeviceNotifier.value != null) break;
          try {
            final s = await Socket.connect(
              ip,
              gamePort,
              timeout: const Duration(milliseconds: 250),
            );
            if (!isLanConnected) {
              debugPrint('Connected via direct gateway probe to $ip:$gamePort!');
              isHost = false;
              _stopDiscoveryTimers();
              _tcpSocket = s;
              try {
                s.setOption(SocketOption.tcpNoDelay, true);
              } catch (_) {}
              _setupSocketListener(s);

              // Send handshake
              final devName = await getDeviceName();
              sendJson({
                'type': 'handshake',
                'uid': UserManager.uid.isNotEmpty ? UserManager.uid : _myDeviceId,
                'deviceId': _myDeviceId,
                'name': UserManager.username,
                'deviceName': devName,
                'trophies': UserManager.trophies,
                'isHost': false,
                'ip': ip,
              });
              break;
            } else {
              try {
                s.destroy();
              } catch (_) {}
            }
          } catch (_) {
            // Host not on this IP or not listening yet
          }
        }
      } finally {
        _isConnecting = false;
      }
    });
  }

  Future<void> _initUdpSocket() async {
    if (_udpSocket != null) return;
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
        reuseAddress: true,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final dg = _udpSocket?.receive();
          if (dg != null) {
            _handleUdpPacket(dg);
          }
        }
      });
      debugPrint('UDP Discovery listening on port $discoveryPort');
    } catch (e) {
      debugPrint('Failed to bind UDP socket: $e');
    }
  }

  void _handleUdpPacket(Datagram dg) {
    try {
      final msg = utf8.decode(dg.data);
      final json = jsonDecode(msg) as Map<String, dynamic>;
      final type = json['type']?.toString();

      final myUid = UserManager.uid;
      final senderId = json['id']?.toString();
      if (senderId != null && senderId == myUid && myUid.isNotEmpty) {
        return; // Ignore self packets
      }

      if (type == 'PUCKARENA_BEACON') {
        final device = LanDevice.fromJson(json, dg.address.address);
        final list = List<LanDevice>.from(discoveredDevicesNotifier.value);
        final index = list.indexWhere(
          (d) => d.id == device.id || d.ipAddress == device.ipAddress,
        );
        if (index >= 0) {
          list[index] = device;
        } else {
          list.add(device);
        }
        discoveredDevicesNotifier.value = list;
      } else if (type == 'PUCKARENA_QUERY' && isHostingNotifier.value) {
        _sendHostBeacon(roomCode: currentRoomCode);
      }
    } catch (_) {}
  }

  Future<void> _sendDiscoveryQuery() async {
    if (_udpSocket == null) return;
    try {
      final devName = await getDeviceName();
      final query = jsonEncode({
        'type': 'PUCKARENA_QUERY',
        'id': UserManager.uid,
        'clientName': UserManager.username,
        'deviceName': devName,
      });
      final bytes = utf8.encode(query);
      _broadcastBytes(bytes);
    } catch (_) {}
  }

  void _startBroadcastingBeacon({required String roomCode, required int entryFee}) {
    _beaconTimer?.cancel();
    _sendHostBeacon(roomCode: roomCode, entryFee: entryFee);
    _beaconTimer = Timer.periodic(const Duration(milliseconds: 550), (_) {
      _sendHostBeacon(roomCode: roomCode, entryFee: entryFee);
    });
  }

  Future<void> _sendHostBeacon({required String roomCode, int entryFee = 100}) async {
    if (_udpSocket == null) return;
    try {
      final devName = await getDeviceName();
      final ips = await getLocalIps();
      final myIp = ips.isNotEmpty ? ips.first : '';

      final beacon = jsonEncode({
        'type': 'PUCKARENA_BEACON',
        'id': UserManager.uid.isNotEmpty
            ? UserManager.uid
            : 'host_${DateTime.now().millisecondsSinceEpoch}',
        'hostName': UserManager.username,
        'deviceName': devName,
        'ip': myIp,
        'port': gamePort,
        'entryFee': entryFee,
        'trophies': UserManager.trophies,
        'roomCode': roomCode,
        'isHost': true,
      });
      final bytes = utf8.encode(beacon);
      _broadcastBytes(bytes);
    } catch (_) {}
  }

  void _broadcastBytes(List<int> bytes) {
    if (_udpSocket == null) return;
    for (final ip in _knownBroadcastIps) {
      try {
        _udpSocket!.send(bytes, InternetAddress(ip), discoveryPort);
      } catch (_) {}
    }
  }

  /// Connect to a discovered real device over TCP socket
  Future<bool> connectToDevice(LanDevice device) async {
    if (isLanConnected) return true;
    if (_isConnecting) return false;
    _isConnecting = true;

    try {
      debugPrint('Connecting to real device at ${device.ipAddress}:${device.port}...');
      final s = await Socket.connect(
        device.ipAddress,
        device.port,
        timeout: const Duration(milliseconds: 1800),
      );
      if (isLanConnected) {
        try {
          s.destroy();
        } catch (_) {}
        _isConnecting = false;
        return true;
      }
      isHost = false;
      _stopDiscoveryTimers();
      currentRoomCode = device.roomCode;
      _tcpSocket = s;
      try {
        s.setOption(SocketOption.tcpNoDelay, true);
      } catch (_) {}

      _setupSocketListener(s);
      connectedDeviceNotifier.value = device;

      // Send handshake
      final devName = await getDeviceName();
      sendJson({
        'type': 'handshake',
        'uid': UserManager.uid.isNotEmpty ? UserManager.uid : _myDeviceId,
        'deviceId': _myDeviceId,
        'name': UserManager.username,
        'deviceName': devName,
        'trophies': UserManager.trophies,
        'isHost': false,
      });

      _isConnecting = false;
      return true;
    } catch (e) {
      debugPrint('Failed to connect to LAN device: $e');
      _isConnecting = false;
      return false;
    }
  }

  void _handleIncomingClient(Socket client) async {
    debugPrint('Incoming client connected from ${client.remoteAddress.address}:${client.remotePort}');
    if (isLanConnected) {
      debugPrint('Already connected to a peer; closing duplicate incoming socket');
      try {
        client.destroy();
      } catch (_) {}
      return;
    }
    isHost = true;
    _stopDiscoveryTimers();
    _tcpSocket = client;
    try {
      client.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    _setupSocketListener(client);

    final devName = await getDeviceName();
    sendJson({
      'type': 'handshake',
      'uid': UserManager.uid.isNotEmpty ? UserManager.uid : _myDeviceId,
      'deviceId': _myDeviceId,
      'name': UserManager.username,
      'deviceName': devName,
      'trophies': UserManager.trophies,
      'roomCode': currentRoomCode,
      'isHost': true,
    });
  }

  void _setupSocketListener(Socket socket) {
    _socketLineSubscription?.cancel();
    _socketLineSubscription = socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
      (line) {
        _handleIncomingSocketLine(line);
      },
      onError: (err) {
        debugPrint('LAN Socket error: $err');
        _handleDisconnect(socket);
      },
      onDone: () {
        debugPrint('LAN Socket closed');
        _handleDisconnect(socket);
      },
    );
  }

  void _handleIncomingSocketLine(String line) {
    if (line.trim().isEmpty) return;
    try {
      final json = jsonDecode(line) as Map<String, dynamic>;
      final type = json['type']?.toString();

      if (type == 'handshake') {
        final peerIsHost = json['isHost'] as bool?;
        final peerId = json['deviceId']?.toString() ?? json['uid']?.toString() ?? '';
        if (peerIsHost != null && peerIsHost == isHost && _myDeviceId.isNotEmpty && peerId.isNotEmpty) {
          isHost = _myDeviceId.compareTo(peerId) < 0;
          debugPrint('Resolved simultaneous connect tie-breaker: isHost=$isHost');
        }
        final oppDevice = LanDevice(
          id: json['uid']?.toString() ?? 'lan_peer',
          hostName: json['name']?.toString() ?? 'REAL_PLAYER',
          deviceName: json['deviceName']?.toString() ?? 'Real Mobile Device',
          ipAddress: _tcpSocket?.remoteAddress.address ?? '127.0.0.1',
          port: gamePort,
          trophies: (json['trophies'] as num?)?.toInt() ?? 450,
          roomCode: json['roomCode']?.toString() ?? currentRoomCode,
          lastSeen: DateTime.now(),
          isHost: !isHost,
        );
        connectedDeviceNotifier.value = oppDevice;
        debugPrint('Handshake established with real device: ${oppDevice.deviceName} (${oppDevice.hostName}) isHost=$isHost');
      } else if (type == 'shot') {
        _shotStreamController.add(json);
      } else if (type == 'drag') {
        _dragStreamController.add(json);
      } else if (type == 'sync') {
        final sec = (json['secondsLeft'] as num?)?.toInt();
        if (sec != null) {
          syncedSecondsNotifier.value = sec;
        }
        final rawPucks = json['pucks'];
        if (rawPucks is List) {
          _syncStreamController.add(rawPucks);
        }
      } else if (type == 'game_over') {
        _gameOverStreamController.add(json['winner']?.toString() ?? 'opponent');
      } else if (type == 'play_again') {
        final r = (json['round'] as num?)?.toInt() ?? 2;
        _playAgainStreamController.add(r);
      }
    } catch (e) {
      debugPrint('Error parsing LAN socket message: $e');
    }
  }

  void sendJson(Map<String, dynamic> data) {
    if (_tcpSocket == null) return;
    try {
      final jsonString = jsonEncode(data);
      _tcpSocket!.writeln(jsonString);
    } catch (e) {
      debugPrint('Failed to send JSON over LAN socket: $e');
    }
  }

  void sendDrag({
    required int idx,
    required double nx,
    required double ny,
  }) {
    sendJson({
      'type': 'drag',
      'idx': idx,
      'nx': nx,
      'ny': ny,
    });
  }

  void sendShot({
    required int idx,
    required double nx,
    required double ny,
    required double nvx,
    required double nvy,
  }) {
    sendJson({
      'type': 'shot',
      'senderUid': UserManager.uid,
      'idx': idx,
      'nx': nx,
      'ny': ny,
      'nvx': nvx,
      'nvy': nvy,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void sendPuckSync(List<Map<String, dynamic>> pucks, {int? secondsLeft}) {
    sendJson({
      'type': 'sync',
      'pucks': pucks,
      if (secondsLeft != null) 'secondsLeft': secondsLeft,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void sendGameOver(String winner) {
    sendJson({
      'type': 'game_over',
      'winner': winner,
    });
  }

  void sendPlayAgain(int round) {
    sendJson({
      'type': 'play_again',
      'round': round,
    });
  }

  void _handleDisconnect([Socket? closedSocket]) {
    if (closedSocket != null && _tcpSocket != closedSocket) {
      return;
    }
    _tcpSocket = null;
    connectedDeviceNotifier.value = null;
  }

  Future<void> _cleanupTcp() async {
    _socketLineSubscription?.cancel();
    _socketLineSubscription = null;
    try {
      _tcpSocket?.destroy();
      await _tcpSocket?.close();
    } catch (_) {}
    _tcpSocket = null;
  }

  Future<void> stopAll() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _gatewayProbeTimer?.cancel();
    _gatewayProbeTimer = null;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;

    isHostingNotifier.value = false;
    isSearchingNotifier.value = false;
    isHost = false;
    currentRoomCode = '';
    _isConnecting = false;

    await _cleanupTcp();

    try {
      await _tcpServer?.close();
    } catch (_) {}
    _tcpServer = null;

    try {
      _udpSocket?.close();
    } catch (_) {}
    _udpSocket = null;

    connectedDeviceNotifier.value = null;
    discoveredDevicesNotifier.value = [];
  }
}
