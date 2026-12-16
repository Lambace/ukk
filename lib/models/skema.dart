import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SkemaUnit {
  final String tahap;
  final String kode;
  final String nama;
  final List<String> poin;
  final List<String> tabelKolom;
  final List<List<String>> tabelBaris;

  const SkemaUnit({
    required this.tahap,
    required this.kode,
    required this.nama,
    required this.poin,
    required this.tabelKolom,
    required this.tabelBaris,
  });

  factory SkemaUnit.fromMap(Map<String, dynamic> m) => SkemaUnit(
    tahap: m['tahap'] ?? 'Umum',
    kode: m['kode'] ?? '',
    nama: m['nama'] ?? '',
    poin: (m['poin'] as List? ?? []).map((e) => '$e').toList(),
    tabelKolom: (m['tabelKolom'] as List? ?? []).map((e) => '$e').toList(),
    tabelBaris: (m['tabelBaris'] as List? ?? [])
        .map((r) => (r as List).map((c) => '$c').toList())
        .toList(),
  );

  Map<String, dynamic> toMap() => {
    'tahap': tahap,
    'kode': kode,
    'nama': nama,
    'poin': poin,
    'tabelKolom': tabelKolom,
    'tabelBaris': tabelBaris,
  };
}

class Skema {
  final String id;
  final String kode;
  final String nama;
  final String level;
  final String deskripsi;
  final String colorHex;
  final String iconName;
  final String alokasiWaktu;
  final String bentukSoal;
  final String judulTugas;
  final String skenario;
  final List<String> petunjukUmum;
  final List<List<String>> peralatan;
  final List<SkemaUnit> units;
  final String? pdfUrl;
  final String? pdfFileName;
  final int? pdfSizeBytes;
  final int unitSelesai;
  final String status;
  final DateTime createdAt;

  const Skema({
    required this.id,
    required this.kode,
    required this.nama,
    required this.level,
    required this.deskripsi,
    required this.colorHex,
    required this.iconName,
    required this.alokasiWaktu,
    required this.bentukSoal,
    required this.judulTugas,
    required this.skenario,
    required this.petunjukUmum,
    required this.peralatan,
    required this.units,
    this.pdfUrl,
    this.pdfFileName,
    this.pdfSizeBytes,
    required this.unitSelesai,
    required this.status,
    required this.createdAt,
  });

  int get totalUnit => units.length;
  double get progress => totalUnit == 0 ? 0 : unitSelesai / totalUnit;

  Color get color => Color(int.parse(colorHex.replaceAll('#', '0xFF')));

  IconData get icon {
    const map = {
      'computer': Icons.computer,
      'dns': Icons.dns,
      'router': Icons.router,
      'security': Icons.security,
      'verified_user': Icons.verified_user,
      'network_check': Icons.network_check,
      'cloud': Icons.cloud,
      'storage': Icons.storage,
      'code': Icons.code,
      'terminal': Icons.terminal,
      'cable': Icons.cable,
      'settings_ethernet': Icons.settings_ethernet,
    };
    return map[iconName] ?? Icons.verified_user;
  }

  Color get statusColor {
    switch (status) {
      case 'Sudah Lulus':
        return const Color(0xFF4CAF50);
      case 'Dalam Proses':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  String get pdfSizeLabel {
    if (pdfSizeBytes == null) return '0 KB';
    final kb = pdfSizeBytes! / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  Skema copyWithProgress(Set<int> selesai) {
    final n = selesai.length.clamp(0, totalUnit);
    final st = n == 0
        ? 'Belum Dimulai'
        : (n >= totalUnit ? 'Sudah Lulus' : 'Dalam Proses');
    return Skema(
      id: id,
      kode: kode,
      nama: nama,
      level: level,
      deskripsi: deskripsi,
      colorHex: colorHex,
      iconName: iconName,
      alokasiWaktu: alokasiWaktu,
      bentukSoal: bentukSoal,
      judulTugas: judulTugas,
      skenario: skenario,
      petunjukUmum: petunjukUmum,
      peralatan: peralatan,
      units: units,
      pdfUrl: pdfUrl,
      pdfFileName: pdfFileName,
      pdfSizeBytes: pdfSizeBytes,
      unitSelesai: n,
      status: st,
      createdAt: createdAt,
    );
  }

  factory Skema.fromFirestore(Map<String, dynamic> d, String id) {
    final raw = d['units'] as List? ?? const [];
    final units = raw.map<SkemaUnit>((e) {
      if (e is String) {
        return SkemaUnit(
          tahap: 'Umum',
          kode: '',
          nama: e,
          poin: const [],
          tabelKolom: const [],
          tabelBaris: const [],
        );
      }
      final m = Map<String, dynamic>.from(e);
      if (m.containsKey('elemen') && !m.containsKey('poin')) {
        final el = (m['elemen'] as List? ?? []);
        return SkemaUnit(
          tahap: m['tahap'] ?? 'Umum',
          kode: m['kode'] ?? '',
          nama: m['nama'] ?? '',
          poin: el.map((x) => '${(x as Map)['nama'] ?? ''}').toList(),
          tabelKolom: const [],
          tabelBaris: const [],
        );
      }
      return SkemaUnit.fromMap(m);
    }).toList();

    return Skema(
      id: id,
      kode: d['kode'] ?? '',
      nama: d['nama'] ?? '',
      level: d['level'] ?? 'UKK 2026/2027',
      deskripsi: d['deskripsi'] ?? '',
      colorHex: d['colorHex'] ?? '#2196F3',
      iconName: d['iconName'] ?? 'settings_ethernet',
      alokasiWaktu: d['alokasiWaktu'] ?? '-',
      bentukSoal: d['bentukSoal'] ?? '-',
      judulTugas: d['judulTugas'] ?? '',
      skenario: d['skenario'] ?? '',
      petunjukUmum: (d['petunjukUmum'] as List? ?? [])
          .map((e) => '$e')
          .toList(),
      peralatan: (d['peralatan'] as List? ?? [])
          .map((r) => (r as List).map((c) => '$c').toList())
          .toList(),
      units: units,
      pdfUrl: d['pdfUrl'] as String?,
      pdfFileName: d['pdfFileName'] as String?,
      pdfSizeBytes: (d['pdfSizeBytes'] as num?)?.toInt(),
      unitSelesai: (d['unitSelesai'] ?? 0).toInt(),
      status: d['status'] ?? 'Belum Dimulai',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'kode': kode,
    'nama': nama,
    'level': level,
    'deskripsi': deskripsi,
    'colorHex': colorHex,
    'iconName': iconName,
    'alokasiWaktu': alokasiWaktu,
    'bentukSoal': bentukSoal,
    'judulTugas': judulTugas,
    'skenario': skenario,
    'petunjukUmum': petunjukUmum,
    'peralatan': peralatan,
    'units': units.map((e) => e.toMap()).toList(),
    'totalUnit': units.length,
    'pdfUrl': pdfUrl,
    'pdfFileName': pdfFileName,
    'pdfSizeBytes': pdfSizeBytes,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
