import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/sos_packet.dart';
import 'firebase_service.dart';

/// Persists SOS packets locally and uploads them when a network is available.
/// Connectivity is only a hint; upload errors keep the packet queued.
class SyncService {
  SyncService({
    FirebaseService? firebase,
    Connectivity? connectivity,
    SharedPreferencesAsync? preferences,
  }) : _firebase = firebase ?? FirebaseService.instance,
       _connectivity = connectivity ?? Connectivity(),
       _preferences = preferences ?? SharedPreferencesAsync();

  static const String _queueKey = 'beacon_net_pending_sos_v1';

  final FirebaseService _firebase;
  final Connectivity _connectivity;
  final SharedPreferencesAsync _preferences;
  final LinkedHashMap<String, SosPacket> _queue = LinkedHashMap();
  final StreamController<SosPacket> _uploaded =
      StreamController<SosPacket>.broadcast();
  Future<void>? _initialization;
  Future<void>? _flushOperation;
  int _queueRevision = 0;
  int? _flushStartRevision;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _disposed = false;
  bool _flushFailed = false;

  Stream<SosPacket> get onUploaded => _uploaded.stream;
  int get pendingCount => _queue.length;
  List<SosPacket> get pendingPackets => List.unmodifiable(_queue.values);

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    final stored = await _preferences.getString(_queueKey);
    if (stored != null && stored.isNotEmpty) {
      try {
        final decoded = jsonDecode(stored);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              try {
                final packet = SosPacket.fromJson(
                  Map<String, dynamic>.from(item),
                );
                if (packet.type == SosPacketType.sos) {
                  _queue.putIfAbsent(packet.sosId, () => packet);
                }
              } on FormatException catch (error) {
                debugPrint('Skipping invalid queued SOS: $error');
              }
            }
          }
        }
      } on FormatException catch (error) {
        debugPrint('Discarding invalid local SOS queue: $error');
        await _preferences.remove(_queueKey);
      }
    }

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        if (results.any((result) => result != ConnectivityResult.none)) {
          unawaited(flush());
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Connectivity listener error: $error');
      },
    );
  }

  /// Saves locally before attempting upload, so a failed upload survives app
  /// restarts and can be retried after connectivity returns.
  Future<void> enqueue(SosPacket packet) async {
    if (_disposed) throw StateError('SyncService has been disposed.');
    if (packet.type != SosPacketType.sos) {
      throw ArgumentError.value(packet.type, 'packet.type', 'must be SOS');
    }

    await initialize();
    if (!_queue.containsKey(packet.sosId)) {
      _queue[packet.sosId] = packet;
      _queueRevision++;
    }
    await _persistQueue();
    // The packet is safely stored now. Upload in the background so an offline
    // Firestore request cannot delay delivery to nearby devices.
    unawaited(flush().catchError((Object error) {
      debugPrint('Could not start SOS upload: $error');
    }));
  }

  Future<void> flush() async {
    if (_disposed) return;
    await initialize();
    final activeFlush = _flushOperation;
    if (activeFlush != null) {
      final activeStartRevision = _flushStartRevision ?? _queueRevision;
      await activeFlush;
      if (!_disposed &&
          !_flushFailed &&
          _queue.isNotEmpty &&
          _queueRevision > activeStartRevision) {
        await flush();
      }
      return;
    }

    final startRevision = _queueRevision;
    _flushStartRevision = startRevision;
    _flushFailed = false;
    final operation = _flushQueue();
    _flushOperation = operation;
    try {
      await operation;
    } finally {
      if (identical(_flushOperation, operation)) {
        _flushOperation = null;
        _flushStartRevision = null;
      }
    }
    if (!_disposed &&
        !_flushFailed &&
        _queue.isNotEmpty &&
        _queueRevision > startRevision) {
      await flush();
    }
  }

  Future<void> _flushQueue() async {
    while (!_disposed && _queue.isNotEmpty) {
      final id = _queue.keys.first;
      final packet = _queue[id]!;
      try {
        await _firebase.uploadSos(packet);
        _queue.remove(id);
        if (!_uploaded.isClosed) _uploaded.add(packet);
        await _persistQueue();
        debugPrint('Queued SOS $id uploaded.');
      } catch (error) {
        // Keep the item and retry on the next connectivity change or enqueue.
        _flushFailed = true;
        debugPrint('SOS $id remains queued: $error');
        return;
      }
    }
  }

  Future<void> _persistQueue() async {
    if (_queue.isEmpty) {
      await _preferences.remove(_queueKey);
      return;
    }
    final encoded = jsonEncode(
      _queue.values.map((packet) => packet.toJson()).toList(),
    );
    await _preferences.setString(_queueKey, encoded);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _connectivitySubscription?.cancel();
    await _uploaded.close();
  }
}
