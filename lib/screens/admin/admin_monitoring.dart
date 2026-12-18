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
const cRed = Color(0xFFE5484D);

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];
String _fmt(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

class AdminMonitoring extends StatefulWidget {
  const AdminMonitoring({super.key});
  @override
  State<AdminMonitoring> createState() => _AdminMonitoringState();
}

class _AdminMonitoringState extends State<AdminMonitoring> {
  final MonitoringService _service = MonitoringService();
  late final Stream<List<AbsensiRecord>> _attendanceStream;
  String _search = '';
  String _filter = 'Semua';
  bool _desc = true;

  @override
  void initState() {
    super.initState();
    _attendanceStream = _service.streamAllAbsensi();
  }

  bool _selectMode = false;
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (_selectMode) {
              setState(() {
                _selectMode = false;
                _selected.clear();
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _selectMode ? '${_selected.length} dipilih' : 'Kelola Absensi',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _desc ? Icons.arrow_downward : Icons.arrow_upward,
              color: Colors.white,
              size: 20,
            ),
            tooltip: 'Urutkan tanggal',
            onPressed: () => setState(() => _desc = !_desc),
          ),
          IconButton(
            icon: Icon(
              _selectMode ? Icons.close : Icons.checklist_rounded,
              color: Colors.white,
              size: 20,
            ),
            tooltip: 'Mode pilih',
            onPressed: () => setState(() {
              _selectMode = !_selectMode;
              _selected.clear();
            }),
          ),
          if (!_selectMode)
            IconButton(
              icon: const Icon(Icons.add, color: Colors.white),
              onPressed: () => _form(),
            ),
        ],
      ),
      body: StreamBuilder<List<AbsensiRecord>>(
        stream: _attendanceStream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: cAccent),
            );
          }
          if (snap.hasError)
            return Center(
              child: Text(
                'Error: ${snap.error}',
                style: GoogleFonts.poppins(color: cInk),
              ),
            );
          var list = snap.data ?? [];
          final q = _search.trim().toLowerCase();
          list = list.where((a) {
            final okF = _filter == 'Semua' || a.status == _filter;
            final okQ =
                q.isEmpty ||
                a.nama.toLowerCase().contains(q) ||
                a.nisn.contains(q);
            return okF && okQ;
          }).toList();
          list.sort(
            (a, b) => _desc
                ? b.tanggal.compareTo(a.tanggal)
                : a.tanggal.compareTo(b.tanggal),
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: cShadow.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    style: GoogleFonts.poppins(fontSize: 12, color: cInk),
                    decoration: InputDecoration(
                      icon: const Icon(
                        Icons.search_rounded,
                        color: cMuted,
                        size: 20,
                      ),
                      hintText: 'Cari nama atau NISN…',
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        color: cMuted,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip('Semua'),
                      ...kStatusAbsensi.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _chip(s),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.event_busy,
                              size: 56,
                              color: cMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada catatan absensi',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: cInk,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: () => _form(),
                              icon: const Icon(Icons.add),
                              label: Text(
                                'Catat Absensi',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cAccent,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final a = list[i];
                          final checked = _selected.contains(a.id);
                          return GestureDetector(
                            onTap: _selectMode
                                ? () => setState(
                                    () => checked
                                        ? _selected.remove(a.id)
                                        : _selected.add(a.id),
                                  )
                                : () => _form(record: a),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: checked
                                    ? Border.all(color: cAccent, width: 1.6)
                                    : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: cShadow.withValues(alpha: 0.45),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  if (_selectMode)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: Icon(
                                        checked
                                            ? Icons.check_box
                                            : Icons.check_box_outline_blank,
                                        color: checked ? cAccent : cMuted,
                                        size: 20,
                                      ),
                                    ),
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: statusColor(a.status)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(
                                      Icons.fingerprint,
                                      color: statusColor(a.status),
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          a.nama,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: cInk,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${a.nisn} • ${_fmt(a.tanggal)}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            color: cMuted,
                                          ),
                                        ),
                                        if (a.catatan.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            a.catatan,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9.5,
                                              color: cMuted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor(a.status)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      a.status,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor(a.status),
                                      ),
                                    ),
                                  ),
                                  if (!_selectMode) ...[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: cAccent,
                                        size: 19,
                                      ),
                                      onPressed: () => _form(record: a),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: cRed,
                                        size: 19,
                                      ),
                                      onPressed: () => _hapus(a),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_selectMode && _selected.isNotEmpty)
                Container(
                  color: Colors.white,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    12 + MediaQuery.of(context).padding.bottom,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _hapusMassal,
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: Text(
                        'Hapus ${_selected.length} catatan',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label) => GestureDetector(
    onTap: () => setState(() => _filter = label),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _filter == label ? cAccent : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: cShadow.withValues(alpha: 0.5),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _filter == label ? Colors.white : cInk,
        ),
      ),
    ),
  );

  Future<void> _hapus(AbsensiRecord a) async {
    await _service.hapusAbsensi(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Absensi ${a.nama} dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () => _service.pulihkanAbsensi(a),
        ),
      ),
    );
  }

  Future<void> _hapusMassal() async {
    final all = await _service.streamAllAbsensi().first;
    final victims = all.where((a) => _selected.contains(a.id)).toList();
    for (final v in victims) {
      await _service.hapusAbsensi(v.id);
    }
    if (!mounted) return;
    setState(() {
      _selected.clear();
      _selectMode = false;
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${victims.length} catatan dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () async {
            for (final v in victims) {
              await _service.pulihkanAbsensi(v);
            }
          },
        ),
      ),
    );
  }

  void _form({AbsensiRecord? record}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AbsensiForm(record: record)),
    );
  }
}

class _AbsensiForm extends StatefulWidget {
  final AbsensiRecord? record;
  const _AbsensiForm({this.record});
  @override
  State<_AbsensiForm> createState() => _AbsensiFormState();
}

class _AbsensiFormState extends State<_AbsensiForm> {
  final MonitoringService _service = MonitoringService();
  late DateTime _tanggal = widget.record?.tanggal ?? DateTime.now();
  late String _status = widget.record?.status ?? 'Hadir';
  late final TextEditingController _catatan = TextEditingController(
    text: widget.record?.catatan ?? '',
  );
  final TextEditingController _searchSiswa = TextEditingController();
  final FocusNode _searchSiswaFocus = FocusNode();
  String? _nisn;
  String _nama = '';
  List<Map<String, String>> _siswa = [];
  String _search = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nisn = widget.record?.nisn;
    _nama = widget.record?.nama ?? '';
    _service.streamSiswa().first.then((list) {
      if (!mounted) return;
      setState(() {
        _siswa = list;
        if (_nisn == null && list.isNotEmpty) {
          _nisn = list.first['nisn'];
          _nama = list.first['nama'] ?? '';
        }
      });
    });
  }

  @override
  void dispose() {
    _catatan.dispose();
    _searchSiswa.dispose();
    _searchSiswaFocus.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (d != null && mounted) setState(() => _tanggal = d);
  }

  Future<void> _simpan() async {
    if (_nisn == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pilih siswa terlebih dahulu',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cRed,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final nama =
        _siswa.firstWhere(
          (s) => s['nisn'] == _nisn,
          orElse: () => {'nama': _nama},
        )['nama'] ??
        _nama;
    try {
      if (widget.record != null &&
          widget.record!.id != '${_nisn}_${fmtTanggal(_tanggal)}') {
        await _service.hapusAbsensi(widget.record!.id);
      }
      await _service.simpanAbsensi(
        nisn: _nisn!,
        nama: nama,
        status: _status,
        tanggal: _tanggal,
        catatan: _catatan.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Absensi tersimpan', style: GoogleFonts.poppins()),
          backgroundColor: cDark,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal: $e', style: GoogleFonts.poppins()),
            backgroundColor: cRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.record != null;
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEdit ? 'Edit Absensi' : 'Catat Absensi',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: cShadow.withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  key: const ValueKey('absensi_siswa_search'),
                  controller: _searchSiswa,
                  focusNode: _searchSiswaFocus,
                  textInputAction: TextInputAction.search,
                  enableSuggestions: true,
                  autocorrect: true,
                  onChanged: (value) {
                    setState(() => _search = value);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Cari nama atau NISN siswa',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _siswa.any((s) => s['nisn'] == _nisn)
                      ? _nisn
                      : null,
                  decoration: const InputDecoration(labelText: 'Siswa'),
                  hint: Text(
                    'Pilih siswa',
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                  items: _siswa
                      .where((s) {
                        final query = _search.trim().toLowerCase();
                        if (query.isEmpty) return true;
                        final nama = (s['nama'] ?? '').toLowerCase();
                        final nisn = (s['nisn'] ?? '').toLowerCase();
                        return nama.contains(query) || nisn.contains(query);
                      })
                      .map(
                        (s) => DropdownMenuItem(
                          value: s['nisn'],
                          child: Text(
                            '${s['nama']} • ${s['nisn']}',
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() {
                    _nisn = v;
                    _nama =
                        _siswa.firstWhere((s) => s['nisn'] == v)['nama'] ?? '';
                  }),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Tanggal'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(_tanggal),
                          style: GoogleFonts.poppins(fontSize: 13, color: cInk),
                        ),
                        const Icon(Icons.event, color: cAccent, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: kStatusAbsensi
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _status = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _catatan,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _simpan,
              style: ElevatedButton.styleFrom(
                backgroundColor: cAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      isEdit ? 'Simpan Perubahan' : 'Simpan Absensi',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
