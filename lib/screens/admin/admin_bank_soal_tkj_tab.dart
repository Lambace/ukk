import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/bank_soal_tkj.dart';
import '../../models/soal_tkj.dart';
import '../../services/latihan_generator_service.dart';
import 'admin_upload_langkah_kerja_screen.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cMuted = Color(0xFFA7AAC9);
const cGreen = Color(0xFF4CAF50);

class AdminBankSoalTkjTab extends StatefulWidget {
  const AdminBankSoalTkjTab({super.key});

  @override
  State<AdminBankSoalTkjTab> createState() => _AdminBankSoalTkjTabState();
}

class _AdminBankSoalTkjTabState extends State<AdminBankSoalTkjTab> {
  final search = TextEditingController();
  String filter = 'Semua';
  List<SoalTkj> uploaded = [];
  @override
  void initState() {
    super.initState();
    LatihanGeneratorService.muatSoal().then((value) {
      if (mounted) setState(() => uploaded = value);
    });
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var all = [...bankSoalTkj, ...uploaded];
    final q = search.text.toLowerCase();
    all = all.where((s) {
      if (filter != 'Semua' && s.tipe.name != filter) return false;
      return q.isEmpty || s.pertanyaan.toLowerCase().contains(q);
    }).toList();
    final tipeFilter = [
      ('Semua', 'Semua'),
      ('Pilihan Ganda', TipeSoalTkj.pilihanGanda.name),
      ('Essay', TipeSoalTkj.essay.name),
      ('Pencocokan', TipeSoalTkj.pencocokan.name),
    ];
    return Scaffold(
      backgroundColor: cLight,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  style: GoogleFonts.poppins(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari soal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: tipeFilter
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                item.$1,
                                style: GoogleFonts.poppins(fontSize: 12),
                              ),
                              selected: filter == item.$2,
                              selectedColor: cAccent.withValues(alpha: .25),
                              onSelected: (_) =>
                                  setState(() => filter = item.$2),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminUploadLangkahKerjaScreen(),
                        ),
                      );
                      final value = await LatihanGeneratorService.muatSoal();
                      if (mounted) setState(() => uploaded = value);
                    },
                    icon: const Icon(Icons.upload),
                    label: Text(
                      'Upload Langkah Kerja',
                      style: GoogleFonts.poppins(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              itemCount: all.length,
              itemBuilder: (_, i) {
                final s = all[i];
                final answer = s.tipe == TipeSoalTkj.pilihanGanda
                    ? s.options.isNotEmpty
                          ? s.options[s.correctIndex.clamp(
                              0,
                              s.options.length - 1,
                            )]
                          : ''
                    : s.tipe == TipeSoalTkj.essay
                    ? s.kataKunci.join(', ')
                    : s.pasangan
                          .map((p) => '${p.kiri} = ${p.kanan}')
                          .join('; ');
                return Card(
                  child: ListTile(
                    title: Text(
                      s.pertanyaan,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: cGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              answer,
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Text(
                      s.tipe.name,
                      style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
