import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/sos_packet.dart';

/// Use one instance for the app. The Nearby plugin shares callbacks globally.
class MeshService {
  MeshService({this.serviceId = 'com.beaconnet.mesh'});

  final String serviceId;
  final Nearby _nearby = Nearby();
  final String _endpointName =
      'Beacon Net ${Random.secure().nextInt(1 << 32).toRadixString(36)}';

  final _packets = StreamController<SosPacket>.broadcast();
  final _messages = StreamController<String>.broadcast();
  final _peerCounts = StreamController<int>.broadcast();
  final _discovered = <String, String>{};
  final _connecting = <String>{};
  final _connected = <String>{};
  final _reconnectTimers = <String, Timer>{};
  final _reconnectAttempts = <String, int>{};
  Future<void>? _starting;
  Future<void>? _stopping;
  Timer? _retryTimer;
  int _session = 0;
  bool _running = false;
  bool _disposed = false;

  Stream<SosPacket> get onPacket => _packets.stream;
  Stream<String> get onMessage => _messages.stream;
  Stream<int> get onPeerCountChanged => _peerCounts.stream;
  int get peerCount => _connected.length;

  Future<void> start() async {
    await _stopping;
    if (_disposed) throw StateError('MeshService has been disposed.');
    final starting = _starting;
    if (starting != null) return starting;
    if (_running) return;

    _starting = _start();
    try {
      await _starting;
    } finally {
      _starting = null;
    }
  }

  Future<void> _start() async {
    await _requestPermissions();
    if (_disposed) return;
    final session = ++_session;
    _running = true;

    try {
      final advertising = await _nearby.startAdvertising(
        _endpointName,
        Strategy.P2P_CLUSTER,
        serviceId: serviceId,
        onConnectionInitiated: (id, _) => _accept(id, session),
        onConnectionResult: (id, status) =>
            _connectionResult(id, status, session),
        onDisconnected: (id) => _disconnected(id, session),
      );
      if (!advertising) throw StateError('Nearby advertising could not start.');

      final discovering = await _nearby.startDiscovery(
        _endpointName,
        Strategy.P2P_CLUSTER,
        serviceId: serviceId,
        onEndpointFound: (id, name, _) {
          if (!_isCurrent(session)) return;
          _discovered[id] = name;
          _reconnectAttempts.remove(id);
          unawaited(_connect(id, name, session));
        },
        onEndpointLost: (id) {
          if (_isCurrent(session)) {
            _discovered.remove(id);
            _reconnectTimers.remove(id)?.cancel();
            _reconnectAttempts.remove(id);
          }
        },
      );
      if (!discovering) throw StateError('Nearby discovery could not start.');

      _retryTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        for (final entry in _discovered.entries) {
          unawaited(_connect(entry.key, entry.value, session));
        }
      });
    } catch (_) {
      await _stopTransport();
      rethrow;
    }
  }

  Future<void> _requestPermissions() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Beacon Net mesh requires Android.');
    }
    final sdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    final required = <Permission>[
      if (sdk <= 32) Permission.locationWhenInUse,
      if (sdk >= 31) ...[
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
      ],
      if (sdk >= 33) Permission.nearbyWifiDevices,
    ];
    // On Android 13+ GPS is optional for mesh discovery but useful for SOS.
    final statuses = await [
      ...required,
      if (sdk >= 33) Permission.locationWhenInUse,
    ].request();
    if (required.any((permission) => statuses[permission]?.isGranted != true)) {
      throw StateError(
        'Allow Nearby devices and, if requested, precise Location in Settings.',
      );
    }
    if (sdk <= 32 &&
        !await Permission.locationWhenInUse.serviceStatus.isEnabled) {
      throw StateError(
        'Turn on Location in Android settings to discover peers.',
      );
    }
  }

  bool _isCurrent(int session) => _running && !_disposed && _session == session;

  Future<void> _connect(String id, String name, int session) async {
    // Both devices discover. Only one initiates any given pair of endpoints.
    if (!_isCurrent(session) ||
        _endpointName.compareTo(name) >= 0 ||
        _connected.contains(id) ||
        !_connecting.add(id)) {
      return;
    }
    try {
      final requested = await _nearby.requestConnection(
        _endpointName,
        id,
        onConnectionInitiated: (id, _) => _accept(id, session),
        onConnectionResult: (id, status) =>
            _connectionResult(id, status, session),
        onDisconnected: (id) => _disconnected(id, session),
      );
      if (!requested && _isCurrent(session)) {
        _connecting.remove(id);
        _scheduleReconnect(id, session);
      }
    } on PlatformException {
      if (_isCurrent(session)) {
        _connecting.remove(id);
        _scheduleReconnect(id, session);
      }
    }
  }

  Future<void> _accept(String id, int session) async {
    if (!_isCurrent(session)) return;
    _connecting.add(id);
    try {
      final accepted = await _nearby.acceptConnection(
        id,
        onPayLoadRecieved: (_, payload) => _receive(payload, session),
      );
      if (!accepted && _isCurrent(session)) {
        _connecting.remove(id);
        _scheduleReconnect(id, session);
      }
    } on PlatformException {
      if (_isCurrent(session)) {
        _connecting.remove(id);
        _scheduleReconnect(id, session);
      }
    }
  }

  void _connectionResult(String id, Status status, int session) {
    if (!_isCurrent(session)) return;
    _connecting.remove(id);
    if (status == Status.CONNECTED && _connected.add(id)) {
      _reconnectTimers.remove(id)?.cancel();
      _reconnectAttempts.remove(id);
      _peerCounts.add(peerCount);
    } else if (status != Status.CONNECTED) {
      _scheduleReconnect(id, session);
    }
  }

  void _disconnected(String id, int session) {
    if (!_isCurrent(session)) return;
    _connecting.remove(id);
    if (_connected.remove(id)) _peerCounts.add(peerCount);
    _scheduleReconnect(id, session);
  }

  void _scheduleReconnect(String id, int session) {
    if (!_isCurrent(session) ||
        !_discovered.containsKey(id) ||
        _connected.contains(id) ||
        _connecting.contains(id) ||
        _reconnectTimers.containsKey(id)) {
      return;
    }

    final attempt = _reconnectAttempts.update(
      id,
      (previous) => previous + 1,
      ifAbsent: () => 1,
    );
    final delayMs = min(300 * (1 << (attempt - 1)), 4000);
    _reconnectTimers[id] = Timer(Duration(milliseconds: delayMs), () {
      _reconnectTimers.remove(id);
      final name = _discovered[id];
      if (name != null && _isCurrent(session)) {
        unawaited(_connect(id, name, session));
      }
    });
  }

  void _receive(Payload payload, int session) {
    final bytes = payload.bytes;
    if (!_isCurrent(session) ||
        payload.type != PayloadType.BYTES ||
        bytes == null) {
      return;
    }
    try {
      final message = utf8.decode(bytes);
      if (message == 'hello') {
        _messages.add(message);
        return;
      }
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic>) {
        _packets.add(SosPacket.fromJson(decoded));
      }
    } on FormatException {
      // Ignore malformed payloads so the stream keeps delivering valid packets.
    }
  }

  /// Returns the number of peers for which Nearby accepted the send request.
  /// This count is not a delivery acknowledgement.
  Future<int> broadcast(SosPacket packet) =>
      _broadcast(jsonEncode(packet.toJson()));

  Future<int> sendHello() => _broadcast('hello');

  Future<int> _broadcast(String message) async {
    final bytes = Uint8List.fromList(utf8.encode(message));
    final results = await Future.wait(
      _connected.toList().map((id) async {
        try {
          await _nearby.sendBytesPayload(id, bytes);
          return true;
        } on PlatformException {
          return false;
        }
      }),
    );
    return results.where((sent) => sent).length;
  }

  Future<void> stop() async {
    final stopping = _stopping;
    if (stopping != null) return stopping;

    _stopping = _stop();
    try {
      await _stopping;
    } finally {
      _stopping = null;
    }
  }

  Future<void> _stop() async {
    try {
      await _starting;
    } catch (_) {
      // Startup already shut down a partially started transport.
    }
    if (_running) await _stopTransport();
  }

  Future<void> _stopTransport() async {
    _running = false;
    _retryTimer?.cancel();
    for (final timer in _reconnectTimers.values) {
      timer.cancel();
    }
    _reconnectTimers.clear();
    _reconnectAttempts.clear();
    _discovered.clear();
    _connecting.clear();
    if (_connected.isNotEmpty) {
      _connected.clear();
      _peerCounts.add(0);
    }
    await Future.wait([
      _nearby.stopDiscovery(),
      _nearby.stopAdvertising(),
      _nearby.stopAllEndpoints(),
    ]);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await stop();
    } finally {
      await Future.wait([
        _packets.close(),
        _messages.close(),
        _peerCounts.close(),
      ]);
    }
  }
}
