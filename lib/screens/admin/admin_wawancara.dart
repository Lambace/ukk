import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/wawancara.dart';
import '../../services/wawancara_service.dart';
import 'admin_bank_soal_tkj_tab.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);
const cPink = Color(0xFFEC407A);
const cGreen = Color(0xFF4CAF50);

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
String _fmt(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year} • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class AdminWawancara extends StatelessWidget {
  const AdminWawancara({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: cLight,
        appBar: AppBar(
          backgroundColor: cDark,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Kelola Wawancara',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          bottom: TabBar(
            indicatorColor: cPink,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            tabs: const [
              Tab(text: 'Jadwal Sesi'),
              Tab(text: 'Penilaian'),
              Tab(text: 'Bank Soal'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_JadwalTab(), _PenilaianTab(), AdminBankSoalTkjTab()],
        ),
      ),
    );
  }
}

// ============================================================================
// TAB JADWAL
// ============================================================================
class _JadwalTab extends StatefulWidget {
  const _JadwalTab();
  @override
  State<_JadwalTab> createState() => _JadwalTabState();
}

class _JadwalTabState extends State<_JadwalTab> {
  final WawancaraService _service = WawancaraService();
  late final Stream<List<WawancaraSession>> _sessionStream;
  String _search = '';
  bool _asc = true;
  bool _selectMode = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _sessionStream = _service.streamSessions();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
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
                      hintText: 'Cari topik atau penguji…',
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        color: cMuted,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _iconBtn(
                _asc ? Icons.arrow_downward : Icons.arrow_upward,
                () => setState(() => _asc = !_asc),
              ),
              _iconBtn(
                _selectMode ? Icons.close : Icons.checklist_rounded,
                () => setState(() {
                  _selectMode = !_selectMode;
                  _selected.clear();
                }),
              ),
              _iconBtn(
                Icons.add,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const _SessionForm()),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<WawancaraSession>>(
            stream: _sessionStream,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: cPink),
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
              list = list
                  .where(
                    (s) =>
                        q.isEmpty ||
                        s.topik.toLowerCase().contains(q) ||
                        s.penguji.toLowerCase().contains(q),
                  )
                  .toList();
              list.sort(
                (a, b) => _asc
                    ? a.mulai.compareTo(b.mulai)
                    : b.mulai.compareTo(a.mulai),
              );
              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.mic_none_rounded,
                        size: 56,
                        color: cMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Belum ada sesi wawancara',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: cInk,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const _SessionForm(),
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(
                          'Buat Sesi',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cPink,
                          foregroundColor: Colors.white,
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
                  final s = list[i];
                  final checked = _selected.contains(s.id);
                  return GestureDetector(
                    onTap: _selectMode
                        ? () => setState(
                            () => checked
                                ? _selected.remove(s.id)
                                : _selected.add(s.id),
                          )
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _SessionForm(session: s),
                            ),
                          ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: checked
                            ? Border.all(color: cPink, width: 1.6)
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
                                color: checked ? cPink : cMuted,
                                size: 20,
                              ),
                            ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: s.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Icon(
                              Icons.person_rounded,
                              color: s.color,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.topik,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: cInk,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.penguji} • ${_fmt(s.mulai)}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: cMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.ruang} • kuota ${s.kuota} • ${s.durasiMenit} menit',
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
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _SessionForm(session: s),
                                ),
                              ),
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
                  'Hapus ${_selected.length} sesi beserta pendaftarannya',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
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
  }

  Widget _iconBtn(IconData i, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: cShadow.withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(i, color: cInk, size: 19),
      ),
    ),
  );

  Future<void> _hapus(WawancaraSession s) async {
    final bookings = await _service.bookingsOf(s.id);
    await _service.deleteSession(s.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Sesi "${s.topik}" dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () => _service.restoreSession(s, bookings),
        ),
      ),
    );
  }

  Future<void> _hapusMassal() async {
    final all = await _service.streamSessions().first;
    final victims = all.where((s) => _selected.contains(s.id)).toList();
    final snapshot = <WawancaraSession, List<WawancaraBooking>>{};
    for (final v in victims) {
      snapshot[v] = await _service.bookingsOf(v.id);
      await _service.deleteSession(v.id);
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
          '${victims.length} sesi dihapus',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: cDark,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: Colors.white,
          onPressed: () async {
            for (final e in snapshot.entries) {
              await _service.restoreSession(e.key, e.value);
            }
          },
        ),
      ),
    );
  }
}

// ============================================================================
// TAB PENILAIAN
// ============================================================================
class _PenilaianTab extends StatefulWidget {
  const _PenilaianTab();
  @override
  State<_PenilaianTab> createState() => _PenilaianTabState();
}

class _PenilaianTabState extends State<_PenilaianTab> {
  final WawancaraService _service = WawancaraService();
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('Semua'),
                ...kWawancaraStatus.map(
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
          child: StreamBuilder<List<WawancaraSession>>(
            stream: _service.streamSessions(),
            builder: (context, ss) {
              final sessions = {for (final s in (ss.data ?? [])) s.id: s};
              return StreamBuilder<List<WawancaraBooking>>(
                stream: _service.streamAllBookings(),
                builder: (context, bs) {
                  if (bs.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: cPink),
                    );
                  }
                  if (bs.hasError)
                    return Center(
                      child: Text(
                        'Error: ${bs.error}',
                        style: GoogleFonts.poppins(color: cInk),
                      ),
                    );
                  var list = bs.data ?? [];
                  if (_filter != 'Semua')
                    list = list.where((b) => b.status == _filter).toList();
                  list.sort((a, b) => b.confirmedAt.compareTo(a.confirmedAt));
                  if (list.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.grading_outlined,
                            size: 56,
                            color: cMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada pendaftaran pada filter ini',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: cInk,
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
                      final b = list[i];
                      final s = sessions[b.sessionId];
                      final color = wawancaraStatusColor(b.status);
                      return GestureDetector(
                        onTap: () => _nilai(b, s),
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
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(21),
                                ),
                                child: Icon(
                                  Icons.person_outline,
                                  color: color,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${b.nama} • ${b.nisn}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: cInk,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s?.topik ?? 'Sesi terhapus',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        color: cMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        wawancaraStatusLabel(b.status),
                                        style: GoogleFonts.poppins(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (b.nilai != null)
                                Text(
                                  '${b.nilai}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: (b.nilai ?? 0) >= 75 ? cGreen : cRed,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.chevron_right,
                                  color: cMuted,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(String label) => GestureDetector(
    onTap: () => setState(() => _filter = label),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _filter == label ? cPink : Colors.white,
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
        label == 'Semua' ? 'Semua' : wawancaraStatusLabel(label),
        style: GoogleFonts.poppins(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: _filter == label ? Colors.white : cInk,
        ),
      ),
    ),
  );

  void _nilai(WawancaraBooking b, WawancaraSession? s) {
    showDialog(
      context: context,
      builder: (_) => _NilaiDialog(booking: b, session: s),
    );
  }
}

class _NilaiDialog extends StatefulWidget {
  final WawancaraBooking booking;
  final WawancaraSession? session;
  const _NilaiDialog({required this.booking, required this.session});
  @override
  State<_NilaiDialog> createState() => _NilaiDialogState();
}

class _NilaiDialogState extends State<_NilaiDialog> {
  final WawancaraService _service = WawancaraService();
  late final TextEditingController _nilai = TextEditingController(
    text: widget.booking.nilai?.toString() ?? '',
  );
  late final TextEditingController _catatan = TextEditingController(
    text: widget.booking.catatanPenguji,
  );
  late String _status = widget.booking.status == 'tidak_hadir'
      ? 'tidak_hadir'
      : 'selesai';
  bool _saving = false;

  @override
  void dispose() {
    _nilai.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = int.tryParse(_nilai.text);
    if (_status == 'selesai' && (n == null || n < 0 || n > 100)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nilai wajib angka 0–100.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cRed,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final before = widget.booking;
    try {
      await _service.penilaian(
        bookingId: before.id,
        nilai: _status == 'selesai' ? n : null,
        catatan: _catatan.text.trim(),
        status: _status,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Penilaian ${before.nama} tersimpan',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: cDark,
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: Colors.white,
            onPressed: () => _service.penilaian(
              bookingId: before.id,
              nilai: before.nilai,
              catatan: before.catatanPenguji,
              status: before.status,
            ),
          ),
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
    final b = widget.booking;
    return AlertDialog(
      title: Text(
        'Penilaian Wawancara',
        style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${b.nama} • ${b.nisn}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: cInk,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              widget.session?.topik ?? 'Sesi terhapus',
              style: GoogleFonts.poppins(fontSize: 11, color: cMuted),
            ),
            if (b.lembar.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Lembar siswa: ${b.lembar}',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: cInk,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Status akhir'),
              items: const [
                DropdownMenuItem(
                  value: 'selesai',
                  child: Text('Selesai • beri nilai'),
                ),
                DropdownMenuItem(
                  value: 'tidak_hadir',
                  child: Text('Tidak hadir'),
                ),
                DropdownMenuItem(
                  value: 'menunggu',
                  child: Text('Kembalikan ke menunggu'),
                ),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
            if (_status == 'selesai') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _nilai,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nilai (0–100)'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _catatan,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Catatan penguji'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: GoogleFonts.poppins()),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _simpan,
          style: ElevatedButton.styleFrom(
            backgroundColor: cPink,
            foregroundColor: Colors.white,
          ),
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  'Simpan',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}

// ============================================================================
// FORM SESI
// ============================================================================
class _SessionForm extends StatefulWidget {
  final WawancaraSession? session;
  const _SessionForm({this.session});
  @override
  State<_SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends State<_SessionForm> {
  final WawancaraService _service = WawancaraService();
  late final TextEditingController _topik = TextEditingController(
    text: widget.session?.topik ?? '',
  );
  late final TextEditingController _penguji = TextEditingController(
    text: widget.session?.penguji ?? '',
  );
  late final TextEditingController _desk = TextEditingController(
    text: widget.session?.deskripsi ?? '',
  );
  late final TextEditingController _ruang = TextEditingController(
    text: widget.session?.ruang ?? 'Ruang Lab TJKT 1',
  );
  late final TextEditingController _durasi = TextEditingController(
    text: (widget.session?.durasiMenit ?? 45).toString(),
  );
  late final TextEditingController _kuota = TextEditingController(
    text: (widget.session?.kuota ?? 10).toString(),
  );
  late DateTime _mulai =
      widget.session?.mulai ?? DateTime.now().add(const Duration(days: 1));
  late String _color = widget.session?.colorHex ?? '#EC407A';
  bool _saving = false;

  final _colors = {
    'Pink': '#EC407A',
    'Ungu': '#6B6BF7',
    'Biru': '#2196F3',
    'Teal': '#26A69A',
    'Oranye': '#FF9800',
    'Hijau': '#4CAF50',
  };

  @override
  void dispose() {
    _topik.dispose();
    _penguji.dispose();
    _desk.dispose();
    _ruang.dispose();
    _durasi.dispose();
    _kuota.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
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
    if (_topik.text.trim().isEmpty) return _pesan('Topik wajib diisi');
    if (_penguji.text.trim().isEmpty) return _pesan('Nama penguji wajib diisi');
    final kuota = int.tryParse(_kuota.text) ?? 0;
    if (kuota < 1) return _pesan('Kuota minimal 1');
    setState(() => _saving = true);
    final s = WawancaraSession(
      id: widget.session?.id ?? '',
      topik: _topik.text.trim(),
      penguji: _penguji.text.trim(),
      deskripsi: _desk.text.trim(),
      mulai: _mulai,
      durasiMenit: int.tryParse(_durasi.text) ?? 45,
      ruang: _ruang.text.trim(),
      kuota: kuota,
      colorHex: _color,
      createdAt: widget.session?.createdAt ?? DateTime.now(),
    );
    try {
      if (widget.session == null) {
        await _service.createSession(s);
      } else {
        await _service.updateSession(
          widget.session!.id,
          s.toFirestore()..remove('createdAt'),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.session == null
                ? 'Sesi wawancara dibuat'
                : 'Sesi diperbarui',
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
    final isEdit = widget.session != null;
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
          isEdit ? 'Edit Sesi' : 'Buat Sesi',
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
                  controller: _topik,
                  decoration: const InputDecoration(
                    labelText: 'Topik wawancara',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _penguji,
                  decoration: const InputDecoration(labelText: 'Nama penguji'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desk,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi / cakupan materi',
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pick,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Jadwal mulai',
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(_mulai),
                          style: GoogleFonts.poppins(fontSize: 13, color: cInk),
                        ),
                        const Icon(Icons.event, color: cPink, size: 20),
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
                        controller: _kuota,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kuota peserta',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ruang,
                  decoration: const InputDecoration(
                    labelText: 'Ruang / tautan pertemuan',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _color,
                  decoration: const InputDecoration(labelText: 'Warna aksen'),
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _simpan,
              style: ElevatedButton.styleFrom(
                backgroundColor: cPink,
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
                      isEdit ? 'Simpan Perubahan' : 'Simpan Sesi',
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
