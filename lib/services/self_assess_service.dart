import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/self_assess.dart';

class SelfAssessService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<AssessModule>> streamModules() =>
      _db.collection('self_assess').snapshots().map((s) {
        final list = s.docs
            .map((d) => AssessModule.fromFirestore(d.data(), d.id))
            .toList();
        list.sort((a, b) => a.judul.compareTo(b.judul));
        return list;
      });

  Stream<List<AssessProgress>> streamProgress(String nisn) => _db
      .collection('self_assess_progress')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map(
        (s) => s.docs
            .map((d) => AssessProgress.fromFirestore(d.data(), d.id))
            .toList(),
      );

  Stream<AssessProgress?> streamOne(String nisn, String moduleId) => _db
      .collection('self_assess_progress')
      .doc('${nisn}_$moduleId')
      .snapshots()
      .map(
        (d) => d.exists ? AssessProgress.fromFirestore(d.data()!, d.id) : null,
      );

  Future<void> simpanJawaban({
    required String moduleId,
    required String nisn,
    required Map<String, int> jawaban,
    required List<AssessQuestion> soal,
  }) async {
    var benar = 0;
    for (final q in soal) {
      if (jawaban[q.id] == q.jawabanBenar) benar++;
    }
    await _db.collection('self_assess_progress').doc('${nisn}_$moduleId').set({
      'moduleId': moduleId,
      'nisn': nisn,
      'jawaban': jawaban,
      'benar': benar,
      'total': soal.length,
      'selesai': jawaban.length >= soal.length,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> reset({
    required String moduleId,
    required String nisn,
    required int total,
  }) async {
    await _db.collection('self_assess_progress').doc('${nisn}_$moduleId').set({
      'moduleId': moduleId,
      'nisn': nisn,
      'jawaban': <String, int>{},
      'benar': 0,
      'total': total,
      'selesai': false,
      'attempts': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> createModule(AssessModule m) async {
    await _db.collection('self_assess').add(m.toFirestore());
  }

  Future<void> updateModule(String id, Map<String, dynamic> data) async {
    await _db.collection('self_assess').doc(id).update(data);
  }

  Future<void> deleteModule(String id) async {
    await _db.collection('self_assess').doc(id).delete();
  }

  Future<void> restoreModule(AssessModule m) async {
    await _db.collection('self_assess').doc(m.id).set(m.toFirestore());
  }

  Map<String, dynamic> _q(
    String id,
    String p,
    List<String> o,
    int j,
    String bah,
  ) => {
    'id': id,
    'pertanyaan': p,
    'opsi': o,
    'jawabanBenar': j,
    'pembahasan': bah,
  };

  Future<bool> seedIfEmpty() async {
    final cek = await _db.collection('self_assess').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    final batch = _db.batch();
    final now = Timestamp.now();

    batch.set(_db.collection('self_assess').doc(), {
      'judul': 'Konfigurasi Router Cisco',
      'deskripsi': 'Latihan mandiri perintah dasar IOS: mode konfigurasi, routing, dan penyimpanan konfigurasi.',
      'level': 'Menengah',
      'iconName': 'router',
      'colorHex': '#2196F3',
      'createdAt': now,
      'soal': [
        _q(
          'q1',
          'Perintah untuk masuk ke mode konfigurasi global dari privileged EXEC adalah…',
          [
            'configure terminal',
            'enable',
            'show running-config',
            'interface fa0/0',
          ],
          0,
          'configure terminal (conf t) memindahkan CLI dari privileged EXEC (#) ke global config ((config)#).',
        ),
        _q(
          'q2',
          'Perintah menampilkan tabel routing router adalah…',
          ['show vlan', 'show ip route', 'show interfaces', 'show arp'],
          1,
          'show ip route menampilkan jaringan yang diketahui router beserta next-hop dan administrative distance.',
        ),
        _q(
          'q3',
          'Sintaks yang benar untuk memberi alamat IP pada antarmuka adalah…',
          [
            'ip add 192.168.1.1/24',
            'address ip 192.168.1.1 255.255.255.0',
            'ip address 192.168.1.1 255.255.255.0',
            'set ip 192.168.1.1 mask 24',
          ],
          2,
          'Sintaks IOS: ip address <ip> <mask> pada mode konfigurasi antarmuka, lalu aktifkan dengan no shutdown.',
        ),
        _q(
          'q4',
          'Menyimpan konfigurasi running agar bertahan setelah reload dilakukan dengan…',
          [
            'save config',
            'write memory disk',
            'copy startup-config running-config',
            'copy running-config startup-config',
          ],
          3,
          'copy running-config startup-config (atau write memory) menyalin konfigurasi aktif ke NVRAM.',
        ),
      ],
    });

    batch.set(_db.collection('self_assess').doc(), {
      'judul': 'Instalasi Linux Server',
      'deskripsi': 'Latihan manajemen paket dan layanan systemd pada Debian/Ubuntu server.',
      'level': 'Dasar',
      'iconName': 'dns',
      'colorHex': '#4CAF50',
      'createdAt': now,
      'soal': [
        _q(
          'q1',
          'Perintah memperbarui daftar indeks paket pada Debian adalah…',
          [
            'sudo apt update',
            'sudo apt upgrade',
            'sudo apt install',
            'sudo apt remove',
          ],
          0,
          'apt update menyegarkan indeks paket dari repositori; upgrade baru memasang versi terbaru.',
        ),
        _q(
          'q2',
          'Perintah melihat status layanan SSH adalah…',
          [
            'service ssh show',
            'systemctl status ssh',
            'ssh --status',
            'ps ssh',
          ],
          1,
          'systemctl status ssh menampilkan active state, PID, dan log terbaru unit ssh.service.',
        ),
        _q(
          'q3',
          'Agar layanan SSH otomatis berjalan saat boot, gunakan…',
          [
            'systemctl start ssh',
            'systemctl reload ssh',
            'systemctl enable ssh',
            'systemctl mask ssh',
          ],
          2,
          'enable membuat symlink unit ke target boot; start hanya menjalankan sesi saat ini.',
        ),
        _q(
          'q4',
          'File konfigurasi utama daemon SSH berada di…',
          [
            '/etc/ssh/sshd_config',
            '/etc/ssh/ssh_config',
            '/etc/sshd.conf',
            '/var/ssh/config',
          ],
          0,
          'sshd_config mengatur daemon (server); ssh_config mengatur klien SSH.',
        ),
      ],
    });

    batch.set(_db.collection('self_assess').doc(), {
      'judul': 'Troubleshooting Jaringan',
      'deskripsi': 'Latihan diagnosa bertahap: fisik, IP, routing, hingga DNS.',
      'level': 'Dasar',
      'iconName': 'build',
      'colorHex': '#FF9800',
      'createdAt': now,
      'soal': [
        _q(
          'q1',
          'Ping 127.0.0.1 berhasil tetapi ping gateway gagal. Kemungkinan terbesar adalah…',
          [
            'Masalah kabel/NIC atau konfigurasi IP lokal',
            'DNS server mati',
            'Web server down',
            'Firewall internet',
          ],
          0,
          'Loopback berhasil berarti stack TCP/IP sehat; kegagalan ke gateway menunjuk lapisan fisik/alamat lokal.',
        ),
        _q(
          'q2',
          'Perintah untuk melihat jalur hop menuju tujuan adalah…',
          ['ping', 'tracert', 'nslookup', 'netstat'],
          1,
          'tracert (Windows) / traceroute (Linux) menampilkan tiap hop beserta latensinya.',
        ),
        _q(
          'q3',
          'Nama domain gagal diakses tetapi ping alamat IP berhasil. Yang perlu diperiksa adalah…',
          ['Konfigurasi DNS', 'Kabel UTP', 'VLAN trunk', 'Subnet mask'],
          0,
          'Konektivitas IP sehat berarti resolusi nama yang bermasalah: cek server DNS dan resolver klien.',
        ),
        _q(
          'q4',
          'Lampu link pada NIC mati. Langkah pertama yang paling tepat adalah…',
          [
            'Ganti DNS',
            'Restart browser',
            'Update OS',
            'Periksa kabel dan port switch',
          ],
          3,
          'Lampu link mati adalah gejala lapisan 1: mulai dari kabel, konektor, dan port switch.',
        ),
      ],
    });

    batch.set(_db.collection('self_assess').doc(), {
      'judul': 'Keamanan Jaringan',
      'deskripsi': 'Latihan konsep firewall, serangan umum, dan praktik pengamanan dasar.',
      'level': 'Menengah',
      'iconName': 'security',
      'colorHex': '#E91E63',
      'createdAt': now,
      'soal': [
        _q(
          'q1',
          'Fungsi utama firewall pada jaringan adalah…',
          [
            'Menyaring lalu lintas berdasarkan aturan',
            'Mempercepat koneksi',
            'Mengompresi data',
            'Menerjemahkan domain',
          ],
          0,
          'Firewall mengizinkan atau menolak paket menurut rule sumber, tujuan, port, dan protokol.',
        ),
        _q(
          'q2',
          'Serangan yang membanjiri layanan hingga tidak dapat diakses pengguna sah disebut…',
          ['Phishing', 'DDoS', 'Sniffing', 'Spoofing'],
          1,
          'Distributed Denial of Service memakai banyak sumber untuk menghabiskan kapasitas layanan.',
        ),
        _q(
          'q3',
          'Praktik kata sandi admin yang paling aman adalah…',
          [
            'Panjang, unik, dan diganti berkala',
            'Nama sekolah ditambah tahun',
            'Sama untuk semua perangkat',
            'Ditulis di catatan tempel monitor',
          ],
          0,
          'Panjang + unik + rotasi berkala mempersempit jendela serangan brute-force dan credential reuse.',
        ),
        _q(
          'q4',
          'Keunggulan utama WPA3 dibanding WPA2 adalah…',
          [
            'Proteksi brute-force offline lebih kuat melalui SAE',
            'Kecepatan transfer dua kali lipat',
            'Tidak memerlukan kata sandi',
            'Kompatibel dengan semua perangkat lama',
          ],
          0,
          'SAE (Simultaneous Authentication of Equals) menggantikan handshake PSK yang rentan offline cracking.',
        ),
      ],
    });

    await batch.commit();
    return true;
  }
}
