import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const kStatusAbsensi = ['Hadir', 'Sakit', 'Izin', 'Alfa'];

const kHadir = Color(0xFF4CAF50);
const kSakit = Color(0xFFFF9800);
const kIzin = Color(0xFF2196F3);
const kAlfa = Color(0xFFE5484D);

Color statusColor(String s) {
  switch (s) {
    case 'Hadir':
      return kHadir;
    case 'Sakit':
      return kSakit;
    case 'Izin':
      return kIzin;
    case 'Alfa':
      return kAlfa;
    default:
      return const Color(0xFFA7AAC9);
  }
}

String fmtTanggal(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class AbsensiRecord {
  final String id;
  final String nisn;
  final String nama;
  final String status;
  final String catatan;
  final DateTime tanggal;

  const AbsensiRecord({
    required this.id,
    required this.nisn,
    required this.nama,
    required this.status,
    required this.catatan,
    required this.tanggal,
  });

  factory AbsensiRecord.fromFirestore(Map<String, dynamic> d, String id) =>
      AbsensiRecord(
        id: id,
        nisn: d['nisn'] ?? '',
        nama: d['nama'] ?? '',
        status: d['status'] ?? 'Hadir',
        catatan: d['catatan'] ?? '',
        tanggal: (d['tanggal'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  Map<String, dynamic> toFirestore() => {
    'nisn': nisn,
    'nama': nama,
    'status': status,
    'catatan': catatan,
    'tanggal': Timestamp.fromDate(tanggal),
    'timestamp': Timestamp.fromDate(tanggal),
  };
}
