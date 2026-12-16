import 'dart:math' as math;

import 'package:flutter/services.dart';

const _channel = MethodChannel('attendance/location');

class AttendanceLocationResult {
  final double latitude;
  final double longitude;
  final bool mocked;

  const AttendanceLocationResult({
    required this.latitude,
    required this.longitude,
    required this.mocked,
  });
}

Future<bool> isLocationSupported() async {
  return await _channel.invokeMethod<bool>('isLocationEnabled') ?? false;
}

Future<String?> locationPermissionError() async {
  return await _channel.invokeMethod<String>('permissionError');
}

Future<AttendanceLocationResult?> getAttendanceLocation() async {
  final value = await _channel.invokeMethod<Map>('getLocation');
  if (value == null) return null;
  return AttendanceLocationResult(
    latitude: (value['latitude'] as num).toDouble(),
    longitude: (value['longitude'] as num).toDouble(),
    mocked: value['mocked'] == true,
  );
}

double attendanceDistance(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  const earthRadius = 6371000.0;
  final dLat = _radians(latitude2 - latitude1);
  final dLng = _radians(longitude2 - longitude1);
  final lat1 = _radians(latitude1);
  final lat2 = _radians(latitude2);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
  return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _radians(double degree) => degree * math.pi / 180;
