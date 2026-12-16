import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/monitoring.dart';
import '../../services/monitoring_service.dart';

class MonitoringScreen extends StatelessWidget {
  final String studentNisn;

  const MonitoringScreen({super.key, required this.studentNisn});

  @override
  Widget build(BuildContext context) {
    final service = MonitoringService();
    return Scaffold(
      backgroundColor: const Color(0xFFEDEFF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B2559),
        foregroundColor: Colors.white,
        title: Text(
          'Rekap Absensi',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<AbsensiRecord>>(
        stream: service.streamAbsensi(studentNisn),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat absensi', style: GoogleFonts.poppins()),
            );
          }
          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return Center(
              child: Text(
                'Belum ada riwayat absensi',
                style: GoogleFonts.poppins(color: const Color(0xFFA7AAC9)),
              ),
            );
          }
          final hadir = records.where((r) => r.status == 'Hadir').length;
          final sakit = records.where((r) => r.status == 'Sakit').length;
          final izin = records.where((r) => r.status == 'Izin').length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(child: _summary('Hadir', '$hadir', kHadir)),
                  const SizedBox(width: 8),
                  Expanded(child: _summary('Sakit', '$sakit', kSakit)),
                  const SizedBox(width: 8),
                  Expanded(child: _summary('Izin', '$izin', kIzin)),
                ],
              ),
              const SizedBox(height: 12),
              for (final record in records)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 44,
                        decoration: BoxDecoration(
                          color: statusColor(record.status),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fmtTanggal(record.tanggal),
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF3B3663),
                              ),
                            ),
                            if (record.catatan.isNotEmpty)
                              Text(
                                record.catatan,
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: const Color(0xFFA7AAC9),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        record.status,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor(record.status),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 9,
            color: const Color(0xFFA7AAC9),
          ),
        ),
      ],
    ),
  );
}
