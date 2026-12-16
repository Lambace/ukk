import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/kegiatan.dart';

class KegiatanService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Kegiatan>> streamKegiatan() =>
      _db.collection('kegiatan').snapshots().map((s) {
        final list = s.docs
            .map((d) => Kegiatan.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => a.tanggal.compareTo(b.tanggal));
        return list;
      });

  Future<void> createKegiatan(Kegiatan k) async {
    await _db.collection('kegiatan').add(k.toFirestore());
  }

  Future<void> updateKegiatan(String id, Map<String, dynamic> data) async {
    await _db.collection('kegiatan').doc(id).update(data);
  }

  Future<void> deleteKegiatan(String id) async {
    await _db.collection('kegiatan').doc(id).delete();
  }

  Future<void> restoreKegiatan(Kegiatan k) async {
    await _db.collection('kegiatan').doc(k.id).set(k.toFirestore());
  }

  Future<bool> seedIfEmpty() async {
    final cek = await _db.collection('kegiatan').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    final batch = _db.batch();

    batch.set(_db.collection('kegiatan').doc(), {
      'judul': 'Ujian CBT Administrasi Server',
      'tipe': 'ujian',
      'deskripsi': 'Ujian berbasis komputer di lab TJKT, bawa kartu peserta.',
      'tanggal': Timestamp.fromDate(base.add(const Duration(days: 4))),
      'createdAt': Timestamp.now(),
    });
    batch.set(_db.collection('kegiatan').doc(), {
      'judul': 'Praktik Crimping & Uji Kabel',
      'tipe': 'praktik',
      'deskripsi':
          'Praktik pembuatan kabel straight-through beserta pengujian.',
      'tanggal': Timestamp.fromDate(base.add(const Duration(days: 9))),
      'createdAt': Timestamp.now(),
    });
    batch.set(_db.collection('kegiatan').doc(), {
      'judul': 'Wawancara Kompetensi VLAN',
      'tipe': 'wawancara',
      'deskripsi': 'Sesi wawancara penguji di Ruang Lab TJKT 2.',
      'tanggal': Timestamp.fromDate(base.add(const Duration(days: 14))),
      'createdAt': Timestamp.now(),
    });
    batch.set(_db.collection('kegiatan').doc(), {
      'judul': 'Kerja Bakti Lab Jaringan',
      'tipe': 'kegiatan',
      'deskripsi': 'Perawatan berkala perangkat dan rak jaringan.',
      'tanggal': Timestamp.fromDate(base.subtract(const Duration(days: 3))),
      'createdAt': Timestamp.now(),
    });
    batch.set(_db.collection('kegiatan').doc(), {
      'judul': 'Libur Semester',
      'tipe': 'libur',
      'deskripsi': 'Tidak ada kegiatan akademik.',
      'tanggal': Timestamp.fromDate(base.add(const Duration(days: 20))),
      'createdAt': Timestamp.now(),
    });

    await batch.commit();
    return true;
  }
}
