import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/wawancara.dart';

class WawancaraService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<WawancaraSession>> streamSessions() =>
      _db.collection('wawancara').snapshots().map((s) {
        final list = s.docs
            .map((d) => WawancaraSession.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => a.mulai.compareTo(b.mulai));
        return list;
      });

  Stream<List<WawancaraBooking>> streamMyBookings(String nisn) => _db
      .collection('wawancara_booking')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map(
        (s) => s.docs
            .map((d) => WawancaraBooking.fromFirestore(d.data(), d.id))
            .toList(),
      );

  Stream<List<WawancaraBooking>> streamAllBookings() => _db
      .collection('wawancara_booking')
      .snapshots()
      .map(
        (s) => s.docs
            .map((d) => WawancaraBooking.fromFirestore(d.data(), d.id))
            .toList(),
      );

  Stream<WawancaraBooking?> streamOneBooking(String nisn, String sessionId) =>
      _db
          .collection('wawancara_booking')
          .doc('${nisn}_$sessionId')
          .snapshots()
          .map(
            (d) => d.exists
                ? WawancaraBooking.fromFirestore(d.data()!, d.id)
                : null,
          );

  Future<int> terisi(String sessionId) async {
    final s = await _db
        .collection('wawancara_booking')
        .where('sessionId', isEqualTo: sessionId)
        .where('status', whereIn: ['terdaftar', 'hadir', 'menunggu', 'selesai'])
        .get();
    return s.docs.length;
  }

  Future<void> daftar({
    required WawancaraSession session,
    required String nisn,
    required String nama,
  }) async {
    final ref = _db
        .collection('wawancara_booking')
        .doc('${nisn}_${session.id}');
    final existing = await ref.get();
    if (existing.exists) throw Exception('Kamu sudah terdaftar pada sesi ini.');
    final isi = await terisi(session.id);
    if (isi >= session.kuota)
      throw Exception('Kuota sesi penuh (${session.kuota} peserta).');
    await ref.set({
      'sessionId': session.id,
      'nisn': nisn,
      'nama': nama,
      'status': 'terdaftar',
      'nilai': null,
      'catatanPenguji': '',
      'lembar': '',
      'checklist': <String>[],
      'confirmedAt': FieldValue.serverTimestamp(),
      'checkedInAt': null,
      'submittedAt': null,
      'finishedAt': null,
    });
  }

  Future<void> batalkan(String nisn, String sessionId) async {
    await _db
        .collection('wawancara_booking')
        .doc('${nisn}_$sessionId')
        .delete();
  }

  Future<void> restoreBooking(WawancaraBooking b) async {
    await _db.collection('wawancara_booking').doc(b.id).set(b.toFirestore());
  }

  Future<void> checkIn({
    required String nisn,
    required String sessionId,
  }) async {
    await _db.collection('wawancara_booking').doc('${nisn}_$sessionId').update({
      'status': 'hadir',
      'checkedInAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> kirimLembar({
    required String nisn,
    required String sessionId,
    required String lembar,
    required List<String> checklist,
  }) async {
    await _db.collection('wawancara_booking').doc('${nisn}_$sessionId').update({
      'status': 'menunggu',
      'lembar': lembar,
      'checklist': checklist,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> penilaian({
    required String bookingId,
    required int? nilai,
    required String catatan,
    required String status,
  }) async {
    await _db.collection('wawancara_booking').doc(bookingId).update({
      'nilai': nilai,
      'catatanPenguji': catatan,
      'status': status,
      'finishedAt': status == 'selesai' ? FieldValue.serverTimestamp() : null,
    });
  }

  Future<void> createSession(WawancaraSession s) async {
    await _db.collection('wawancara').add(s.toFirestore());
  }

  Future<void> updateSession(String id, Map<String, dynamic> data) async {
    await _db.collection('wawancara').doc(id).update(data);
  }

  Future<List<WawancaraBooking>> bookingsOf(String sessionId) async {
    final s = await _db
        .collection('wawancara_booking')
        .where('sessionId', isEqualTo: sessionId)
        .get();
    return s.docs
        .map((d) => WawancaraBooking.fromFirestore(d.data(), d.id))
        .toList();
  }

  Future<void> deleteSession(String id) async {
    final bookings = await bookingsOf(id);
    final batch = _db.batch();
    for (final b in bookings) {
      batch.delete(_db.collection('wawancara_booking').doc(b.id));
    }
    batch.delete(_db.collection('wawancara').doc(id));
    await batch.commit();
  }

  Future<void> restoreSession(
    WawancaraSession s,
    List<WawancaraBooking> bookings,
  ) async {
    final batch = _db.batch();
    batch.set(_db.collection('wawancara').doc(s.id), s.toFirestore());
    for (final b in bookings) {
      batch.set(_db.collection('wawancara_booking').doc(b.id), b.toFirestore());
    }
    await batch.commit();
  }

  Future<bool> seedIfEmpty(String nisn, String nama) async {
    final cek = await _db.collection('wawancara').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    final now = DateTime.now();
    final batch = _db.batch();

    final lampau = _db.collection('wawancara').doc();
    final hariIni = _db.collection('wawancara').doc();
    final mendatang = _db.collection('wawancara').doc();

    batch.set(lampau, {
      'topik': 'Administrasi Server & Layanan Jaringan',
      'penguji': 'Bpk. Hendra, S.T.',
      'deskripsi': 'Wawancara kompetensi konfigurasi DNS, DHCP, dan web server pada Linux.',
      'mulai': Timestamp.fromDate(now.subtract(const Duration(days: 6))),
      'durasiMenit': 45,
      'ruang': 'Ruang Lab TJKT 1',
      'kuota': 12,
      'colorHex': '#EC407A',
      'createdAt': Timestamp.now(),
    });
    batch.set(hariIni, {
      'topik': 'Konfigurasi VLAN & Routing Antar-VLAN',
      'penguji': 'Ibu Siti, M.Kom.',
      'deskripsi': 'Uji lisan dan praktik singkat segmentation jaringan menggunakan switch manageable.',
      'mulai': Timestamp.fromDate(now.subtract(const Duration(minutes: 10))),
      'durasiMenit': 60,
      'ruang': 'Ruang Lab TJKT 2',
      'kuota': 10,
      'colorHex': '#6B6BF7',
      'createdAt': Timestamp.now(),
    });
    batch.set(mendatang, {
      'topik': 'Keamanan Jaringan & Incident Response',
      'penguji': 'Bpk. Ahmad, S.T.',
      'deskripsi': 'Diskusi kasus: analisis log serangan dan langkah mitigasi pada jaringan sekolah.',
      'mulai': Timestamp.fromDate(now.add(const Duration(days: 2))),
      'durasiMenit': 45,
      'ruang': 'Ruang Lab TJKT 1',
      'kuota': 12,
      'colorHex': '#26A69A',
      'createdAt': Timestamp.now(),
    });

    batch.set(_db.collection('wawancara_booking').doc('${nisn}_${lampau.id}'), {
      'sessionId': lampau.id,
      'nisn': nisn,
      'nama': nama,
      'status': 'selesai',
      'nilai': 88,
      'catatanPenguji': 'Komunikasi jelas dan pemahaman layanan jaringan baik. Perdalam troubleshooting routing statis.',
      'lembar': 'Saya menjelaskan alur resolusi DNS, konfigurasi zone forward/reverse, dan pengujian dengan dig serta nslookup.',
      'checklist': [
        'Kamera & mikrofon berfungsi',
        'Koneksi stabil',
        'Portofolio praktik siap',
        'Ruangan tenang',
      ],
      'confirmedAt': Timestamp.fromDate(now.subtract(const Duration(days: 8))),
      'checkedInAt': Timestamp.fromDate(now.subtract(const Duration(days: 6))),
      'submittedAt': Timestamp.fromDate(now.subtract(const Duration(days: 6))),
      'finishedAt': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
    });
    batch.set(
      _db.collection('wawancara_booking').doc('${nisn}_${hariIni.id}'),
      {
        'sessionId': hariIni.id,
        'nisn': nisn,
        'nama': nama,
        'status': 'terdaftar',
        'nilai': null,
        'catatanPenguji': '',
        'lembar': '',
        'checklist': <String>[],
        'confirmedAt': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
        'checkedInAt': null,
        'submittedAt': null,
        'finishedAt': null,
      },
    );

    await batch.commit();
    return true;
  }
}
