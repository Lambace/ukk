import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cbt.dart';

class CbtService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<CbtExam>> streamExams() =>
      _db.collection('cbt').snapshots().map((s) {
        final list = s.docs
            .map((d) => CbtExam.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => a.mulai.compareTo(b.mulai));
        return list;
      });

  Stream<List<CbtResult>> streamHasil(String nisn) => _db
      .collection('hasil_cbt')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => CbtResult.fromFirestore(d.data(), d.id)).toList(),
      );

  Future<CbtResult?> hasilSaya(String examId, String nisn) async {
    final d = await _db.collection('hasil_cbt').doc('${nisn}_$examId').get();
    if (!d.exists) return null;
    return CbtResult.fromFirestore(d.data()!, d.id);
  }

  Future<CbtResult> submitExam({
    required CbtExam exam,
    required String nisn,
    required String nama,
    required Map<String, int> jawaban,
  }) async {
    int benar = 0;
    for (final q in exam.soal) {
      if (jawaban[q.id] == q.jawabanBenar) benar++;
    }
    final total = exam.soal.length;
    final nilai = total == 0 ? 0 : ((benar / total) * 100).round();
    final id = '${nisn}_${exam.id}';
    final data = {
      'examId': exam.id,
      'nisn': nisn,
      'nama': nama,
      'benar': benar,
      'total': total,
      'nilai': nilai,
      'jawaban': jawaban,
      'submittedAt': FieldValue.serverTimestamp(),
    };
    await _db.collection('hasil_cbt').doc(id).set(data);
    return CbtResult(
      id: id,
      examId: exam.id,
      nisn: nisn,
      nama: nama,
      benar: benar,
      total: total,
      nilai: nilai,
      jawaban: jawaban,
      submittedAt: DateTime.now(),
    );
  }

  Future<void> createExam(CbtExam e) async {
    await _db.collection('cbt').add(e.toFirestore());
  }

  Future<void> updateExam(String id, Map<String, dynamic> data) async {
    await _db.collection('cbt').doc(id).update(data);
  }

  Future<void> deleteExam(String id) async {
    await _db.collection('cbt').doc(id).delete();
  }

  Map<String, dynamic> _q(String id, String p, List<String> o, int j) => {
    'id': id,
    'pertanyaan': p,
    'opsi': o,
    'jawabanBenar': j,
  };

  Future<bool> seedIfEmpty() async {
    final cek = await _db.collection('cbt').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    final now = DateTime.now();
    final batch = _db.batch();

    batch.set(_db.collection('cbt').doc(), {
      'judul': 'Administrasi Server',
      'deskripsi': 'Ujian kompetensi layanan jaringan: DNS, SSH, dan web server pada Linux.',
      'iconName': 'dns',
      'colorHex': '#2196F3',
      'mulai': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
      'durasiMenit': 45,
      'kkm': 75,
      'createdAt': Timestamp.now(),
      'soal': [
        _q(
          'q1',
          'Perintah Linux untuk menampilkan alamat IP antarmuka jaringan adalah…',
          ['ip address show', 'netstat -r', 'ls -la', 'df -h'],
          0,
        ),
        _q(
          'q2',
          'Layanan yang menerjemahkan nama domain menjadi alamat IP disebut…',
          ['DHCP', 'DNS', 'FTP', 'SMTP'],
          1,
        ),
        _q('q3', 'Port default yang digunakan oleh SSH adalah…', [
          '21',
          '80',
          '22',
          '443',
        ], 2),
        _q('q4', 'Perintah untuk memasang paket pada Debian/Ubuntu adalah…', [
          'apt install',
          'rpm -e',
          'chkconfig',
          'systemctl stop',
        ], 0),
        _q('q5', 'File konfigurasi utama Apache pada Debian berada di…', [
          '/etc/hosts',
          '/var/www/html',
          '/etc/passwd',
          '/etc/apache2/apache2.conf',
        ], 3),
      ],
    });

    batch.set(_db.collection('cbt').doc(), {
      'judul': 'Teknologi Jaringan',
      'deskripsi': 'Dasar jaringan: model OSI, subnetting, VLAN, dan perangkat jaringan.',
      'iconName': 'router',
      'colorHex': '#6B6BF7',
      'mulai': Timestamp.fromDate(now.add(const Duration(days: 3))),
      'durasiMenit': 60,
      'kkm': 75,
      'createdAt': Timestamp.now(),
      'soal': [
        _q('q1', 'Lapisan OSI yang bertugas menentukan rute paket adalah…', [
          'Data Link',
          'Network',
          'Transport',
          'Session',
        ], 1),
        _q('q2', 'Jumlah host usable pada subnet /26 adalah…', [
          '30',
          '62',
          '126',
          '254',
        ], 1),
        _q(
          'q3',
          'Kabel untuk menghubungkan dua perangkat sejenis (switch–switch) adalah…',
          ['Straight-through', 'Rollover', 'Cross-over', 'Coaxial'],
          2,
        ),
        _q(
          'q4',
          'Teknologi yang memisahkan jaringan fisik menjadi beberapa jaringan logis adalah…',
          ['VPN', 'VLAN', 'NAT', 'QoS'],
          1,
        ),
        _q('q5', 'Protokol yang digunakan oleh perintah ping adalah…', [
          'TCP',
          'UDP',
          'ICMP',
          'ARP',
        ], 2),
      ],
    });

    batch.set(_db.collection('cbt').doc(), {
      'judul': 'Keamanan Jaringan',
      'deskripsi': 'Konsep keamanan: firewall, enkripsi, dan pengamanan jaringan nirkabel.',
      'iconName': 'security',
      'colorHex': '#E91E63',
      'mulai': Timestamp.fromDate(now.subtract(const Duration(days: 10))),
      'durasiMenit': 30,
      'kkm': 70,
      'createdAt': Timestamp.now(),
      'soal': [
        _q(
          'q1',
          'Perangkat yang menyaring lalu lintas berdasarkan aturan keamanan adalah…',
          ['Switch', 'Firewall', 'Hub', 'Repeater'],
          1,
        ),
        _q('q2', 'Port default yang digunakan HTTPS adalah…', [
          '80',
          '21',
          '443',
          '25',
        ], 2),
        _q(
          'q3',
          'Serangan yang mengelabui pengguna untuk menyerahkan data sensitif disebut…',
          ['DDoS', 'Phishing', 'Sniffing', 'Spoofing'],
          1,
        ),
        _q(
          'q4',
          'Standar keamanan Wi-Fi paling kuat di antara pilihan berikut adalah…',
          ['WEP', 'WPA', 'WPA2', 'WPA3'],
          3,
        ),
        _q(
          'q5',
          'Proses mengubah data menjadi bentuk yang tidak dapat dibaca tanpa kunci disebut…',
          ['Kompresi', 'Enkripsi', 'Fragmentasi', 'Tunneling'],
          1,
        ),
      ],
    });

    await batch.commit();
    return true;
  }
}
