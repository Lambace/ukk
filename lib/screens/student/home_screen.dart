import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dart:math' as math;

import '../../models/kegiatan.dart';
import '../../models/monitoring.dart';
import '../../models/skema.dart';
import '../../services/app_update_service.dart';
import '../../services/kegiatan_service.dart';
import '../../services/monitoring_service.dart';
import '../../services/skema_service.dart';
import '../login_screen.dart';
import 'skema_screen.dart' show SkemaScreen;
import 'cbt_screen.dart' show CBTScreen;
import 'guide_screen.dart' show GuideScreen;
import 'self_assessment_screen.dart' show SelfAssessScreen;
import 'wawancara_screen.dart' show WawancaraScreen;
import 'monitoring_screen.dart' show MonitoringScreen;

// ============================================================================
// PALET WARNA
// ============================================================================
const cDark = Color(0xFF2B2559);
const cDark2 = Color(0xFF38316E);
const cField = Color(0xFF231E4A);
const cLight = Color(0xFFEDEFF9);
const cTile = Color(0xFFF7F8FD);
const cAccent = Color(0xFF6B6BF7);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cShadow = Color(0xFFD3D7EE);
const cRed = Color(0xFFE5484D);
const double kCurveRadius = 28.0;

// ============================================================================
// KURVA PANEL PUTIH
// ============================================================================
Path _buildWhitePanelPath(Size size) {
  final w = size.width;
  final h = size.height;
  const r = kCurveRadius;
  final path = Path();
  path.moveTo(0, 14);
  path.cubicTo(0, 44, w * 0.14, 56, w * 0.32, 56);
  path.lineTo(w * 0.92, 56);
  path.cubicTo(w * 0.96, 56, w, 80, w, 96);
  path.lineTo(w, h - r);
  path.quadraticBezierTo(w, h, w - r, h);
  path.lineTo(r, h);
  path.quadraticBezierTo(0, h, 0, h - r);
  path.close();
  return path;
}

class _WhitePanelClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _buildWhitePanelPath(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _TopCurveShadowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(
      _buildWhitePanelPath(size),
      Colors.black.withValues(alpha: 0.35),
      16,
      false,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomMenuClipper extends CustomClipper<Path> {
  const _BottomMenuClipper();
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const r = kCurveRadius;
    return Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(0, r, r, r)
      ..lineTo(w - r, r)
      ..quadraticBezierTo(w, r, w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ============================================================================
// PIE CHART (DONUT)
// ============================================================================
class _PieChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double thickness;
  _PieChartPainter({
    required this.values,
    required this.colors,
    required this.thickness,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - thickness / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    double start = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final sweep = (values[i] / total) * 2 * math.pi;
      paint.color = colors[i % colors.length];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter old) => old.values != values;
}

// ============================================================================
// HEADER (logo di-double-tap = masuk Admin)
// ============================================================================
Future<void> _checkForAppUpdate(BuildContext context) async {
  final service = AppUpdateService();
  var loadingDialogShown = false;
  try {
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Expanded(child: Text('Memeriksa pembaruan...')),
            ],
          ),
        ),
      ),
    );
    loadingDialogShown = true;
    final update = await service.checkForUpdate();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    loadingDialogShown = false;

    if (update == null) {
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Aplikasi sudah terbaru'),
          content: const Text('Tidak ada pembaruan yang tersedia.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final shouldUpdate = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pembaruan tersedia'),
        content: Text(
          'Versi ${update.version} tersedia. '
          '${update.isWeb ? 'Muat ulang aplikasi untuk memakai versi terbaru?' : 'Unduh dan pasang sekarang?'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Nanti'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(update.isWeb ? 'Muat ulang' : 'Perbarui'),
          ),
        ],
      ),
    );
    if (shouldUpdate != true || !context.mounted) return;

    if (!update.isWeb) {
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Expanded(child: Text('Mengunduh pembaruan...')),
              ],
            ),
          ),
        ),
      );
      loadingDialogShown = true;
    }
    final installerOpened = await service.installOrReload(update);
    if (!context.mounted) return;
    if (loadingDialogShown) {
      Navigator.of(context, rootNavigator: true).pop();
      loadingDialogShown = false;
    }
    if (!installerOpened) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Perlu izin pemasangan'),
          content: const Text(
            'Aktifkan “Izinkan dari sumber ini” pada pengaturan Android, '
            'kembali ke aplikasi, lalu tekan ikon update lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    if (loadingDialogShown) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    final message = e is UnsupportedError
        ? e.message?.toString() ??
              'Pembaruan belum tersedia untuk perangkat ini.'
        : e is FormatException
        ? 'Informasi pembaruan tidak valid.'
        : 'Tidak dapat memeriksa pembaruan saat ini. Periksa koneksi internet lalu coba lagi.';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pembaruan gagal'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  } finally {
    service.dispose();
  }
}

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            // SizedBox mengunci ukuran logo walau asset gagal dimuat
            child: SizedBox(
              width: 30,
              height: 30,
              child: Image.asset(
                'assets/tkj.png',
                width: 30,
                height: 30,
                errorBuilder: (context, error, stack) => Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: cAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.computer_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: cField,
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          IconButton(
            tooltip: 'Periksa pembaruan',
            onPressed: () => _checkForAppUpdate(context),
            icon: const Icon(
              Icons.system_update_alt_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// LABEL HARI (dipakai kalender) — PERBAIKAN: pakai Expanded
// ============================================================================
class _Weekday extends StatelessWidget {
  final String label;
  final double scale;
  const _Weekday(this.label, this.scale);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 8.5 * scale,
        fontWeight: FontWeight.bold,
        color: cMuted,
      ),
    ),
  );
}

// ============================================================================
// KALENDER (dinamis dari Firestore collection 'kegiatan')
// ============================================================================
class _CalendarCard extends StatefulWidget {
  final double scale;
  final String studentNisn;
  const _CalendarCard({required this.scale, required this.studentNisn});

  @override
  State<_CalendarCard> createState() => _CalendarCardState();
}

class _CalendarCardState extends State<_CalendarCard> {
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final KegiatanService _service = KegiatanService();
  StreamSubscription<List<Kegiatan>>? _sub;
  StreamSubscription<List<AbsensiRecord>>? _attendanceSub;
  List<Kegiatan> _all = [];
  bool _hasAttendedToday = false;
  bool _attendanceLoaded = false;
  String? _attendanceError;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _service.seedIfEmpty().catchError((_) => false);
    _sub = _service.streamKegiatan().listen((v) {
      if (mounted) setState(() => _all = v);
    });
    _listenToAttendance();
  }

  @override
  void didUpdateWidget(covariant _CalendarCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.studentNisn != widget.studentNisn) {
      _attendanceSub?.cancel();
      _attendanceLoaded = false;
      _attendanceError = null;
      _listenToAttendance();
    }
  }

  void _listenToAttendance() {
    _attendanceSub = MonitoringService()
        .streamAbsensi(widget.studentNisn)
        .listen(
          (records) {
            if (!mounted) return;
            final today = fmtTanggal(DateTime.now());
            setState(() {
              _hasAttendedToday = records.any(
                (record) =>
                    fmtTanggal(record.tanggal) == today &&
                    record.status == 'Hadir',
              );
              _attendanceLoaded = true;
              _attendanceError = null;
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _attendanceLoaded = true;
              _attendanceError = error.toString();
            });
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _attendanceSub?.cancel();
    super.dispose();
  }

  DateTime get _base {
    final n = DateTime.now();
    return DateTime(n.year, n.month + _offset, 1);
  }

  List<Kegiatan> _onDay(int day) {
    final b = _base;
    return _all
        .where(
          (k) =>
              k.tanggal.year == b.year &&
              k.tanggal.month == b.month &&
              k.tanggal.day == day,
        )
        .toList();
  }

  void _daySheet(int day, List<Kegiatan> events) {
    final scale = widget.scale;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.all(20 * scale),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${day} ${_months[_base.month - 1]} ${_base.year}',
              style: GoogleFonts.poppins(
                fontSize: 15 * scale,
                fontWeight: FontWeight.bold,
                color: cInk,
              ),
            ),
            SizedBox(height: 12 * scale),
            ...events.map(
              (k) => Container(
                margin: EdgeInsets.only(bottom: 10 * scale),
                padding: EdgeInsets.all(12 * scale),
                decoration: BoxDecoration(
                  color: k.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12 * scale),
                  border: Border.all(color: k.color.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_rounded, color: k.color, size: 20 * scale),
                    SizedBox(width: 10 * scale),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.judul,
                            style: GoogleFonts.poppins(
                              fontSize: 12 * scale,
                              fontWeight: FontWeight.w600,
                              color: cInk,
                            ),
                          ),
                          SizedBox(height: 2 * scale),
                          Text(
                            '${tipeLabel(k.tipe)}${k.deskripsi.isEmpty ? '' : ' • ${k.deskripsi}'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10 * scale,
                              color: cMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 8 * scale),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    final base = _base;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayColor = !_attendanceLoaded || _attendanceError != null
        ? cAccent
        : _hasAttendedToday
        ? const Color(0xFF4CAF50)
        : cRed;
    final leadingEmpty = base.weekday - 1;
    final daysInMonth = DateTime(base.year, base.month + 1, 0).day;
    final monthEvents = _all
        .where(
          (k) => k.tanggal.year == base.year && k.tanggal.month == base.month,
        )
        .toList();
    final tipeBulan = monthEvents.map((k) => k.tipe).toSet().toList();

    return Container(
      padding: EdgeInsets.fromLTRB(
        12 * scale,
        8 * scale,
        12 * scale,
        8 * scale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18 * scale),
        boxShadow: [
          BoxShadow(
            color: cShadow.withValues(alpha: 0.6),
            blurRadius: 12 * scale,
            offset: Offset(0, 5 * scale),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26 * scale,
                height: 26 * scale,
                decoration: BoxDecoration(
                  color: cAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8 * scale),
                ),
                child: Icon(
                  Icons.calendar_today,
                  color: cAccent,
                  size: 14 * scale,
                ),
              ),
              SizedBox(width: 8 * scale),
              Expanded(
                child: Text(
                  '${_months[base.month - 1]} ${base.year}',
                  style: TextStyle(
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.bold,
                    color: cDark,
                  ),
                ),
              ),
              _navBtn(
                Icons.chevron_left,
                scale,
                () => setState(() => _offset--),
              ),
              SizedBox(width: 6 * scale),
              _navBtn(
                Icons.chevron_right,
                scale,
                () => setState(() => _offset++),
              ),
            ],
          ),
          SizedBox(height: 6 * scale),
          // PERBAIKAN: bungkus baris weekday dengan SizedBox agar tinggi terkunci
          SizedBox(
            height: 14 * scale,
            child: Row(
              children: [
                _Weekday('Sen', scale),
                _Weekday('Sel', scale),
                _Weekday('Rab', scale),
                _Weekday('Kam', scale),
                _Weekday('Jum', scale),
                _Weekday('Sab', scale),
                _Weekday('Min', scale),
              ],
            ),
          ),
          SizedBox(height: 2 * scale),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.zero,
              physics: const ClampingScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 2 * scale,
                crossAxisSpacing: 4 * scale,
                childAspectRatio: 1.9, // PERBAIKAN: dari 2.1 jadi 1.9
              ),
              itemCount: leadingEmpty + daysInMonth,
              itemBuilder: (context, index) {
                if (index < leadingEmpty) return const SizedBox();
                final day = index - leadingEmpty + 1;
                final isToday =
                    base.year == today.year &&
                    base.month == today.month &&
                    day == today.day;
                final events = _onDay(day);
                return GestureDetector(
                  onTap: events.isEmpty ? null : () => _daySheet(day, events),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isToday ? todayColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(8 * scale),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 10 * scale,
                            fontWeight: isToday
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isToday ? Colors.white : cDark,
                          ),
                        ),
                        if (events.isNotEmpty)
                          Positioned(
                            bottom: 1,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final k in events.take(2))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    child: Container(
                                      width: 4 * scale,
                                      height: 4 * scale,
                                      decoration: BoxDecoration(
                                        color: isToday ? Colors.white : k.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                if (events.length > 2)
                                  Text(
                                    '+${events.length - 2}',
                                    style: TextStyle(
                                      fontSize: 6.5 * scale,
                                      color: isToday ? Colors.white : cMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 4 * scale),
          Wrap(
            spacing: 8 * scale,
            runSpacing: 4 * scale,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6 * scale,
                    height: 6 * scale,
                    decoration: BoxDecoration(
                      color: todayColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 4 * scale),
                  Tooltip(
                    message: _attendanceError ?? '',
                    child: Text(
                      !_attendanceLoaded
                          ? 'Memuat absensi'
                          : _attendanceError != null
                          ? 'Status absensi tidak tersedia'
                          : _hasAttendedToday
                          ? 'Hari ini • Hadir'
                          : 'Hari ini • Belum absen',
                      style: TextStyle(fontSize: 8 * scale, color: cMuted),
                    ),
                  ),
                ],
              ),
              for (final t in tipeBulan)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6 * scale,
                      height: 6 * scale,
                      decoration: BoxDecoration(
                        color: tipeColor(t),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 4 * scale),
                    Text(
                      tipeLabel(t),
                      style: TextStyle(fontSize: 8 * scale, color: cMuted),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navBtn(IconData ic, double scale, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 24 * scale,
          height: 24 * scale,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F1F8),
            borderRadius: BorderRadius.circular(7 * scale),
          ),
          child: Icon(ic, size: 16 * scale, color: cDark),
        ),
      );
}

// ============================================================================
// HOME SCREEN
// ============================================================================
Future<void> _showAttendanceFailure(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: cRed, size: 52),
          const SizedBox(height: 12),
          Text(
            'Absensi Gagal',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: cInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 12, color: cMuted),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: ElevatedButton.styleFrom(
              backgroundColor: cAccent,
              foregroundColor: Colors.white,
            ),
            child: Text('OK', style: GoogleFonts.poppins()),
          ),
        ),
      ],
    ),
  );
}

class _ChecklistProgress extends StatefulWidget {
  final String nisn;
  final double scale;

  const _ChecklistProgress({required this.nisn, required this.scale});

  @override
  State<_ChecklistProgress> createState() => _ChecklistProgressState();
}

class _ChecklistProgressState extends State<_ChecklistProgress> {
  final SkemaService _service = SkemaService();
  late final Stream<List<Skema>> _skemaStream = _service.streamSkema();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Skema>>(
    stream: _skemaStream,
    builder: (context, skemaSnapshot) {
      if (skemaSnapshot.hasError) {
        return _buildChart(0, 0, 'Gagal memuat skema: ${skemaSnapshot.error}');
      }
      final skema = (skemaSnapshot.data ?? [])
          .where((item) => item.kode == 'KM.25.4.2.1')
          .firstOrNull;
      if (skema == null) {
        return _buildChart(0, 0, 'Skema kompetensi belum tersedia');
      }
      final totalRows = skema.units.fold<int>(
        0,
        (total, unit) => total + unit.tabelBaris.length,
      );
      return StreamBuilder<Map<String, String>>(
        stream: _service.streamPenilaianGuru(widget.nisn, skema.id),
        builder: (context, statusSnapshot) {
          if (statusSnapshot.hasError) {
            return _buildChart(
              0,
              totalRows,
              'Gagal memuat ceklis: ${statusSnapshot.error}',
            );
          }
          final done =
              (statusSnapshot.data?.values
                          .where((status) => status == 'K')
                          .length ??
                      0)
                  .clamp(0, totalRows)
                  .toInt();
          return _buildChart(done, totalRows, '');
        },
      );
    },
  );

  Widget _buildChart(int done, int total, String error) {
    final percentage = total == 0 ? null : (done / total * 100).round();
    return Tooltip(
      message: error,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            painter: _PieChartPainter(
              values: [done.toDouble(), (total - done).toDouble()],
              colors: const [cAccent, Color(0xFF454079)],
              thickness: 10 * widget.scale,
            ),
            child: const SizedBox.expand(),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                percentage == null ? '--' : '$percentage%',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15 * widget.scale,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'KUK',
                style: TextStyle(color: cMuted, fontSize: 7.5 * widget.scale),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceCount extends StatelessWidget {
  final String nisn;
  final double scale;

  const _AttendanceCount({required this.nisn, required this.scale});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<AbsensiRecord>>(
    stream: MonitoringService().streamAbsensi(nisn),
    builder: (context, snapshot) {
      final hadir =
          snapshot.data?.where((record) => record.status == 'Hadir').length ??
          0;
      final label = snapshot.hasError
          ? 'Kehadiran tidak tersedia'
          : snapshot.connectionState == ConnectionState.waiting
          ? 'Memuat kehadiran...'
          : 'Kehadiran: $hadir kali';
      return Tooltip(
        message: snapshot.hasError ? '${snapshot.error}' : '',
        child: Row(
          children: [
            Icon(
              Icons.event_available_rounded,
              color: cMuted,
              size: 12 * scale,
            ),
            SizedBox(width: 5 * scale),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cMuted, fontSize: 9 * scale),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class HomeScreen extends StatelessWidget {
  final String studentName;
  final String studentNisn;
  const HomeScreen({
    super.key,
    this.studentName = 'Ahmad Fauzi',
    this.studentNisn = '0097011284',
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return LayoutBuilder(
      builder: (context, cons) {
        final double scale = (cons.maxWidth / 380).clamp(0.8, 1.3).toDouble();
        const double rise = kCurveRadius;
        final double sideMargin = 24 * scale;

        return Stack(
          children: [
            // [1] Background
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cDark2, cDark],
                  ),
                ),
              ),
            ),

            // [2] Header + search
            Positioned(
              top: topPadding + 12 * scale,
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 * scale),
                child: Column(
                  children: [
                    const Header(),
                    SizedBox(height: 14 * scale),
                    Container(
                      height: 36 * scale,
                      padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                      decoration: BoxDecoration(
                        color: cField,
                        borderRadius: BorderRadius.circular(18 * scale),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Search...',
                            style: TextStyle(
                              color: cMuted,
                              fontSize: 12 * scale,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.search_rounded,
                            color: Colors.white70,
                            size: 16 * scale,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // [3] Kartu belakang
            Positioned(
              top: topPadding + 142 * scale,
              left: sideMargin + 10 * scale,
              right: sideMargin - 8 * scale,
              height: 148 * scale,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF2E2A5E),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(14 * scale),
                    topRight: Radius.circular(32 * scale),
                    bottomLeft: Radius.circular(20 * scale),
                    bottomRight: Radius.circular(20 * scale),
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),

            // [4] Card profil + pie chart
            Positioned(
              top: topPadding + 128 * scale,
              left: sideMargin,
              right: sideMargin,
              height: 180 * scale,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16 * scale,
                  14 * scale,
                  14 * scale,
                  20 * scale,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3A3470), cDark],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(14 * scale),
                    topRight: Radius.circular(32 * scale),
                    bottomLeft: Radius.circular(20 * scale),
                    bottomRight: Radius.circular(20 * scale),
                  ),
                  border: Border.all(color: cAccent.withValues(alpha: 0.35)),
                  boxShadow: [
                    BoxShadow(
                      color: cAccent.withValues(alpha: 0.22),
                      blurRadius: 22 * scale,
                      offset: Offset(0, 8 * scale),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42 * scale,
                                height: 42 * scale,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF231E4A),
                                  borderRadius: BorderRadius.circular(
                                    10 * scale,
                                  ),
                                ),
                                child: Icon(
                                  Icons.person,
                                  color: const Color(0xFFF48FB1),
                                  size: 24 * scale,
                                ),
                              ),
                              SizedBox(width: 12 * scale),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Profil',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16 * scale,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 2 * scale),
                                    Text(
                                      studentName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: cMuted,
                                        fontSize: 10 * scale,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16 * scale),
                          _AttendanceCount(nisn: studentNisn, scale: scale),
                        ],
                      ),
                    ),
                    SizedBox(width: 12 * scale),
                    Container(
                      width: 1,
                      height: 120 * scale,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    SizedBox(width: 12 * scale),
                    SizedBox(
                      width: 100 * scale,
                      child: Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.pie_chart_rounded,
                                color: cAccent,
                                size: 14 * scale,
                              ),
                              SizedBox(width: 4 * scale),
                              Text(
                                'Capaian',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11 * scale,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 6 * scale),
                          Expanded(
                            child: _ChecklistProgress(
                              nisn: studentNisn,
                              scale: scale,
                            ),
                          ),
                          SizedBox(height: 10 * scale),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 5 * scale,
                                height: 5 * scale,
                                decoration: const BoxDecoration(
                                  color: cAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 3 * scale),
                              Text(
                                'K',
                                style: TextStyle(
                                  color: cMuted,
                                  fontSize: 8 * scale,
                                ),
                              ),
                              SizedBox(width: 8 * scale),
                              Container(
                                width: 5 * scale,
                                height: 5 * scale,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF454079),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 3 * scale),
                              Text(
                                'Belum K',
                                style: TextStyle(
                                  color: cMuted,
                                  fontSize: 8 * scale,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // [5] Panel putih + grid menu + kalender
            Positioned(
              top: topPadding + 221 * scale,
              left: 0,
              right: 0,
              bottom: bottomPadding + 64 * scale + kCurveRadius + 8,
              child: Stack(
                children: [
                  CustomPaint(
                    painter: _TopCurveShadowPainter(),
                    child: const SizedBox.expand(),
                  ),
                  ClipPath(
                    clipper: _WhitePanelClipper(),
                    child: Container(
                      color: cLight,
                      padding: EdgeInsets.fromLTRB(
                        20 * scale,
                        62 * scale,
                        20 * scale,
                        12 * scale,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            GridView.count(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10 * scale,
                              mainAxisSpacing: 6 * scale,
                              childAspectRatio:
                                  1.12, // PERBAIKAN: dari 1.35 jadi 1.12
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                _menuTile(
                                  Icons.account_tree,
                                  cAccent,
                                  'Skema',
                                  'Skema',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          SkemaScreen(studentNisn: studentNisn),
                                    ),
                                  ),
                                  scale,
                                ),
                                _menuTile(
                                  Icons.computer,
                                  const Color(0xFF2196F3),
                                  'CBT',
                                  'Ujian',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const CBTScreen(),
                                    ),
                                  ),
                                  scale,
                                ),
                                _menuTile(
                                  Icons.menu_book,
                                  const Color(0xFF4CAF50),
                                  'Guide',
                                  'Panduan',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          GuideScreen(studentNisn: studentNisn),
                                    ),
                                  ),
                                  scale,
                                ),
                                _menuTile(
                                  Icons.fact_check,
                                  const Color(0xFFFF7043),
                                  'Self Assess',
                                  'Mandiri',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SelfAssessScreen(),
                                    ),
                                  ),
                                  scale,
                                ),
                                _menuTile(
                                  Icons.mic,
                                  const Color(0xFFEC407A),
                                  'Wawancara',
                                  'Interview',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const WawancaraScreen(),
                                    ),
                                  ),
                                  scale,
                                ),
                                _menuTile(
                                  Icons.show_chart,
                                  const Color(0xFF26A69A),
                                  'Monitoring',
                                  'Pantau',
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MonitoringScreen(
                                        studentNisn: studentNisn,
                                      ),
                                    ),
                                  ),
                                  scale,
                                ),
                              ],
                            ),
                            SizedBox(height: 8 * scale),
                            SizedBox(
                              height: 220 * scale,
                              child: _CalendarCard(
                                scale: scale,
                                studentNisn: studentNisn,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // [6] Bottom menu
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 64 * scale + bottomPadding + rise,
              child: ClipPath(
                clipper: const _BottomMenuClipper(),
                child: Container(
                  color: Colors.white,
                  padding: EdgeInsets.fromLTRB(
                    8 * scale,
                    rise + 6 * scale,
                    8 * scale,
                    6 * scale + bottomPadding,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.home, color: cAccent, size: 22 * scale),
                            SizedBox(height: 2 * scale),
                            Text(
                              'Beranda',
                              style: TextStyle(
                                fontSize: 10 * scale,
                                color: cAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                          onTap: () async {
                            final svc = MonitoringService();
                            var loadingDialogShown = false;
                            try {
                              unawaited(
                                showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (dialogContext) => PopScope(
                                    canPop: false,
                                    child: AlertDialog(
                                      content: Row(
                                        children: [
                                          const CircularProgressIndicator(),
                                          const SizedBox(width: 20),
                                          Expanded(
                                            child: Text(
                                              'Memeriksa lokasi dan menyimpan absensi...',
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                              loadingDialogShown = true;
                              final result = await svc
                                  .validateAndSubmitAttendance(
                                    nisn: studentNisn,
                                    nama: studentName,
                                  )
                                  .timeout(const Duration(seconds: 30));
                              if (!context.mounted) return;
                              Navigator.of(context, rootNavigator: true).pop();
                              loadingDialogShown = false;
                              if (result['ok'] == true) {
                                await showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (dialogContext) => AlertDialog(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 70,
                                          height: 70,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF4CAF50),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: Colors.white,
                                            size: 44,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'Absensi Berhasil',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: cInk,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Absensi berhasil disimpan',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: cMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    actionsAlignment: MainAxisAlignment.center,
                                    actions: [
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: () =>
                                              Navigator.pop(dialogContext),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: cAccent,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: Text(
                                            'OK',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              } else {
                                await _showAttendanceFailure(
                                  context,
                                  result['message'].toString(),
                                );
                              }
                            } catch (e) {
                              if (!context.mounted) return;
                              if (loadingDialogShown) {
                                Navigator.of(
                                  context,
                                  rootNavigator: true,
                                ).pop();
                              }
                              await _showAttendanceFailure(
                                context,
                                e is TimeoutException
                                    ? 'Proses absensi terlalu lama. Periksa koneksi internet dan coba lagi.'
                                    : 'Gagal absen: $e',
                              );
                            }
                          },
                          child: Container(
                            height: 48 * scale,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [cAccent, Color(0xFF4A4AC8)],
                              ),
                              borderRadius: BorderRadius.circular(24 * scale),
                              boxShadow: [
                                BoxShadow(
                                  color: cAccent.withValues(alpha: 0.45),
                                  blurRadius: 14 * scale,
                                  offset: Offset(0, 6 * scale),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.fingerprint,
                                  color: Colors.white,
                                  size: 20 * scale,
                                ),
                                SizedBox(width: 6 * scale),
                                Text(
                                  'Absen Sekarang',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12 * scale,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _showProfil(context, scale),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person,
                                color: cMuted,
                                size: 22 * scale,
                              ),
                              SizedBox(height: 2 * scale),
                              Text(
                                'Profil',
                                style: TextStyle(
                                  fontSize: 10 * scale,
                                  color: cMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _menuTile(
    IconData icon,
    Color color,
    String label,
    String sub,
    VoidCallback onTap,
    double scale,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64 * scale,
            height: 40 * scale, // PERBAIKAN: dari 46 jadi 40
            decoration: BoxDecoration(
              color: cTile,
              borderRadius: BorderRadius.circular(18 * scale),
              boxShadow: const [
                BoxShadow(
                  color: Colors.white,
                  blurRadius: 8,
                  offset: Offset(-4, -4),
                ),
                BoxShadow(color: cShadow, blurRadius: 10, offset: Offset(4, 5)),
              ],
            ),
            child: Center(
              child: Icon(icon, color: color, size: 24 * scale),
            ),
          ),
          SizedBox(height: 4 * scale),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11 * scale,
              fontWeight: FontWeight.bold,
              color: cInk,
              height: 1.2,
            ),
          ),
          Text(
            sub,
            style: TextStyle(fontSize: 9 * scale, color: cMuted, height: 1.2),
          ),
        ],
      ),
    );
  }

  void _showProfil(BuildContext context, double scale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.all(20 * scale),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 16 * scale),
            Container(
              width: 70 * scale,
              height: 70 * scale,
              decoration: BoxDecoration(
                color: const Color(0xFF231E4A),
                borderRadius: BorderRadius.circular(35 * scale),
                border: Border.all(color: cAccent, width: 2),
              ),
              child: Icon(
                Icons.person,
                color: const Color(0xFFF48FB1),
                size: 36 * scale,
              ),
            ),
            SizedBox(height: 12 * scale),
            Text(
              studentName,
              style: TextStyle(
                fontSize: 16 * scale,
                fontWeight: FontWeight.bold,
                color: cInk,
              ),
            ),
            SizedBox(height: 4 * scale),
            Text(
              'NISN: $studentNisn',
              style: TextStyle(fontSize: 11 * scale, color: cMuted),
            ),
            SizedBox(height: 16 * scale),
            _AttendanceCount(nisn: studentNisn, scale: scale),
            SizedBox(height: 16 * scale),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
                icon: const Icon(Icons.logout, color: Color(0xFFE5484D)),
                label: Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 12 * scale,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFE5484D),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE5484D)),
                  padding: EdgeInsets.symmetric(vertical: 12 * scale),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                ),
              ),
            ),
            SizedBox(height: 8 * scale),
          ],
        ),
      ),
    );
  }
}
