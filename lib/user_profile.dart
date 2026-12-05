import 'dart:convert';

import 'models/sos_packet.dart';

/// Profile saved locally and used to fill in outgoing SOS requests.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.bloodGroup,
    required this.allergies,
    required this.conditions,
    String? phoneNumber,
    String? emergencyContact,
  }) : phoneNumber = phoneNumber ?? emergencyContact ?? '';

  final String name;
  final int age;
  final String gender;
  final String bloodGroup;
  final String allergies;
  final String conditions;
  final String phoneNumber;

  String get emergencyContact => phoneNumber;

  SosPatient toSosPatient() => SosPatient(
    name: name,
    age: age,
    gender: gender,
    bloodGroup: bloodGroup,
    allergies: allergies,
    conditions: conditions,
    phoneNumber: phoneNumber,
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

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] as String? ?? '',
    age: (json['age'] as num?)?.toInt() ?? 0,
    gender: json['gender'] as String? ?? 'Prefer not to say',
    bloodGroup: json['bloodGroup'] as String? ?? 'Unknown',
    allergies: json['allergies'] as String? ?? '',
    conditions: json['conditions'] as String? ?? '',
    phoneNumber:
        json['phoneNumber'] as String? ??
        json['emergencyContact'] as String? ??
        '',
  );

  String encode() => jsonEncode(toJson());

  factory UserProfile.decode(String value) =>
      UserProfile.fromJson(jsonDecode(value) as Map<String, dynamic>);
}
