import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DevelopmentPlaceholderScreen extends StatelessWidget {
  final String title;

  const DevelopmentPlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    const dark = Color(0xFF2B2559);
    const accent = Color(0xFF6B6BF7);
    const light = Color(0xFFEDEFF9);
    const ink = Color(0xFF3B3663);
    const muted = Color(0xFFA7AAC9);

    return Scaffold(
      backgroundColor: light,
      appBar: AppBar(
        backgroundColor: dark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          title,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.construction_rounded,
                  size: 42,
                  color: accent,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Halaman sedang dalam pengembangan',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Konten untuk halaman ini akan tersedia pada pembaruan berikutnya.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: muted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
