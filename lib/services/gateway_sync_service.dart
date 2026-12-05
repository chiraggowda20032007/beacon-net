import 'dart:async';

import 'package:flutter/foundation.dart';

import '../controllers/sos_controller.dart';
import '../models/sos_packet.dart' as mesh;
import '../models/sos_request.dart' as firestore;
import 'firebase_service.dart';
import 'sync_service.dart';

/// Queues received mesh SOS packets and relays Firestore status changes over
/// the mesh. The caller owns and starts the MeshService.
class GatewaySyncService {
  GatewaySyncService({
    required this.controller,
    FirebaseService? firebase,
    SyncService? syncService,
  }) : _firebase = firebase ?? FirebaseService.instance,
       _syncService =
           syncService ??
           SyncService(firebase: firebase ?? FirebaseService.instance),
       _ownsSyncService = syncService == null {
    _lastPeerCount = controller.peerCount;
    controller.addListener(_handleControllerChanged);
    _packetSubscription = controller.onSosReceived.listen(
      _handleIncomingSos,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Mesh SOS stream error: $error');
      },
    );
    _uploadedSubscription = _syncService.onUploaded.listen(
      _watchUploadedSos,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('SOS upload stream error: $error');
      },
    );
    unawaited(
      _syncService.initialize().then((_) => _syncService.flush()).catchError((
        Object error,
      ) {
        debugPrint('Could not initialize SOS sync queue: $error');
      }),
    );
  }

  final SosController controller;
  final FirebaseService _firebase;
  final SyncService _syncService;
  final bool _ownsSyncService;
  late final StreamSubscription<mesh.SosPacket> _packetSubscription;
  late final StreamSubscription<mesh.SosPacket> _uploadedSubscription;
  final Map<String, StreamSubscription<firestore.SosRequest?>> _statusStreams =
      {};
  final Map<String, mesh.SosStatus> _lastRelayedStatus = {};
  late int _lastPeerCount;
  bool _disposed = false;

  int get pendingSyncCount => _syncService.pendingCount;

  /// Queues an SOS created on this phone as well as packets received from mesh.
  Future<void> queueSos(mesh.SosPacket packet) => _syncService.enqueue(packet);

  void _handleControllerChanged() {
    final peerCount = controller.peerCount;
    final gainedPeer = peerCount > _lastPeerCount;
    _lastPeerCount = peerCount;
    if (gainedPeer) unawaited(_relayQueuedSos());
  }

  Future<void> _relayQueuedSos() async {
    try {
      await _syncService.initialize();
      for (final packet in _syncService.pendingPackets) {
        await controller.relayQueuedSos(packet);
      }
    } catch (error) {
      debugPrint('Could not relay locally queued SOS packets: $error');
    }
  }

  void _handleIncomingSos(mesh.SosPacket packet) {
    if (_disposed || packet.type != mesh.SosPacketType.sos) return;
    unawaited(_enqueue(packet));
  }

  Future<void> _enqueue(mesh.SosPacket packet) async {
    try {
      await _syncService.enqueue(packet);
    } catch (error) {
      debugPrint('Could not queue mesh SOS ${packet.sosId}: $error');
    }
  }

  void _watchUploadedSos(mesh.SosPacket packet) {
    final sosId = packet.sosId;
    if (_disposed || _statusStreams.containsKey(sosId)) return;

    _statusStreams[sosId] = _firebase
        .watchStatus(sosId)
        .listen(
          (request) {
            if (_disposed || request == null) return;
            final status = switch (request.status) {
              firestore.SosStatus.pending => null,
              firestore.SosStatus.acknowledged => mesh.SosStatus.acknowledged,
              firestore.SosStatus.resolved => mesh.SosStatus.resolved,
            };
            if (status == null || _lastRelayedStatus[sosId] == status) return;

            _lastRelayedStatus[sosId] = status;
            unawaited(
              controller.acknowledge(packet, status: status).catchError((
                error,
              ) {
                debugPrint('Could not broadcast SOS acknowledgement: $error');
                return 0;
              }),
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Firestore SOS status stream error: $error');
          },
        );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    controller.removeListener(_handleControllerChanged);
    await _packetSubscription.cancel();
    await _uploadedSubscription.cancel();
    await Future.wait(
      _statusStreams.values.map((subscription) => subscription.cancel()),
    );
    _statusStreams.clear();
    if (_ownsSyncService) await _syncService.dispose();
  }
}
