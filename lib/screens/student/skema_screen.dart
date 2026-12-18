import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/skema.dart';
import '../../services/skema_service.dart';
import 'pdf_viewer_screen.dart';

const cDark = Color(0xFF2B2559);
const cDark2 = Color(0xFF38316E);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);
const cGreen = Color(0xFF4CAF50);

class SkemaScreen extends StatefulWidget {
  final String studentNisn;
  const SkemaScreen({super.key, required this.studentNisn});

  @override
  State<SkemaScreen> createState() => _SkemaScreenState();
}

class _SkemaScreenState extends State<SkemaScreen> {
  final SkemaService _service = SkemaService();
  late final Stream<List<Skema>> _skemaStream;
  String _search = '';
  String _filter = 'Semua';
  bool _desc = false;

  @override
  void initState() {
    super.initState();
    _skemaStream = _service.streamSkema();
    _service.upsertP4().catchError((_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final scale = (MediaQuery.of(context).size.width / 380)
        .clamp(0.8, 1.3)
        .toDouble();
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
          'Skema Kompetensi',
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
            onPressed: () => setState(() => _desc = !_desc),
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
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 56, color: cMuted),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat skema',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${snap.error}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 11, color: cMuted),
                    ),
                  ],
                ),
              ),
            );
          }
          var list = (snap.data ?? [])
              .where((s) => s.kode == 'KM.25.4.2.1' || s.kode == 'JUNIOR-TJS')
              .toList();
          final levels = list.map((e) => e.level).toSet().toList()..sort();
          final q = _search.trim().toLowerCase();
          list = list.where((s) {
            final okF = _filter == 'Semua' || s.level == _filter;
            final okQ =
                q.isEmpty ||
                s.nama.toLowerCase().contains(q) ||
                s.kode.toLowerCase().contains(q);
            return okF && okQ;
          }).toList();
          list.sort(
            (a, b) =>
                _desc ? b.kode.compareTo(a.kode) : a.kode.compareTo(b.kode),
          );

          return ListView(
            padding: EdgeInsets.all(16 * scale),
            children: [
              Container(
                padding: EdgeInsets.all(20 * scale),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [cDark2, cDark],
                  ),
                  borderRadius: BorderRadius.circular(20 * scale),
                  boxShadow: [
                    BoxShadow(
                      color: cAccent.withValues(alpha: 0.25),
                      blurRadius: 20 * scale,
                      offset: Offset(0, 8 * scale),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46 * scale,
                      height: 46 * scale,
                      decoration: BoxDecoration(
                        color: cAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12 * scale),
                      ),
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: cAccent,
                        size: 26 * scale,
                      ),
                    ),
                    SizedBox(width: 12 * scale),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sertifikasi TKJ',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 17 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'SMKN 9 Kolaka • ${list.length} skema tersedia',
                            style: GoogleFonts.poppins(
                              color: cMuted,
                              fontSize: 10.5 * scale,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14 * scale),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14 * scale),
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
                  style: GoogleFonts.poppins(fontSize: 12 * scale, color: cInk),
                  decoration: InputDecoration(
                    icon: Icon(
                      Icons.search_rounded,
                      color: cMuted,
                      size: 20 * scale,
                    ),
                    hintText: 'Cari nama atau kode skema…',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 12 * scale,
                      color: cMuted,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              SizedBox(height: 12 * scale),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('Semua', scale),
                    ...levels.map(
                      (l) => Padding(
                        padding: EdgeInsets.only(left: 8 * scale),
                        child: _chip(l, scale),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14 * scale),
              if (list.isEmpty)
                Container(
                  padding: EdgeInsets.all(28 * scale),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16 * scale),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.folder_off_outlined,
                        size: 48 * scale,
                        color: cMuted,
                      ),
                      SizedBox(height: 10 * scale),
                      Text(
                        'Tidak ada skema yang cocok',
                        style: GoogleFonts.poppins(
                          fontSize: 13 * scale,
                          fontWeight: FontWeight.w600,
                          color: cInk,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...list.map((s) => _card(context, s, scale)),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String label, double scale) => GestureDetector(
    onTap: () => setState(() => _filter = label),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.symmetric(
        horizontal: 14 * scale,
        vertical: 7 * scale,
      ),
      decoration: BoxDecoration(
        color: _filter == label ? cAccent : Colors.white,
        borderRadius: BorderRadius.circular(20 * scale),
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
          fontSize: 11 * scale,
          fontWeight: FontWeight.w600,
          color: _filter == label ? Colors.white : cInk,
        ),
      ),
    ),
  );

  Widget _card(BuildContext context, Skema s, double scale) => GestureDetector(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SkemaDetail(skema: s, nisn: widget.studentNisn),
      ),
    ),
    child: Container(
      margin: EdgeInsets.only(bottom: 12 * scale),
      padding: EdgeInsets.all(16 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16 * scale),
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
            width: 50 * scale,
            height: 50 * scale,
            decoration: BoxDecoration(
              color: s.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12 * scale),
            ),
            child: Icon(s.icon, color: s.color, size: 26 * scale),
          ),
          SizedBox(width: 14 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.kode,
                  style: GoogleFonts.poppins(
                    fontSize: 10 * scale,
                    color: cMuted,
                  ),
                ),
                SizedBox(height: 2 * scale),
                Text(
                  s.nama,
                  style: GoogleFonts.poppins(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.bold,
                    color: cInk,
                  ),
                ),
                SizedBox(height: 6 * scale),
                Wrap(
                  spacing: 6 * scale,
                  runSpacing: 4 * scale,
                  children: [
                    _tag(s.level, s.color, scale),
                    _tag('${s.totalUnit} unit kompetensi', cAccent, scale),
                    if (s.pdfFileName != null) _tag('PDF', cRed, scale),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: cMuted, size: 20 * scale),
        ],
      ),
    ),
  );

  Widget _tag(String l, Color c, double scale) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 3 * scale),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(6 * scale),
    ),
    child: Text(
      l,
      style: GoogleFonts.poppins(
        fontSize: 9 * scale,
        color: c,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _SkemaDetail extends StatefulWidget {
  final Skema skema;
  final String nisn;
  const _SkemaDetail({required this.skema, required this.nisn});
  @override
  State<_SkemaDetail> createState() => _SkemaDetailState();
}

class _SkemaDetailState extends State<_SkemaDetail> {
  final SkemaService _service = SkemaService();

  @override
  Widget build(BuildContext context) {
    final scale = (MediaQuery.of(context).size.width / 380)
        .clamp(0.8, 1.3)
        .toDouble();
    final s = widget.skema;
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
          s.kode,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<Map<String, String>>(
        stream: _service.streamPenilaianGuru(widget.nisn, s.id),
        builder: (context, snap) {
          final penilaian = snap.data ?? <String, String>{};
          final rowCount = s.units.fold<int>(
            0,
            (n, u) => n + u.tabelBaris.length,
          );
          final done = penilaian.values
              .where((v) => v == 'K')
              .length
              .clamp(0, rowCount);
          return ListView(
            padding: EdgeInsets.all(16 * scale),
            children: [
              Container(
                padding: EdgeInsets.all(18 * scale),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [cDark2, cDark],
                  ),
                  borderRadius: BorderRadius.circular(18 * scale),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.nama,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6 * scale),
                    Text(
                      s.deskripsi,
                      style: GoogleFonts.poppins(
                        color: cMuted,
                        fontSize: 10.5 * scale,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    Wrap(
                      spacing: 6 * scale,
                      runSpacing: 6 * scale,
                      children: [
                        _meta('Alokasi', s.alokasiWaktu, scale),
                        _meta('Bentuk', s.bentukSoal, scale),
                        _meta(
                          'Tugas',
                          s.judulTugas.isEmpty ? '-' : s.judulTugas,
                          scale,
                        ),
                      ],
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: rowCount == 0 ? 0 : done / rowCount,
                              minHeight: 7 * scale,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation(cGreen),
                            ),
                          ),
                        ),
                        SizedBox(width: 10 * scale),
                        Text(
                          '$done/$rowCount',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 11 * scale,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12 * scale),
              if (s.pdfUrl != null)
                GestureDetector(
                  // PERBAIKAN: buka PDF di dalam aplikasi (tanpa browser)
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PdfViewerScreen(
                        url: s.pdfUrl!,
                        title: s.pdfFileName ?? 'Dokumen skema',
                      ),
                    ),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(14 * scale),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14 * scale),
                      border: Border.all(color: cRed.withValues(alpha: 0.35)),
                      boxShadow: [
                        BoxShadow(
                          color: cShadow.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.picture_as_pdf,
                          color: cRed,
                          size: 28 * scale,
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.pdfFileName ?? 'Dokumen skema',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5 * scale,
                                  fontWeight: FontWeight.w600,
                                  color: cInk,
                                ),
                              ),
                              Text(
                                '${s.pdfSizeLabel} • ketuk untuk membaca di aplikasi',
                                style: GoogleFonts.poppins(
                                  fontSize: 9 * scale,
                                  color: cMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.visibility_rounded,
                          color: cRed,
                          size: 18 * scale,
                        ),
                      ],
                    ),
                  ),
                ),
              if (s.petunjukUmum.isNotEmpty) ...[
                SizedBox(height: 16 * scale),
                _judul('Petunjuk Umum', Icons.info_outline, scale),
                _box(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < s.petunjukUmum.length; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: 6 * scale),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}.',
                                style: GoogleFonts.poppins(
                                  fontSize: 11 * scale,
                                  fontWeight: FontWeight.bold,
                                  color: cAccent,
                                ),
                              ),
                              SizedBox(width: 8 * scale),
                              Expanded(
                                child: Text(
                                  s.petunjukUmum[i],
                                  style: GoogleFonts.poppins(
                                    fontSize: 11 * scale,
                                    color: cInk,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  scale,
                ),
              ],
              if (s.peralatan.isNotEmpty) ...[
                SizedBox(height: 16 * scale),
                _judul(
                  'Daftar Peralatan & Bahan',
                  Icons.handyman_outlined,
                  scale,
                ),
                _tabel(
                  ['Nama Alat/Bahan', 'Spesifikasi Minimal', 'Jumlah', 'Ket.'],
                  s.peralatan,
                  scale,
                ),
              ],
              if (s.skenario.isNotEmpty) ...[
                SizedBox(height: 16 * scale),
                _judul('Soal / Tugas', Icons.assignment_outlined, scale),
                _box(
                  Text(
                    s.skenario,
                    style: GoogleFonts.poppins(
                      fontSize: 11 * scale,
                      color: cInk,
                      height: 1.6,
                    ),
                  ),
                  scale,
                ),
              ],
              SizedBox(height: 16 * scale),
              _judul(
                'Langkah Kerja / Unit Kompetensi',
                Icons.checklist_rounded,
                scale,
              ),
              SizedBox(height: 4 * scale),
              Text(
                'Status K/BK ditentukan oleh guru melalui ceklis FR.IA.01.',
                style: GoogleFonts.poppins(
                  fontSize: 9.5 * scale,
                  color: cMuted,
                ),
              ),
              SizedBox(height: 10 * scale),
              if (s.units.isEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16 * scale),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14 * scale),
                  ),
                  child: Text(
                    'Konten okupasi belum tersedia.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 11 * scale,
                      color: cMuted,
                    ),
                  ),
                ),
              for (var i = 0; i < s.units.length; i++) ...[
                if (i == 0 || s.units[i].tahap != s.units[i - 1].tahap)
                  Padding(
                    padding: EdgeInsets.only(
                      top: i == 0 ? 0 : 10 * scale,
                      bottom: 8 * scale,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12 * scale,
                        vertical: 7 * scale,
                      ),
                      decoration: BoxDecoration(
                        color: cAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10 * scale),
                      ),
                      child: Text(
                        s.units[i].tahap,
                        style: GoogleFonts.poppins(
                          fontSize: 11 * scale,
                          fontWeight: FontWeight.bold,
                          color: cAccent,
                        ),
                      ),
                    ),
                  ),
                _unitTile(s.units[i], i, penilaian, scale),
              ],
              SizedBox(height: 20 * scale),
            ],
          );
        },
      ),
    );
  }

  Widget _meta(String l, String v, double scale) => Container(
    padding: EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 5 * scale),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8 * scale),
    ),
    child: RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$l: ',
            style: GoogleFonts.poppins(fontSize: 9.5 * scale, color: cMuted),
          ),
          TextSpan(
            text: v,
            style: GoogleFonts.poppins(
              fontSize: 9.5 * scale,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _judul(String t, IconData ic, double scale) => Padding(
    padding: EdgeInsets.only(bottom: 8 * scale),
    child: Row(
      children: [
        Icon(ic, color: cAccent, size: 18 * scale),
        SizedBox(width: 8 * scale),
        Expanded(
          child: Text(
            t,
            style: GoogleFonts.poppins(
              fontSize: 13 * scale,
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _box(Widget child, double scale) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(14 * scale),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14 * scale),
      boxShadow: [
        BoxShadow(
          color: cShadow.withValues(alpha: 0.4),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );

  Widget _tabel(List<String> kolom, List<List<String>> baris, double scale) {
    final rows = baris.isEmpty
        ? List.generate(3, (_) => List.filled(kolom.length, ''))
        : baris;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12 * scale),
          boxShadow: [
            BoxShadow(
              color: cShadow.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Table(
          border: TableBorder.all(color: cShadow, width: 0.8),
          defaultColumnWidth: const IntrinsicColumnWidth(),
          children: [
            TableRow(
              decoration: BoxDecoration(color: cAccent.withValues(alpha: 0.12)),
              children: [
                for (final k in kolom)
                  Padding(
                    padding: EdgeInsets.all(8 * scale),
                    child: Text(
                      k,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5 * scale,
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                  ),
              ],
            ),
            for (final r in rows)
              TableRow(
                children: [
                  for (var c = 0; c < kolom.length; c++)
                    Padding(
                      padding: EdgeInsets.all(8 * scale),
                      child: SizedBox(
                        width: c == 0 ? 90 * scale : 110 * scale,
                        child: Text(
                          c < r.length ? r[c] : '',
                          style: GoogleFonts.poppins(
                            fontSize: 9.5 * scale,
                            color: cInk,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _unitTile(
    SkemaUnit u,
    int unitIndex,
    Map<String, String> penilaian,
    double scale,
  ) {
    final unitKompeten =
        u.tabelBaris.isNotEmpty &&
        List.generate(
          u.tabelBaris.length,
          (rowIndex) => penilaian['$unitIndex-$rowIndex'] == 'K',
        ).any((kompeten) => kompeten);
    return Container(
      margin: EdgeInsets.only(bottom: 10 * scale),
      padding: EdgeInsets.all(14 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: cShadow.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: cShadow.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.checklist_rtl, color: cAccent, size: 24 * scale),
              SizedBox(width: 12 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (u.kode.isNotEmpty)
                      Text(
                        u.kode,
                        style: GoogleFonts.poppins(
                          fontSize: 8.5 * scale,
                          color: cMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    Text(
                      u.nama,
                      style: GoogleFonts.poppins(
                        fontSize: 12 * scale,
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8 * scale),
              Tooltip(
                message: unitKompeten
                    ? 'Unit kompetensi: Kompeten'
                    : 'Belum ada butir K pada unit kompetensi ini',
                child: Icon(
                  unitKompeten
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  color: unitKompeten ? cGreen : cMuted,
                  size: 22 * scale,
                ),
              ),
            ],
          ),
          if (u.tabelKolom.isNotEmpty) ...[
            SizedBox(height: 10 * scale),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: const {
                  0: FixedColumnWidth(150),
                  1: FixedColumnWidth(220),
                  2: FixedColumnWidth(120),
                  3: FixedColumnWidth(44),
                  4: FixedColumnWidth(44),
                  5: FixedColumnWidth(70),
                },
                border: TableBorder.all(color: cInk, width: 1),
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFFFA07A)),
                    children: [
                      for (final h in u.tabelKolom)
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            h,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (var r = 0; r < u.tabelBaris.length; r++)
                    TableRow(
                      children: [
                        for (var c = 0; c < u.tabelKolom.length; c++)
                          Padding(
                            padding: const EdgeInsets.all(5),
                            child: c == 3
                                ? Icon(
                                    penilaian['$unitIndex-$r'] == 'K'
                                        ? Icons.check_box
                                        : Icons.check_box_outline_blank,
                                    size: 18,
                                    color: cGreen,
                                  )
                                : c == 4
                                ? Icon(
                                    penilaian['$unitIndex-$r'] == 'BK'
                                        ? Icons.check_box
                                        : Icons.check_box_outline_blank,
                                    size: 18,
                                    color: cRed,
                                  )
                                : Text(
                                    c < u.tabelBaris[r].length
                                        ? u.tabelBaris[r][c]
                                        : '',
                                    style: GoogleFonts.poppins(
                                      fontSize: 8.5,
                                      color: cInk,
                                      height: 1.35,
                                    ),
                                  ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
