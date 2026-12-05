import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/sos_packet.dart';

/// Reads a one-time Android location through the platform location manager.
class LocationService {
  static const _channel = MethodChannel('com.beaconnet.sos/location');

  Future<SosLocation> currentLocation() async {
    var permission = await Permission.locationWhenInUse.status;
    if (!permission.isGranted) {
      permission = await Permission.locationWhenInUse.request();
    }
    if (!permission.isGranted) {
      throw StateError('Location permission was not granted.');
    }

    try {
      final position = await _channel
          .invokeMapMethod<String, dynamic>('getCurrentLocation')
          .timeout(const Duration(seconds: 14));
      if (position == null) throw StateError('The phone returned no location.');
      return SosLocation(
        lat: (position['latitude'] as num).toDouble(),
        lng: (position['longitude'] as num).toDouble(),
        accuracy: (position['accuracy'] as num).toDouble(),
      );
    } on PlatformException catch (error) {
      throw StateError(error.message ?? 'Could not read the phone location.');
    }
  }

  Future<void> openMap(double latitude, double longitude) async {
    try {
      await _channel.invokeMethod<void>('openMap', {
        'latitude': latitude,
        'longitude': longitude,
      });
    } on PlatformException catch (error) {
      throw StateError(error.message ?? 'Could not open a map app.');
    }
  }
}
