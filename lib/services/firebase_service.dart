import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/sos_request.dart';

class FirebaseService {
  FirebaseService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirebaseService instance = FirebaseService();

  static const String collectionName = 'sos_requests';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection(collectionName);

  /// Saves a Nearby Connections packet and returns its Firestore document ID.
  ///
  /// The Firestore document ID is also stored as `requestId`. The request is
  /// always created with status `pending` and a server-generated timestamp.
  Future<String> saveIncomingSos(Map<String, dynamic> packet) async {
    final document = _requests.doc();
    final request = SosRequest.fromPacket(packet, requestId: document.id);

    await document.set(request.toFirestore());
    return document.id;
  }

  /// Creates an SOS request from a packet using the same path as incoming SOS.
  Future<String> createSosRequest(Map<String, dynamic> request) {
    return saveIncomingSos(request);
  }

  /// Reads one SOS request. Returns null if the document does not exist.
  Future<SosRequest?> getSosRequest(String requestId) async {
    final snapshot = await _requests.doc(requestId).get();
    if (!snapshot.exists) {
      return null;
    }
    return SosRequest.fromFirestore(snapshot);
  }

  /// Streams one SOS request, including later status changes.
  Stream<SosRequest?> watchSosRequest(String requestId) {
    return _requests.doc(requestId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return null;
      }
      return SosRequest.fromFirestore(snapshot);
    });
  }

  /// Streams pending and acknowledged requests for the responder dashboard.
  Stream<List<SosRequest>> watchActiveSosRequests() {
    return _requests
        .where(
          'status',
          whereIn: [SosStatus.pending.name, SosStatus.acknowledged.name],
        )
        .snapshots()
        .map((snapshot) {
          final requests = snapshot.docs.map(SosRequest.fromFirestore).toList();
          requests.sort((first, second) {
            final firstTime =
                first.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final secondTime =
                second.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return secondTime.compareTo(firstTime);
          });
          return requests;
        });
  }

  /// Marks a request acknowledged and records the responder and server time.
  Future<void> acknowledgeSosRequest(
    String requestId, {
    required String responderId,
  }) async {
    final cleanResponderId = responderId.trim();
    if (cleanResponderId.isEmpty) {
      throw ArgumentError.value(
        responderId,
        'responderId',
        'must not be empty',
      );
    }

    await _requests.doc(requestId).update({
      'status': SosStatus.acknowledged.name,
      'acknowledgedAt': FieldValue.serverTimestamp(),
      'acknowledgedBy': cleanResponderId,
    });
  }

  /// Marks a request resolved. Existing acknowledgement information is kept.
  Future<void> resolveSosRequest(String requestId) async {
    await _requests.doc(requestId).update({'status': SosStatus.resolved.name});
  }
}
