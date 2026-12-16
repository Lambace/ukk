import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CbtQuestion {
  final String id;
  final String pertanyaan;
  final List<String> opsi;
  final int jawabanBenar;

  const CbtQuestion({
    required this.id,
    required this.pertanyaan,
    required this.opsi,
    required this.jawabanBenar,
  });

  factory CbtQuestion.fromMap(Map<String, dynamic> m) => CbtQuestion(
    id: m['id'] ?? '',
    pertanyaan: m['pertanyaan'] ?? '',
    opsi: List<String>.from(m['opsi'] ?? const ['', '', '', '']),
    jawabanBenar: (m['jawabanBenar'] ?? 0).toInt(),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'pertanyaan': pertanyaan,
    'opsi': opsi,
    'jawabanBenar': jawabanBenar,
  };
}

class CbtExam {
  final String id;
  final String judul;
  final String deskripsi;
  final String iconName;
  final String colorHex;
  final DateTime mulai;
  final int durasiMenit;
  final int kkm;
  final List<CbtQuestion> soal;
  final DateTime createdAt;

  const CbtExam({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.iconName,
    required this.colorHex,
    required this.mulai,
    required this.durasiMenit,
    required this.kkm,
    required this.soal,
    required this.createdAt,
  });

  Color get color => Color(int.parse(colorHex.replaceAll('#', '0xFF')));

  IconData get icon {
    const map = {
      'computer': Icons.computer,
      'dns': Icons.dns,
      'router': Icons.router,
      'security': Icons.security,
      'code': Icons.code,
      'terminal': Icons.terminal,
      'cable': Icons.cable,
      'network_check': Icons.network_check,
      'verified_user': Icons.verified_user,
    };
    return map[iconName] ?? Icons.computer;
  }

  bool get sudahDibuka => !DateTime.now().isBefore(mulai);

  factory CbtExam.fromFirestore(Map<String, dynamic> d, String id) => CbtExam(
    id: id,
    judul: d['judul'] ?? '',
    deskripsi: d['deskripsi'] ?? '',
    iconName: d['iconName'] ?? 'computer',
    colorHex: d['colorHex'] ?? '#6B6BF7',
    mulai: (d['mulai'] as Timestamp?)?.toDate() ?? DateTime.now(),
    durasiMenit: (d['durasiMenit'] ?? 60).toInt(),
    kkm: (d['kkm'] ?? 75).toInt(),
    soal: (d['soal'] as List? ?? [])
        .map((e) => CbtQuestion.fromMap(Map<String, dynamic>.from(e)))
        .toList(),
    createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );

  Map<String, dynamic> toFirestore() => {
    'judul': judul,
    'deskripsi': deskripsi,
    'iconName': iconName,
    'colorHex': colorHex,
    'mulai': Timestamp.fromDate(mulai),
    'durasiMenit': durasiMenit,
    'kkm': kkm,
    'soal': soal.map((e) => e.toMap()).toList(),
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class CbtResult {
  final String id;
  final String examId;
  final String nisn;
  final String nama;
  final int benar;
  final int total;
  final int nilai;
  final Map<String, int> jawaban;
  final DateTime submittedAt;

  const CbtResult({
    required this.id,
    required this.examId,
    required this.nisn,
    required this.nama,
    required this.benar,
    required this.total,
    required this.nilai,
    required this.jawaban,
    required this.submittedAt,
  });

  factory CbtResult.fromFirestore(Map<String, dynamic> d, String id) =>
      CbtResult(
        id: id,
        examId: d['examId'] ?? '',
        nisn: d['nisn'] ?? '',
        nama: d['nama'] ?? '',
        benar: (d['benar'] ?? 0).toInt(),
        total: (d['total'] ?? 0).toInt(),
        nilai: (d['nilai'] ?? 0).toInt(),
        jawaban: Map<String, int>.from(
          (d['jawaban'] as Map? ?? {}).map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ),
        ),
        submittedAt:
            (d['submittedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
