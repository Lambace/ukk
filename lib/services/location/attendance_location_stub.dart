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

Future<bool> isLocationSupported() async => false;

Future<String?> locationPermissionError() async =>
    'Absensi berbasis lokasi hanya tersedia pada aplikasi Android';

Future<AttendanceLocationResult?> getAttendanceLocation() async => null;

double attendanceDistance(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) => 0;
