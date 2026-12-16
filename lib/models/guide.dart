import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class GuideSection {
  final String judul;
  final String isi;
  const GuideSection({required this.judul, required this.isi});

  factory GuideSection.fromMap(Map<String, dynamic> m) =>
      GuideSection(judul: m['judul'] ?? '', isi: m['isi'] ?? '');

  Map<String, dynamic> toMap() => {'judul': judul, 'isi': isi};
}

class Guide {
  final String id;
  final String judul;
  final String kategori;
  final String deskripsi;
  final String level;
  final String iconName;
  final String colorHex;
  final int estimasiMenit;
  final List<GuideSection> sections;
  final String? pdfUrl;
  final String? pdfFileName;
  final String? pdfStoragePath;
  final int? pdfSizeBytes;
  final DateTime createdAt;

  const Guide({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.deskripsi,
    required this.level,
    required this.iconName,
    required this.colorHex,
    required this.estimasiMenit,
    required this.sections,
    this.pdfUrl,
    this.pdfFileName,
    this.pdfStoragePath,
    this.pdfSizeBytes,
    required this.createdAt,
  });

  Color get color => Color(int.parse(colorHex.replaceAll('#', '0xFF')));

  IconData get icon {
    const map = {
      'menu_book': Icons.menu_book,
      'cable': Icons.cable,
      'network_check': Icons.network_check,
      'dns': Icons.dns,
      'security': Icons.security,
      'router': Icons.router,
      'terminal': Icons.terminal,
      'code': Icons.code,
      'computer': Icons.computer,
      'build': Icons.build,
    };
    return map[iconName] ?? Icons.menu_book;
  }

  factory Guide.fromFirestore(Map<String, dynamic> d, String id) => Guide(
    id: id,
    judul: d['judul'] ?? '',
    kategori: d['kategori'] ?? 'Umum',
    deskripsi: d['deskripsi'] ?? '',
    level: d['level'] ?? 'Dasar',
    iconName: d['iconName'] ?? 'menu_book',
    colorHex: d['colorHex'] ?? '#4CAF50',
    estimasiMenit: (d['estimasiMenit'] ?? 10).toInt(),
    sections: (d['sections'] as List? ?? [])
        .map((e) => GuideSection.fromMap(Map<String, dynamic>.from(e)))
        .toList(),
    pdfUrl: d['pdfUrl'] as String?,
    pdfFileName: d['pdfFileName'] as String?,
    pdfStoragePath: d['pdfStoragePath'] as String?,
    pdfSizeBytes: (d['pdfSizeBytes'] as num?)?.toInt(),
    createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );

  Map<String, dynamic> toFirestore() => {
    'judul': judul,
    'kategori': kategori,
    'deskripsi': deskripsi,
    'level': level,
    'iconName': iconName,
    'colorHex': colorHex,
    'estimasiMenit': estimasiMenit,
    'sections': sections.map((e) => e.toMap()).toList(),
    'pdfUrl': pdfUrl,
    'pdfFileName': pdfFileName,
    'pdfStoragePath': pdfStoragePath,
    'pdfSizeBytes': pdfSizeBytes,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
