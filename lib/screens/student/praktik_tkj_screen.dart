import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cPink = Color(0xFFEC407A);

class PraktikItem {
  final String judul;
  final String langkahFile;
  final String caraCek;
  final int bobot;
  bool selesai;

  PraktikItem({
    required this.judul,
    required this.langkahFile,
    required this.caraCek,
    required this.bobot,
    this.selesai = false,
  });
}

class PraktikTkjScreen extends StatefulWidget {
  const PraktikTkjScreen({super.key});

  @override
  State<PraktikTkjScreen> createState() => _PraktikTkjScreenState();
}

class _PraktikTkjScreenState extends State<PraktikTkjScreen> {
  int tab = 0;
  final mikrotikBasic = [
    PraktikItem(
      judul: '1. Reset MikroTik',
      langkahFile: 'System - Reset Configuration - No Default Configuration = Yes - Reset Configuration - Ok',
      caraCek: 'MikroTik restart, setting hilang',
      bobot: 10,
    ),
    PraktikItem(
      judul: '2. Identity',
      langkahFile: 'System - Identity - Set - Name = RB_NAMA - Apply - Ok',
      caraCek: 'Judul Winbox jadi RB_NAMA',
      bobot: 10,
    ),
    PraktikItem(
      judul: '3. User Super Admin',
      langkahFile: 'System - Users - Add - Name = nama-user, Group = full, Password = 12345',
      caraCek: 'User baru muncul, Group = full',
      bobot: 15,
    ),
    PraktikItem(
      judul: '4. Rename Interface',
      langkahFile:
          'Interface - Klik 2x - ether1_WAN, ether2_HUB A, ether3_HUB B',
      caraCek: 'Nama interface berubah',
      bobot: 15,
    ),
    PraktikItem(
      judul: '5. Login Ulang User Baru',
      langkahFile: 'Keluar Winbox, login ulang pakai user baru',
      caraCek: 'Berhasil login pakai user baru',
      bobot: 5,
    ),
    PraktikItem(
      judul: '6. IP WAN',
      langkahFile: 'IP - Addresses - Add - Address = x.x.x.xx/24 - Interface = ether1_WAN',
      caraCek: 'IP muncul di IP > Addresses',
      bobot: 15,
    ),
    PraktikItem(
      judul: '7. Ping Gateway',
      langkahFile: 'New Terminal - ping <IP Gateway> - Reply',
      caraCek: 'Screenshot Reply, 0% loss',
      bobot: 5,
    ),
    PraktikItem(
      judul: '8. Gateway',
      langkahFile: 'IP - Routes - Add - Gateway = x.x.x.x',
      caraCek: 'Route 0.0.0.0/0 muncul',
      bobot: 10,
    ),
    PraktikItem(
      judul: '9. Ping DNS',
      langkahFile: 'New Terminal - ping 8.8.8.8 - Reply',
      caraCek: 'Reply from 8.8.8.8',
      bobot: 5,
    ),
    PraktikItem(
      judul: '10. DNS Server',
      langkahFile:
          'IP - DNS - Set - Servers = 8.8.8.8, Allow Remote Requests = Yes',
      caraCek: 'DNS terisi, tercentang Yes',
      bobot: 10,
    ),
    PraktikItem(
      judul: '11. Check For Updates',
      langkahFile:
          'System - Packages - Check For Updates - pastikan tidak error',
      caraCek: 'Tidak error = internet jalan',
      bobot: 10,
    ),
  ];
  final crimping = [
    PraktikItem(
      judul: 'Kupas kabel UTP 2 cm',
      langkahFile: 'Kupas jaket luar tanpa melukai kabel dalam',
      caraCek: 'Hasil kupasan rapi',
      bobot: 20,
    ),
    PraktikItem(
      judul: 'Urutkan T568B',
      langkahFile: 'Putih Orange, Orange, Putih Hijau, Biru, Putih Biru, Hijau, Putih Coklat, Coklat',
      caraCek: 'Cek urutan sebelum crimping',
      bobot: 20,
    ),
    PraktikItem(
      judul: 'Masukkan RJ-45 & Crimping',
      langkahFile: 'Ujung rata, mentok, tekan sampai klik',
      caraCek: 'Kabel tidak goyang',
      bobot: 30,
    ),
    PraktikItem(
      judul: 'Tes LAN Tester + Ping',
      langkahFile: 'LAN Tester 1-8 berurutan, ping ke teman Reply',
      caraCek: 'Foto LAN Tester + ping',
      bobot: 30,
    ),
  ];

  List<PraktikItem> get aktif => tab == 0 ? mikrotikBasic : crimping;
  int get total => aktif.fold(0, (a, b) => a + (b.selesai ? b.bobot : 0));
  double get persen =>
      aktif.isEmpty ? 0 : aktif.where((e) => e.selesai).length / aktif.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
            decoration: const BoxDecoration(
              color: cDark,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    Text(
                      'Praktik UKK TKJ',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 48),
                  child: Text(
                    'Sesuai LANKA_KERJA.docx • Basic Config',
                    style: GoogleFonts.poppins(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _tabBtn('MikroTik Basic', 0, Icons.router)),
                    const SizedBox(width: 8),
                    Expanded(child: _tabBtn('Crimping', 1, Icons.cable)),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progres Checklist',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    Text(
                      '${(persen * 100).toInt()}% • Nilai: $total / 100',
                      style: GoogleFonts.poppins(
                        color: cAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: persen,
                  minHeight: 8,
                  color: cAccent,
                  backgroundColor: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kerjakan berurutan! Jangan loncat langkah.',
                  style: GoogleFonts.poppins(
                    color: Colors.orange,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: aktif.length,
              itemBuilder: (_, i) {
                final item = aktif[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: item.selesai,
                            activeColor: cAccent,
                            onChanged: (v) =>
                                setState(() => item.selesai = v ?? false),
                          ),
                          Expanded(
                            child: Text(
                              item.judul,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: cInk,
                                decoration: item.selesai
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: cLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${item.bobot} poin',
                              style: GoogleFonts.poppins(
                                color: cAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 36, top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: cLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                item.langkahFile,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: cInk,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Cara cek penguji: ${item.caraCek}',
                              style: GoogleFonts.poppins(
                                color: Colors.green,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () =>
                                    setState(() => item.selesai = true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: cAccent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: Text(
                                  'Tandai Selesai',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn(String label, int value, IconData icon) {
    final active = tab == value;
    return GestureDetector(
      onTap: () => setState(() => tab = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? cDark : Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: active ? cDark : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
