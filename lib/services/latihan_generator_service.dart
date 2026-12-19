import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xml/xml.dart';

import '../models/soal_tkj.dart';

class LatihanGeneratorService {
  static const _fileName = 'langkah_kerja_tkj.json';
  static const _soalFileName = 'soal_tkj_upload.json';

  static Future<String> bacaDocx(File file) async {
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    final docFile = archive.firstWhere((f) => f.name == 'word/document.xml');
    final xmlStr = utf8.decode(docFile.content as List<int>);
    final doc = XmlDocument.parse(xmlStr);
    final paras = doc
        .findAllElements('w:p')
        .map((p) => p.findAllElements('w:t').map((e) => e.innerText).join(''))
        .where((p) => p.trim().isNotEmpty)
        .toList();
    return paras.join('\n');
  }

  static List<LangkahKerjaTkj> parse(String teks) {
    final lines = teks
        .replaceAll('\r', '')
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final hasil = <LangkahKerjaTkj>[];
    var judul = 'Langkah Kerja';
    for (final line in lines) {
      final isJudul =
          line == line.toUpperCase() &&
          line.length < 60 &&
          !line.contains('-') &&
          !line.contains('–');
      if (isJudul) {
        judul = line;
      } else {
        hasil.add(LangkahKerjaTkj(judul: judul, isi: line));
      }
    }
    return hasil;
  }

  static List<SoalTkj> generate(
    List<LangkahKerjaTkj> langkah, {
    bool pg = true,
    bool essay = true,
    bool cocok = true,
  }) {
    final dipilih = langkah.where((e) => e.dipilih).toList();
    final baru = <SoalTkj>[];
    const pengecoh = [
      'IP > Firewall',
      'System > Users',
      'Wireless > Security',
      'Queues > Simple Queues',
    ];
    if (pg) {
      for (final l in dipilih) {
        final menu = l.isi.split(RegExp(r'[-–]')).first.trim();
        final opts = [menu, ...pengecoh.where((e) => e != menu).take(3)]
          ..shuffle();
        baru.add(
          SoalTkj(
            pertanyaan: 'Menu di Winbox untuk ${l.judul.toLowerCase()} adalah?',
            tipe: TipeSoalTkj.pilihanGanda,
            kategori: 'Auto - ${l.judul}',
            level: LevelTkj.sedang,
            options: opts,
            correctIndex: opts.indexOf(menu),
            penjelasan: 'Sesuai langkah kerja: ${l.isi}',
          ),
        );
      }
    }
    if (essay) {
      for (final l in dipilih) {
        baru.add(
          SoalTkj(
            pertanyaan:
                'Jelaskan langkah: ${l.judul}! Tuliskan menu & setting-nya!',
            tipe: TipeSoalTkj.essay,
            kategori: 'Auto Essay - ${l.judul}',
            level: LevelTkj.sedang,
            kataKunci: l.isi
                .split(' ')
                .where((w) => w.length > 3)
                .take(4)
                .toList(),
            penjelasan: l.isi,
          ),
        );
      }
    }
    if (cocok && dipilih.length >= 3) {
      baru.add(
        SoalTkj(
          pertanyaan: 'Pasangkan langkah kerja dengan menu Winbox-nya!',
          tipe: TipeSoalTkj.pencocokan,
          kategori: 'Auto Pencocokan',
          level: LevelTkj.mudah,
          pasangan: dipilih
              .take(5)
              .map(
                (l) => PasanganTkj(
                  l.judul,
                  l.isi.split(RegExp(r'[-–]')).first.trim(),
                ),
              )
              .toList(),
        ),
      );
    }
    return baru;
  }

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  static Future<void> simpanLangkah(List<LangkahKerjaTkj> langkah) async {
    final file = await _file();
    final list = langkah
        .where((e) => e.dipilih)
        .map((e) => e.toJson())
        .toList();
    await file.writeAsString(jsonEncode(list));
  }

  static Future<List<LangkahKerjaTkj>> muatLangkah() async {
    try {
      final file = await _file();
      if (!await file.exists()) return [];
      final data = jsonDecode(await file.readAsString()) as List<dynamic>;
      return data
          .map(
            (e) =>
                LangkahKerjaTkj.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> simpanSoal(List<SoalTkj> soal) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$_soalFileName');
    await file.writeAsString(jsonEncode(soal.map((e) => e.toJson()).toList()));
  }

  static Future<List<SoalTkj>> muatSoal() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$_soalFileName');
      if (!await file.exists()) return [];
      final data = jsonDecode(await file.readAsString()) as List<dynamic>;
      return data
          .map((e) => SoalTkj.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
