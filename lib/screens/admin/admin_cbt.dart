import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/cbt.dart';
import '../../services/cbt_service.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cGreen = Color(0xFF4CAF50);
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
String _fmtDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year} • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class AdminCbt extends StatefulWidget {
  const AdminCbt({super.key});
  @override
  State<AdminCbt> createState() => _AdminCbtState();
}

class _AdminCbtState extends State<AdminCbt> {
  final CbtService _service = CbtService();

  @override
  Widget build(BuildContext context) {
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
          'Kelola Ujian CBT',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _form(),
          ),
        ],
      ),
      body: StreamBuilder<List<CbtExam>>(
        stream: _service.streamExams(),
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
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.quiz_outlined, size: 60, color: cMuted),
                  const SizedBox(height: 14),
                  Text(
                    'Belum ada ujian',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: cInk,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () => _form(),
                    icon: const Icon(Icons.add),
                    label: Text(
                      'Buat Ujian',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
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
                                  ? '3 ujian contoh berhasil dimuat'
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
                      'Isi 3 ujian contoh',
                      style: GoogleFonts.poppins(
                        color: cAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final e = list[i];
              return Container(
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
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: e.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(e.icon, color: e.color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.judul,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: cInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _fmtDate(e.mulai),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: cMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${e.soal.length} soal • ${e.durasiMenit} menit • KKM ${e.kkm}',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: cMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: cAccent, size: 20),
                      onPressed: () => _form(exam: e),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: cRed, size: 20),
                      onPressed: () => _hapus(e),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _hapus(CbtExam e) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(
          'Hapus ujian?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Text(
          '"${e.judul}" beserta ${e.soal.length} soal akan dihapus permanen.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: Text('Batal', style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(d);
              await _service.deleteExam(e.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Ujian dihapus',
                      style: GoogleFonts.poppins(),
                    ),
                    backgroundColor: cDark,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: cRed,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Hapus',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _form({CbtExam? exam}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _CbtForm(exam: exam)),
    );
  }
}

class _QDraft {
  final TextEditingController p;
  final List<TextEditingController> o;
  int benar;
  _QDraft({String? p, List<String>? o, int? benar})
    : p = TextEditingController(text: p ?? ''),
      o = List.generate(
        4,
        (i) =>
            TextEditingController(text: o != null && i < o.length ? o[i] : ''),
      ),
      benar = benar ?? 0;
  void dispose() {
    p.dispose();
    for (final c in o) {
      c.dispose();
    }
  }
}

class _CbtForm extends StatefulWidget {
  final CbtExam? exam;
  const _CbtForm({this.exam});
  @override
  State<_CbtForm> createState() => _CbtFormState();
}

class _CbtFormState extends State<_CbtForm> {
  final CbtService _service = CbtService();
  late final TextEditingController _judul = TextEditingController(
    text: widget.exam?.judul ?? '',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.exam?.deskripsi ?? '',
  );
  late final TextEditingController _durasi = TextEditingController(
    text: (widget.exam?.durasiMenit ?? 60).toString(),
  );
  late final TextEditingController _kkm = TextEditingController(
    text: (widget.exam?.kkm ?? 75).toString(),
  );
  late DateTime _mulai =
      widget.exam?.mulai ?? DateTime.now().add(const Duration(days: 1));
  late String _color = widget.exam?.colorHex ?? '#6B6BF7';
  late String _icon = widget.exam?.iconName ?? 'computer';
  late final List<_QDraft> _soal = widget.exam != null
      ? widget.exam!.soal
            .map(
              (q) => _QDraft(p: q.pertanyaan, o: q.opsi, benar: q.jawabanBenar),
            )
            .toList()
      : [_QDraft()];
  bool _saving = false;

  final _colors = {
    'Ungu': '#6B6BF7',
    'Biru': '#2196F3',
    'Hijau': '#4CAF50',
    'Oranye': '#FF9800',
    'Merah Muda': '#E91E63',
    'Abu': '#9E9E9E',
  };
  final _icons = {
    'Computer': 'computer',
    'Server': 'dns',
    'Router': 'router',
    'Security': 'security',
    'Code': 'code',
    'Terminal': 'terminal',
    'Kabel': 'cable',
    'Network': 'network_check',
  };

  @override
  void dispose() {
    _judul.dispose();
    _desk.dispose();
    _durasi.dispose();
    _kkm.dispose();
    for (final q in _soal) {
      q.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _mulai,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_mulai),
    );
    if (t == null || !mounted) return;
    setState(() => _mulai = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _simpan() async {
    if (_judul.text.trim().isEmpty) return _pesan('Judul ujian wajib diisi');
    if (_soal.isEmpty) return _pesan('Minimal satu soal');
    for (var i = 0; i < _soal.length; i++) {
      final q = _soal[i];
      if (q.p.text.trim().isEmpty)
        return _pesan('Pertanyaan soal ${i + 1} masih kosong');
      for (var j = 0; j < 4; j++) {
        if (q.o[j].text.trim().isEmpty)
          return _pesan('Opsi ${'ABCD'[j]} pada soal ${i + 1} masih kosong');
      }
    }
    final durasi = int.tryParse(_durasi.text);
    if (durasi == null || durasi < 1) return _pesan('Durasi minimal 1 menit');
    final kkm = int.tryParse(_kkm.text);
    if (kkm == null || kkm < 0 || kkm > 100)
      return _pesan('KKM harus angka 0–100');

    setState(() => _saving = true);
    // Bangun objek model langsung — createExam menerima CbtExam, bukan Map.
    final exam = CbtExam(
      id: widget.exam?.id ?? '',
      judul: _judul.text.trim(),
      deskripsi: _desk.text.trim(),
      iconName: _icon,
      colorHex: _color,
      mulai: _mulai,
      durasiMenit: durasi,
      kkm: kkm,
      soal: List.generate(_soal.length, (i) {
        final q = _soal[i];
        return CbtQuestion(
          id: 'q${i + 1}',
          pertanyaan: q.p.text.trim(),
          opsi: q.o.map((c) => c.text.trim()).toList(),
          jawabanBenar: q.benar,
        );
      }),
      createdAt: widget.exam?.createdAt ?? DateTime.now(),
    );
    try {
      if (widget.exam == null) {
        await _service.createExam(exam);
      } else {
        await _service.updateExam(
          widget.exam!.id,
          exam.toFirestore()..remove('createdAt'),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.exam == null ? 'Ujian berhasil dibuat' : 'Ujian diperbarui',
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

  void _pesan(String s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s, style: GoogleFonts.poppins()),
        backgroundColor: cRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.exam != null;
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
          isEdit ? 'Edit Ujian' : 'Buat Ujian',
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
                  decoration: const InputDecoration(labelText: 'Judul ujian'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desk,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Jadwal dibuka',
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmtDate(_mulai),
                          style: GoogleFonts.poppins(fontSize: 13, color: cInk),
                        ),
                        const Icon(Icons.event, color: cAccent, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _durasi,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Durasi (menit)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _kkm,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'KKM'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _colors.containsValue(_color)
                      ? _color
                      : _colors.values.first,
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
                  value: _icons.containsValue(_icon)
                      ? _icon
                      : _icons.values.first,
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
                'Daftar Soal (${_soal.length})',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: cInk,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _soal.add(_QDraft())),
                icon: const Icon(Icons.add, size: 18, color: cAccent),
                label: Text(
                  'Tambah Soal',
                  style: GoogleFonts.poppins(
                    color: cAccent,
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
                          color: cAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: cAccent,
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Ujian',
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
