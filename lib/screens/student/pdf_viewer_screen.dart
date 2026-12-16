import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';

const cDark = Color(0xFF2B2559);
const cAccent = Color(0xFF6B6BF7);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cMuted = Color(0xFFA7AAC9);
const cRed = Color(0xFFE5484D);

class PdfViewerScreen extends StatefulWidget {
  final String url;
  final String title;
  const PdfViewerScreen({super.key, required this.url, required this.title});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PdfControllerPinch? _controller;
  String? _error;
  double? _progress;
  int _page = 1;
  int _pages = 0;
  bool _fromCache = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<File?> _cacheFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File(
        '${dir.path}/pdf_cache_${widget.url.hashCode.toRadixString(16)}.pdf',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _progress = null;
    });
    try {
      Uint8List bytes;
      final cache = await _cacheFile();
      if (cache != null && await cache.exists()) {
        bytes = await cache.readAsBytes();
        _fromCache = true;
      } else {
        final res = await http.Request('GET', Uri.parse(widget.url)).send();
        if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
        final total = res.contentLength ?? 0;
        final chunks = <int>[];
        await for (final chunk in res.stream) {
          chunks.addAll(chunk);
          if (total > 0 && mounted)
            setState(() => _progress = chunks.length / total);
        }
        bytes = Uint8List.fromList(chunks);
        if (cache != null) {
          try {
            await cache.writeAsBytes(bytes, flush: true);
          } catch (_) {}
        }
        _fromCache = false;
      }
      final controller = PdfControllerPinch(
        document: PdfDocument.openData(bytes),
      );
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _progress = null;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = '$e';
          _progress = null;
        });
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_pages > 0)
              Text(
                'Halaman $_page / $_pages${_fromCache ? ' • dari cache' : ''}',
                style: GoogleFonts.poppins(color: cMuted, fontSize: 9),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
            onPressed: _load,
          ),
          IconButton(
            icon: const Icon(
              Icons.download_outlined,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => launchUrl(
              Uri.parse(widget.url),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 56, color: cRed),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat PDF',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 11, color: cMuted),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: Text(
                        'Coba lagi',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cAccent,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(widget.url),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(
                        Icons.open_in_new,
                        size: 18,
                        color: cAccent,
                      ),
                      label: Text(
                        'Buka di browser',
                        style: GoogleFonts.poppins(color: cAccent),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _controller == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: cAccent),
                  const SizedBox(height: 14),
                  Text(
                    _progress == null
                        ? 'Mengunduh dokumen…'
                        : 'Mengunduh ${(100 * _progress!).toStringAsFixed(0)}%',
                    style: GoogleFonts.poppins(fontSize: 12, color: cInk),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tersimpan ke cache setelah unduhan pertama',
                    style: GoogleFonts.poppins(fontSize: 10, color: cMuted),
                  ),
                ],
              ),
            )
          : PdfViewPinch(
              controller: _controller!,
              onDocumentLoaded: (doc) =>
                  setState(() => _pages = doc.pagesCount),
              onPageChanged: (p) => setState(() => _page = p),
              onDocumentError: (e) => setState(() => _error = '$e'),
            ),
    );
  }
}
