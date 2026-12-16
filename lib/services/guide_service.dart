import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/guide.dart';

class GuideService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Stream<List<Guide>> streamGuides() =>
      _db.collection('guide').snapshots().map((s) {
        final list = s.docs
            .map((d) => Guide.fromFirestore(d.data(), d.id))
            .toList();
        if (!list.any((guide) => guide.id == 'konfigurasi-dasar-mikrotik')) {
          list.add(
            Guide.fromFirestore(
              _konfigurasiDasarData(),
              'konfigurasi-dasar-mikrotik',
            ),
          );
        }
        list.sort((a, b) => a.judul.compareTo(b.judul));
        return list;
      });

  Stream<Set<String>> streamSelesai(String nisn) => _db
      .collection('guide_progress')
      .where('nisn', isEqualTo: nisn)
      .snapshots()
      .map(
        (s) => s.docs.map((d) => (d.data()['guideId'] ?? '') as String).toSet(),
      );

  Future<bool> toggleSelesai(String guideId, String nisn) async {
    final ref = _db.collection('guide_progress').doc('${nisn}_$guideId');
    final d = await ref.get();
    if (d.exists) {
      await ref.delete();
      return false;
    }
    await ref.set({
      'nisn': nisn,
      'guideId': guideId,
      'selesaiAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  Future<void> createGuide(Guide g, {PlatformFile? pdfFile}) async {
    final ref = _db.collection('guide').doc();
    final data = g.toFirestore();
    if (pdfFile != null) {
      data.addAll(await _uploadPdf(ref.id, pdfFile));
    }
    data['createdAt'] = FieldValue.serverTimestamp();
    await ref.set(data);
  }

  Future<void> updateGuide(
    String id,
    Map<String, dynamic> data, {
    PlatformFile? pdfFile,
    bool removePdf = false,
  }) async {
    if (pdfFile != null) {
      data.addAll(await _uploadPdf(id, pdfFile));
    } else if (removePdf) {
      data.addAll({
        'pdfUrl': FieldValue.delete(),
        'pdfFileName': FieldValue.delete(),
        'pdfStoragePath': FieldValue.delete(),
        'pdfSizeBytes': FieldValue.delete(),
      });
    }
    await _db.collection('guide').doc(id).update(data);
  }

  Future<void> deleteGuide(String id) async {
    await _db.collection('guide').doc(id).delete();
  }

  Future<Map<String, dynamic>> _uploadPdf(
    String guideId,
    PlatformFile file,
  ) async {
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Isi file PDF tidak tersedia. Pilih ulang file PDF.');
    }
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'guide_pdf/$guideId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    final ref = _storage.ref().child(path);
    await ref.putData(bytes, SettableMetadata(contentType: 'application/pdf'));
    return {
      'pdfUrl': await ref.getDownloadURL(),
      'pdfFileName': file.name,
      'pdfStoragePath': path,
      'pdfSizeBytes': file.size,
    };
  }

  Future<void> ensureKonfigurasiDasar() async {
    final ref = _db.collection('guide').doc('konfigurasi-dasar-mikrotik');
    final existing = await ref.get();
    if (existing.exists) return;

    await ref.set({
      ..._konfigurasiDasarData(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Map<String, dynamic> _konfigurasiDasarData() => {
    'judul': 'Konfigurasi Dasar',
    'kategori': 'Jaringan Dasar',
    'deskripsi': 'Panduan konfigurasi awal MikroTik melalui Winbox, mulai dari reset hingga menguji koneksi WAN.',
    'level': 'Dasar',
    'iconName': 'router',
    'colorHex': '#2196F3',
    'estimasiMenit': 30,
    'createdAt': Timestamp.now(),
    'sections': [
      _s(
        'Reset konfigurasi',
        'Di Winbox buka System > Reset Configuration. Centang No Default Configuration, pilih Reset Configuration, lalu konfirmasi OK. Reset menghapus konfigurasi lama; pastikan perangkat memang siap dikonfigurasi ulang.',
      ),
      _s(
        'Atur identity router',
        'Buka System > Identity, isi Name dengan RB_NAMA (ganti NAMA sesuai identitas perangkat), lalu pilih Apply dan OK. Identity membantu membedakan router di Winbox.',
      ),
      _s(
        'Buat akun super admin',
        'Buka System > Users > Users > Add. Isi Name dengan nama akun, Group dengan full, lalu isi dan konfirmasi password. Pilih Apply dan OK. Gunakan password kuat; password pada dokumen sumber hanya contoh dan jangan dipakai untuk perangkat sebenarnya.',
      ),
      _s(
        'Ubah nama interface',
        'Pada menu Interface, klik dua kali interface yang akan diubah dan sesuaikan namanya, misalnya ether1_WAN, ether2_HUB_A, dan ether3_HUB_B. Catat interface fisik mana yang terhubung ke WAN. Setelah akun admin baru dibuat, keluar dari Winbox lalu login kembali menggunakan akun tersebut.',
      ),
      _s(
        'Konfigurasi alamat IP WAN',
        'Untuk IP statis, buka IP > Addresses > Add. Isi Address dengan IP WAN dan prefix dari jaringan, misalnya x.x.x.x/24, lalu pilih interface WAN dan klik Apply > OK. Nama interface pada dokumen sumber berbeda antara ether1_WAN dan ether5_WAN; gunakan interface WAN yang benar pada perangkat Anda. Uji dengan ping ke gateway melalui New Terminal.',
      ),
      _s(
        'Atur default gateway',
        'Buka IP > Routes > Add, isi Gateway dengan alamat gateway dari ISP, lalu Apply > OK. Di New Terminal, ping alamat DNS untuk memastikan router dapat menjangkau jaringan luar.',
      ),
      _s(
        'Atur DNS server',
        'Buka IP > DNS. Isi Servers dengan 8.8.8.8 dan aktifkan Allow Remote Requests hanya jika router perlu melayani permintaan DNS dari jaringan lokal. Klik Apply > OK. Uji dengan membuka System > Packages > Check for Updates dan pastikan pemeriksaan tidak error.',
      ),
      _s(
        'Alternatif: gunakan DHCP Client',
        'Jika ISP memberikan alamat secara otomatis, buka IP > DHCP Client > Add. Pilih interface WAN dan aktifkan Use Peer DNS, Use Peer NTP, serta Add Default Route, lalu Apply > OK. DHCP memberikan IP secara dinamis sehingga alamat WAN tidak selalu dapat ditentukan; akses dari sisi WAN dapat menjadi lebih sulit.',
      ),
    ],
  };

  Map<String, dynamic> _s(String j, String i) => {'judul': j, 'isi': i};

  Future<bool> seedIfEmpty() async {
    final cek = await _db.collection('guide').limit(1).get();
    if (cek.docs.isNotEmpty) return false;
    final batch = _db.batch();
    final now = Timestamp.now();

    batch.set(_db.collection('guide').doc(), {
      'judul': 'Crimping Kabel UTP Straight-Through',
      'kategori': 'Jaringan Dasar',
      'deskripsi': 'Langkah praktis membuat kabel jaringan straight-through standar T568B beserta pengujiannya.',
      'level': 'Dasar',
      'iconName': 'cable',
      'colorHex': '#2196F3',
      'estimasiMenit': 10,
      'createdAt': now,
      'sections': [
        _s(
          'Alat & Bahan',
          'Kabel UTP Cat5e/Cat6, konektor RJ-45, tang crimping, stripper, dan cable tester. Panjang maksimal satu segmen kabel adalah 100 meter.',
        ),
        _s(
          'Urutan Warna T568B',
          'Putih-oranye, oranye, putih-hijau, biru, putih-biru, hijau, putih-cokelat, cokelat. Urutan ini dipakai pada kedua ujung kabel straight-through.',
        ),
        _s(
          'Langkah Crimping',
          '1. Kupas jaket kabel ±2 cm.\n2. Urutkan inti sesuai T568B lalu ratakan.\n3. Masukkan ke RJ-45 hingga ujung inti menyentuh pin.\n4. Crimp dengan tang hingga terkunci.\n5. Ulangi pada ujung kedua dengan urutan sama.',
        ),
        _s(
          'Pengujian',
          'Gunakan cable tester: lampu 1–8 harus menyala berurutan pada kedua sisi. Jika ada yang mati atau tertukar, potong dan crimp ulang.',
        ),
      ],
    });

    batch.set(_db.collection('guide').doc(), {
      'judul': 'Dasar Subnetting IPv4',
      'kategori': 'Jaringan Dasar',
      'deskripsi': 'Memahami network, host, prefix, dan cara menghitung subnet dengan cepat.',
      'level': 'Menengah',
      'iconName': 'network_check',
      'colorHex': '#6B6BF7',
      'estimasiMenit': 15,
      'createdAt': now,
      'sections': [
        _s(
          'Konsep Network & Host',
          'Alamat IPv4 terdiri dari bagian network dan host yang dipisahkan subnet mask. Prefix /24 berarti 24 bit pertama adalah network.',
        ),
        _s(
          'Prefix Umum',
          '/24 = 254 host\n/25 = 126 host\n/26 = 62 host\n/27 = 30 host\n/28 = 14 host\n/30 = 2 host (link point-to-point)',
        ),
        _s(
          'Contoh Perhitungan',
          'Network 192.168.10.0/26 memiliki rentang host 192.168.10.1 – 192.168.10.62 dan broadcast 192.168.10.63. Blok subnet berikutnya dimulai di 192.168.10.64.',
        ),
        _s(
          'Tips Cepat',
          'Jumlah host = 2^(32−prefix) − 2. Hafalkan blok ajaib: 256 − oktet mask yang relevan, misal mask 255.255.255.192 → blok 64.',
        ),
      ],
    });

    batch.set(_db.collection('guide').doc(), {
      'judul': 'Instalasi Web Server Apache di Debian',
      'kategori': 'Administrasi Server',
      'deskripsi': 'Panduan memasang dan menguji Apache2 beserta virtual host sederhana di Debian 12.',
      'level': 'Menengah',
      'iconName': 'dns',
      'colorHex': '#4CAF50',
      'estimasiMenit': 20,
      'createdAt': now,
      'sections': [
        _s(
          'Persiapan',
          'Debian 12 dengan akses root/sudo dan koneksi internet. Perbarui indeks paket: sudo apt update.',
        ),
        _s(
          'Instalasi Apache',
          'sudo apt install apache2 -y\nsudo systemctl enable --now apache2\nsudo systemctl status apache2',
        ),
        _s(
          'Virtual Host',
          'Buat /etc/apache2/sites-available/tkj.conf berisi ServerName tkj.local dan DocumentRoot /var/www/tkj, lalu aktifkan: sudo a2ensite tkj.conf && sudo systemctl reload apache2.',
        ),
        _s(
          'Pengujian',
          'Buat /var/www/tkj/index.html lalu akses http://alamat-server dari browser klien. Pastikan firewall mengizinkan port 80/443.',
        ),
      ],
    });

    batch.set(_db.collection('guide').doc(), {
      'judul': 'Mengamankan Jaringan Nirkabel',
      'kategori': 'Keamanan Jaringan',
      'deskripsi': 'Langkah hardening access point: kredensial, enkripsi, dan monitoring klien.',
      'level': 'Menengah',
      'iconName': 'security',
      'colorHex': '#E91E63',
      'estimasiMenit': 12,
      'createdAt': now,
      'sections': [
        _s(
          'Ganti Kredensial Default',
          'Ubah username/password admin router/AP dan matikan remote management dari sisi WAN.',
        ),
        _s(
          'Pilih WPA2/WPA3',
          'Gunakan WPA2-PSK (AES) minimal atau WPA3 bila didukung. Hindari WEP dan WPA-TKIP yang sudah tidak aman.',
        ),
        _s(
          'SSID & MAC Filtering',
          'Ganti SSID default dan aktifkan MAC filtering sebagai lapisan tambahan — bukan pengganti enkripsi.',
        ),
        _s(
          'Monitoring',
          'Periksa daftar klien terhubung secara berkala dan perbarui firmware AP untuk menambal celah keamanan.',
        ),
      ],
    });

    batch.set(_db.collection('guide').doc(), {
      'judul': 'Troubleshooting Koneksi Jaringan',
      'kategori': 'Troubleshooting',
      'deskripsi':
          'Alur diagnosa masalah koneksi dari lapisan fisik hingga DNS.',
      'level': 'Dasar',
      'iconName': 'build',
      'colorHex': '#FF9800',
      'estimasiMenit': 12,
      'createdAt': now,
      'sections': [
        _s(
          'Identifikasi Gejala',
          'Tentukan apakah masalah total (semua situs) atau parsial (satu layanan), sejak kapan terjadi, dan perangkat mana yang terdampak.',
        ),
        _s(
          'Periksa Fisik',
          'Cek lampu link pada NIC/switch, kondisi kabel, dan daya perangkat. Ganti kabel yang rusak atau longgar.',
        ),
        _s(
          'Perintah Diagnostik',
          'ipconfig /all (Windows) atau ip a (Linux)\nping 127.0.0.1 → ping gateway → ping 8.8.8.8 → ping google.com\ntracert/traceroute untuk melihat titik putus.',
        ),
        _s(
          'Eskalasi',
          'Jika ping IP berhasil tetapi nama domain gagal, periksa DNS. Dokumentasikan hasil dan eskalasi ke administrator bila di luar kewenangan.',
        ),
      ],
    });

    await batch.commit();
    return true;
  }
}
