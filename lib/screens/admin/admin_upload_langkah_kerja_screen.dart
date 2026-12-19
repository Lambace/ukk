import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/soal_tkj.dart';
import '../../services/latihan_generator_service.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cPink = Color(0xFFEC407A);
const cMuted = Color(0xFFA7AAC9);
const cGreen = Color(0xFF4CAF50);

class AdminUploadLangkahKerjaScreen extends StatefulWidget {
  const AdminUploadLangkahKerjaScreen({super.key});

  @override
  State<AdminUploadLangkahKerjaScreen> createState() =>
      _AdminUploadLangkahKerjaScreenState();
}

class _AdminUploadLangkahKerjaScreenState
    extends State<AdminUploadLangkahKerjaScreen> {
  final manual = TextEditingController();
  List<LangkahKerjaTkj> langkah = [];
  final selected = <int>{};
  bool pg = true, essay = true, matching = true;
  List<SoalTkj> preview = [];

  @override
  void dispose() {
    manual.dispose();
    super.dispose();
  }

  Future<void> paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    manual.text = data?.text ?? '';
    detect();
  }

  Future<void> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['docx', 'txt'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = await () async {
      return File(result.files.single.path!);
    }();
    if (file.path.toLowerCase().endsWith('.docx')) {
      final teks = await LatihanGeneratorService.bacaDocx(file);
      langkah = LatihanGeneratorService.parse(teks);
    } else {
      manual.text = await file.readAsString();
      detect();
      return;
    }
    setState(() {
      selected
        ..clear()
        ..addAll(List.generate(langkah.length, (i) => i));
    });
  }

  void detect() {
    setState(() {
      langkah = LatihanGeneratorService.parse(manual.text);
      selected
        ..clear()
        ..addAll(List.generate(langkah.length, (i) => i));
    });
  }

  void generate() {
    final items = selected.map((i) => langkah[i]).toList();
    for (var i = 0; i < langkah.length; i++) {
      langkah[i].dipilih = selected.contains(i);
    }
    setState(
      () => preview = LatihanGeneratorService.generate(
        items,
        pg: pg,
        essay: essay,
        cocok: matching,
      ),
    );
  }

  Future<void> save() async {
    await LatihanGeneratorService.simpanSoal(preview);
    await LatihanGeneratorService.simpanLangkah(langkah);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Soal dan langkah kerja disimpan ringan ke HP'),
      ),
    );
    Navigator.pop(context, preview);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        title: Text(
          'Upload Langkah Kerja',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: paste,
                icon: const Icon(Icons.content_paste),
                label: Text(
                  'Tempel dari Clipboard',
                  style: GoogleFonts.poppins(),
                ),
              ),
              ElevatedButton.icon(
                onPressed: pick,
                icon: const Icon(Icons.upload_file),
                label: Text('Pilih .docx/.txt', style: GoogleFonts.poppins()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: manual,
            minLines: 5,
            maxLines: 8,
            style: GoogleFonts.poppins(),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Paste manual langkah kerja',
            ),
            onChanged: (_) => detect(),
          ),
          const SizedBox(height: 12),
          Text(
            'Langkah terdeteksi',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
          ...List.generate(
            langkah.length,
            (i) => CheckboxListTile(
              value: selected.contains(i),
              activeColor: cAccent,
              title: Text(
                '${i + 1}. ${langkah[i].judul}',
                style: GoogleFonts.poppins(),
              ),
              subtitle: Text(
                langkah[i].isi,
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              onChanged: (v) => setState(
                () => v == true ? selected.add(i) : selected.remove(i),
              ),
            ),
          ),
          SwitchListTile(
            value: pg,
            activeColor: cAccent,
            title: Text('Buat Pilihan Ganda', style: GoogleFonts.poppins()),
            onChanged: (v) => setState(() => pg = v),
          ),
          SwitchListTile(
            value: essay,
            activeColor: cAccent,
            title: Text('Buat Essay', style: GoogleFonts.poppins()),
            onChanged: (v) => setState(() => essay = v),
          ),
          SwitchListTile(
            value: matching,
            activeColor: cAccent,
            title: Text('Buat Pencocokan', style: GoogleFonts.poppins()),
            onChanged: (v) => setState(() => matching = v),
          ),
          ElevatedButton.icon(
            onPressed: langkah.isEmpty ? null : generate,
            icon: const Icon(Icons.auto_awesome),
            label: Text('Generate Soal', style: GoogleFonts.poppins()),
          ),
          const SizedBox(height: 12),
          Text(
            'Preview ${preview.length} soal',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
          ...preview
              .take(3)
              .map(
                (q) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.question_answer, color: cAccent),
                    title: Text(
                      q.pertanyaan,
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),
                    subtitle: Text(q.tipe.name, style: GoogleFonts.poppins()),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: preview.isEmpty ? null : save,
            style: ElevatedButton.styleFrom(
              backgroundColor: cGreen,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.save),
            label: Text('Simpan Ringan ke HP', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }
}
