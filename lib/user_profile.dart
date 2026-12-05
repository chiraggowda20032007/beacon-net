import 'dart:convert';

import 'sos_packet.dart';

/// Profile saved locally and used to fill in outgoing SOS requests.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.bloodGroup,
    required this.allergies,
    required this.conditions,
    required this.emergencyContact,
  });

  final String name;
  final int age;
  final String bloodGroup;
  final String allergies;
  final String conditions;
  final String emergencyContact;

  SosPatient toSosPatient() => SosPatient(
    name: name,
    bloodGroup: bloodGroup,
    allergies: allergies,
    conditions: conditions,
    contact: emergencyContact,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'age': age,
    'bloodGroup': bloodGroup,
    'allergies': allergies,
    'conditions': conditions,
    'emergencyContact': emergencyContact,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] as String? ?? '',
    age: json['age'] as int? ?? 0,
    bloodGroup: json['bloodGroup'] as String? ?? 'Unknown',
    allergies: json['allergies'] as String? ?? '',
    conditions: json['conditions'] as String? ?? '',
    emergencyContact: json['emergencyContact'] as String? ?? '',
  );

  String encode() => jsonEncode(toJson());

  factory UserProfile.decode(String value) =>
      UserProfile.fromJson(jsonDecode(value) as Map<String, dynamic>);
}
