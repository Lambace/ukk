import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AssessQuestion {
  final String id;
  final String pertanyaan;
  final List<String> opsi;
  final int jawabanBenar;
  final String pembahasan;

  const AssessQuestion({
    required this.id,
    required this.pertanyaan,
    required this.opsi,
    required this.jawabanBenar,
    required this.pembahasan,
  });

  factory AssessQuestion.fromMap(Map<String, dynamic> m) => AssessQuestion(
    id: m['id'] ?? '',
    pertanyaan: m['pertanyaan'] ?? '',
    opsi: List<String>.from(m['opsi'] ?? const ['', '', '', '']),
    jawabanBenar: (m['jawabanBenar'] ?? 0).toInt(),
    pembahasan: m['pembahasan'] ?? '',
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'pertanyaan': pertanyaan,
    'opsi': opsi,
    'jawabanBenar': jawabanBenar,
    'pembahasan': pembahasan,
  };
}

class AssessModule {
  final String id;
  final String judul;
  final String deskripsi;
  final String level;
  final String iconName;
  final String colorHex;
  final List<AssessQuestion> soal;
  final DateTime createdAt;

  const AssessModule({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.level,
    required this.iconName,
    required this.colorHex,
    required this.soal,
    required this.createdAt,
  });

  Color get color => Color(int.parse(colorHex.replaceAll('#', '0xFF')));

  IconData get icon {
    const map = {
      'router': Icons.router,
      'dns': Icons.dns,
      'build': Icons.build,
      'security': Icons.security,
      'computer': Icons.computer,
      'terminal': Icons.terminal,
      'cable': Icons.cable,
      'network_check': Icons.network_check,
      'code': Icons.code,
      'fact_check': Icons.fact_check,
    };
    return map[iconName] ?? Icons.fact_check;
  }

  factory AssessModule.fromFirestore(Map<String, dynamic> d, String id) =>
      AssessModule(
        id: id,
        judul: d['judul'] ?? '',
        deskripsi: d['deskripsi'] ?? '',
        level: d['level'] ?? 'Dasar',
        iconName: d['iconName'] ?? 'fact_check',
        colorHex: d['colorHex'] ?? '#FF7043',
        soal: (d['soal'] as List? ?? [])
            .map((e) => AssessQuestion.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  Map<String, dynamic> toFirestore() => {
    'judul': judul,
    'deskripsi': deskripsi,
    'level': level,
    'iconName': iconName,
    'colorHex': colorHex,
    'soal': soal.map((e) => e.toMap()).toList(),
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class AssessProgress {
  final String id;
  final String moduleId;
  final String nisn;
  final Map<String, int> jawaban;
  final int benar;
  final int total;
  final bool selesai;
  final int attempts;
  final DateTime updatedAt;

  const AssessProgress({
    required this.id,
    required this.moduleId,
    required this.nisn,
    required this.jawaban,
    required this.benar,
    required this.total,
    required this.selesai,
    required this.attempts,
    required this.updatedAt,
  });

  double get mastery => total == 0 ? 0 : benar / total;

  factory AssessProgress.fromFirestore(Map<String, dynamic> d, String id) =>
      AssessProgress(
        id: id,
        moduleId: d['moduleId'] ?? '',
        nisn: d['nisn'] ?? '',
        jawaban: Map<String, int>.from(
          (d['jawaban'] as Map? ?? {}).map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ),
        ),
        benar: (d['benar'] ?? 0).toInt(),
        total: (d['total'] ?? 0).toInt(),
        selesai: d['selesai'] == true,
        attempts: (d['attempts'] ?? 1).toInt(),
        updatedAt: (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
