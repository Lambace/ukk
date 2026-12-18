import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/skema.dart';
import '../../services/skema_service.dart';
import '../../services/monitoring_service.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);
const cGreen = Color(0xFF4CAF50);
const cAmber = Color(0xFFFF9800);

List<String> _lines(String raw) =>
    raw.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
List<List<String>> _rows(String raw) =>
    _lines(raw).map((l) => l.split('|').map((c) => c.trim()).toList()).toList();
List<String> _cols(String raw) =>
    raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

class AdminSkema extends StatefulWidget {
  const AdminSkema({super.key});
  @override
  State<AdminSkema> createState() => _AdminSkemaState();
}

class _AdminSkemaState extends State<AdminSkema> {
  final SkemaService _service = SkemaService();
  late final Stream<List<Skema>> _skemaStream;
  String _search = '';
  String _level = 'Semua';
  int _sort = 0;
  bool _selectMode = false;
  final Set<String> _selected = {};

  static const _sortLabel = ['Kode ↑', 'Kode ↓', 'Nama A-Z', 'Terbaru'];

  @override
  void initState() {
    super.initState();
    _skemaStream = _service.streamSkema();
  }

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
          _selectMode ? '${_selected.length} dipilih' : 'Kelola Skema',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Terapkan konten P4-SPK (KM.25.4.2.1)',
            icon: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
            onPressed: () async {
              final created = await _service.upsertP4();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    created
                        ? 'Ceklis Paket 4 dimuat: 6 klaster observasi FR.IA.01'
                        : 'Konten skema P4-SPK diperbarui ke versi terbaru',
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: cDark,
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Urutkan: ${_sortLabel[_sort]}',
            icon: const Icon(Icons.sort, color: Colors.white, size: 20),
            onPressed: () => setState(() => _sort = (_sort + 1) % 4),
          ),
          IconButton(
            icon: Icon(
              _selectMode ? Icons.close : Icons.checklist_rounded,
              color: Colors.white,
              size: 20,
            ),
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
      body: StreamBuilder<List<Skema>>(
        stream: _skemaStream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: cAccent),
            );
          }
          if (snap.hasError) {
            return Center(
              child: Text(
                'Error: ${snap.error}',
                style: GoogleFonts.poppins(color: cInk),
              ),
            );
          }
          var list = (snap.data ?? [])
              .where((s) => s.kode == 'KM.25.4.2.1' || s.kode == 'JUNIOR-TJS')
              .toList();
          final levels = list.map((e) => e.level).toSet().toList()..sort();
          final q = _search.trim().toLowerCase();
          list = list.where((s) {
            final okL = _level == 'Semua' || s.level == _level;
            final okQ =
                q.isEmpty ||
                s.nama.toLowerCase().contains(q) ||
                s.kode.toLowerCase().contains(q) ||
                s.judulTugas.toLowerCase().contains(q);
            return okL && okQ;
          }).toList();
          switch (_sort) {
            case 1:
              list.sort((a, b) => b.kode.compareTo(a.kode));
              break;
            case 2:
              list.sort((a, b) => a.nama.compareTo(b.nama));
              break;
            case 3:
              list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              break;
            default:
              list.sort((a, b) => a.kode.compareTo(b.kode));
          }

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
                      hintText: 'Cari nama, kode, atau judul tugas…',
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
                      ...levels.map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _chip(l),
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
                              Icons.verified_user_outlined,
                              size: 56,
                              color: cMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada skema',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: cInk,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Muat konten resmi P4-SPK atau buat skema baru.',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: cMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: () async {
                                await _service.upsertP4();
                              },
                              icon: const Icon(Icons.auto_awesome),
                              label: Text(
                                'Muat Skema P4-SPK',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cAccent,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () => _form(),
                              icon: const Icon(
                                Icons.add,
                                size: 18,
                                color: cAccent,
                              ),
                              label: Text(
                                'Buat skema kosong',
                                style: GoogleFonts.poppins(
                                  color: cAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final s = list[i];
                          final checked = _selected.contains(s.id);
                          return GestureDetector(
                            onTap: _selectMode
                                ? () => setState(
                                    () => checked
                                        ? _selected.remove(s.id)
                                        : _selected.add(s.id),
                                  )
                                : () => _form(skema: s),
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
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: s.color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      s.icon,
                                      color: s.color,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${s.kode} • ${s.nama}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: cInk,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${s.level} • ${s.totalUnit == 0 ? 'Belum ada konten' : '${s.totalUnit} klaster observasi'}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            color: cMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        if (s.pdfFileName != null)
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.picture_as_pdf,
                                                size: 12,
                                                color: cRed,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  s.pdfFileName!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 9,
                                                    color: cRed,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                s.pdfSizeLabel,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9,
                                                  color: cMuted,
                                                ),
                                              ),
                                            ],
                                          )
                                        else
                                          Text(
                                            'Belum ada PDF',
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
                                              color: cAmber,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (!_selectMode) ...[
                                    IconButton(
                                      tooltip: 'Penilaian K/BK siswa',
                                      icon: const Icon(
                                        Icons.fact_check,
                                        color: cGreen,
                                        size: 19,
                                      ),
                                      onPressed: () => _penilaian(s),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: cAccent,
                                        size: 19,
                                      ),
                                      onPressed: () => _form(skema: s),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: cRed,
                                        size: 19,
                                      ),
                                      onPressed: () => _hapus(s),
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
                      onPressed: () => _hapusMassal(list),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: Text(
                        'Hapus ${_selected.length} skema',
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
    onTap: () => setState(() => _level = label),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _level == label ? cAccent : Colors.white,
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
          color: _level == label ? Colors.white : cInk,
        ),
      ),
    ),
  );

  Future<void> _hapus(Skema s) async {
    await _service.deleteSkema(s.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skema "${s.nama}" dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () => _service.restoreSkema(s),
        ),
      ),
    );
  }

  Future<void> _hapusMassal(List<Skema> visible) async {
    final victims = visible.where((s) => _selected.contains(s.id)).toList();
    for (final v in victims) {
      await _service.deleteSkema(v.id);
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
          '${victims.length} skema dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () async {
            for (final v in victims) {
              await _service.restoreSkema(v);
            }
          },
        ),
      ),
    );
  }

  void _form({Skema? skema}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _SkemaForm(skema: skema)),
    );
  }

  void _penilaian(Skema skema) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _PenilaianSkema(skema: skema)),
    );
  }
}

class AdminPenilaianSkema extends StatefulWidget {
  const AdminPenilaianSkema({super.key});

  @override
  State<AdminPenilaianSkema> createState() => _AdminPenilaianSkemaState();
}

class _AdminPenilaianSkemaState extends State<AdminPenilaianSkema> {
  final SkemaService _skemaService = SkemaService();
  final MonitoringService _monitoringService = MonitoringService();
  final TextEditingController _catatan = TextEditingController();
  final TextEditingController _searchSiswa = TextEditingController();
  final FocusNode _searchSiswaFocus = FocusNode();
  final Map<String, String> _status = {};
  late final Stream<List<Map<String, String>>> _siswaStream;
  late final Stream<List<Skema>> _skemaStream;

  Map<String, String>? _selectedSiswa;
  Skema? _selectedSkema;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _siswaStream = _monitoringService.streamSiswa();
    _skemaStream = _skemaService.streamSkema();
  }

  @override
  void dispose() {
    _catatan.dispose();
    _searchSiswa.dispose();
    _searchSiswaFocus.dispose();
    super.dispose();
  }

  Future<void> _loadAssessment() async {
    final siswa = _selectedSiswa;
    final skema = _selectedSkema;
    if (siswa == null || skema == null) return;
    setState(() => _loading = true);
    try {
      final data = await _skemaService.getPenilaianGuru(
        siswa['nisn']!,
        skema.id,
      );
      final raw = data?['unitStatus'] as Map?;
      setState(() {
        _status.clear();
        _catatan.text = (data?['catatan'] ?? '').toString();
        if (raw != null) {
          for (final entry in raw.entries) {
            _status[entry.key.toString()] = entry.value.toString();
          }
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final siswa = _selectedSiswa;
    final skema = _selectedSkema;
    if (siswa == null || skema == null) return;
    setState(() => _saving = true);
    try {
      await _skemaService.simpanPenilaianGuru(
        nisn: siswa['nisn']!,
        nama: siswa['nama']!,
        skemaId: skema.id,
        unitStatus: _status,
        catatan: _catatan.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Capaian ${siswa['nama']} berhasil disimpan',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e', style: GoogleFonts.poppins()),
          backgroundColor: cRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Penilaian Ceklis Siswa',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, String>>>(
        stream: _siswaStream,
        builder: (context, siswaSnap) {
          final siswaList = siswaSnap.data ?? [];
          return StreamBuilder<List<Skema>>(
            stream: _skemaStream,
            builder: (context, skemaSnap) {
              var skemaList = skemaSnap.data ?? [];
              skemaList = skemaList
                  .where(
                    (s) => s.kode == 'KM.25.4.2.1' || s.kode == 'JUNIOR-TJS',
                  )
                  .toList();
              final search = _searchSiswa.text.trim().toLowerCase();
              final filteredSiswa = siswaList.where((s) {
                if (search.isEmpty) return true;
                final nama = (s['nama'] ?? '').toLowerCase();
                final nisn = (s['nisn'] ?? '').toLowerCase();
                final kelas = (s['kelas'] ?? '').toLowerCase();
                return nama.contains(search) ||
                    nisn.contains(search) ||
                    kelas.contains(search);
              }).toList();

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          key: const ValueKey('penilaian_siswa_search'),
                          controller: _searchSiswa,
                          focusNode: _searchSiswaFocus,
                          textInputAction: TextInputAction.search,
                          enableSuggestions: true,
                          autocorrect: true,
                          onChanged: (_) {
                            setState(() {});
                          },
                          decoration: const InputDecoration(
                            labelText: 'Cari nama, NISN, atau kelas',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Map<String, String>>(
                          initialValue: _selectedSiswa,
                          decoration: const InputDecoration(
                            labelText: 'Pilih siswa',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          isExpanded: true,
                          items: filteredSiswa
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    '${s['nama']} • ${s['nisn']}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          selectedItemBuilder: (context) => filteredSiswa
                              .map(
                                (s) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${s['nama']} • ${s['nisn']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedSiswa = value;
                              _status.clear();
                              _catatan.clear();
                            });
                            _loadAssessment();
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Skema>(
                          initialValue: _selectedSkema,
                          decoration: const InputDecoration(
                            labelText: 'Pilih skema',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          isExpanded: true,
                          items: skemaList
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s.nama,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          selectedItemBuilder: (context) => skemaList
                              .map(
                                (s) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    s.nama,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedSkema = value;
                              _status.clear();
                              _catatan.clear();
                            });
                            _loadAssessment();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_selectedSiswa == null)
                    const _TeacherEmptyMessage(
                      'Pilih siswa untuk mulai menilai.',
                    )
                  else if (_selectedSkema == null)
                    const _TeacherEmptyMessage(
                      'Pilih skema untuk menampilkan ceklis.',
                    )
                  else if (_selectedSkema!.units.isEmpty)
                    const _TeacherEmptyMessage(
                      'Skema ini belum memiliki konten unit kompetensi.',
                    )
                  else ...[
                    for (var i = 0; i < _selectedSkema!.units.length; i++) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: cAccent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${i + 1}. ${_selectedSkema!.units[i].kode}\n'
                          '${_selectedSkema!.units[i].nama}',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: cInk,
                          ),
                        ),
                      ),
                      for (
                        var r = 0;
                        r < _selectedSkema!.units[i].tabelBaris.length;
                        r++
                      )
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _status['$i-$r'] == 'K'
                                  ? cGreen
                                  : _status['$i-$r'] == 'BK'
                                  ? cRed
                                  : cShadow,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r + 1}. ${_selectedSkema!.units[i].tabelBaris[r][0]}',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: cInk,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _selectedSkema!.units[i].tabelBaris[r][1],
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  color: cMuted,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment(value: 'K', label: Text('K')),
                                  ButtonSegment(value: 'BK', label: Text('BK')),
                                ],
                                selected: _status['$i-$r'] == null
                                    ? <String>{}
                                    : <String>{_status['$i-$r']!},
                                onSelectionChanged: (values) {
                                  setState(
                                    () => _status['$i-$r'] = values.first,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 4),
                    TextField(
                      controller: _catatan,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Catatan penilaian guru',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.save),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Capaian Siswa',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TeacherEmptyMessage extends StatelessWidget {
  final String message;
  const _TeacherEmptyMessage(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(fontSize: 11, color: cMuted),
      ),
    );
  }
}

class _UnitDraft {
  final TextEditingController tahap;
  final TextEditingController kode;
  final TextEditingController nama;
  final TextEditingController poin;
  final TextEditingController kolom;
  final TextEditingController baris;
  _UnitDraft({
    String? tahap,
    String? kode,
    String? nama,
    String? poin,
    String? kolom,
    String? baris,
  }) : tahap = TextEditingController(
         text: tahap ?? 'Tahap I — Perencanaan & Persiapan',
       ),
       kode = TextEditingController(text: kode ?? ''),
       nama = TextEditingController(text: nama ?? ''),
       poin = TextEditingController(text: poin ?? ''),
       kolom = TextEditingController(text: kolom ?? ''),
       baris = TextEditingController(text: baris ?? '');
  void dispose() {
    tahap.dispose();
    kode.dispose();
    nama.dispose();
    poin.dispose();
    kolom.dispose();
    baris.dispose();
  }
}

class _SkemaForm extends StatefulWidget {
  final Skema? skema;
  const _SkemaForm({this.skema});
  @override
  State<_SkemaForm> createState() => _SkemaFormState();
}

class _SkemaFormState extends State<_SkemaForm> {
  final SkemaService _service = SkemaService();
  late final TextEditingController _kode = TextEditingController(
    text: widget.skema?.kode ?? '',
  );
  late final TextEditingController _nama = TextEditingController(
    text: widget.skema?.nama ?? '',
  );
  late final TextEditingController _level = TextEditingController(
    text: widget.skema?.level ?? 'UKK 2025/2026',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.skema?.deskripsi ?? '',
  );
  late final TextEditingController _alokasi = TextEditingController(
    text: widget.skema?.alokasiWaktu ?? '8 Jam',
  );
  late final TextEditingController _bentuk = TextEditingController(
    text: widget.skema?.bentukSoal ?? 'Penugasan Perorangan',
  );
  late final TextEditingController _judul = TextEditingController(
    text: widget.skema?.judulTugas ?? '',
  );
  late final TextEditingController _skenario = TextEditingController(
    text: widget.skema?.skenario ?? '',
  );
  late final TextEditingController _petunjuk = TextEditingController(
    text: (widget.skema?.petunjukUmum ?? []).join('\n'),
  );
  late final TextEditingController _peralatan = TextEditingController(
    text: (widget.skema?.peralatan ?? []).map((r) => r.join(' | ')).join('\n'),
  );
  late String _color = widget.skema?.colorHex ?? '#2196F3';
  late String _icon = widget.skema?.iconName ?? 'settings_ethernet';
  late final List<_UnitDraft> _units = (widget.skema?.units ?? [])
      .map(
        (u) => _UnitDraft(
          tahap: u.tahap,
          kode: u.kode,
          nama: u.nama,
          poin: u.poin.join('\n'),
          kolom: u.tabelKolom.join(', '),
          baris: u.tabelBaris.map((r) => r.join(' | ')).join('\n'),
        ),
      )
      .toList();

  PlatformFile? _pdfFile;
  bool _hapusPdf = false;
  bool _saving = false;
  final ValueNotifier<double?> _progress = ValueNotifier(null);

  final _colors = {
    'Biru': '#2196F3',
    'Ungu': '#6B6BF7',
    'Hijau': '#4CAF50',
    'Oranye': '#FF9800',
    'Merah Muda': '#E91E63',
    'Abu': '#9E9E9E',
  };
  final _icons = {
    'Ethernet': 'settings_ethernet',
    'Kabel': 'cable',
    'Router': 'router',
    'Server': 'dns',
    'Computer': 'computer',
    'Security': 'security',
    'Verified': 'verified_user',
    'Network': 'network_check',
    'Cloud': 'cloud',
    'Storage': 'storage',
    'Code': 'code',
    'Terminal': 'terminal',
  };

  @override
  void dispose() {
    for (final c in [
      _kode,
      _nama,
      _level,
      _desk,
      _alokasi,
      _bentuk,
      _judul,
      _skenario,
      _petunjuk,
      _peralatan,
    ]) {
      c.dispose();
    }
    for (final u in _units) {
      u.dispose();
    }
    _progress.dispose();
    super.dispose();
  }

  void _pesan(String s, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s, style: GoogleFonts.poppins()),
        backgroundColor: color ?? cRed,
      ),
    );
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _pdfFile = result.files.first;
        _hapusPdf = false;
      });
    }
  }

  Future<void> _simpan() async {
    if (_kode.text.trim().isEmpty) return _pesan('Kode skema wajib diisi');
    if (_nama.text.trim().isEmpty) return _pesan('Nama skema wajib diisi');
    if (_units.isEmpty)
      return _pesan('Minimal satu langkah kerja / unit kompetensi');
    for (final u in _units) {
      if (u.nama.text.trim().isEmpty)
        return _pesan('Setiap unit wajib punya nama');
    }
    setState(() => _saving = true);
    _progress.value = null;
    try {
      final data = <String, dynamic>{
        'kode': _kode.text.trim(),
        'nama': _nama.text.trim(),
        'level': _level.text.trim(),
        'deskripsi': _desk.text.trim(),
        'colorHex': _color,
        'iconName': _icon,
        'alokasiWaktu': _alokasi.text.trim(),
        'bentukSoal': _bentuk.text.trim(),
        'judulTugas': _judul.text.trim(),
        'skenario': _skenario.text.trim(),
        'petunjukUmum': _lines(_petunjuk.text),
        'peralatan': _rows(_peralatan.text),
        'units': _units
            .map(
              (u) => SkemaUnit(
                tahap: u.tahap.text.trim(),
                kode: u.kode.text.trim(),
                nama: u.nama.text.trim(),
                poin: _lines(u.poin.text),
                tabelKolom: _cols(u.kolom.text),
                tabelBaris: _rows(u.baris.text),
              ).toMap(),
            )
            .toList(),
        'totalUnit': _units.length,
      };
      await _service.simpanSkema(
        id: widget.skema?.id,
        data: data,
        pdfFile: _pdfFile,
        hapusPdf: _hapusPdf,
        onProgress: (p) => _progress.value = p,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _pesan(
        widget.skema == null ? 'Skema berhasil dibuat' : 'Skema diperbarui',
        color: cDark,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _progress.value = null;
        _pesan('Gagal menyimpan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.skema != null;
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
          isEdit ? 'Edit Skema' : 'Buat Skema',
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
          _card(
            Column(
              children: [
                TextField(
                  controller: _kode,
                  decoration: const InputDecoration(
                    labelText: 'Kode (contoh: KM.25.4.2.1)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nama,
                  decoration: const InputDecoration(labelText: 'Nama skema'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _level,
                  decoration: const InputDecoration(
                    labelText: 'Level / tahun (contoh: UKK 2025/2026)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desk,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _alokasi,
                        decoration: const InputDecoration(
                          labelText: 'Alokasi waktu',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _bentuk,
                        decoration: const InputDecoration(
                          labelText: 'Bentuk soal',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _judul,
                  decoration: const InputDecoration(labelText: 'Judul tugas'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _color,
                  decoration: const InputDecoration(labelText: 'Warna'),
                  items: _colors.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.value,
                          child: Text(
                            e.key,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _color = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _icon,
                  decoration: const InputDecoration(labelText: 'Ikon'),
                  items: _icons.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.value,
                          child: Text(
                            e.key,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _icon = v!),
                ),
              ],
            ),
          ),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dokumen PDF Skema',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload PDF soal/skema resmi. Siswa dapat membukanya dari halaman skema.',
                  style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                ),
                const SizedBox(height: 12),
                if (widget.skema?.pdfFileName != null &&
                    _pdfFile == null &&
                    !_hapusPdf)
                  _pdfTile(
                    widget.skema!.pdfFileName!,
                    widget.skema!.pdfSizeLabel,
                    cRed,
                    Icons.picture_as_pdf,
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: cRed,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _hapusPdf = true),
                    ),
                  ),
                if (_hapusPdf)
                  _pdfTile(
                    'PDF lama akan dihapus saat disimpan',
                    '-',
                    cAmber,
                    Icons.warning_amber_rounded,
                    trailing: IconButton(
                      icon: const Icon(Icons.undo, color: cAccent, size: 20),
                      onPressed: () => setState(() => _hapusPdf = false),
                    ),
                  ),
                if (_pdfFile != null)
                  _pdfTile(
                    _pdfFile!.name,
                    '${(_pdfFile!.size / 1024).toStringAsFixed(1)} KB',
                    cGreen,
                    Icons.check_circle,
                    trailing: IconButton(
                      icon: const Icon(Icons.close, color: cMuted, size: 20),
                      onPressed: () => setState(() => _pdfFile = null),
                    ),
                  ),
                const SizedBox(height: 8),
                ValueListenableBuilder<double?>(
                  valueListenable: _progress,
                  builder: (context, p, _) => p == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: p,
                              minHeight: 6,
                              backgroundColor: cLight,
                              valueColor: const AlwaysStoppedAnimation(cAccent),
                            ),
                          ),
                        ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _pickPdf,
                    icon: const Icon(Icons.upload_file, size: 18),
                    label: Text(
                      _pdfFile != null ? 'Ganti PDF' : 'Pilih File PDF',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cAccent,
                      side: const BorderSide(color: cAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Skenario / Soal Tugas',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _skenario,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Tulis skenario dan kebutuhan jaringan…',
                  ),
                ),
              ],
            ),
          ),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Petunjuk Umum',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Satu petunjuk per baris.',
                  style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _petunjuk,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Baris 1\nBaris 2\n…',
                  ),
                ),
              ],
            ),
          ),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Peralatan & Bahan',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Satu baris per alat, kolom dipisah tanda |  (nama | spesifikasi | jumlah | keterangan).',
                  style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _peralatan,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: 'Switch | 8 port | 2 unit |',
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Unit Kompetensi / Langkah Kerja (${_units.length})',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(
                  () => _units.add(
                    _UnitDraft(kode: 'LANGKAH ${_units.length + 1}'),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18, color: cAccent),
                label: Text(
                  'Tambah',
                  style: GoogleFonts.poppins(
                    color: cAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: _units.length,
            onReorder: (oldI, newI) {
              setState(() {
                if (newI > oldI) newI -= 1;
                final item = _units.removeAt(oldI);
                _units.insert(newI, item);
              });
            },
            itemBuilder: (context, i) {
              final u = _units[i];
              return Container(
                key: ObjectKey(u),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ReorderableDragStartListener(
                          index: i,
                          child: const Icon(
                            Icons.drag_handle,
                            color: cMuted,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            u.nama.text.isEmpty ? 'Unit ${i + 1}' : u.nama.text,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: cInk,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: cRed,
                            size: 20,
                          ),
                          onPressed: () => setState(() {
                            u.dispose();
                            _units.removeAt(i);
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: u.tahap,
                      decoration: const InputDecoration(
                        labelText: 'Tahap',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: TextField(
                            controller: u.kode,
                            decoration: const InputDecoration(
                              labelText: 'Kode',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: u.nama,
                            decoration: const InputDecoration(
                              labelText: 'Nama unit / langkah',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: u.poin,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Poin kerja (satu per baris)',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: u.kolom,
                      decoration: const InputDecoration(
                        labelText:
                            'Kolom tabel (pisahkan dengan koma, opsional)',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: u.baris,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText:
                            'Baris tabel (pisahkan kolom dengan |, opsional)',
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Skema',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _pdfTile(
    String nama,
    String ukuran,
    Color c,
    IconData ic, {
    Widget? trailing,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: c.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Icon(ic, color: c, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: cInk,
                ),
              ),
              Text(
                ukuran,
                style: GoogleFonts.poppins(fontSize: 9, color: cMuted),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 12),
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
    child: child,
  );
}

class _PenilaianSkema extends StatefulWidget {
  final Skema skema;
  const _PenilaianSkema({required this.skema});

  @override
  State<_PenilaianSkema> createState() => _PenilaianSkemaState();
}

class _PenilaianSkemaState extends State<_PenilaianSkema> {
  final SkemaService _service = SkemaService();
  final TextEditingController _nisn = TextEditingController();
  final TextEditingController _nama = TextEditingController();
  final TextEditingController _catatan = TextEditingController();
  final Map<String, String> _status = {};
  bool _saving = false;

  @override
  void dispose() {
    _nisn.dispose();
    _nama.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _muatPenilaian() async {
    final nisn = _nisn.text.trim();
    if (nisn.isEmpty) return;
    final data = await _service.getPenilaianGuru(nisn, widget.skema.id);
    if (!mounted || data == null) return;
    final raw = data['unitStatus'] as Map?;
    setState(() {
      _nama.text = (data['nama'] ?? '').toString();
      _catatan.text = (data['catatan'] ?? '').toString();
      _status.clear();
      if (raw != null) {
        for (final entry in raw.entries) {
          _status[entry.key.toString()] = entry.value.toString();
        }
      }
    });
  }

  Future<void> _simpan() async {
    final nisn = _nisn.text.trim();
    final nama = _nama.text.trim();
    if (nisn.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('NISN siswa wajib diisi')));
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.simpanPenilaianGuru(
        nisn: nisn,
        nama: nama,
        skemaId: widget.skema.id,
        unitStatus: _status,
        catatan: _catatan.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Penilaian unit kompetensi berhasil disimpan'),
          backgroundColor: cGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan penilaian: $e'),
          backgroundColor: cRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.skema;
    return Scaffold(
      backgroundColor: cLight,
      appBar: AppBar(
        backgroundColor: cDark,
        title: Text(
          'Penilaian Unit Kompetensi',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.nama,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nisn,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'NISN siswa',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: 'Muat penilaian lama',
                      onPressed: _muatPenilaian,
                      icon: const Icon(Icons.download),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nama,
                  decoration: const InputDecoration(
                    labelText: 'Nama siswa',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ceklis FR.IA.01 — tanda K atau BK',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < s.units.length; i++) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${i + 1}. ${s.units[i].kode}\n${s.units[i].nama}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: cInk,
                ),
              ),
            ),
            for (var r = 0; r < s.units[i].tabelBaris.length; r++)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _status['$i-$r'] == 'K'
                        ? cGreen
                        : _status['$i-$r'] == 'BK'
                        ? cRed
                        : cShadow,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r + 1}. ${s.units[i].tabelBaris[r][0]}',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      s.units[i].tabelBaris[r][1],
                      style: GoogleFonts.poppins(
                        fontSize: 9,
                        color: cMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'K', label: Text('K')),
                        ButtonSegment(value: 'BK', label: Text('BK')),
                      ],
                      selected: _status['$i-$r'] == null
                          ? <String>{}
                          : <String>{_status['$i-$r']!},
                      onSelectionChanged: (values) {
                        setState(() => _status['$i-$r'] = values.first);
                      },
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 4),
          TextField(
            controller: _catatan,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan penilaian guru',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _saving ? null : _simpan,
            icon: const Icon(Icons.save),
            label: Text(
              _saving ? 'Menyimpan...' : 'Simpan Penilaian',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: cAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
