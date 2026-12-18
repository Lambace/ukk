import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/skema.dart';

class SkemaService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Stream<List<Skema>> streamSkema({String? nisn}) {
    final base = _db.collection('skema').snapshots().map((s) {
      var list = s.docs
          .map((d) => Skema.fromFirestore(d.data(), d.id))
          .toList();
      final fallbackP4 = Skema.fromFirestore(_p4Data(), 'fallback-km-25-4-2-1');
      final fallbackOccupation = Skema.fromFirestore(
        _occupationData(),
        'fallback-junior-tjs',
      );
      if (!list.any((s) => s.kode == fallbackP4.kode)) {
        list = [...list, fallbackP4];
      }
      if (!list.any((s) => s.kode == fallbackOccupation.kode)) {
        list = [...list, fallbackOccupation];
      }
      list.sort((a, b) {
        if (a.kode == 'KM.25.4.2.1') return -1;
        if (b.kode == 'KM.25.4.2.1') return 1;
        return a.kode.compareTo(b.kode);
      });
      return list;
    });
    if (nisn == null) return base;
    // Mode per-siswa: gabungkan centangan langkah dari skema_progress
    return base.asyncMap((list) async {
      final out = <Skema>[];
      for (final s in list) {
        final doc = await _db
            .collection('skema_progress')
            .doc('${nisn}_${s.id}')
            .get();
        final selesai = ((doc.data()?['selesai'] as List?) ?? [])
            .map((e) => (e as num).toInt())
            .toSet();
        out.add(s.copyWithProgress(selesai));
      }
      return out;
    });
  }

  Stream<Set<int>> streamSelesai(String nisn, String skemaId) => _db
      .collection('skema_progress')
      .doc('${nisn}_$skemaId')
      .snapshots()
      .map(
        (d) => ((d.data()?['selesai'] as List?) ?? [])
            .map((e) => (e as num).toInt())
            .toSet(),
      );

  Stream<Map<String, String>> streamPenilaianGuru(
    String nisn,
    String skemaId,
  ) => _db
      .collection('skema_penilaian')
      .doc('${nisn}_$skemaId')
      .snapshots()
      .map((d) {
        final raw = d.data()?['unitStatus'] as Map?;
        if (raw == null) return <String, String>{};
        return raw.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      });

  Stream<List<Map<String, dynamic>>> streamPenilaianSiswa(String nisn) => _db
      .collection('skema_penilaian')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map((snapshot) {
        final out = <Map<String, dynamic>>[];
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final rawStatus = data['unitStatus'];
          if (rawStatus is! Map || rawStatus.isEmpty) continue;

          final status = rawStatus.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          );
          final hasChecklist = status.values.any(
            (value) => value == 'K' || value == 'BK',
          );
          if (!hasChecklist) continue;

          out.add({
            'skemaId':
                data['skemaId']?.toString() ??
                doc.id.substring(nisn.length + 1),
            'nama': data['nama']?.toString() ?? '',
            'catatan': data['catatan']?.toString() ?? '',
            'unitStatus': status,
          });
        }
        return out;
      });

  Future<Map<String, dynamic>?> getPenilaianGuru(
    String nisn,
    String skemaId,
  ) async {
    final doc = await _db
        .collection('skema_penilaian')
        .doc('${nisn}_$skemaId')
        .get();
    return doc.data();
  }

  Future<void> simpanPenilaianGuru({
    required String nisn,
    required String nama,
    required String skemaId,
    required Map<String, String> unitStatus,
    String catatan = '',
  }) async {
    await _db.collection('skema_penilaian').doc('${nisn}_$skemaId').set({
      'nisn': nisn,
      'nama': nama,
      'skemaId': skemaId,
      'unitStatus': unitStatus.map((key, value) => MapEntry('$key', value)),
      'catatan': catatan,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> toggleUnit(
    String nisn,
    String skemaId,
    int index,
    bool selesai,
  ) async {
    final ref = _db.collection('skema_progress').doc('${nisn}_$skemaId');
    await ref.set({
      'nisn': nisn,
      'skemaId': skemaId,
      'selesai': selesai
          ? FieldValue.arrayUnion([index])
          : FieldValue.arrayRemove([index]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Membuat dokumen progress kosong untuk setiap skema milik siswa,
  /// supaya Monitoring selalu punya data (0%) meski belum ada centangan.
  Future<void> seedProgressIfEmpty(String nisn) async {
    final skemas = await _db.collection('skema').get();
    for (final d in skemas.docs) {
      final ref = _db.collection('skema_progress').doc('${nisn}_${d.id}');
      final existing = await ref.get();
      if (!existing.exists) {
        await ref.set({
          'nisn': nisn,
          'skemaId': d.id,
          'selesai': <int>[],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  String newId() => _db.collection('skema').doc().id;

  /// Upload berbasis bytes saja agar kompatibel Android DAN Web (tanpa dart:io).
  Future<String> uploadPdf(
    String skemaId,
    PlatformFile file, {
    void Function(double)? onProgress,
  }) async {
    final bytes = file.bytes;
    if (bytes == null) {
      throw Exception(
        'Byte file tidak tersedia. Pilih ulang PDF melalui form admin.',
      );
    }
    final ref = _storage.ref().child('skema_pdf/$skemaId/${file.name}');
    final meta = SettableMetadata(contentType: 'application/pdf');
    final task = ref.putData(bytes, meta);
    task.snapshotEvents.listen((s) {
      if (onProgress != null && s.totalBytes > 0) {
        onProgress(s.bytesTransferred / s.totalBytes);
      }
    });
    final snap = await task;
    return await snap.ref.getDownloadURL();
  }

  Future<void> deletePdf(String skemaId) async {
    try {
      final list = await _storage.ref().child('skema_pdf/$skemaId').listAll();
      for (final item in list.items) {
        await item.delete();
      }
    } catch (_) {}
  }

  Future<String> simpanSkema({
    String? id,
    required Map<String, dynamic> data,
    PlatformFile? pdfFile,
    bool hapusPdf = false,
    void Function(double)? onProgress,
  }) async {
    final docId = id ?? newId();
    final ref = _db.collection('skema').doc(docId);
    final payload = Map<String, dynamic>.from(data);
    if (pdfFile != null) {
      final url = await uploadPdf(docId, pdfFile, onProgress: onProgress);
      payload['pdfUrl'] = url;
      payload['pdfFileName'] = pdfFile.name;
      payload['pdfSizeBytes'] = pdfFile.size;
    } else if (hapusPdf) {
      await deletePdf(docId);
      payload['pdfUrl'] = null;
      payload['pdfFileName'] = null;
      payload['pdfSizeBytes'] = null;
    }
    if (id == null) {
      payload['createdAt'] = FieldValue.serverTimestamp();
      await ref.set(payload);
    } else {
      await ref.update(payload);
    }
    return docId;
  }

  Future<void> deleteSkema(String id) async {
    await deletePdf(id);
    await _db.collection('skema').doc(id).delete();
  }

  Future<void> restoreSkema(Skema s) async {
    await _db.collection('skema').doc(s.id).set(s.toFirestore());
  }

  /// Konten resmi P4-SPK TJKT (KM.25.4.2.1) — dibuat bila belum ada, diperbarui bila sudah ada.
  Future<bool> upsertP4() async {
    final cek = await _db
        .collection('skema')
        .where('kode', isEqualTo: 'KM.25.4.2.1')
        .limit(1)
        .get();
    final data = _p4Data();
    if (cek.docs.isEmpty) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await _db.collection('skema').add(data);
      final occupation = _occupationData();
      occupation['createdAt'] = FieldValue.serverTimestamp();
      await _db.collection('skema').add(occupation);
      return true;
    }
    await _db.collection('skema').doc(cek.docs.first.id).update(data);
    await upsertOccupation();
    return false;
  }

  Future<void> upsertOccupation() async {
    final cek = await _db
        .collection('skema')
        .where('kode', isEqualTo: 'JUNIOR-TJS')
        .limit(1)
        .get();
    final data = _occupationData();
    if (cek.docs.isEmpty) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await _db.collection('skema').add(data);
      return;
    }
    await _db.collection('skema').doc(cek.docs.first.id).update(data);
  }

  Future<bool> seedIfEmpty() async {
    final cek = await _db.collection('skema').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    await upsertP4();
    return true;
  }

  Map<String, dynamic> _occupationData() => {
    'kode': 'JUNIOR-TJS',
    'nama': 'Okupasi Junior Technikal Support',
    'level': 'Okupasi',
    'deskripsi': 'Konten okupasi akan dilengkapi kemudian.',
    'colorHex': '#9E9E9E',
    'iconName': 'verified_user',
    'alokasiWaktu': '-',
    'bentukSoal': '-',
    'judulTugas': '',
    'skenario': '',
    'petunjukUmum': <String>[],
    'peralatan': <List<String>>[],
    'units': <Map<String, dynamic>>[],
    'totalUnit': 0,
  };

  Map<String, dynamic> _p4Data() {
    SkemaUnit u(String kode, String nama, List<List<String>> baris) =>
        SkemaUnit(
          tahap: 'FR.IA.01 - Ceklis Observasi Paket 4',
          kode: kode,
          nama: nama,
          poin: const [],
          tabelKolom: const [
            'Elemen',
            'Kriteria Unjuk Kerja (KUK)',
            'Benchmark',
            'K',
            'BK',
            'Penilaian Lanjut',
          ],
          tabelBaris: baris,
        );

    final units = <SkemaUnit>[
      u(
        'J.611000.001.01',
        'Mengumpulkan Kebutuhan Teknis Pengguna yang Menggunakan Jaringan',
        [
          [
            '1. Melakukan survei teknis dan analisis kebutuhan',
            '1.1 Mengidentifikasi jumlah & jenis perangkat sesuai topologi P4 (1 server, 2 switch, 8 PC, 1 printer).',
            'SOP & Soal P4 Tahap I Langkah 1-2',
            '',
            '',
            '',
          ],
          [
            '2. Membuat daftar kebutuhan teknis pengguna',
            '2.1 Menyusun tabel daftar peralatan jaringan (Router, Switch, UTP, RJ-45, Server, PC, Printer) beserta spesifikasinya.',
            'SOP & Soal P4 Tahap I Langkah 1-2',
            '',
            '',
            '',
          ],
        ],
      ),
      u('J.611000.008.02', 'Merancang Topologi Jaringan', [
        [
          '1. Membuat spesifikasi topologi jaringan',
          '1.1 Menggambar diagram topologi star sesuai gambar kerja (Router ke Switch-A & Switch-B, serta perangkat klien).',
          'SOP & Gambar Kerja P4 Langkah 3',
          '',
          '',
          '',
        ],
      ]),
      u('J.611000.008.02', 'Menyiapkan Kabel Jaringan', [
        [
          '1. Mempersiapkan peralatan & bahan',
          '1.1 Menyiapkan kabel UTP Cat 5e/6, konektor RJ-45, crimping tool, dan cable tester sesuai kebutuhan.',
          'SOP Kabel T568B & Soal P4 Langkah 4',
          '',
          '',
          '',
        ],
        [
          '2. Memasang konektor pada kabel jaringan',
          '2.1 Mengupas jacket kabel, mengurutkan kabel standar Straight-Through (T568B), dan melakukan crimping konektor RJ-45.',
          'SOP Kabel T568B & Soal P4 Langkah 4',
          '',
          '',
          '',
        ],
        [
          '3. Menguji koneksi kabel',
          '3.1 Menguji konektivitas antar pin pada kedua ujung kabel menggunakan LAN cable tester.',
          'SOP Kabel T568B & Soal P4 Langkah 4',
          '',
          '',
          '',
        ],
      ]),
      u('J.611000.009.02', 'Memasang Kabel Jaringan', [
        [
          '1. Menginstalasi pengkabelan jaringan',
          '1.1 Menghubungkan seluruh perangkat (Router, Switch-A, Switch-B, Server, Printer, PC1-PC8) sesuai gambar kerja.',
          'SOP Instalasi & Soal P4 Langkah 7',
          '',
          '',
          '',
        ],
        [
          '2. Memeriksa hasil pemasangan fisik',
          '2.1 Memastikan kabel terpasang rapi dan indikator lampu link pada port switch serta NIC PC menyala normal.',
          'SOP Instalasi & Soal P4 Langkah 7',
          '',
          '',
          '',
        ],
      ]),
      u('J.611000.004.01', 'Merancang Pengalamatan Jaringan', [
        [
          '1. Membagi alamat jaringan pada perangkat',
          '1.1 Menentukan alokasi IP Host, IP Network, IP Broadcast, Netmask, dan IP Gateway sesuai topologi.',
          'SOP Subnetting & Soal P4 Langkah 5',
          '',
          '',
          '',
        ],
        [
          '2. Mendokumentasikan pengalamatan',
          '2.1 Menyusun tabel dokumentasi pengalamatan IP untuk setiap perangkat dalam satu jaringan LAN.',
          'SOP Subnetting & Soal P4 Langkah 5',
          '',
          '',
          '',
        ],
      ]),
      u(
        'J.611000.011.02 / J.611000.012.02',
        'Memasang Perangkat Jaringan ke dalam Sistem Jaringan & Mengkonfigurasi Switch',
        [
          [
            '1. Mengkonfigurasi alamat IP perangkat',
            '1.1 Mengkonfigurasi alamat IP, subnet mask, dan gateway pada Server, Printer jaringan, dan PC1-PC8.',
            'SOP Konfigurasi & Soal P4 Langkah 6, 8, 9',
            '',
            '',
            '',
          ],
          [
            '2. Menguji konektivitas jaringan (Testing)',
            '2.1 Melakukan pengujian ping dari PC1 ke Server, Printer jaringan, dan antar PC hingga seluruh koneksi berhasil (reply).',
            'SOP Konfigurasi & Soal P4 Langkah 6, 8, 9',
            '',
            '',
            '',
          ],
          [
            '3. Melakukan troubleshooting jaringan',
            '3.1 Mengidentifikasi dan memperbaiki kendala apabila ping antarperangkat atau dari PC ke Server gagal.',
            'SOP Konfigurasi & Soal P4 Langkah 6, 8, 9',
            '',
            '',
            '',
          ],
        ],
      ),
    ];

    return {
      'kode': 'KM.25.4.2.1',
      'nama': 'KKNI Level II Teknik Komputer dan Jaringan',
      'level': 'UKK 2025/2026',
      'deskripsi': 'Soal Praktik Kejuruan Teknik Komputer dan Jaringan — Ujian Kompetensi Keahlian Tahun Pelajaran 2025/2026, Paket 4.',
      'colorHex': '#2196F3',
      'iconName': 'settings_ethernet',
      'alokasiWaktu': '8 Jam',
      'bentukSoal': 'Penugasan Perorangan',
      'judulTugas': 'Implementasi Jaringan LAN',
      'skenario':
          'Anda ditugaskan sebagai Junior Technical Support di sebuah perusahaan yang baru saja membuka cabang kecil dengan 8 karyawan. '
          'Perusahaan membutuhkan instalasi jaringan lokal (LAN) untuk mendukung kegiatan operasional. '
          'Rancang dan implementasikan jaringan tersebut sesuai kebutuhan berikut:\n'
          '1. Terdapat 1 server, 2 switch, 8 komputer karyawan, dan 1 printer jaringan.\n'
          '2. Semua perangkat harus dapat saling berkomunikasi dalam satu jaringan.\n'
          '3. Gunakan pengalamatan IP dengan subnet mask yang sesuai.\n'
          '4. Kabel jaringan yang digunakan adalah UTP Cat 5e/6.',
      'petunjukUmum': [
        'Periksalah dengan teliti dokumen soal ujian praktik yang terdiri dari 3 halaman.',
        'Periksalah peralatan dan bahan yang dibutuhkan.',
        'Gunakan peralatan utama dan peralatan keselamatan kerja yang telah disediakan.',
        'Gunakan peralatan sesuai dengan SOP (Standard Operating Procedure).',
        'Bekerjalah dengan memperhatikan petunjuk Penguji.',
      ],
      'peralatan': [
        [
          'PC Client/Laptop',
          'OS Open Source/Close Source; Processor Dual Core; RAM 4GB/256GB; NIC 10/100Mbps; software design jaringan; monitor 14"',
          '5 unit',
          '',
        ],
        ['Switch', 'Minimal memiliki 8 port interface', '2 unit', ''],
        ['Kabel UTP', 'Cat 5e/6', '100 meter', ''],
        ['Konektor RJ-45', 'Cat 5e/6', '20 pcs', ''],
        ['Crimping Tool', 'Mendukung konektor RJ45', '2 buah', ''],
        ['Cable Tester', 'Mendukung kabel UTP dan konektor RJ45', '2 buah', ''],
        ['Printer', 'Network capable', '1 unit', ''],
        ['Koneksi Internet', 'Minimal 5 Mbps', '1 ISP', ''],
        ['ATK', 'Ballpoint', '5 pcs', ''],
      ],
      'units': units.map((e) => e.toMap()).toList(),
      'totalUnit': units.length,
    };
  }
}
