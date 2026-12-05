enum SosPacketType { sos, ack }

enum EmergencyType { unspecified, cardiac, accident, pregnancy, other }

enum SosStatus { sent, relayed, received, acknowledged, resolved }

class SosPatient {
  const SosPatient({
    required this.name,
    this.age = 0,
    this.gender = '',
    required this.bloodGroup,
    required this.allergies,
    required this.conditions,
    String? phoneNumber,
    String? contact,
  }) : phoneNumber = phoneNumber ?? contact ?? '';

  final String name;
  final int age;
  final String gender;
  final String bloodGroup;
  final String allergies;
  final String conditions;
  final String phoneNumber;

  /// Kept as a compatibility alias for previously saved packet/UI code.
  String get contact => phoneNumber;

  factory SosPatient.fromJson(Map<String, dynamic> json) => SosPatient(
    name: _read<String>(json, 'name'),
    age: json['age'] is num ? (json['age'] as num).toInt() : 0,
    gender: json['gender'] is String ? json['gender'] as String : '',
    bloodGroup: _read<String>(json, 'bloodGroup'),
    allergies: _read<String>(json, 'allergies'),
    conditions: _read<String>(json, 'conditions'),
    phoneNumber:
        json['phoneNumber'] as String? ?? json['contact'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'age': age,
    'gender': gender,
    'bloodGroup': bloodGroup,
    'allergies': allergies,
    'conditions': conditions,
    'phoneNumber': phoneNumber,
  };
}

class SosLocation {
  const SosLocation({
    required this.lat,
    required this.lng,
    required this.accuracy,
    this.available = true,
  });

  final double lat;
  final double lng;
  final double accuracy;
  final bool available;

  factory SosLocation.fromJson(Map<String, dynamic> json) {
    final lat = _read<num>(json, 'lat').toDouble();
    final lng = _read<num>(json, 'lng').toDouble();
    final accuracy = _read<num>(json, 'accuracy').toDouble();
    if (!lat.isFinite ||
        lat.abs() > 90 ||
        !lng.isFinite ||
        lng.abs() > 180 ||
        !accuracy.isFinite ||
        accuracy < 0) {
      throw const FormatException('Invalid SOS location');
    }
    return SosLocation(
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      available: json['available'] is bool ? json['available'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() => {
    'lat': lat,
    'lng': lng,
    'accuracy': accuracy,
    'available': available,
  };
}

class SosPacket {
  const SosPacket({
    this.type = SosPacketType.sos,
    required this.sosId,
    required this.patient,
    required this.emergencyType,
    required this.location,
    required this.timestamp,
    this.hopCount = 0,
    this.maxHops = 5,
    this.status = SosStatus.sent,
  });

  final SosPacketType type;
  final String sosId;
  final SosPatient patient;
  final EmergencyType emergencyType;
  final SosLocation location;
  final int timestamp;
  final int hopCount;
  final int maxHops;
  final SosStatus status;

  factory SosPacket.fromJson(Map<String, dynamic> json) {
    final sosId = _read<String>(json, 'sosId');
    final timestamp = _read<int>(json, 'timestamp');
    final hopCount = _read<int>(json, 'hopCount');
    final maxHops = _read<int>(json, 'maxHops');
    if (sosId.trim().isEmpty ||
        timestamp < 0 ||
        maxHops < 1 ||
        hopCount < 0 ||
        hopCount > maxHops) {
      throw const FormatException('Invalid SOS metadata');
    }

    final type = _readEnum(json, 'type', SosPacketType.values);
    final status = _readEnum(json, 'status', SosStatus.values);
    if (type == SosPacketType.ack && !status.isAcknowledgement) {
      throw const FormatException('Invalid acknowledgement status');
    }
    return SosPacket(
      type: type,
      sosId: sosId,
      patient: SosPatient.fromJson(
        _read<Map<String, dynamic>>(json, 'patient'),
      ),
      emergencyType: _readEnum(json, 'emergencyType', EmergencyType.values),
      location: SosLocation.fromJson(
        _read<Map<String, dynamic>>(json, 'location'),
      ),
      timestamp: timestamp,
      hopCount: hopCount,
      maxHops: maxHops,
      status: status,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'sosId': sosId,
    'patient': patient.toJson(),
    'emergencyType': emergencyType.name,
    'location': location.toJson(),
    'timestamp': timestamp,
    'hopCount': hopCount,
    'maxHops': maxHops,
    'status': status.name,
  };

  SosPacket copyWith({
    SosPacketType? type,
    int? timestamp,
    int? hopCount,
    SosStatus? status,
  }) => SosPacket(
    type: type ?? this.type,
    sosId: sosId,
    patient: patient,
    emergencyType: emergencyType,
    location: location,
    timestamp: timestamp ?? this.timestamp,
    hopCount: hopCount ?? this.hopCount,
    maxHops: maxHops,
    status: status ?? this.status,
  );

  /// Returns a reply with its own hop budget and the original request ID.
  SosPacket acknowledgement({SosStatus status = SosStatus.acknowledged}) {
    if (!status.isAcknowledgement) {
      throw ArgumentError.value(status, 'status');
    }
    return copyWith(
      type: SosPacketType.ack,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      hopCount: 0,
      status: status,
    );
  }
}

extension SosAcknowledgementStatus on SosStatus {
  bool get isAcknowledgement =>
      this == SosStatus.acknowledged || this == SosStatus.resolved;
}

T _read<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('Invalid or missing $key');
}

T _readEnum<T extends Enum>(
  Map<String, dynamic> json,
  String key,
  List<T> values,
) {
  final name = _read<String>(json, key);
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown $key');
}
