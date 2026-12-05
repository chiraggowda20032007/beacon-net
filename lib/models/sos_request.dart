import 'package:cloud_firestore/cloud_firestore.dart';

enum SosStatus {
  pending,
  acknowledged,
  resolved;

  static SosStatus fromValue(Object? value) {
    return switch (value) {
      'pending' => SosStatus.pending,
      'acknowledged' => SosStatus.acknowledged,
      'resolved' => SosStatus.resolved,
      _ => throw FormatException('Unknown SOS status: $value'),
    };
  }
}

class SosRequest {
  const SosRequest({
    required this.requestId,
    required this.patientId,
    required this.patientName,
    required this.age,
    required this.gender,
    required this.phoneNumber,
    required this.bloodGroup,
    required this.allergies,
    required this.conditions,
    required this.emergencyContact,
    required this.latitude,
    required this.longitude,
    required this.locationAvailable,
    required this.emergencyType,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.acknowledgedAt,
    required this.acknowledgedBy,
  });

  final String requestId;
  final String patientId;
  final String patientName;
  final int age;
  final String gender;
  final String phoneNumber;
  final String bloodGroup;
  final List<String> allergies;
  final List<String> conditions;
  final Map<String, dynamic> emergencyContact;
  final double latitude;
  final double longitude;
  final bool locationAvailable;
  final String emergencyType;
  final String message;
  final SosStatus status;
  final DateTime? createdAt;
  final DateTime? acknowledgedAt;
  final String? acknowledgedBy;

  /// Builds a new pending request from a teammate's packet.
  ///
  /// The Firestore document ID is supplied by the service and becomes
  /// [requestId]. Missing optional medical details are stored as empty values.
  factory SosRequest.fromPacket(
    Map<String, dynamic> packet, {
    required String requestId,
  }) {
    final latitude = _requiredNumber(packet, 'latitude');
    final longitude = _requiredNumber(packet, 'longitude');

    if (latitude < -90 || latitude > 90) {
      throw const FormatException('latitude must be between -90 and 90.');
    }
    if (longitude < -180 || longitude > 180) {
      throw const FormatException('longitude must be between -180 and 180.');
    }

    return SosRequest(
      requestId: requestId,
      patientId: _requiredString(packet, 'patientId'),
      patientName: _requiredString(packet, 'patientName'),
      age: (packet['age'] as num?)?.toInt() ?? 0,
      gender: _optionalString(packet['gender']),
      phoneNumber: _optionalString(packet['phoneNumber']),
      bloodGroup: _optionalString(packet['bloodGroup']),
      allergies: _stringList(packet['allergies']),
      conditions: _stringList(packet['conditions']),
      emergencyContact: _contactMap(packet['emergencyContact']),
      latitude: latitude,
      longitude: longitude,
      locationAvailable:
          packet['locationAvailable'] as bool? ??
          (latitude != 0 || longitude != 0),
      emergencyType: _optionalString(packet['emergencyType']),
      message: _optionalString(packet['message']),
      status: SosStatus.pending,
      createdAt: null,
      acknowledgedAt: null,
      acknowledgedBy: null,
    );
  }

  /// Reads a Firestore document. The document ID is the source of requestId.
  factory SosRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw StateError('SOS request ${snapshot.id} has no document data.');
    }

    return SosRequest(
      requestId: snapshot.id,
      patientId: _optionalString(data['patientId']),
      patientName: _optionalString(data['patientName']),
      age: (data['age'] as num?)?.toInt() ?? 0,
      gender: _optionalString(data['gender']),
      phoneNumber: _optionalString(data['phoneNumber']),
      bloodGroup: _optionalString(data['bloodGroup']),
      allergies: _stringList(data['allergies']),
      conditions: _stringList(data['conditions']),
      emergencyContact: _contactMap(data['emergencyContact']),
      latitude: _numberOrZero(data['latitude']),
      longitude: _numberOrZero(data['longitude']),
      locationAvailable:
          data['locationAvailable'] as bool? ??
          (_numberOrZero(data['latitude']) != 0 ||
              _numberOrZero(data['longitude']) != 0),
      emergencyType: _optionalString(data['emergencyType']),
      message: _optionalString(data['message']),
      status: SosStatus.fromValue(data['status']),
      createdAt: _dateTime(data['createdAt']),
      acknowledgedAt: _dateTime(data['acknowledgedAt']),
      acknowledgedBy: data['acknowledgedBy'] == null
          ? null
          : _optionalString(data['acknowledgedBy']),
    );
  }

  /// Converts this request into Firestore fields.
  ///
  /// New requests use Firestore's server time for `createdAt`.
  Map<String, dynamic> toFirestore() {
    return {
      'requestId': requestId,
      'patientId': patientId,
      'patientName': patientName,
      'age': age,
      'gender': gender,
      'phoneNumber': phoneNumber,
      'bloodGroup': bloodGroup,
      'allergies': allergies,
      'conditions': conditions,
      'emergencyContact': emergencyContact,
      'latitude': latitude,
      'longitude': longitude,
      'locationAvailable': locationAvailable,
      'emergencyType': emergencyType,
      'message': message,
      'status': status.name,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'acknowledgedAt': acknowledgedAt == null
          ? null
          : Timestamp.fromDate(acknowledgedAt!),
      'acknowledgedBy': acknowledgedBy,
    };
  }
}

String _requiredString(Map<String, dynamic> packet, String field) {
  final value = packet[field];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('SOS packet must contain a non-empty $field.');
  }
  return value.trim();
}

double _requiredNumber(Map<String, dynamic> packet, String field) {
  final value = packet[field];
  if (value is! num) {
    throw FormatException('SOS packet must contain a numeric $field.');
  }
  return value.toDouble();
}

String _optionalString(Object? value) => value is String ? value.trim() : '';

List<String> _stringList(Object? value) {
  if (value is String) {
    return value.trim().isEmpty ? const [] : [value.trim()];
  }
  if (value is Iterable) {
    return value.whereType<String>().map((item) => item.trim()).toList();
  }
  return const [];
}

Map<String, dynamic> _contactMap(Object? value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  if (value is String && value.trim().isNotEmpty) {
    return {'details': value.trim()};
  }
  return const {};
}

double _numberOrZero(Object? value) => value is num ? value.toDouble() : 0;

DateTime? _dateTime(Object? value) {
  return switch (value) {
    Timestamp timestamp => timestamp.toDate(),
    DateTime dateTime => dateTime,
    _ => null,
  };
}
