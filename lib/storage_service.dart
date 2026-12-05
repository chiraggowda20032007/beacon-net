import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'sos_packet.dart';
import 'user_profile.dart';

/// Small local store for the profile and SOS history. No network is required.
class StorageService {
  static const _profileKey = 'medimesh.user_profile.v1';
  static const _historyKey = 'medimesh.sos_history.v1';

  Future<UserProfile?> loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_profileKey);
    if (value == null) return null;
    try {
      return UserProfile.decode(value);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_profileKey, profile.encode());
  }

  Future<List<SosPacket>> loadHistory() async {
    final preferences = await SharedPreferences.getInstance();
    final values = preferences.getStringList(_historyKey) ?? const <String>[];
    final packets = <SosPacket>[];
    for (final value in values) {
      try {
        packets.add(
          SosPacket.fromJson(jsonDecode(value) as Map<String, dynamic>),
        );
      } on FormatException {
        // Skip a damaged history entry and keep the rest available.
      } on TypeError {
        // Skip an entry with an unexpected JSON shape.
      } on ArgumentError {
        // Skip entries saved in a different or obsolete format.
      }
    }
    return packets;
  }

  Future<void> saveHistory(List<SosPacket> packets) async {
    final preferences = await SharedPreferences.getInstance();
    final values = packets
        .map((packet) => jsonEncode(packet.toJson()))
        .toList(growable: false);
    await preferences.setStringList(_historyKey, values);
  }
}
