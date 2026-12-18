import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/monitoring.dart';
import '../../models/skema.dart';
import '../../services/monitoring_service.dart';
import '../../services/skema_service.dart';

class MonitoringScreen extends StatelessWidget {
  final String studentNisn;

  const MonitoringScreen({super.key, required this.studentNisn});

  @override
  Widget build(BuildContext context) {
    final service = MonitoringService();
    final skemaService = SkemaService();
    return Scaffold(
      backgroundColor: const Color(0xFFEDEFF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B2559),
        foregroundColor: Colors.white,
        title: Text(
          'Monitoring Siswa',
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
          final hadir = records.where((r) => r.status == 'Hadir').length;
          return StreamBuilder<List<Skema>>(
            stream: skemaService.streamSkema(),
            builder: (context, skemaSnapshot) {
              final skemaList = skemaSnapshot.data ?? [];
              return StreamBuilder<List<Map<String, dynamic>>>(
                stream: skemaService.streamPenilaianSiswa(studentNisn),
                builder: (context, penilaianSnapshot) {
                  final penilaianList =
                      penilaianSnapshot.data ?? <Map<String, dynamic>>[];

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _attendanceSummary(hadir),
                      const SizedBox(height: 14),
                      Text(
                        'Skema yang Sudah Terceklist',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF3B3663),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (penilaianSnapshot.connectionState ==
                              ConnectionState.waiting ||
                          skemaSnapshot.connectionState ==
                              ConnectionState.waiting)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (penilaianSnapshot.hasError)
                        _emptyMessage('Gagal memuat ceklis skema')
                      else if (penilaianList.isEmpty)
                        _emptyMessage('Belum ada skema yang diceklis guru')
                      else
                        for (final penilaian in penilaianList)
                          _skemaChecklist(penilaian, skemaList),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _attendanceSummary(int hadir) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1A2B2559),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: kHadir.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.event_available, color: kHadir),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$hadir',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.bold,
                  color: kHadir,
                ),
              ),
              Text(
                'Total Kehadiran',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFFA7AAC9),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _emptyMessage(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: GoogleFonts.poppins(color: const Color(0xFFA7AAC9), fontSize: 11),
    ),
  );

  Widget _skemaChecklist(
    Map<String, dynamic> penilaian,
    List<Skema> skemaList,
  ) {
    final skemaId = penilaian['skemaId']?.toString() ?? '';
    Skema? skema;
    for (final item in skemaList) {
      if (item.id == skemaId || item.kode == skemaId) {
        skema = item;
        break;
      }
    }

    final rawStatus = penilaian['unitStatus'];
    final status = <String, String>{};
    if (rawStatus is Map) {
      for (final entry in rawStatus.entries) {
        status[entry.key.toString()] = entry.value.toString();
      }
    }
    final jumlahK = status.values.where((value) => value == 'K').length;
    final jumlahBK = status.values.where((value) => value == 'BK').length;
    final namaSkema = skema?.nama.isNotEmpty == true
        ? skema!.nama
        : penilaian['nama']?.toString();
    final catatan = penilaian['catatan']?.toString().trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD3D7EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (skema != null)
            Text(
              skema.kode,
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: const Color(0xFF6B6BF7),
                fontWeight: FontWeight.bold,
              ),
            ),
          Text(
            namaSkema?.isNotEmpty == true ? namaSkema! : 'Skema $skemaId',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF3B3663),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _statusChip('K', '$jumlahK', kHadir),
              _statusChip('BK', '$jumlahBK', kAlfa),
            ],
          ),
          if (skema != null)
            for (var unitIndex = 0; unitIndex < skema.units.length; unitIndex++)
              _unitChecklist(skema.units[unitIndex], unitIndex, status)
          else
            for (final entry in status.entries)
              _legacyChecklistEntry(entry.key, entry.value),
          if (catatan.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Catatan guru:',
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF3B3663),
              ),
            ),
            Text(
              catatan,
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: const Color(0xFFA7AAC9),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusChip(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      '$label: $value',
      style: GoogleFonts.poppins(
        fontSize: 9,
        fontWeight: FontWeight.bold,
        color: color,
      ),
    ),
  );

  Widget _unitChecklist(
    SkemaUnit unit,
    int unitIndex,
    Map<String, String> status,
  ) {
    final rows = unit.tabelBaris;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            unit.kode.isNotEmpty ? '${unit.kode} • ${unit.nama}' : unit.nama,
            style: GoogleFonts.poppins(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF3B3663),
            ),
          ),
          if (rows.isEmpty)
            Text(
              'Belum ada detail butir ceklis',
              style: GoogleFonts.poppins(
                fontSize: 8.5,
                color: const Color(0xFFA7AAC9),
              ),
            )
          else
            for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
              _rowChecklist(
                rows[rowIndex],
                status['$unitIndex-$rowIndex'] ?? '',
              ),
        ],
      ),
    );
  }

  Widget _rowChecklist(List<String> row, String status) {
    final label = row.isNotEmpty ? row.first : 'Butir penilaian';
    final isK = status == 'K';
    final isBK = status == 'BK';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isK
                ? Icons.check_box
                : isBK
                ? Icons.indeterminate_check_box
                : Icons.check_box_outline_blank,
            size: 17,
            color: isK
                ? kHadir
                : isBK
                ? kAlfa
                : const Color(0xFFA7AAC9),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label${status.isEmpty ? '' : ' • $status'}',
              style: GoogleFonts.poppins(
                fontSize: 8.5,
                color: const Color(0xFF3B3663),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legacyChecklistEntry(String key, String status) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      children: [
        Icon(
          status == 'K'
              ? Icons.check_box
              : status == 'BK'
              ? Icons.indeterminate_check_box
              : Icons.check_box_outline_blank,
          size: 17,
          color: status == 'K'
              ? kHadir
              : status == 'BK'
              ? kAlfa
              : const Color(0xFFA7AAC9),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '$key • $status',
            style: GoogleFonts.poppins(
              fontSize: 8.5,
              color: const Color(0xFF3B3663),
            ),
          ),
        ),
      ],
    ),
  );
}
