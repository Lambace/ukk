import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/guide.dart';
import '../../services/guide_service.dart';
import 'pdf_viewer_screen.dart';

const _dark = Color(0xFF2B2559);
const _accent = Color(0xFF6B6BF7);
const _light = Color(0xFFEDEFF9);
const _ink = Color(0xFF3B3663);
const _muted = Color(0xFFA7AAC9);
const _green = Color(0xFF4CAF50);

class GuideScreen extends StatelessWidget {
  final String studentNisn;

  const GuideScreen({super.key, required this.studentNisn});

  @override
  Widget build(BuildContext context) {
    final service = GuideService();
    return Scaffold(
      backgroundColor: _light,
      appBar: AppBar(
        backgroundColor: _dark,
        foregroundColor: Colors.white,
        title: Text(
          'Panduan Praktik',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Guide>>(
        stream: service.streamGuides(),
        builder: (context, guidesSnapshot) {
          if (guidesSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (guidesSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat panduan: ${guidesSnapshot.error}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(color: _ink),
                ),
              ),
            );
          }
          final guides = guidesSnapshot.data ?? [];
          if (guides.isEmpty) {
            return Center(
              child: Text(
                'Belum ada panduan dari guru.',
                style: GoogleFonts.poppins(color: _muted),
              ),
            );
          }
          return StreamBuilder<Set<String>>(
            stream: service.streamSelesai(studentNisn),
            builder: (context, progressSnapshot) {
              if (progressSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Gagal memuat progres panduan: ${progressSnapshot.error}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(color: _ink),
                  ),
                );
              }
              final completed = progressSnapshot.data ?? <String>{};
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_dark, Color(0xFF38316E)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Belajar langkah demi langkah',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buka panduan, ikuti tiap tahap, lalu tandai selesai.',
                          style: GoogleFonts.poppins(
                            color: _muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final guide in guides)
                    _GuideCard(
                      guide: guide,
                      studentNisn: studentNisn,
                      isCompleted: completed.contains(guide.id),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final Guide guide;
  final String studentNisn;
  final bool isCompleted;

  const _GuideCard({
    required this.guide,
    required this.studentNisn,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    color: Colors.white,
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              _GuideDetailScreen(guide: guide, studentNisn: studentNisn),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: guide.color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(guide.icon, color: guide.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guide.judul,
                    style: GoogleFonts.poppins(
                      color: _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${guide.kategori} • ${guide.level} • ${guide.estimasiMenit} menit',
                    style: GoogleFonts.poppins(fontSize: 9, color: _muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    guide.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 10, color: _ink),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${guide.sections.length} langkah${guide.pdfUrl == null ? '' : ' • PDF tersedia'}',
                    style: GoogleFonts.poppins(fontSize: 9, color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              isCompleted ? Icons.check_circle : Icons.chevron_right,
              color: isCompleted ? _green : _muted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _GuideDetailScreen extends StatefulWidget {
  final Guide guide;
  final String studentNisn;

  const _GuideDetailScreen({required this.guide, required this.studentNisn});

  @override
  State<_GuideDetailScreen> createState() => _GuideDetailScreenState();
}

class _GuideDetailScreenState extends State<_GuideDetailScreen> {
  final GuideService _service = GuideService();
  int _currentStep = 0;
  bool _savingCompletion = false;

  Future<void> _toggleCompletion() async {
    setState(() => _savingCompletion = true);
    try {
      await _service.toggleSelesai(widget.guide.id, widget.studentNisn);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan progres: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingCompletion = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    return Scaffold(
      backgroundColor: _light,
      appBar: AppBar(
        backgroundColor: _dark,
        foregroundColor: Colors.white,
        title: Text(
          guide.judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<Set<String>>(
        stream: _service.streamSelesai(widget.studentNisn),
        builder: (context, progressSnapshot) {
          final isCompleted =
              progressSnapshot.data?.contains(guide.id) ?? false;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [guide.color, _dark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _tag(guide.kategori),
                        _tag(guide.level),
                        _tag('${guide.estimasiMenit} menit'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      guide.deskripsi,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    if (guide.pdfUrl != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PdfViewerScreen(
                              url: guide.pdfUrl!,
                              title: guide.pdfFileName ?? guide.judul,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: Text(
                          guide.pdfFileName ?? 'Buka PDF pendukung',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.format_list_numbered, color: _accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Langkah kerja (${guide.sections.length})',
                      style: GoogleFonts.poppins(
                        color: _ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${_currentStep + (guide.sections.isEmpty ? 0 : 1)}/${guide.sections.length}',
                    style: GoogleFonts.poppins(color: _muted, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (guide.sections.isEmpty)
                _sectionCard(
                  'Materi',
                  'Panduan ini belum memiliki langkah kerja.',
                  1,
                )
              else
                Stepper(
                  // ✅ FIX SCROLL: matikan scroll internal Stepper agar gesture
                  // diteruskan ke ListView luar. Tanpa ini, area langkah
                  // "memakan" drag vertikal dan halaman tidak bisa digeser.
                  physics: const NeverScrollableScrollPhysics(),
                  type: StepperType.vertical,
                  currentStep: _currentStep,
                  onStepTapped: (step) => setState(() => _currentStep = step),
                  onStepContinue: () {
                    if (_currentStep < guide.sections.length - 1) {
                      setState(() => _currentStep++);
                    }
                  },
                  onStepCancel: _currentStep > 0
                      ? () => setState(() => _currentStep--)
                      : null,
                  controlsBuilder: (context, details) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        if (_currentStep > 0)
                          OutlinedButton(
                            onPressed: details.onStepCancel,
                            child: const Text('Sebelumnya'),
                          ),
                        const SizedBox(width: 8),
                        if (_currentStep < guide.sections.length - 1)
                          ElevatedButton(
                            onPressed: details.onStepContinue,
                            child: const Text('Berikutnya'),
                          ),
                      ],
                    ),
                  ),
                  steps: [
                    for (var i = 0; i < guide.sections.length; i++)
                      Step(
                        title: Text(
                          guide.sections[i].judul,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        content: _sectionCard(
                          guide.sections[i].judul,
                          guide.sections[i].isi,
                          i + 1,
                        ),
                        isActive: i <= _currentStep,
                        state: i < _currentStep
                            ? StepState.complete
                            : StepState.indexed,
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _savingCompletion ? null : _toggleCompletion,
                  icon: _savingCompletion
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isCompleted
                              ? Icons.undo_rounded
                              : Icons.check_circle_outline,
                        ),
                  label: Text(
                    isCompleted ? 'Batalkan selesai' : 'Tandai panduan selesai',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCompleted ? _dark : _green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionCard(String title, String content, int index) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Langkah $index • $title',
          style: GoogleFonts.poppins(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        SelectableText(
          content,
          style: GoogleFonts.poppins(color: _ink, fontSize: 11, height: 1.6),
        ),
      ],
    ),
  );

  Widget _tag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.17),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: GoogleFonts.poppins(
        color: Colors.white,
        fontSize: 9,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
