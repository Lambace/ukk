import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/bank_soal_tkj.dart';
import '../../models/soal_tkj.dart';
import 'praktik_tkj_screen.dart';

const cDark = Color(0xFF2B2559);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);
const cAccent = Color(0xFF6B6BF7);
const cMuted = Color(0xFFA7AAC9);

class ChatMsg {
  final String text;
  final bool isMe;
  final bool isResult;

  const ChatMsg({
    required this.text,
    required this.isMe,
    this.isResult = false,
  });
}

class WawancaraTkjScreen extends StatefulWidget {
  final List<SoalTkj>? soalList;

  const WawancaraTkjScreen({super.key, this.soalList});

  @override
  State<WawancaraTkjScreen> createState() => _WawancaraTkjScreenState();
}

class _WawancaraTkjScreenState extends State<WawancaraTkjScreen> {
  late final List<SoalTkj> soal;
  final List<ChatMsg> messages = [];
  final ScrollController scroll = ScrollController();
  final TextEditingController ketikC = TextEditingController();
  int index = 0;
  int skor = 0;
  int detik = 600;
  bool isTyping = false;
  bool selesai = false;
  bool sudahJawab = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    soal = widget.soalList ?? paketUkkTkj();
    messages.add(
      const ChatMsg(
        text: "Assalamu'alaikum! Saya penguji UKK TKJ. Kita mulai wawancara ya. Siap?",
        isMe: false,
      ),
    );
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (detik <= 0) {
        timer.cancel();
        _finish();
      } else {
        setState(() => detik--);
      }
    });
    _kirimSoal();
  }

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    ketikC.dispose();
    super.dispose();
  }

  String get timerText =>
      '${(detik ~/ 60).toString().padLeft(2, '0')}:${(detik % 60).toString().padLeft(2, '0')}';

  void _scroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirimSoal() async {
    if (index >= soal.length) {
      _finish();
      return;
    }
    setState(() {
      isTyping = true;
      sudahJawab = false;
      ketikC.clear();
    });
    _scroll();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    final s = soal[index];
    setState(() {
      isTyping = false;
      messages.add(
        ChatMsg(text: '[${s.kategori}]\n${s.pertanyaan}', isMe: false),
      );
    });
    _scroll();
  }

  Future<void> _jawabPG(int i) async {
    if (sudahJawab) return;
    final s = soal[index];
    final benar = i == s.correctIndex;
    setState(() {
      sudahJawab = true;
      messages.add(ChatMsg(text: s.options[i], isMe: true));
      if (benar) skor++;
    });
    _scroll();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      messages.add(
        ChatMsg(
          text: benar
              ? 'Benar! ${s.penjelasan}'
              : 'Belum tepat. Jawaban: ${s.options[s.correctIndex]}\n${s.penjelasan}',
          isMe: false,
          isResult: true,
        ),
      );
    });
    _scroll();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    index++;
    await _kirimSoal();
  }

  Future<void> _jawabEssay() async {
    if (sudahJawab || ketikC.text.trim().isEmpty) return;
    final s = soal[index];
    final jawaban = ketikC.text.trim();
    final cocok = s.kataKunci
        .where((k) => jawaban.toLowerCase().contains(k.toLowerCase()))
        .length;
    final benar = s.kataKunci.isEmpty || cocok >= 2;
    setState(() {
      sudahJawab = true;
      messages.add(ChatMsg(text: jawaban, isMe: true));
      if (benar) skor++;
    });
    _scroll();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      messages.add(
        ChatMsg(
          text: 'Kata kunci terdeteksi: $cocok / ${s.kataKunci.length}',
          isMe: false,
          isResult: true,
        ),
      );
    });
    _scroll();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    index++;
    await _kirimSoal();
  }

  void _finish() {
    if (selesai) return;
    timer?.cancel();
    setState(() {
      selesai = true;
      messages.add(
        ChatMsg(
          text:
              'Wawancara selesai!\nSkor Teori: $skor / ${soal.length}\nLanjut ke Praktik yuk!',
          isMe: false,
          isResult: true,
        ),
      );
    });
    _scroll();
  }

  @override
  Widget build(BuildContext context) {
    final s = index < soal.length ? soal[index] : null;
    return Scaffold(
      backgroundColor: cLight,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
            decoration: const BoxDecoration(
              color: cDark,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: cDark),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wawancara UKK TKJ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Penguji • Online',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    timerText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: LinearProgressIndicator(
              value: soal.isEmpty ? 0 : index / soal.length,
              color: cAccent,
              backgroundColor: Colors.white,
              minHeight: 6,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: messages.length + (isTyping ? 1 : 0),
              itemBuilder: (_, i) {
                if (isTyping && i == messages.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(label: Text('Penguji mengetik...')),
                  );
                }
                final m = messages[i];
                return Align(
                  alignment: m.isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.82,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: m.isMe ? cAccent : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      m.text,
                      style: GoogleFonts.poppins(
                        color: m.isMe ? Colors.white : cInk,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (s != null && !selesai && !isTyping)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.tipe == TipeSoalTkj.pilihanGanda) ...[
                    Text(
                      'Pilih Jawaban:',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(
                      s.options.length,
                      (i) => GestureDetector(
                        onTap: () => _jawabPG(i),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cLight,
                            border: Border.all(color: cAccent),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${String.fromCharCode(65 + i)}. ${s.options[i]}',
                            style: GoogleFonts.poppins(color: cInk),
                          ),
                        ),
                      ),
                    ),
                  ] else if (s.tipe == TipeSoalTkj.essay) ...[
                    Text(
                      'Ketik Jawabanmu (Essay):',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: ketikC,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Jelaskan dengan kata-katamu...',
                        filled: true,
                        fillColor: cLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _jawabEssay,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text(
                        'Kirim Jawaban',
                        style: GoogleFonts.poppins(color: Colors.white),
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Soal Pencocokan - lewati untuk lanjut.',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: cInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        index++;
                        _kirimSoal();
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: cAccent),
                      child: Text(
                        'Lewati & Lanjut',
                        style: GoogleFonts.poppins(color: Colors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (selesai)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PraktikTkjScreen()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cAccent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    'Lanjut ke Praktik',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
