import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cPink = Color(0xFFEC407A);
const cMuted = Color(0xFFA7AAC9);

class AdminMassalAmanScreen extends StatefulWidget {
  const AdminMassalAmanScreen({super.key});

  @override
  State<AdminMassalAmanScreen> createState() => _AdminMassalAmanScreenState();
}

class _AdminMassalAmanScreenState extends State<AdminMassalAmanScreen> {
  final db = FirebaseFirestore.instance;
  List<Map<String, dynamic>> queue = [];
  int index = 0;
  int skipped = 0;
  int sentToday = 0;
  int cooldown = 0;
  Timer? timer;
  bool loading = true;

  String get key =>
      'massal_sent_${DateTime.now().toIso8601String().substring(0, 10)}';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    sentToday = prefs.getInt(key) ?? 0;
    final snapshot = await db.collection('users').get();
    queue = snapshot.docs
        .map((d) {
          final data = d.data();
          data['nisn'] = (data['nisn'] ?? d.id).toString();
          data['nama'] = (data['nama'] ?? data['name'] ?? '').toString();
          data['noHp'] = (data['noHp'] ?? data['phone'] ?? '').toString();
          return data;
        })
        .where(
          (d) =>
              d['role']?.toString().toLowerCase() == 'siswa' &&
              d['sudahInstall'] != true &&
              d['noHp'].toString().isNotEmpty,
        )
        .toList();
    queue.sort(
      (a, b) => a['nama'].toString().toLowerCase().compareTo(
        b['nama'].toString().toLowerCase(),
      ),
    );
    if (mounted) setState(() => loading = false);
  }

  Future<void> openWa() async {
    if (cooldown > 0 || index >= queue.length) return;
    final student = queue[index];
    final templates = [
      'Halo ${student['nama']}, mohon instal aplikasi UKK dan login dengan NISN ${student['nisn']}.',
      '${student['nama']}, pengingat: segera instal aplikasi UKK dan pastikan sudah bisa login.',
      'Selamat siang ${student['nama']}. Mohon instal aplikasi UKK, lalu cek notifikasi dan aktivitas siswa.',
    ];
    final template = templates[index % 3];
    await launchUrl(
      Uri.parse(
        'https://wa.me/${student['noHp']}?text=${Uri.encodeComponent(template)}',
      ),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> confirmSent() async {
    if (cooldown > 0 || index >= queue.length) return;
    if (sentToday >= 20) {
      if (mounted) setState(() {});
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    sentToday++;
    await prefs.setInt(key, sentToday);
    setState(() {
      cooldown = 45;
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          cooldown--;
          if (cooldown <= 0) {
            timer?.cancel();
            index++;
          }
        });
      });
    });
  }

  void skip() {
    if (cooldown > 0) return;
    setState(() {
      skipped++;
      index++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final quotaReached = sentToday >= 20;
    final remaining = queue.length > index ? queue.length - index : 0;
    final progress = queue.isEmpty ? 0.0 : sentToday / 20;
    final current = !loading && !quotaReached && index < queue.length
        ? queue[index]
        : null;
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        title: Text(
          'Mode Massal Aman',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Terkirim hari ini: $sentToday/20',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                Text(
                  'Sisa antrian: $remaining • Di-skip: $skipped',
                  style: GoogleFonts.poppins(color: cMuted),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  color: cAccent,
                  backgroundColor: cMuted.withValues(alpha: .25),
                ),
                const SizedBox(height: 20),
                if (quotaReached)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Kuota 20 pesan hari ini sudah habis. Lanjutkan besok.',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                else if (current == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Tidak ada siswa belum install yang memiliki nomor WhatsApp.',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                  )
                else ...[
                  Card(
                    child: ListTile(
                      title: Text(
                        current['nama'].toString(),
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${current['nisn']} • ${current['noHp']}',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (cooldown > 0)
                    Text(
                      'Jeda wajib: $cooldown detik',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: cPink,
                      ),
                    )
                  else ...[
                    ElevatedButton.icon(
                      onPressed: openWa,
                      icon: const Icon(Icons.open_in_new),
                      label: Text(
                        '1. Buka WhatsApp Siswa Ini',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cAccent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: confirmSent,
                      icon: const Icon(Icons.mark_email_read),
                      label: Text(
                        '2. Sudah Saya Kirim di WA',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                    TextButton(
                      onPressed: skip,
                      child: Text('Skip', style: GoogleFonts.poppins()),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}
