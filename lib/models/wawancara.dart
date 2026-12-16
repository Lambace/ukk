import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const kWawancaraStatus = [
  'terdaftar',
  'hadir',
  'menunggu',
  'selesai',
  'tidak_hadir',
];

Color wawancaraStatusColor(String s) {
  switch (s) {
    case 'terdaftar':
      return const Color(0xFF2196F3);
    case 'hadir':
      return const Color(0xFFFF9800);
    case 'menunggu':
      return const Color(0xFF9C27B0);
    case 'selesai':
      return const Color(0xFF4CAF50);
    case 'tidak_hadir':
      return const Color(0xFFE5484D);
    default:
      return const Color(0xFFA7AAC9);
  }
}

String wawancaraStatusLabel(String s) {
  switch (s) {
    case 'terdaftar':
      return 'Terdaftar';
    case 'hadir':
      return 'Check-in • berlangsung';
    case 'menunggu':
      return 'Menunggu penilaian';
    case 'selesai':
      return 'Selesai';
    case 'tidak_hadir':
      return 'Tidak hadir';
    default:
      return 'Belum daftar';
  }
}

class WawancaraSession {
  final String id;
  final String topik;
  final String penguji;
  final String deskripsi;
  final DateTime mulai;
  final int durasiMenit;
  final String ruang;
  final int kuota;
  final String colorHex;
  final DateTime createdAt;

  const WawancaraSession({
    required this.id,
    required this.topik,
    required this.penguji,
    required this.deskripsi,
    required this.mulai,
    required this.durasiMenit,
    required this.ruang,
    required this.kuota,
    required this.colorHex,
    required this.createdAt,
  });

  Color get color => Color(int.parse(colorHex.replaceAll('#', '0xFF')));

  DateTime get berakhir => mulai.add(Duration(minutes: durasiMenit));

  bool get bolehCheckIn {
    final now = DateTime.now();
    return !now.isBefore(mulai.subtract(const Duration(minutes: 15))) &&
        !now.isAfter(berakhir);
  }

  bool get lewat => DateTime.now().isAfter(berakhir);

  factory WawancaraSession.fromFirestore(Map<String, dynamic> d, String id) =>
      WawancaraSession(
        id: id,
        topik: d['topik'] ?? '',
        penguji: d['penguji'] ?? '',
        deskripsi: d['deskripsi'] ?? '',
        mulai: (d['mulai'] as Timestamp?)?.toDate() ?? DateTime.now(),
        durasiMenit: (d['durasiMenit'] ?? 45).toInt(),
        ruang: d['ruang'] ?? 'Ruang Lab TJKT',
        kuota: (d['kuota'] ?? 10).toInt(),
        colorHex: d['colorHex'] ?? '#EC407A',
        createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  Map<String, dynamic> toFirestore() => {
    'topik': topik,
    'penguji': penguji,
    'deskripsi': deskripsi,
    'mulai': Timestamp.fromDate(mulai),
    'durasiMenit': durasiMenit,
    'ruang': ruang,
    'kuota': kuota,
    'colorHex': colorHex,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class WawancaraBooking {
  final String id;
  final String sessionId;
  final String nisn;
  final String nama;
  final String status;
  final int? nilai;
  final String catatanPenguji;
  final String lembar;
  final List<String> checklist;
  final DateTime confirmedAt;
  final DateTime? checkedInAt;
  final DateTime? submittedAt;
  final DateTime? finishedAt;

  const WawancaraBooking({
    required this.id,
    required this.sessionId,
    required this.nisn,
    required this.nama,
    required this.status,
    required this.nilai,
    required this.catatanPenguji,
    required this.lembar,
    required this.checklist,
    required this.confirmedAt,
    required this.checkedInAt,
    required this.submittedAt,
    required this.finishedAt,
  });

  factory WawancaraBooking.fromFirestore(Map<String, dynamic> d, String id) =>
      WawancaraBooking(
        id: id,
        sessionId: d['sessionId'] ?? '',
        nisn: d['nisn'] ?? '',
        nama: d['nama'] ?? '',
        status: d['status'] ?? 'terdaftar',
        nilai: d['nilai'] == null ? null : (d['nilai'] as num).toInt(),
        catatanPenguji: d['catatanPenguji'] ?? '',
        lembar: d['lembar'] ?? '',
        checklist: List<String>.from(d['checklist'] ?? const []),
        confirmedAt:
            (d['confirmedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        checkedInAt: (d['checkedInAt'] as Timestamp?)?.toDate(),
        submittedAt: (d['submittedAt'] as Timestamp?)?.toDate(),
        finishedAt: (d['finishedAt'] as Timestamp?)?.toDate(),
      );

  Map<String, dynamic> toFirestore() => {
    'sessionId': sessionId,
    'nisn': nisn,
    'nama': nama,
    'status': status,
    'nilai': nilai,
    'catatanPenguji': catatanPenguji,
    'lembar': lembar,
    'checklist': checklist,
    'confirmedAt': Timestamp.fromDate(confirmedAt),
    'checkedInAt': checkedInAt == null
        ? null
        : Timestamp.fromDate(checkedInAt!),
    'submittedAt': submittedAt == null
        ? null
        : Timestamp.fromDate(submittedAt!),
    'finishedAt': finishedAt == null ? null : Timestamp.fromDate(finishedAt!),
  };
}
