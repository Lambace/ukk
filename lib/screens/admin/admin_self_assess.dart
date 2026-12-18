import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/self_assess.dart';
import '../../services/self_assess_service.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);
const cOrange = Color(0xFFFF7043);

class AdminSelfAssess extends StatefulWidget {
  const AdminSelfAssess({super.key});
  @override
  State<AdminSelfAssess> createState() => _AdminSelfAssessState();
}

class _AdminSelfAssessState extends State<AdminSelfAssess> {
  final SelfAssessService _service = SelfAssessService();
  late final Stream<List<AssessModule>> _moduleStream;
  String _search = '';
  String _level = 'Semua';
  bool _asc = true;
  bool _selectMode = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _moduleStream = _service.streamModules();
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
          _selectMode ? '${_selected.length} dipilih' : 'Kelola Self Assess',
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
      body: StreamBuilder<List<AssessModule>>(
        stream: _moduleStream,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: cOrange),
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
          list = list.where((m) {
            final okL = _level == 'Semua' || m.level == _level;
            final okQ =
                q.isEmpty ||
                m.judul.toLowerCase().contains(q) ||
                m.deskripsi.toLowerCase().contains(q);
            return okL && okQ;
          }).toList();
          list.sort(
            (a, b) =>
                _asc ? a.judul.compareTo(b.judul) : b.judul.compareTo(a.judul),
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
                      hintText: 'Cari modul…',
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
                      ...['Dasar', 'Menengah', 'Lanjut'].map(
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
                              Icons.fact_check_outlined,
                              size: 56,
                              color: cMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada modul',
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
                                'Buat Modul',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cOrange,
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
                                            ? '4 modul contoh berhasil dimuat'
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
                                color: cOrange,
                              ),
                              label: Text(
                                'Isi 4 modul contoh',
                                style: GoogleFonts.poppins(
                                  color: cOrange,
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
                          final m = list[i];
                          final checked = _selected.contains(m.id);
                          return GestureDetector(
                            onTap: _selectMode
                                ? () => setState(
                                    () => checked
                                        ? _selected.remove(m.id)
                                        : _selected.add(m.id),
                                  )
                                : () => _form(module: m),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: checked
                                    ? Border.all(color: cOrange, width: 1.6)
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
                                        color: checked ? cOrange : cMuted,
                                        size: 20,
                                      ),
                                    ),
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: m.color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      m.icon,
                                      color: m.color,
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
                                          m.judul,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: cInk,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${m.level} • ${m.soal.length} soal • ${m.deskripsi}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
                                      onPressed: () => _form(module: m),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: cRed,
                                        size: 19,
                                      ),
                                      onPressed: () => _hapus(m),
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
                        'Hapus ${_selected.length} modul',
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
        color: _level == label ? cOrange : Colors.white,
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

  Future<void> _hapus(AssessModule m) async {
    await _service.deleteModule(m.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Modul "${m.judul}" dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () => _service.restoreModule(m),
        ),
      ),
    );
  }

  Future<void> _hapusMassal() async {
    final all = await _service.streamModules().first;
    final victims = all.where((m) => _selected.contains(m.id)).toList();
    for (final v in victims) {
      await _service.deleteModule(v.id);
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
          '${victims.length} modul dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () async {
            for (final v in victims) {
              await _service.restoreModule(v);
            }
          },
        ),
      ),
    );
  }

  void _form({AssessModule? module}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AssessForm(module: module)),
    );
  }
}

class _QDraft {
  final TextEditingController p;
  final List<TextEditingController> o;
  final TextEditingController bah;
  int benar;
  _QDraft({String? p, List<String>? o, int? benar, String? bah})
    : p = TextEditingController(text: p ?? ''),
      o = List.generate(
        4,
        (i) =>
            TextEditingController(text: o != null && i < o.length ? o[i] : ''),
      ),
      bah = TextEditingController(text: bah ?? ''),
      benar = benar ?? 0;
  void dispose() {
    p.dispose();
    bah.dispose();
    for (final c in o) {
      c.dispose();
    }
  }
}

class _AssessForm extends StatefulWidget {
  final AssessModule? module;
  const _AssessForm({this.module});
  @override
  State<_AssessForm> createState() => _AssessFormState();
}

class _AssessFormState extends State<_AssessForm> {
  final SelfAssessService _service = SelfAssessService();
  late final TextEditingController _judul = TextEditingController(
    text: widget.module?.judul ?? '',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.module?.deskripsi ?? '',
  );
  late String _level = widget.module?.level ?? 'Dasar';
  late String _color = widget.module?.colorHex ?? '#FF7043';
  late String _icon = widget.module?.iconName ?? 'fact_check';
  late final List<_QDraft> _soal = widget.module != null
      ? widget.module!.soal
            .map(
              (q) => _QDraft(
                p: q.pertanyaan,
                o: q.opsi,
                benar: q.jawabanBenar,
                bah: q.pembahasan,
              ),
            )
            .toList()
      : [_QDraft()];
  bool _saving = false;

  final _levels = ['Dasar', 'Menengah', 'Lanjut'];
  final _colors = {
    'Oranye': '#FF7043',
    'Biru': '#2196F3',
    'Hijau': '#4CAF50',
    'Ungu': '#6B6BF7',
    'Merah Muda': '#E91E63',
    'Kuning': '#FFC107',
  };
  final _icons = {
    'Checklist': 'fact_check',
    'Router': 'router',
    'Server': 'dns',
    'Tools': 'build',
    'Security': 'security',
    'Computer': 'computer',
    'Terminal': 'terminal',
    'Kabel': 'cable',
    'Network': 'network_check',
    'Code': 'code',
  };

  @override
  void dispose() {
    _judul.dispose();
    _desk.dispose();
    for (final q in _soal) {
      q.dispose();
    }
    super.dispose();
  }

  void _pesan(String s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s, style: GoogleFonts.poppins()),
        backgroundColor: cRed,
      ),
    );
  }

  Future<void> _simpan() async {
    if (_judul.text.trim().isEmpty) return _pesan('Judul modul wajib diisi');
    if (_soal.isEmpty) return _pesan('Minimal satu soal');
    for (var i = 0; i < _soal.length; i++) {
      final q = _soal[i];
      if (q.p.text.trim().isEmpty)
        return _pesan('Pertanyaan soal ${i + 1} masih kosong');
      for (var j = 0; j < 4; j++) {
        if (q.o[j].text.trim().isEmpty)
          return _pesan('Opsi ${'ABCD'[j]} soal ${i + 1} masih kosong');
      }
      if (q.bah.text.trim().isEmpty)
        return _pesan('Pembahasan soal ${i + 1} masih kosong');
    }
    setState(() => _saving = true);
    final m = AssessModule(
      id: widget.module?.id ?? '',
      judul: _judul.text.trim(),
      deskripsi: _desk.text.trim(),
      level: _level,
      iconName: _icon,
      colorHex: _color,
      soal: List.generate(_soal.length, (i) {
        final q = _soal[i];
        return AssessQuestion(
          id: 'q${i + 1}',
          pertanyaan: q.p.text.trim(),
          opsi: q.o.map((c) => c.text.trim()).toList(),
          jawabanBenar: q.benar,
          pembahasan: q.bah.text.trim(),
        );
      }),
      createdAt: widget.module?.createdAt ?? DateTime.now(),
    );
    try {
      if (widget.module == null) {
        await _service.createModule(m);
      } else {
        await _service.updateModule(
          widget.module!.id,
          m.toFirestore()..remove('createdAt'),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.module == null
                ? 'Modul berhasil dibuat'
                : 'Modul diperbarui',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cDark,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _pesan('Gagal menyimpan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.module != null;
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
          isEdit ? 'Edit Modul' : 'Buat Modul',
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
                  controller: _judul,
                  decoration: const InputDecoration(labelText: 'Judul modul'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desk,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _level,
                  decoration: const InputDecoration(labelText: 'Level'),
                  items: _levels
                      .map(
                        (l) => DropdownMenuItem(
                          value: l,
                          child: Text(
                            l,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _level = v!),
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
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Soal Latihan (${_soal.length})',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: cInk,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _soal.add(_QDraft())),
                icon: const Icon(Icons.add, size: 18, color: cOrange),
                label: Text(
                  'Tambah Soal',
                  style: GoogleFonts.poppins(
                    color: cOrange,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          ...List.generate(_soal.length, (i) {
            final q = _soal[i];
            return _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: cOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: cOrange,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: cRed,
                          size: 20,
                        ),
                        onPressed: _soal.length == 1
                            ? null
                            : () => setState(() => _soal.removeAt(i).dispose()),
                      ),
                    ],
                  ),
                  TextField(
                    controller: q.p,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Pertanyaan'),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(
                    4,
                    (j) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: q.o[j],
                        decoration: InputDecoration(
                          labelText: 'Opsi ${'ABCD'[j]}',
                        ),
                      ),
                    ),
                  ),
                  DropdownButtonFormField<int>(
                    value: q.benar,
                    decoration: const InputDecoration(
                      labelText: 'Kunci jawaban',
                    ),
                    items: List.generate(
                      4,
                      (j) => DropdownMenuItem(
                        value: j,
                        child: Text(
                          'Opsi ${'ABCD'[j]}',
                          style: GoogleFonts.poppins(fontSize: 13),
                        ),
                      ),
                    ).toList(),
                    onChanged: (v) => setState(() => q.benar = v!),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: q.bah,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Pembahasan (tampil setelah siswa menjawab)',
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _simpan,
              style: ElevatedButton.styleFrom(
                backgroundColor: cOrange,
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Modul',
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
