import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/monitoring.dart';
import '../../services/monitoring_service.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);

class AdminAttendanceRecap extends StatefulWidget {
  const AdminAttendanceRecap({super.key});

  @override
  State<AdminAttendanceRecap> createState() => _AdminAttendanceRecapState();
}

class _AdminAttendanceRecapState extends State<AdminAttendanceRecap> {
  final MonitoringService _service = MonitoringService();
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        foregroundColor: Colors.white,
        title: Text(
          'Rekap Kehadiran Siswa',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, String>>>(
        stream: _service.streamSiswa(),
        builder: (context, siswaSnapshot) {
          return StreamBuilder<List<AbsensiRecord>>(
            stream: _service.streamAllAbsensi(),
            builder: (context, absensiSnapshot) {
              if (siswaSnapshot.connectionState == ConnectionState.waiting ||
                  absensiSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: cAccent),
                );
              }
              if (siswaSnapshot.hasError) {
                return _error('Gagal memuat data siswa');
              }
              if (absensiSnapshot.hasError) {
                return _error('Gagal memuat data kehadiran');
              }

              final siswa = siswaSnapshot.data ?? [];
              final records = absensiSnapshot.data ?? [];
              final query = _search.trim().toLowerCase();
              final filtered = siswa.where((item) {
                final nama = (item['nama'] ?? '').toLowerCase();
                final nisn = (item['nisn'] ?? '').toLowerCase();
                final kelas = (item['kelas'] ?? '').toLowerCase();
                return query.isEmpty ||
                    nama.contains(query) ||
                    nisn.contains(query) ||
                    kelas.contains(query);
              }).toList();

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      onChanged: (value) => setState(() => _search = value),
                      decoration: InputDecoration(
                        hintText: 'Cari nama, NISN, atau kelas...',
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 12,
                          color: cMuted,
                        ),
                        prefixIcon: const Icon(Icons.search, color: cMuted),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  _OverallSummary(records: records),
                  Expanded(
                    child: filtered.isEmpty
                        ? _empty('Siswa tidak ditemukan')
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final nisn = item['nisn'] ?? '';
                              final studentRecords = records
                                  .where((record) => record.nisn == nisn)
                                  .toList();
                              studentRecords.sort(
                                (a, b) => b.tanggal.compareTo(a.tanggal),
                              );

                              return _StudentRecapCard(
                                nama: item['nama'] ?? '-',
                                nisn: nisn,
                                kelas: item['kelas'] ?? '-',
                                records: studentRecords,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => _StudentAttendanceDetail(
                                      nama: item['nama'] ?? '-',
                                      nisn: nisn,
                                      kelas: item['kelas'] ?? '-',
                                      records: studentRecords,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _error(String message) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off, size: 48, color: cMuted),
        const SizedBox(height: 10),
        Text(message, style: GoogleFonts.poppins(color: cInk)),
      ],
    ),
  );

  Widget _empty(String message) => Center(
    child: Text(message, style: GoogleFonts.poppins(color: cMuted)),
  );
}

class _OverallSummary extends StatelessWidget {
  final List<AbsensiRecord> records;

  const _OverallSummary({required this.records});

  @override
  Widget build(BuildContext context) {
    int count(String status) =>
        records.where((record) => record.status == status).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          for (final status in kStatusAbsensi)
            Expanded(
              child: Container(
                margin: EdgeInsets.only(
                  right: status == kStatusAbsensi.last ? 0 : 6,
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: cShadow.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '${count(status)}',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: statusColor(status),
                      ),
                    ),
                    Text(
                      status,
                      style: GoogleFonts.poppins(fontSize: 9, color: cMuted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentRecapCard extends StatelessWidget {
  final String nama;
  final String nisn;
  final String kelas;
  final List<AbsensiRecord> records;
  final VoidCallback onTap;

  const _StudentRecapCard({
    required this.nama,
    required this.nisn,
    required this.kelas,
    required this.records,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    int count(String status) =>
        records.where((record) => record.status == status).length;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: cShadow.withValues(alpha: 0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: cAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person, color: cAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: cInk,
                        ),
                      ),
                      Text(
                        'NISN $nisn • $kelas',
                        style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: cMuted),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final status in kStatusAbsensi)
                  Expanded(child: _countBadge(status, count(status))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _countBadge(String status, int value) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 3),
    padding: const EdgeInsets.symmetric(vertical: 7),
    decoration: BoxDecoration(
      color: statusColor(status).withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: statusColor(status),
          ),
        ),
        Text(status, style: GoogleFonts.poppins(fontSize: 8, color: cMuted)),
      ],
    ),
  );
}

class _StudentAttendanceDetail extends StatelessWidget {
  final String nama;
  final String nisn;
  final String kelas;
  final List<AbsensiRecord> records;

  const _StudentAttendanceDetail({
    required this.nama,
    required this.nisn,
    required this.kelas,
    required this.records,
  });

  @override
  Widget build(BuildContext context) {
    int count(String status) =>
        records.where((record) => record.status == status).length;

    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        foregroundColor: Colors.white,
        title: Text(
          'Riwayat Kehadiran',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38316E), cDark],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'NISN $nisn • $kelas',
                  style: GoogleFonts.poppins(color: cMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final status in kStatusAbsensi)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${count(status)}',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: statusColor(status),
                          ),
                        ),
                        Text(
                          status,
                          style: GoogleFonts.poppins(
                            fontSize: 8,
                            color: cMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (records.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  'Belum ada catatan kehadiran',
                  style: GoogleFonts.poppins(color: cMuted),
                ),
              ),
            )
          else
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
                      width: 8,
                      height: 42,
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
                              color: cInk,
                              fontSize: 12,
                            ),
                          ),
                          if (record.catatan.isNotEmpty)
                            Text(
                              record.catatan,
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                color: cMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      record.status,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor(record.status),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
