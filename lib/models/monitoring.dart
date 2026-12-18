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

String normalizeNisn(Object? value) => value?.toString().trim() ?? '';

String normalizeAbsensiStatus(Object? value) {
  final status = value?.toString().trim().toLowerCase() ?? '';
  switch (status) {
    case 'sakit':
      return 'Sakit';
    case 'izin':
      return 'Izin';
    case 'alfa':
    case 'alpha':
    case 'alpa':
      return 'Alfa';
    case 'hadir':
      return 'Hadir';
    default:
      return 'Hadir';
  }
}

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

  factory AbsensiRecord.fromFirestore(Map<String, dynamic> d, String id) {
    final rawDate = d['tanggal'] ?? d['timestamp'];
    DateTime tanggal;
    if (rawDate is Timestamp) {
      tanggal = rawDate.toDate();
    } else if (rawDate is DateTime) {
      tanggal = rawDate;
    } else if (rawDate is int) {
      final milliseconds = rawDate > 100000000000 ? rawDate : rawDate * 1000;
      tanggal = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    } else if (rawDate is String) {
      final parsed = DateTime.tryParse(rawDate);
      tanggal = parsed?.toLocal() ?? DateTime.now();
    } else {
      tanggal = DateTime.now();
    }

    return AbsensiRecord(
      id: id,
      nisn: normalizeNisn(d['nisn']),
      nama: d['nama']?.toString().trim() ?? '',
      status: normalizeAbsensiStatus(d['status']),
      catatan: d['catatan']?.toString() ?? '',
      tanggal: DateTime(tanggal.year, tanggal.month, tanggal.day),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'nisn': nisn,
    'nama': nama,
    'status': status,
    'catatan': catatan,
    'tanggal': Timestamp.fromDate(tanggal),
    'timestamp': Timestamp.fromDate(tanggal),
  };
}
