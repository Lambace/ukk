import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'admin_skema.dart' show AdminSkema;
import 'admin_cbt.dart' show AdminCbt;
import 'admin_guide.dart' show AdminGuide;
import 'admin_monitoring.dart' show AdminMonitoring;
import 'admin_self_assess.dart' show AdminSelfAssess;
import 'admin_wawancara.dart' show AdminWawancara;
import 'admin_kegiatan.dart' show AdminKegiatan;
import 'admin_skema.dart' show AdminPenilaianSkema;
import 'admin_users.dart';
import 'admin_attendance_settings.dart';
import 'admin_attendance_recap.dart';
import 'admin_install_screen.dart';
import '../login_screen.dart';
import '../../services/app_update_service.dart';

const cDark = Color(0xFF2B2559);
const cDark2 = Color(0xFF38316E);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cPink = Color(0xFFEC407A);

class AdminDashboard extends StatefulWidget {
  final String role;
  final String name;
  const AdminDashboard({super.key, this.role = 'admin', this.name = 'Admin'});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        AppUpdateService().checkAndPrompt(
          context,
          showLoading: false,
          showNoUpdateDialog: false,
          showErrorDialog: false,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final scale = (MediaQuery.of(context).size.width / 380)
        .clamp(0.8, 1.3)
        .toDouble();

    final allModules = <Map<String, dynamic>>[
      if (widget.role == 'admin')
        {
          'title': 'Kelola Pengguna',
          'desc': 'Tambah siswa/guru/admin dan import Excel',
          'icon': Icons.manage_accounts,
          'color': const Color(0xFF43A047),
          'page': const AdminUsers(),
        },
      if (widget.role == 'admin')
        {
          'title': 'Cek Install Aplikasi',
          'desc': 'Pantau instalasi, alasan, dan pengingat WA',
          'icon': Icons.system_update_alt,
          'color': cPink,
          'page': const AdminInstallScreen(),
        },
      if (widget.role == 'admin')
        {
          'title': 'Lokasi & Jadwal Absensi',
          'desc': 'Atur titik lokasi, radius, dan jam absensi',
          'icon': Icons.location_on,
          'color': const Color(0xFFE5484D),
          'page': const AdminAttendanceSettings(),
        },
      if (widget.role == 'admin')
        {
          'title': 'Rekap Kehadiran Siswa',
          'desc': 'Lihat ringkasan dan riwayat absensi per NISN',
          'icon': Icons.assignment_turned_in,
          'color': const Color(0xFF7E57C2),
          'page': const AdminAttendanceRecap(),
        },
      {
        'title': 'Kelola Skema',
        'desc': 'Tambah/edit skema kompetensi',
        'icon': Icons.verified_user,
        'color': cAccent,
        'page': const AdminSkema(),
      },
      {
        'title': 'Penilaian Ceklis Siswa',
        'desc': 'Centang capaian K/BK per NISN',
        'icon': Icons.fact_check,
        'color': const Color(0xFF43A047),
        'page': const AdminPenilaianSkema(),
      },
      {
        'title': 'Kelola Ujian CBT',
        'desc': 'Atur soal, jadwal, dan KKM ujian',
        'icon': Icons.computer,
        'color': const Color(0xFF2196F3),
        'page': const AdminCbt(),
      },
      {
        'title': 'Kelola Panduan',
        'desc': 'Tulis materi panduan per kategori',
        'icon': Icons.menu_book,
        'color': const Color(0xFF4CAF50),
        'page': const AdminGuide(),
      },
      {
        'title': 'Kelola Absensi & Monitoring',
        'desc': 'Catat kehadiran, pantau capaian siswa',
        'icon': Icons.show_chart,
        'color': const Color(0xFF26A69A),
        'page': const AdminMonitoring(),
      },
      {
        'title': 'Kelola Self Assess',
        'desc': 'Modul latihan mandiri + pembahasan',
        'icon': Icons.fact_check,
        'color': const Color(0xFFFF7043),
        'page': const AdminSelfAssess(),
      },
      {
        'title': 'Kelola Wawancara',
        'desc': 'Jadwal sesi, check-in, dan penilaian',
        'icon': Icons.mic,
        'color': const Color(0xFFEC407A),
        'page': const AdminWawancara(),
      },
      {
        'title': 'Kelola Kegiatan',
        'desc': 'Agenda kalender sekolah & jurusan',
        'icon': Icons.calendar_today,
        'color': const Color(0xFF9C27B0),
        'page': const AdminKegiatan(),
      },
    ];
    final modules = widget.role == 'guru'
        ? allModules
              .where((m) => m['title'] == 'Penilaian Ceklis Siswa')
              .toList()
        : allModules;

    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 8,
        title: Text(
          'Admin Panel',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: screenWidth < 360 ? 14 : null,
          ),
        ),
        centerTitle: true,
        actions: [
          if (screenWidth >= 360)
            IconButton(
              tooltip: 'Periksa pembaruan',
              icon: const Icon(Icons.system_update_alt, color: Colors.white),
              onPressed: () {
                AppUpdateService().checkAndPrompt(context);
              },
            ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16 * scale),
        children: [
          Container(
            padding: EdgeInsets.all(20 * scale),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [cDark2, cDark]),
              borderRadius: BorderRadius.circular(20 * scale),
            ),
            child: Row(
              children: [
                Container(
                  width: 50 * scale,
                  height: 50 * scale,
                  decoration: BoxDecoration(
                    color: cAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                  child: Icon(
                    Icons.admin_panel_settings,
                    color: cAccent,
                    size: 28 * scale,
                  ),
                ),
                SizedBox(width: 14 * scale),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.role == 'guru'
                            ? 'Selamat Datang, ${widget.name}'
                            : 'Selamat Datang, ${widget.name}',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16 * scale,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Text(
                        'Semua modul manajemen aktif',
                        style: GoogleFonts.poppins(
                          color: cMuted,
                          fontSize: 11 * scale,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20 * scale),
          Text(
            'Modul Manajemen',
            style: GoogleFonts.poppins(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
          SizedBox(height: 12 * scale),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12 * scale,
              crossAxisSpacing: 12 * scale,
              mainAxisExtent: 150 * scale,
            ),
            itemCount: modules.length,
            itemBuilder: (context, index) =>
                _moduleCard(context, modules[index], scale),
          ),
        ],
      ),
    );
  }

  Widget _moduleCard(
    BuildContext context,
    Map<String, dynamic> m,
    double scale,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => m['page'] as Widget),
      ),
      child: Container(
        padding: EdgeInsets.all(16 * scale),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16 * scale),
          boxShadow: [
            BoxShadow(
              color: cShadow.withValues(alpha: 0.5),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46 * scale,
                  height: 46 * scale,
                  decoration: BoxDecoration(
                    color: (m['color'] as Color).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                  child: Icon(
                    m['icon'] as IconData,
                    color: m['color'] as Color,
                    size: 24 * scale,
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right, color: cMuted, size: 20 * scale),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m['title'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                SizedBox(height: 4 * scale),
                Text(
                  m['desc'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10 * scale,
                    color: cMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
