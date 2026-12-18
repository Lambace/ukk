import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/kegiatan.dart';
import '../../services/kegiatan_service.dart';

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

class AdminKegiatan extends StatefulWidget {
  const AdminKegiatan({super.key});
  @override
  State<AdminKegiatan> createState() => _AdminKegiatanState();
}

class _AdminKegiatanState extends State<AdminKegiatan> {
  final KegiatanService _service = KegiatanService();
  late final Stream<List<Kegiatan>> _kegiatanStream;
  String _search = '';
  String _tipe = 'Semua';
  bool _asc = true;
  bool _selectMode = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _kegiatanStream = _service.streamKegiatan();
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
          _selectMode ? '${_selected.length} dipilih' : 'Kelola Kegiatan',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _asc ? Icons.arrow_downward : Icons.arrow_upward,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => setState(() => _asc = !_asc),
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
      body: StreamBuilder<List<Kegiatan>>(
        stream: _kegiatanStream,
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
          list = list.where((k) {
            final okT = _tipe == 'Semua' || k.tipe == _tipe;
            final okQ =
                q.isEmpty ||
                k.judul.toLowerCase().contains(q) ||
                k.deskripsi.toLowerCase().contains(q);
            return okT && okQ;
          }).toList();
          list.sort(
            (a, b) => _asc
                ? a.tanggal.compareTo(b.tanggal)
                : b.tanggal.compareTo(a.tanggal),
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
                      hintText: 'Cari judul kegiatan…',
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
                      ...kTipeKegiatan.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _chip(tipeLabel(t), value: t),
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
                              'Belum ada kegiatan',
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
                                'Buat Kegiatan',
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
                              onPressed: () async {
                                final ok = await _service.seedIfEmpty();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? '5 kegiatan contoh berhasil dimuat'
                                            : 'Data sudah ada',
                                        style: GoogleFonts.poppins(),
                                      ),
                                      backgroundColor: cDark,
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(
                                Icons.auto_awesome,
                                size: 18,
                                color: cAccent,
                              ),
                              label: Text(
                                'Isi 5 kegiatan contoh',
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
                          final k = list[i];
                          final checked = _selected.contains(k.id);
                          return GestureDetector(
                            onTap: _selectMode
                                ? () => setState(
                                    () => checked
                                        ? _selected.remove(k.id)
                                        : _selected.add(k.id),
                                  )
                                : () => _form(kegiatan: k),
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
                                      color: k.color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.event_rounded,
                                      color: k.color,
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
                                          k.judul,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: cInk,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${_fmt(k.tanggal)} • ${tipeLabel(k.tipe)}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            color: cMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!_selectMode) ...[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: cAccent,
                                        size: 19,
                                      ),
                                      onPressed: () => _form(kegiatan: k),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: cRed,
                                        size: 19,
                                      ),
                                      onPressed: () => _hapus(k),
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
                        'Hapus ${_selected.length} kegiatan',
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

  Widget _chip(String label, {String? value}) => GestureDetector(
    onTap: () => setState(() => _tipe = value ?? 'Semua'),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _tipe == (value ?? 'Semua') ? cAccent : Colors.white,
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
          color: _tipe == (value ?? 'Semua') ? Colors.white : cInk,
        ),
      ),
    ),
  );

  Future<void> _hapus(Kegiatan k) async {
    await _service.deleteKegiatan(k.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Kegiatan "${k.judul}" dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () => _service.restoreKegiatan(k),
        ),
      ),
    );
  }

  Future<void> _hapusMassal() async {
    final all = await _service.streamKegiatan().first;
    final victims = all.where((k) => _selected.contains(k.id)).toList();
    for (final v in victims) {
      await _service.deleteKegiatan(v.id);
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
          '${victims.length} kegiatan dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () async {
            for (final v in victims) {
              await _service.restoreKegiatan(v);
            }
          },
        ),
      ),
    );
  }

  void _form({Kegiatan? kegiatan}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _KegiatanForm(kegiatan: kegiatan)),
    );
  }
}

class _KegiatanForm extends StatefulWidget {
  final Kegiatan? kegiatan;
  const _KegiatanForm({this.kegiatan});
  @override
  State<_KegiatanForm> createState() => _KegiatanFormState();
}

class _KegiatanFormState extends State<_KegiatanForm> {
  final KegiatanService _service = KegiatanService();
  late final TextEditingController _judul = TextEditingController(
    text: widget.kegiatan?.judul ?? '',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.kegiatan?.deskripsi ?? '',
  );
  late String _tipe = widget.kegiatan?.tipe ?? 'kegiatan';
  late DateTime _tanggal = widget.kegiatan?.tanggal ?? DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _judul.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null && mounted) setState(() => _tanggal = d);
  }

  Future<void> _simpan() async {
    if (_judul.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Judul kegiatan wajib diisi',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cRed,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final k = Kegiatan(
      id: widget.kegiatan?.id ?? '',
      judul: _judul.text.trim(),
      tipe: _tipe,
      deskripsi: _desk.text.trim(),
      tanggal: _tanggal,
      createdAt: widget.kegiatan?.createdAt ?? DateTime.now(),
    );
    try {
      if (widget.kegiatan == null) {
        await _service.createKegiatan(k);
      } else {
        await _service.updateKegiatan(
          widget.kegiatan!.id,
          k.toFirestore()..remove('createdAt'),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.kegiatan == null ? 'Kegiatan dibuat' : 'Kegiatan diperbarui',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cDark,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e', style: GoogleFonts.poppins()),
            backgroundColor: cRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.kegiatan != null;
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
          isEdit ? 'Edit Kegiatan' : 'Buat Kegiatan',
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
                  controller: _judul,
                  decoration: const InputDecoration(
                    labelText: 'Judul kegiatan',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _tipe,
                  decoration: const InputDecoration(labelText: 'Tipe'),
                  items: kTipeKegiatan
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: tipeColor(t),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tipeLabel(t),
                                style: GoogleFonts.poppins(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _tipe = v!),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pick,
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
                TextField(
                  controller: _desk,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Kegiatan',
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
