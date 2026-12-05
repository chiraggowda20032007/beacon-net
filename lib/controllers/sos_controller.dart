import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/sos_packet.dart';
import '../services/mesh_service.dart';

/// Connects the mesh transport to UI state. The caller owns the MeshService.
class SosController extends ChangeNotifier {
  SosController({required MeshService mesh}) : _mesh = mesh {
    _packetSubscription = mesh.onPacket.listen(_receive);
    _peerSubscription = mesh.onPeerCountChanged.listen(
      (_) => notifyListeners(),
    );
  }

  final MeshService _mesh;
  // An acknowledgement shares the SOS ID. Track it separately from the SOS.
  final _seen = <(String, SosPacketType, SosStatus?)>{};
  final _outgoingById = <String, SosPacket>{};
  final _incomingById = <String, SosPacket>{};
  late final StreamSubscription<SosPacket> _packetSubscription;
  late final StreamSubscription<int> _peerSubscription;
  final _received = StreamController<SosPacket>.broadcast();
  String? _latestOutgoingId;
  String? _latestIncomingId;

  int get peerCount => _mesh.peerCount;
  SosPacket? get latestOutgoing => _outgoingById[_latestOutgoingId];
  SosPacket? get latestIncoming => _incomingById[_latestIncomingId];

  /// Emits each remote SOS once for the UI and for the gateway to sync.
  Stream<SosPacket> get onSosReceived => _received.stream;

  SosPacket? outgoingById(String sosId) => _outgoingById[sosId];

  /// Starts a new SOS or retries a locally originated SOS with the same ID.
  /// Returns the number of connected peers that accepted the send request.
  Future<int> sendSos(SosPacket packet) {
    if (packet.type != SosPacketType.sos ||
        packet.hopCount != 0 ||
        packet.status != SosStatus.sent) {
      throw ArgumentError('A new SOS must have status sent and zero hops.');
    }
    if (_incomingById.containsKey(packet.sosId)) {
      throw ArgumentError('This SOS ID belongs to an incoming request.');
    }
    final outgoing = _outgoingById.putIfAbsent(packet.sosId, () => packet);
    if (outgoing.status.isAcknowledgement) return Future.value(0);

    _remember(outgoing);
    _latestOutgoingId = outgoing.sosId;
    notifyListeners();
    return _mesh.broadcast(outgoing);
  }

  /// Relays an SOS retained locally when a new mesh peer becomes available.
  Future<int> relayQueuedSos(SosPacket packet) {
    if (packet.type != SosPacketType.sos || packet.hopCount >= packet.maxHops) {
      return Future.value(0);
    }
    return _mesh.broadcast(packet.copyWith(status: SosStatus.relayed));
  }

  /// Starts an acknowledgement on the responder or internet gateway phone.
  Future<int> acknowledge(
    SosPacket packet, {
    SosStatus status = SosStatus.acknowledged,
  }) {
    final ack = packet.acknowledgement(status: status);
    _remember(ack);
    _applyAcknowledgement(ack);
    return _mesh.broadcast(ack);
  }

  bool _remember(SosPacket packet) => _seen.add((
    packet.sosId,
    packet.type,
    packet.type == SosPacketType.ack ? packet.status : null,
  ));

  void _receive(SosPacket packet) {
    if (packet.hopCount >= packet.maxHops || !_remember(packet)) return;

    final hopCount = packet.hopCount + 1;
    if (packet.type == SosPacketType.ack) {
      _applyAcknowledgement(packet);
    } else {
      final received = packet.copyWith(
        hopCount: hopCount,
        status: SosStatus.received,
      );
      _incomingById[packet.sosId] = received;
      _latestIncomingId = packet.sosId;
      _received.add(received);
      notifyListeners();
    }

    if (hopCount < packet.maxHops) {
      unawaited(
        _mesh.broadcast(
          packet.copyWith(
            hopCount: hopCount,
            status: packet.type == SosPacketType.sos
                ? SosStatus.relayed
                : packet.status,
          ),
        ),
      );
    }
  }

  void _applyAcknowledgement(SosPacket ack) {
    final outgoing = _outgoingById[ack.sosId];
    final incoming = _incomingById[ack.sosId];
    if (outgoing != null && ack.status.index > outgoing.status.index) {
      _outgoingById[ack.sosId] = outgoing.copyWith(status: ack.status);
      notifyListeners();
    } else if (incoming != null && ack.status.index > incoming.status.index) {
      _incomingById[ack.sosId] = incoming.copyWith(status: ack.status);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_packetSubscription.cancel());
    unawaited(_peerSubscription.cancel());
    unawaited(_received.close());
    super.dispose();
  }
}
