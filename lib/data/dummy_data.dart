import '../models/skema.dart';

/// Fallback offline / pratinjau. Sumber data utama aplikasi adalah Firestore
/// (kelola lewat Admin Panel → Kelola Skema). File ini tidak dipakai oleh
/// halaman siswa/admin yang sudah terhubung Firestore.
class DummyData {
  static SkemaUnit _u(
    String tahap,
    String kode,
    String nama,
    List<String> poin, {
    List<String> kolom = const [],
    List<List<String>> baris = const [],
  }) => SkemaUnit(
    tahap: tahap,
    kode: kode,
    nama: nama,
    poin: poin,
    tabelKolom: kolom,
    tabelBaris: baris,
  );

  static const _t1 = 'Tahap I — Perencanaan & Persiapan';
  static const _t2 = 'Tahap II — Implementasi';
  static const _t3 = 'Tahap III — Pengujian & Dokumentasi';

  static List<Skema> get skemaList => [
    Skema(
      id: 'p4-spK-km-25-4-2-1',
      kode: 'KM.25.4.2.1',
      nama: 'Implementasi Jaringan LAN (UKK Paket 4)',
      level: 'UKK 2025/2026',
      deskripsi: 'Soal Praktik Kejuruan Teknik Komputer dan Jaringan — Ujian Kompetensi Keahlian Tahun Pelajaran 2025/2026, Paket 4.',
      colorHex: '#2196F3',
      iconName: 'settings_ethernet',
      alokasiWaktu: '8 Jam',
      bentukSoal: 'Penugasan Perorangan',
      judulTugas: 'Implementasi Jaringan LAN',
      skenario:
          'Anda ditugaskan sebagai Junior Technical Support di sebuah perusahaan yang baru saja membuka cabang kecil dengan 8 karyawan. '
          'Perusahaan membutuhkan instalasi jaringan lokal (LAN) untuk mendukung kegiatan operasional. '
          'Rancang dan implementasikan jaringan tersebut sesuai kebutuhan berikut:\n'
          '1. Terdapat 1 server, 2 switch, 8 komputer karyawan, dan 1 printer jaringan.\n'
          '2. Semua perangkat harus dapat saling berkomunikasi dalam satu jaringan.\n'
          '3. Gunakan pengalamatan IP dengan subnet mask yang sesuai.\n'
          '4. Kabel jaringan yang digunakan adalah UTP Cat 5e/6.',
      petunjukUmum: const [
        'Periksalah dengan teliti dokumen soal ujian praktik yang terdiri dari 3 halaman.',
        'Periksalah peralatan dan bahan yang dibutuhkan.',
        'Gunakan peralatan utama dan peralatan keselamatan kerja yang telah disediakan.',
        'Gunakan peralatan sesuai dengan SOP (Standard Operating Procedure).',
        'Bekerjalah dengan memperhatikan petunjuk Penguji.',
      ],
      peralatan: const [
        [
          'PC Client/Laptop',
          'OS Open Source/Close Source; Dual Core; RAM 4GB/256GB; NIC 10/100Mbps; monitor 14"',
          '5 unit',
          '',
        ],
        ['Switch', 'Minimal 8 port interface', '2 unit', ''],
        ['Kabel UTP', 'Cat 5e/6', '100 meter', ''],
        ['Konektor RJ-45', 'Cat 5e/6', '20 pcs', ''],
        ['Crimping Tool', 'Mendukung konektor RJ45', '2 buah', ''],
        ['Cable Tester', 'Mendukung kabel UTP dan konektor RJ45', '2 buah', ''],
        ['Printer', 'Network capable', '1 unit', ''],
        ['Koneksi Internet', 'Minimal 5 Mbps', '1 ISP', ''],
        ['ATK', 'Ballpoint', '5 pcs', ''],
      ],
      units: [
        _u(_t1, 'LANGKAH 1', 'Analisis Kebutuhan', [
          'Baca soal dengan teliti.',
          'Identifikasi jumlah dan jenis perangkat sesuai topologi yang diberikan.',
          'Tentukan kebutuhan kabel dan aksesoris.',
        ]),
        _u(
          _t1,
          'LANGKAH 2',
          'Buat Daftar Peralatan',
          [
            'Buat tabel daftar peralatan dengan spesifikasi lengkap disesuaikan kondisi sekolah.',
          ],
          kolom: ['No', 'Nama Peralatan', 'Jumlah', 'Spesifikasi Minimal'],
          baris: [
            ['1', 'Router', '1', '4 port LAN, support DHCP'],
            ['2', 'Switch', '2', '8 port 10/100/1000 Mbps'],
            ['3', 'Kabel UTP', '10 meter', 'Cat 5e/6'],
            ['4', 'Konektor RJ-45', '10 buah', 'Standard'],
            ['5', 'Server', '1', 'Dual core, 4GB RAM'],
            ['6', 'Komputer', '8', 'Windows/Linux, NIC 100 Mbps'],
            ['7', 'Printer', '1', 'Network capable'],
          ],
        ),
        _u(_t1, 'LANGKAH 3', 'Rancang Topologi', [
          'Gambar diagram topologi star berdasarkan gambar kerja yang diberikan.',
        ]),
        _u(_t2, 'LANGKAH 4', 'Pasang Kabel Jaringan', [
          'Siapkan alat.',
          'Kupas jacket kabel.',
          'Urutkan kabel sesuai standar T568B.',
          'Potong rata ujung kabel.',
          'Masukkan ke connector RJ-45.',
          'Lakukan crimping dengan tekanan cukup.',
          'Lakukan pengujian kabel dengan LAN tester.',
          'Sesuaikan kabel yang harus dibuat sesuai kebutuhan (straight-through T568B).',
        ]),
        _u(
          _t2,
          'LANGKAH 5',
          'Rancang Pengalamatan IP',
          [
            'Buat tabel alokasi IP berdasarkan topologi/gambar kerja: IP Host, IP Network, IP Broadcast, Netmask, IP Gateway.',
          ],
          kolom: [
            'Nama Perangkat',
            'IP Host (Address)',
            'IP Network',
            'IP Broadcast',
            'Netmask',
            'IP Gateway',
          ],
        ),
        _u(_t2, 'LANGKAH 6', 'Konfigurasi Perangkat', [
          'Masukkan alamat IP pada perangkat sesuai tabel pengalamatan.',
        ]),
        _u(_t2, 'LANGKAH 7', 'Menghubungkan Perangkat Jaringan', [
          'Hubungkan semua perangkat sesuai gambar kerja yang diberikan.',
          'Periksa indikator lampu pada perangkat switch dan PC.',
          'Pastikan semua kabel terpasang dengan baik.',
        ]),
        _u(_t3, 'LANGKAH 8', 'Testing Konektivitas', [
          'Dari PC1, buka Command Prompt.',
          'Test ping ke Server.',
          'Test ping ke Printer.',
          'Test ping antar PC.',
        ]),
        _u(_t3, 'LANGKAH 9', 'Troubleshooting', [
          'Ping antar perangkat tidak berhasil atau gagal.',
          'PC tidak bisa melakukan ping ke server.',
        ]),
        _u(_t3, 'LANGKAH 10', 'Hasil yang Diharapkan', [
          'Hasil instalasi baik: kabel rapi dan semua perangkat saling terhubung.',
          'Hasil ping yang sukses.',
          'Semua konfigurasi IP benar.',
        ]),
      ],
      unitSelesai: 0,
      status: 'Belum Dimulai',
      createdAt: DateTime(2026, 1, 1),
    ),
  ];
}
