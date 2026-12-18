import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

import 'location/attendance_location.dart';

import '../models/cbt.dart';
import '../models/monitoring.dart';

class MonitoringService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const _settingsId = 'attendance_settings';

  Future<Map<String, dynamic>> attendanceSettings() async {
    final doc = await _db.collection('settings').doc(_settingsId).get();
    final d = doc.data();
    if (d != null) return d;
    return {
      'latitude': -4.124858976934058,
      'longitude': 121.66990796073604,
      'radiusMeters': 100,
      'startTime': '07:30',
      'endTime': '09:00',
      'days': [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ],
    };
  }

  Future<void> saveAttendanceSettings({
    required double latitude,
    required double longitude,
    required int radiusMeters,
    required String startTime,
    required String endTime,
  }) async {
    await _db.collection('settings').doc(_settingsId).set({
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      'startTime': startTime,
      'endTime': endTime,
      'days': [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> getDeviceId() async {
    final info = DeviceInfoPlugin();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = await info.androidInfo;
      if (android.isPhysicalDevice == false) {
        throw Exception('Absensi tidak boleh dilakukan melalui emulator');
      }
      final id = android.id;
      if (id.trim().isEmpty) {
        throw Exception('ID perangkat tidak tersedia');
      }
      return 'android-$id';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = await info.iosInfo;
      final id = ios.identifierForVendor;
      if (id == null || id.isEmpty) {
        throw Exception('ID perangkat tidak tersedia');
      }
      return 'ios-$id';
    }
    throw Exception('Absensi perangkat saat ini belum didukung');
  }

  Future<Map<String, dynamic>> validateAndSubmitAttendance({
    required String nisn,
    required String nama,
  }) async {
    if (!await isLocationSupported()) {
      return {
        'ok': false,
        'message':
            'GPS/lokasi perangkat belum aktif. Aktifkan lokasi lalu coba lagi.',
      };
    }
    final permissionError = await locationPermissionError();
    if (permissionError != null) {
      return {'ok': false, 'message': permissionError};
    }

    final settings = await attendanceSettings();
    final now = DateTime.now();
    final startParts = (settings['startTime'] as String).split(':');
    final endParts = (settings['endTime'] as String).split(':');
    final start = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(startParts[0]),
      int.parse(startParts[1]),
    );
    final end = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(endParts[0]),
      int.parse(endParts[1]),
    );
    final allowedDays = (settings['days'] as List).cast<String>();
    final dayName = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][now.weekday - 1];
    if (!allowedDays.contains(dayName) ||
        now.isBefore(start) ||
        now.isAfter(end)) {
      return {
        'ok': false,
        'message':
            'Absensi hanya dibuka Senin–Sabtu pukul ${(settings['startTime'])}–${settings['endTime']}',
      };
    }

    final position = await getAttendanceLocation();
    if (position == null) {
      return {
        'ok': false,
        'message': 'Lokasi perangkat belum tersedia. Pastikan GPS aktif, lalu coba lagi.',
      };
    }
    if (position.mocked) {
      return {
        'ok': false,
        'message': 'Lokasi palsu atau mock location tidak diperbolehkan',
      };
    }

    final latitude = (settings['latitude'] as num).toDouble();
    final longitude = (settings['longitude'] as num).toDouble();
    final radius = (settings['radiusMeters'] as num).toDouble();
    final distance = attendanceDistance(
      latitude,
      longitude,
      position.latitude,
      position.longitude,
    );
    if (distance > radius) {
      return {
        'ok': false,
        'message':
            'Anda berada ${distance.toStringAsFixed(0)} meter dari lokasi absensi',
      };
    }

    final list = await streamAbsensi(nisn).first;
    if (list.any((a) => fmtTanggal(a.tanggal) == fmtTanggal(now))) {
      return {'ok': false, 'message': 'Kamu sudah absen hari ini ✓'};
    }

    final deviceId = await getDeviceId();
    final deviceDoc = await _db
        .collection('attendance_devices')
        .doc(nisn)
        .get();
    if (deviceDoc.exists) {
      final boundId = (deviceDoc.data()?['deviceId'] ?? '').toString();
      if (boundId.isNotEmpty && boundId != deviceId) {
        return {
          'ok': false,
          'message': 'NISN ini sudah terikat dengan perangkat lain',
        };
      }
    }

    await _db.collection('attendance_devices').doc(nisn).set({
      'nisn': nisn,
      'nama': nama,
      'deviceId': deviceId,
      'boundAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await simpanAbsensi(
      nisn: nisn,
      nama: nama,
      status: 'Hadir',
      tanggal: now,
      catatan:
          'Lokasi diverifikasi • ${distance.toStringAsFixed(0)} m dari titik sekolah',
    );
    return {'ok': true, 'message': 'Absensi berhasil disimpan'};
  }

  Stream<List<AbsensiRecord>> streamAbsensi(String nisn) => _db
      .collection('absensi')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map((s) {
        final list = s.docs
            .map((d) => AbsensiRecord.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
        return list;
      });

  Stream<List<AbsensiRecord>> streamAllAbsensi() =>
      _db.collection('absensi').snapshots().map((s) {
        final list = s.docs
            .map((d) => AbsensiRecord.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
        return list;
      });

  Stream<List<Map<String, String>>> streamSiswa() => _db
      .collection('siswa')
      .snapshots()
      .map(
        (s) => s.docs
            .map(
              (d) => {
                'nisn': normalizeNisn(d.data()['nisn'] ?? d.id),
                'nama': (d.data()['nama'] ?? '-').toString(),
                'kelas': (d.data()['kelas'] ?? '-').toString(),
              },
            )
            .toList(),
      );

  Stream<List<Map<String, dynamic>>> streamGuideProgress(String nisn) => _db
      .collection('guide_progress')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map(
        (s) => s.docs.map((d) {
          final m = d.data();
          return {
            'guideId': (m['guideId'] ?? '') as String,
            'selesaiAt':
                (m['selesaiAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          };
        }).toList(),
      );

  Future<void> simpanAbsensi({
    required String nisn,
    required String nama,
    required String status,
    required DateTime tanggal,
    required String catatan,
  }) async {
    final t = DateTime(tanggal.year, tanggal.month, tanggal.day);
    await _db.collection('absensi').doc('${nisn}_${fmtTanggal(t)}').set({
      'nisn': nisn,
      'nama': nama,
      'status': status,
      'catatan': catatan,
      'tanggal': Timestamp.fromDate(t),
      'timestamp': Timestamp.fromDate(t),
    }, SetOptions(merge: true));
  }

  Future<void> hapusAbsensi(String id) async {
    await _db.collection('absensi').doc(id).delete();
  }

  Future<void> pulihkanAbsensi(AbsensiRecord r) async {
    await _db.collection('absensi').doc(r.id).set(r.toFirestore());
  }

  Future<bool> seedMonitoring(String nisn, String nama) async {
    final cek = await _db
        .collection('absensi')
        .where('nisn', isEqualTo: nisn)
        .limit(1)
        .get();
    if (cek.docs.isNotEmpty) return false;

    final siswaCek = await _db.collection('siswa').limit(1).get();
    if (siswaCek.docs.isEmpty) {
      await _db.collection('siswa').doc(nisn).set({
        'nisn': nisn,
        'nama': nama,
        'kelas': 'XI TJKT 1',
        'password': '1234',
        'progress': 45,
      });
    }

    final now = DateTime.now();
    final batch = _db.batch();

    for (var day = 1; day <= now.day; day++) {
      final t = DateTime(now.year, now.month, day);
      if (t.weekday > 5) continue;
      final status = day % 9 == 0
          ? 'Sakit'
          : (day % 13 == 0 ? 'Izin' : 'Hadir');
      batch.set(_db.collection('absensi').doc('${nisn}_${fmtTanggal(t)}'), {
        'nisn': nisn,
        'nama': nama,
        'status': status,
        'catatan': status == 'Hadir'
            ? ''
            : (status == 'Sakit' ? 'Surat dokter terlampir' : 'Izin keluarga'),
        'tanggal': Timestamp.fromDate(t),
        'timestamp': Timestamp.fromDate(t),
      });
    }

    final hasilCek = await _db
        .collection('hasil_cbt')
        .where('nisn', isEqualTo: nisn)
        .limit(1)
        .get();
    if (hasilCek.docs.isEmpty) {
      final examsSnap = await _db.collection('cbt').get();
      final exams = examsSnap.docs
          .map((d) => CbtExam.fromFirestore(d.data(), d.id))
          .toList();
      exams.sort((a, b) => a.mulai.compareTo(b.mulai));
      CbtExam? target;
      for (final e in exams) {
        if (e.sudahDibuka && e.soal.isNotEmpty) {
          target = e;
          break;
        }
      }
      if (target != null) {
        final jawaban = <String, int>{};
        var benar = 0;
        for (var i = 0; i < target.soal.length; i++) {
          final q = target.soal[i];
          final pick = i < target.soal.length - 1
              ? q.jawabanBenar
              : (q.jawabanBenar + 1) % q.opsi.length;
          jawaban[q.id] = pick;
          if (pick == q.jawabanBenar) benar++;
        }
        final total = target.soal.length;
        batch.set(_db.collection('hasil_cbt').doc('${nisn}_${target.id}'), {
          'examId': target.id,
          'nisn': nisn,
          'nama': nama,
          'benar': benar,
          'total': total,
          'nilai': ((benar / total) * 100).round(),
          'jawaban': jawaban,
          'submittedAt': Timestamp.fromDate(
            now.subtract(const Duration(days: 6)),
          ),
        });
      }
    }

    final gpCek = await _db
        .collection('guide_progress')
        .where('nisn', isEqualTo: nisn)
        .limit(1)
        .get();
    if (gpCek.docs.isEmpty) {
      final gs = await _db.collection('guide').limit(2).get();
      for (var i = 0; i < gs.docs.length; i++) {
        batch.set(
          _db.collection('guide_progress').doc('${nisn}_${gs.docs[i].id}'),
          {
            'nisn': nisn,
            'guideId': gs.docs[i].id,
            'selesaiAt': Timestamp.fromDate(
              now.subtract(Duration(days: 4 - i)),
            ),
          },
        );
      }
    }

    await batch.commit();
    return true;
  }
}
