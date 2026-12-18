import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final Stream<List<Map<String, String>>> _siswaStream;
  late final Stream<List<AbsensiRecord>> _attendanceStream;
  String _search = '';
  String _period = 'Harian';

  static const _periods = ['Harian', 'Mingguan', 'Bulanan', 'Semua'];

  @override
  void initState() {
    super.initState();
    _siswaStream = _service.streamSiswa();
    _attendanceStream = _service.streamAllAbsensi();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isInPeriod(AbsensiRecord record) {
    final now = DateTime.now();
    final date = record.tanggal;
    switch (_period) {
      case 'Harian':
        return _sameDay(date, now);
      case 'Mingguan':
        final start = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: now.weekday - 1));
        final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        return !date.isBefore(start) && !date.isAfter(end);
      case 'Bulanan':
        return date.year == now.year && date.month == now.month;
      default:
        return true;
    }
  }

  String _periodFileLabel() {
    final now = DateTime.now();
    switch (_period) {
      case 'Harian':
        return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      case 'Mingguan':
        final start = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: now.weekday - 1));
        return '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}_sd_hari_ini';
      case 'Bulanan':
        return '${now.year}-${now.month.toString().padLeft(2, '0')}';
      default:
        return 'semua';
    }
  }

  Future<void> _downloadRecap(
    List<Map<String, String>> siswa,
    List<AbsensiRecord> records,
  ) async {
    try {
      final periodRecords = records.where(_isInPeriod).toList();
      periodRecords.sort((a, b) => b.tanggal.compareTo(a.tanggal));

      final exportStudents = <Map<String, String>>[];
      final seenNisn = <String>{};
      for (final item in siswa) {
        final nisn = normalizeNisn(item['nisn']);
        if (nisn.isEmpty || seenNisn.contains(nisn)) continue;
        seenNisn.add(nisn);
        exportStudents.add({
          'nisn': nisn,
          'nama': item['nama']?.trim().isNotEmpty == true
              ? item['nama']!.trim()
              : '-',
          'kelas': item['kelas']?.trim().isNotEmpty == true
              ? item['kelas']!.trim()
              : '-',
        });
      }

      final excel = Excel.createExcel();
      final sheet = excel['Rekap Kehadiran'];
      excel.delete('Sheet1');

      if (_period == 'Harian') {
        sheet.appendRow([
          TextCellValue('No'),
          TextCellValue('Nama Siswa yang Hadir'),
        ]);

        var number = 1;
        final presentNisn = periodRecords
            .where((record) => normalizeAbsensiStatus(record.status) == 'Hadir')
            .map((record) => normalizeNisn(record.nisn))
            .toSet();

        for (final item in exportStudents) {
          final nisn = normalizeNisn(item['nisn']);
          if (!presentNisn.contains(nisn)) continue;

          sheet.appendRow([
            IntCellValue(number++),
            TextCellValue(item['nama'] ?? '-'),
          ]);
        }
      } else {
        sheet.appendRow([
          TextCellValue('No'),
          TextCellValue('Nama Siswa'),
          TextCellValue('Jumlah Hadir'),
        ]);

        var number = 1;
        for (final item in exportStudents) {
          final nisn = normalizeNisn(item['nisn']);
          final studentRecords = periodRecords
              .where((record) => normalizeNisn(record.nisn) == nisn)
              .toList();
          int count(String status) => studentRecords
              .where(
                (record) => normalizeAbsensiStatus(record.status) == status,
              )
              .length;

          sheet.appendRow([
            IntCellValue(number++),
            TextCellValue(item['nama'] ?? '-'),
            IntCellValue(count('Hadir')),
          ]);
        }
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Gagal membuat file Excel');

      final fileName = 'rekap_kehadiran_${_periodFileLabel()}.xlsx';
      String? path;
      if (kIsWeb) {
        path = await FilePicker.platform.saveFile(
          dialogTitle: 'Simpan Rekap Kehadiran',
          fileName: fileName,
          bytes: Uint8List.fromList(bytes),
          type: FileType.custom,
          allowedExtensions: ['xlsx'],
        );
      } else {
        path = await const MethodChannel('app/export').invokeMethod<String>(
          'saveExcel',
          {'fileName': fileName, 'bytes': Uint8List.fromList(bytes)},
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            path == null
                ? 'Unduhan dibatalkan'
                : 'Rekap $_period berhasil disimpan',
          ),
          backgroundColor: cAccent,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunduh rekap: $e'),
          backgroundColor: const Color(0xFFE5484D),
        ),
      );
    }
  }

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
        stream: _siswaStream,
        builder: (context, siswaSnapshot) {
          return StreamBuilder<List<AbsensiRecord>>(
            stream: _attendanceStream,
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
              final periodRecords = records.where(_isInPeriod).toList();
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
                      key: const ValueKey('attendance_recap_search'),
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textInputAction: TextInputAction.search,
                      enableSuggestions: true,
                      autocorrect: true,
                      onChanged: (value) {
                        setState(() => _search = value);
                      },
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _period,
                                isExpanded: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: cMuted,
                                ),
                                items: _periods
                                    .map(
                                      (period) => DropdownMenuItem(
                                        value: period,
                                        child: Text(
                                          'Rekap $period',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: cInk,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _period = value);
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _downloadRecap(filtered, records),
                          icon: const Icon(Icons.download, size: 18),
                          label: Text(
                            'Unduh',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: cAccent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(96, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _OverallSummary(records: periodRecords),
                  Expanded(
                    child: filtered.isEmpty
                        ? _empty('Siswa tidak ditemukan')
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final nisn = item['nisn'] ?? '';
                              final studentRecords = periodRecords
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
