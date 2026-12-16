import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/monitoring_service.dart';

const _dark = Color(0xFF2B2559);
const _accent = Color(0xFF6B6BF7);
const _light = Color(0xFFEDEFF9);

class AdminAttendanceSettings extends StatefulWidget {
  const AdminAttendanceSettings({super.key});

  @override
  State<AdminAttendanceSettings> createState() =>
      _AdminAttendanceSettingsState();
}

class _AdminAttendanceSettingsState extends State<AdminAttendanceSettings> {
  final _service = MonitoringService();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _radius = TextEditingController();
  final _start = TextEditingController();
  final _end = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _service.attendanceSettings();
      if (!mounted) return;
      setState(() {
        _lat.text = (d['latitude'] as num).toString();
        _lng.text = (d['longitude'] as num).toString();
        _radius.text = (d['radiusMeters'] as num).toString();
        _start.text = d['startTime'].toString();
        _end.text = d['endTime'].toString();
        _loadError = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Gagal memuat pengaturan absensi: $e';
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    _radius.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final latitude = double.tryParse(_lat.text.trim());
    final longitude = double.tryParse(_lng.text.trim());
    final radius = int.tryParse(_radius.text.trim());
    final startTime = _start.text.trim();
    final endTime = _end.text.trim();
    final timePattern = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
    final startParts = timePattern.hasMatch(startTime)
        ? startTime.split(':').map(int.parse).toList()
        : null;
    final endParts = timePattern.hasMatch(endTime)
        ? endTime.split(':').map(int.parse).toList()
        : null;
    final validRange =
        startParts != null &&
        endParts != null &&
        (startParts[0] * 60 + startParts[1]) < (endParts[0] * 60 + endParts[1]);
    if (latitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude == null ||
        longitude < -180 ||
        longitude > 180 ||
        radius == null ||
        radius <= 0 ||
        !validRange) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Periksa koordinat, radius, dan jadwal (format HH:mm; jam mulai harus sebelum jam selesai).',
          ),
          backgroundColor: Color(0xFFE5484D),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.saveAttendanceSettings(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radius,
        startTime: startTime,
        endTime: endTime,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi dan jadwal absensi berhasil disimpan'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan pengaturan absensi: $e'),
          backgroundColor: const Color(0xFFE5484D),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _light,
      appBar: AppBar(
        backgroundColor: _dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Lokasi & Jadwal Absensi',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _loading = true);
                        _load();
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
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
                        controller: _lat,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Latitude',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _lng,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _radius,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Radius (meter)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _start,
                        decoration: const InputDecoration(
                          labelText: 'Jam mulai, contoh 07:30',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _end,
                        decoration: const InputDecoration(
                          labelText: 'Jam selesai, contoh 09:00',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _saving ? 'Menyimpan...' : 'Simpan Pengaturan',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ),
    );
  }
}
