import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/guide.dart';
import '../../services/guide_service.dart';
import '../../services/guide_document_importer.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);

class AdminGuide extends StatefulWidget {
  const AdminGuide({super.key});
  @override
  State<AdminGuide> createState() => _AdminGuideState();
}

class _AdminGuideState extends State<AdminGuide> {
  final GuideService _service = GuideService();

  @override
  void initState() {
    super.initState();
    _ensureKonfigurasiDasar();
  }

  Future<void> _ensureKonfigurasiDasar() async {
    try {
      await _service.ensureKonfigurasiDasar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambahkan panduan Konfigurasi Dasar: $e'),
          backgroundColor: cRed,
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
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Kelola Panduan',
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
      body: StreamBuilder<List<Guide>>(
        stream: _service.streamGuides(),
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
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.menu_book_outlined, size: 60, color: cMuted),
                  const SizedBox(height: 14),
                  Text(
                    'Belum ada panduan',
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
                      'Buat Panduan',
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
                                  ? '5 panduan contoh berhasil dimuat'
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
                      'Isi 5 panduan contoh',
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
              final g = list[i];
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
                        color: g.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(g.icon, color: g.color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.judul,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: cInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${g.kategori} • ${g.level} • ${g.sections.length} bagian • ${g.estimasiMenit} mnt',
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
                      onPressed: () => _form(guide: g),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: cRed, size: 20),
                      onPressed: () => _hapus(g),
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

  void _hapus(Guide g) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(
          'Hapus panduan?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Text(
          '"${g.judul}" akan dihapus permanen.',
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
              await _service.deleteGuide(g.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Panduan dihapus',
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

  void _form({Guide? guide}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _GuideForm(guide: guide)),
    );
  }
}

class _SDraft {
  final TextEditingController j;
  final TextEditingController i;
  _SDraft({String? j, String? i})
    : j = TextEditingController(text: j ?? ''),
      i = TextEditingController(text: i ?? '');
  void dispose() {
    j.dispose();
    i.dispose();
  }
}

class _GuideForm extends StatefulWidget {
  final Guide? guide;
  const _GuideForm({this.guide});
  @override
  State<_GuideForm> createState() => _GuideFormState();
}

class _GuideFormState extends State<_GuideForm> {
  final GuideService _service = GuideService();
  late final TextEditingController _judul = TextEditingController(
    text: widget.guide?.judul ?? '',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.guide?.deskripsi ?? '',
  );
  late final TextEditingController _menit = TextEditingController(
    text: (widget.guide?.estimasiMenit ?? 10).toString(),
  );
  late String _kategori = widget.guide?.kategori ?? 'Jaringan Dasar';
  late String _level = widget.guide?.level ?? 'Dasar';
  late String _color = widget.guide?.colorHex ?? '#4CAF50';
  late String _icon = widget.guide?.iconName ?? 'menu_book';
  late final List<_SDraft> _sections = widget.guide != null
      ? widget.guide!.sections
            .map((s) => _SDraft(j: s.judul, i: s.isi))
            .toList()
      : [_SDraft()];
  PlatformFile? _pdfFile;
  bool _removePdf = false;
  bool _importing = false;
  bool _saving = false;

  final _kategoris = [
    'Jaringan Dasar',
    'Administrasi Server',
    'Keamanan Jaringan',
    'Troubleshooting',
    'Pemrograman',
  ];
  final _levels = ['Dasar', 'Menengah', 'Lanjut'];
  final _colors = {
    'Hijau': '#4CAF50',
    'Biru': '#2196F3',
    'Ungu': '#6B6BF7',
    'Oranye': '#FF9800',
    'Merah Muda': '#E91E63',
    'Abu': '#9E9E9E',
  };
  final _icons = {
    'Buku': 'menu_book',
    'Kabel': 'cable',
    'Network': 'network_check',
    'Server': 'dns',
    'Security': 'security',
    'Router': 'router',
    'Terminal': 'terminal',
    'Code': 'code',
    'Computer': 'computer',
    'Tools': 'build',
  };

  @override
  void dispose() {
    _judul.dispose();
    _desk.dispose();
    _menit.dispose();
    for (final s in _sections) {
      s.dispose();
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

  Future<void> _pilihPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.bytes == null || file.bytes!.isEmpty) {
        _pesan('Isi file PDF tidak dapat dibaca. Coba pilih file lain.');
        return;
      }
      setState(() {
        _pdfFile = file;
        _removePdf = false;
      });
    } catch (e) {
      if (mounted) _pesan('Gagal memilih file PDF: $e');
    }
  }

  Future<void> _imporPanduan() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['docx', 'txt'],
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        _pesan('Isi file tidak dapat dibaca. Pilih ulang file panduan.');
        return;
      }

      setState(() => _importing = true);
      final sections = file.extension?.toLowerCase() == 'docx'
          ? GuideDocumentImporter.parseDocx(bytes)
          : GuideDocumentImporter.parseText(utf8.decode(bytes));
      if (sections.isEmpty) {
        throw const FormatException('Tidak ada langkah panduan yang terbaca.');
      }

      final baseName = file.name.replaceFirst(
        RegExp(r'\.(docx|txt)$', caseSensitive: false),
        '',
      );
      for (final section in _sections) {
        section.dispose();
      }
      if (!mounted) return;
      setState(() {
        _sections
          ..clear()
          ..addAll(
            sections.map(
              (section) => _SDraft(j: section.judul, i: section.isi),
            ),
          );
        if (widget.guide == null || _judul.text.trim().isEmpty) {
          _judul.text = baseName.replaceAll(RegExp(r'[_-]+'), ' ').trim();
        }
        if (_desk.text.trim().isEmpty) {
          _desk.text = 'Panduan praktik hasil impor dari ${file.name}.';
        }
      });
      _pesan(
        '${sections.length} langkah berhasil diimpor. Periksa sebelum simpan.',
      );
    } catch (e) {
      if (mounted) _pesan('Gagal mengimpor panduan: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _simpan() async {
    if (_judul.text.trim().isEmpty) return _pesan('Judul panduan wajib diisi');
    if (_sections.isEmpty) return _pesan('Minimal satu bagian materi');
    for (var i = 0; i < _sections.length; i++) {
      if (_sections[i].j.text.trim().isEmpty)
        return _pesan('Judul bagian ${i + 1} masih kosong');
      if (_sections[i].i.text.trim().isEmpty)
        return _pesan('Isi bagian ${i + 1} masih kosong');
    }
    setState(() => _saving = true);
    final g = Guide(
      id: widget.guide?.id ?? '',
      judul: _judul.text.trim(),
      kategori: _kategori,
      deskripsi: _desk.text.trim(),
      level: _level,
      iconName: _icon,
      colorHex: _color,
      estimasiMenit: int.tryParse(_menit.text) ?? 10,
      sections: _sections
          .map(
            (s) => GuideSection(judul: s.j.text.trim(), isi: s.i.text.trim()),
          )
          .toList(),
      pdfUrl: widget.guide?.pdfUrl,
      pdfFileName: widget.guide?.pdfFileName,
      pdfStoragePath: widget.guide?.pdfStoragePath,
      pdfSizeBytes: widget.guide?.pdfSizeBytes,
      createdAt: widget.guide?.createdAt ?? DateTime.now(),
    );
    try {
      if (widget.guide == null) {
        await _service.createGuide(g, pdfFile: _pdfFile);
      } else {
        final data = g.toFirestore()..remove('createdAt');
        await _service.updateGuide(
          widget.guide!.id,
          data,
          pdfFile: _pdfFile,
          removePdf: _removePdf,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.guide == null
                ? 'Panduan berhasil dibuat'
                : 'Panduan diperbarui',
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
    final isEdit = widget.guide != null;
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
          isEdit ? 'Edit Panduan' : 'Buat Panduan',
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Impor Isi Panduan',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload DOCX atau TXT. Judul dan paragraf akan disusun menjadi langkah interaktif yang bisa diperiksa dan diedit sebelum disimpan.',
                  style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _importing || _saving ? null : _imporPanduan,
                  icon: _importing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file),
                  label: Text(
                    _importing ? 'Membaca panduan...' : 'Upload DOCX / TXT',
                  ),
                ),
              ],
            ),
          ),
          _card(
            Column(
              children: [
                TextField(
                  controller: _judul,
                  decoration: const InputDecoration(labelText: 'Judul panduan'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desk,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi singkat',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _kategori,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: _kategoris
                      .map(
                        (k) => DropdownMenuItem(
                          value: k,
                          child: Text(
                            k,
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _kategori = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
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
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _menit,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Estimasi (menit)',
                        ),
                      ),
                    ),
                  ],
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
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lampiran PDF',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                const SizedBox(height: 8),
                if (_pdfFile != null)
                  _pdfAttachment(_pdfFile!.name, _pdfFile!.size)
                else if (widget.guide?.pdfUrl != null && !_removePdf)
                  _pdfAttachment(
                    widget.guide!.pdfFileName ?? 'Dokumen PDF',
                    widget.guide!.pdfSizeBytes ?? 0,
                  )
                else
                  Text(
                    'Belum ada file PDF',
                    style: GoogleFonts.poppins(fontSize: 11, color: cMuted),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pilihPdf,
                      icon: const Icon(Icons.upload_file),
                      label: Text(
                        _pdfFile == null && widget.guide?.pdfUrl == null
                            ? 'Import File PDF'
                            : 'Ganti File PDF',
                      ),
                    ),
                    if (_pdfFile != null ||
                        (widget.guide?.pdfUrl != null && !_removePdf))
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                _pdfFile = null;
                                _removePdf = widget.guide?.pdfUrl != null;
                              }),
                        icon: const Icon(Icons.delete_outline, color: cRed),
                        label: const Text(
                          'Hapus lampiran',
                          style: TextStyle(color: cRed),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bagian Materi (${_sections.length})',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: cInk,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _sections.add(_SDraft())),
                icon: const Icon(Icons.add, size: 18, color: cAccent),
                label: Text(
                  'Tambah Bagian',
                  style: GoogleFonts.poppins(
                    color: cAccent,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          ...List.generate(_sections.length, (i) {
            final s = _sections[i];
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
                        onPressed: _sections.length == 1
                            ? null
                            : () => setState(
                                () => _sections.removeAt(i).dispose(),
                              ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: s.j,
                    decoration: const InputDecoration(
                      labelText: 'Judul bagian',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: s.i,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Isi materi (boleh beberapa baris)',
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Panduan',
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

  Widget _pdfAttachment(String name, int sizeBytes) => Row(
    children: [
      const Icon(Icons.picture_as_pdf, color: cRed),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 11, color: cInk),
        ),
      ),
      Text(
        sizeBytes <= 0 ? '' : '${(sizeBytes / 1024).toStringAsFixed(0)} KB',
        style: GoogleFonts.poppins(fontSize: 9, color: cMuted),
      ),
    ],
  );
}
