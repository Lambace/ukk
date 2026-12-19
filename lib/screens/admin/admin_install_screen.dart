import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/install_tracking_service.dart';
import 'admin_massal_aman_screen.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cMuted = Color(0xFFA7AAC9);
const cGreen = Color(0xFF4CAF50);
const cRed = Color(0xFFE5484D);
const cPink = Color(0xFFEC407A);

class AdminInstallScreen extends StatefulWidget {
  const AdminInstallScreen({super.key});

  @override
  State<AdminInstallScreen> createState() => _AdminInstallScreenState();
}

class _AdminInstallScreenState extends State<AdminInstallScreen> {
  final db = FirebaseFirestore.instance;
  final tracking = InstallTrackingService();
  final search = TextEditingController();
  String filter = 'Semua';
  final reasons = const [
    'HP Rusak / Di Servis',
    'Memori HP Penuh',
    'Tidak Ada Kuota / WiFi',
    'Belum Tahu Cara Install',
    'HP Dipakai Orang Tua',
    'Sudah Install Tapi Belum Login',
    'Lainnya',
  ];

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> inputPhone(Map<String, dynamic> data) async {
    final controller = TextEditingController(
      text: data['noHp']?.toString() ?? '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Nomor WhatsApp', style: GoogleFonts.poppins()),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result != null)
      await tracking.simpanNoHp(data['nisn'].toString(), result);
  }

  Future<void> sendWa(Map<String, dynamic> data) async {
    var phone = data['noHp']?.toString() ?? '';
    if (phone.isEmpty) {
      await inputPhone(data);
      final doc = await db
          .collection('users')
          .doc(data['nisn'].toString())
          .get();
      phone = doc.data()?['noHp']?.toString() ?? '';
    }
    if (phone.isEmpty) return;
    final name =
        data['nama']?.toString() ?? data['name']?.toString() ?? 'Siswa';
    final text = Uri.encodeComponent(
      'Halo $name, mohon instal aplikasi UKK dan login menggunakan akun NISN. Terima kasih.',
    );
    await launchUrl(
      Uri.parse('https://wa.me/$phone?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> inputReason(Map<String, dynamic> data) async {
    String reason = data['alasanInstall']?.toString() ?? reasons.first;
    if (!reasons.contains(reason)) reason = 'Lainnya';
    final note = TextEditingController(
      text: data['catatanAlasan']?.toString() ?? '',
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialog) => AlertDialog(
          title: Text(
            'Alasan Belum Install',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...reasons.map(
                  (r) => RadioListTile<String>(
                    value: r,
                    groupValue: reason,
                    title: Text(r, style: GoogleFonts.poppins(fontSize: 13)),
                    onChanged: (v) => setDialog(() => reason = v ?? r),
                  ),
                ),
                TextField(
                  controller: note,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                ),
              ],
            ),
          ),
          actions: [
            if (data['alasanInstall']?.toString().isNotEmpty == true)
              TextButton(
                onPressed: () async {
                  await tracking.hapusAlasan(data['nisn'].toString());
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('Hapus'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                await tracking.simpanAlasan(
                  data['nisn'].toString(),
                  reason,
                  note.text.trim(),
                  'Admin',
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> export(List<Map<String, dynamic>> items) async {
    final excel = Excel.createExcel();
    final sheet = excel['Install'];
    sheet.appendRow([
      TextCellValue('Nama'),
      TextCellValue('NISN'),
      TextCellValue('Kelas'),
      TextCellValue('Status'),
      TextCellValue('No HP'),
      TextCellValue('Alasan'),
    ]);
    for (final d in items) {
      sheet.appendRow([
        TextCellValue(d['nama']?.toString() ?? d['name']?.toString() ?? ''),
        TextCellValue(d['nisn']?.toString() ?? ''),
        TextCellValue(d['kelas']?.toString() ?? ''),
        TextCellValue(d['sudahInstall'] == true ? 'Sudah' : 'Belum'),
        TextCellValue(d['noHp']?.toString() ?? ''),
        TextCellValue(d['alasanInstall']?.toString() ?? ''),
      ]);
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}status_install.xlsx',
    );
    await file.writeAsBytes(excel.encode()!);
    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Export status instal aplikasi');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        title: Text(
          'Cek Install Aplikasi',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mode Massal Aman',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminMassalAmanScreen()),
            ),
            icon: const Icon(Icons.send),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final users = snapshot.data!.docs
              .where((d) {
                final r = d.data()['role']?.toString().toLowerCase();
                return r == 'siswa';
              })
              .map((d) {
                final data = d.data();
                data['nisn'] = (data['nisn'] ?? d.id).toString();
                data['nama'] = (data['nama'] ?? data['name'] ?? '').toString();
                data['kelas'] = (data['kelas'] ?? '').toString();
                data['noHp'] = (data['noHp'] ?? data['phone'] ?? '').toString();
                return data;
              })
              .toList();
          users.sort(
            (a, b) => (a['nama'] as String).toLowerCase().compareTo(
              (b['nama'] as String).toLowerCase(),
            ),
          );
          final q = search.text.toLowerCase();
          var filtered = users.where((d) {
            final name = d['nama'].toString().toLowerCase();
            final nisn = d['nisn'].toString().toLowerCase();
            if (q.isNotEmpty && !name.contains(q) && !nisn.contains(q))
              return false;
            if (filter == 'Sudah Install') return d['sudahInstall'] == true;
            if (filter == 'Belum Install') return d['sudahInstall'] != true;
            if (filter == 'Sudah Ada Alasan')
              return d['alasanInstall']?.toString().isNotEmpty == true;
            if (filter == 'Belum Ada Alasan')
              return d['alasanInstall']?.toString().isEmpty != false;
            return true;
          }).toList();
          final total = users.length;
          final done = users.where((d) => d['sudahInstall'] == true).length;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.download_done, color: cAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Install: $done / $total',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${total == 0 ? 0 : (done * 100 / total).round()}%',
                        style: GoogleFonts.poppins(color: cMuted),
                      ),
                    ],
                  ),
                ),
              ),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari nama/NISN',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children:
                    [
                          'Semua',
                          'Sudah Install',
                          'Belum Install',
                          'Sudah Ada Alasan',
                          'Belum Ada Alasan',
                        ]
                        .map(
                          (f) => ChoiceChip(
                            label: Text(
                              f,
                              style: GoogleFonts.poppins(fontSize: 11),
                            ),
                            selected: filter == f,
                            onSelected: (_) => setState(() => filter = f),
                          ),
                        )
                        .toList(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => export(users),
                    icon: const Icon(Icons.table_view),
                    label: Text('Export Excel', style: GoogleFonts.poppins()),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final names = users
                          .where((d) => d['sudahInstall'] != true)
                          .map((d) => d['nama'])
                          .join('\n');
                      await Clipboard.setData(ClipboardData(text: names));
                    },
                    icon: const Icon(Icons.copy),
                    label: Text('Salin Nama', style: GoogleFonts.poppins()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...filtered.map((d) {
                final installed = d['sudahInstall'] == true;
                final reason = d['alasanInstall']?.toString() ?? '';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                d['nama'].toString(),
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  color: cInk,
                                ),
                              ),
                            ),
                            Icon(
                              installed ? Icons.check_circle : Icons.cancel,
                              color: installed ? cGreen : cRed,
                            ),
                          ],
                        ),
                        Text(
                          '${d['nisn']} • ${d['kelas']} • ${d['noHp']}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: cMuted,
                          ),
                        ),
                        if (reason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Alasan: $reason\n${d['catatanAlasan'] ?? ''}',
                              style: GoogleFonts.poppins(fontSize: 12),
                            ),
                          ),
                        if (!installed)
                          Wrap(
                            spacing: 6,
                            children: [
                              TextButton.icon(
                                onPressed: () => sendWa(d),
                                icon: const Icon(Icons.phone),
                                label: const Text('Kirimi Pengingat WA'),
                              ),
                              TextButton.icon(
                                onPressed: () => inputReason(d),
                                icon: const Icon(Icons.edit_note),
                                label: const Text('Input/Edit Alasan'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
