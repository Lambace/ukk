import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const kTipeKegiatan = ['ujian', 'praktik', 'wawancara', 'kegiatan', 'libur'];

Color tipeColor(String t) {
  switch (t) {
    case 'ujian':
      return const Color(0xFF2196F3);
    case 'praktik':
      return const Color(0xFF4CAF50);
    case 'wawancara':
      return const Color(0xFFEC407A);
    case 'kegiatan':
      return const Color(0xFFFF9800);
    case 'libur':
      return const Color(0xFF9E9E9E);
    default:
      return const Color(0xFF6B6BF7);
  }
}

String tipeLabel(String t) {
  switch (t) {
    case 'ujian':
      return 'Ujian';
    case 'praktik':
      return 'Praktik';
    case 'wawancara':
      return 'Wawancara';
    case 'kegiatan':
      return 'Kegiatan';
    case 'libur':
      return 'Libur';
    default:
      return 'Kegiatan';
  }
}

class Kegiatan {
  final String id;
  final String judul;
  final String tipe;
  final String deskripsi;
  final DateTime tanggal;
  final DateTime createdAt;

  const Kegiatan({
    required this.id,
    required this.judul,
    required this.tipe,
    required this.deskripsi,
    required this.tanggal,
    required this.createdAt,
  });

  Color get color => tipeColor(tipe);

  factory Kegiatan.fromFirestore(Map<String, dynamic> d, String id) => Kegiatan(
    id: id,
    judul: d['judul'] ?? '',
    tipe: d['tipe'] ?? 'kegiatan',
    deskripsi: d['deskripsi'] ?? '',
    tanggal: (d['tanggal'] as Timestamp?)?.toDate() ?? DateTime.now(),
    createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );

  Map<String, dynamic> toFirestore() => {
    'judul': judul,
    'tipe': tipe,
    'deskripsi': deskripsi,
    'tanggal': Timestamp.fromDate(tanggal),
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
