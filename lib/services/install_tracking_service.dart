import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

class InstallTrackingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static String normalizePhone(String value) {
    var phone = value.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.startsWith('+62')) phone = phone.substring(1);
    if (phone.startsWith('08')) phone = '62${phone.substring(1)}';
    return phone;
  }

  Future<void> heartbeat({required String nisn, required String nama}) async {
    if (nisn.trim().isEmpty) return;
    final package = await PackageInfo.fromPlatform();
    String device = 'Unknown';
    final info = await DeviceInfoPlugin().deviceInfo;
    if (info is AndroidDeviceInfo) {
      device = '${info.manufacturer} ${info.model}';
    } else if (info is IosDeviceInfo) {
      device = '${info.name} ${info.model}';
    }
    await _db.collection('users').doc(nisn).set({
      'nisn': nisn,
      'nama': nama,
      'name': nama,
      'sudahInstall': true,
      'terakhirAktif': FieldValue.serverTimestamp(),
      'versiApp': package.version,
      'device': device,
    }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> getBelumInstall() async {
    final snapshot = await _db.collection('users').get();
    final items = snapshot.docs
        .map((d) {
          final data = d.data();
          data['nisn'] = (data['nisn'] ?? d.id).toString();
          data['nama'] = (data['nama'] ?? data['name'] ?? '').toString();
          data['kelas'] = (data['kelas'] ?? '').toString();
          data['noHp'] = (data['noHp'] ?? data['phone'] ?? '').toString();
          return data;
        })
        .where(
          (data) =>
              (data['role']?.toString().toLowerCase() == 'siswa') &&
              data['sudahInstall'] != true,
        )
        .toList();
    items.sort(
      (a, b) => (a['nama'] as String).toLowerCase().compareTo(
        (b['nama'] as String).toLowerCase(),
      ),
    );
    return items;
  }

  Future<List<Map<String, dynamic>>> getSudahInstall() async {
    final snapshot = await _db.collection('users').get();
    final items = snapshot.docs
        .map((d) {
          final data = d.data();
          data['nisn'] = (data['nisn'] ?? d.id).toString();
          data['nama'] = (data['nama'] ?? data['name'] ?? '').toString();
          data['kelas'] = (data['kelas'] ?? '').toString();
          data['noHp'] = (data['noHp'] ?? data['phone'] ?? '').toString();
          return data;
        })
        .where(
          (data) =>
              (data['role']?.toString().toLowerCase() == 'siswa') &&
              data['sudahInstall'] == true,
        )
        .toList();
    items.sort(
      (a, b) => (a['nama'] as String).toLowerCase().compareTo(
        (b['nama'] as String).toLowerCase(),
      ),
    );
    return items;
  }

  Future<void> simpanAlasan(
    String nisn,
    String alasan,
    String catatan,
    String dicatatOleh,
  ) async {
    await _db.collection('users').doc(nisn).set({
      'alasanInstall': alasan,
      'catatanAlasan': catatan,
      'dicatatOleh': dicatatOleh,
      'alasanDiperbarui': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> simpanNoHp(String nisn, String noHp) async {
    await _db.collection('users').doc(nisn).set({
      'noHp': normalizePhone(noHp),
    }, SetOptions(merge: true));
  }

  Future<void> hapusAlasan(String nisn) async {
    await _db.collection('users').doc(nisn).update({
      'alasanInstall': FieldValue.delete(),
      'catatanAlasan': FieldValue.delete(),
      'dicatatOleh': FieldValue.delete(),
      'alasanDiperbarui': FieldValue.delete(),
    });
  }
}
