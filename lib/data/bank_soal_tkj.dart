import 'dart:math';

import '../models/soal_tkj.dart';

final bankSoalTkj = <SoalTkj>[
  _pg(
    'tkj-reset',
    'Reset MikroTik tanpa konfigurasi bawaan dilakukan dengan...',
    'Reset Configuration',
    'No Default Configuration=Yes',
    [
      'Keep Configuration',
      'System > Identity',
      'No Default Configuration=Yes',
      'IP > DNS',
    ],
    'System > Reset Configuration',
  ),
  _pg(
    'tkj-id',
    'Nama identity router pada UKK adalah...',
    'Identity',
    'RB_NAMA',
    ['RB-NAMA', 'RB_NAMA', 'ROUTER_NAMA', 'MIKROTIK'],
    'System > Identity',
  ),
  _pg(
    'tkj-user',
    'Grup user yang memberi hak akses penuh adalah...',
    'User',
    'full',
    ['read', 'write', 'full', 'test'],
    'System > Users',
  ),
  _pg(
    'tkj-if1',
    'Interface sambungan WAN adalah...',
    'Interface',
    'ether1_WAN',
    ['ether1_WAN', 'ether2_HUB A', 'ether3_HUB B', 'wlan1'],
    'Interfaces',
  ),
  _pg(
    'tkj-if2',
    'Nama interface ether2 adalah...',
    'Interface',
    'ether2_HUB A',
    ['WAN', 'HUB A', 'HUB B', 'LAN'],
    'Interfaces',
  ),
  _pg(
    'tkj-if3',
    'Nama interface ether3 adalah...',
    'Interface',
    'ether3_HUB B',
    ['WAN', 'HUB A', 'HUB B', 'LAN'],
    'Interfaces',
  ),
  _pg(
    'tkj-ip',
    'Menu penambahan IP WAN beserta /24 adalah...',
    'IP Address',
    'IP > Addresses',
    ['IP > DNS', 'IP > Routes', 'IP > Addresses', 'System > Identity'],
    'IP > Addresses',
  ),
  _pg(
    'tkj-route',
    'Menu penambahan gateway adalah...',
    'Route',
    'IP > Routes',
    ['IP > Addresses', 'IP > Routes', 'IP > DNS', 'System > Packages'],
    'IP > Routes',
  ),
  _pg(
    'tkj-pinggw',
    'Perintah untuk mengecek gateway adalah...',
    'Pengujian',
    'ping gateway',
    ['ping 127.0.0.1', 'ping gateway', 'ping localhost', 'traceroute DNS'],
    'New Terminal',
  ),
  _pg(
    'tkj-pingdns',
    'Alamat IP pengujian konektivitas Internet adalah...',
    'Pengujian',
    '8.8.8.8',
    ['1.1.1.1', '8.8.8.8', '192.168.88.1', '10.10.10.10'],
    'New Terminal',
  ),
  _pg(
    'tkj-dns',
    'Server DNS yang digunakan pada langkah kerja adalah...',
    'DNS',
    '8.8.8.8',
    ['1.1.1.1', '8.8.8.8', '9.9.9.9', '192.168.1.1'],
    'IP > DNS',
  ),
  _pg(
    'tkj-remote',
    'Pengaturan agar MikroTik melayani permintaan DNS dari klien adalah...',
    'DNS',
    'Allow Remote Requests=Yes',
    ['Use Query=True', 'Allow Remote Requests=Yes', 'Dynamic=No', 'Cache=No'],
    'IP > DNS',
  ),
  _pg(
    'tkj-pkg',
    'Menu mengecek pembaruan paket MikroTik adalah...',
    'Package',
    'Check For Updates',
    ['Check For Updates', 'Reset Configuration', 'Supout', 'New Terminal'],
    'System > Packages',
  ),
  _pg(
    'tkj-dhcp',
    'Menu mendapatkan IP otomatis dari ISP adalah...',
    'DHCP',
    'IP > DHCP Client',
    ['IP > DHCP Server', 'IP > DHCP Client', 'IP > Pool', 'IP > Lease'],
    'IP > DHCP Client',
  ),
  _pg(
    'tkj-straight',
    'Kabel untuk menghubungkan PC ke switch/hub adalah...',
    'Crimping',
    'Straight',
    ['Straight', 'Cross', 'Console', 'Coaxial'],
    'Susunan T568B',
  ),
  _pg(
    'tkj-cross',
    'Kabel untuk menghubungkan dua perangkat sejenis adalah...',
    'Crimping',
    'Cross',
    ['Straight', 'Cross', 'Console', 'Fiber'],
    'Susunan T568B',
  ),
  _pg(
    'tkj-t568b',
    'Standar susunan kabel pada LANKA_KERJA adalah...',
    'Crimping',
    'T568B',
    ['T568A', 'T568B', 'T568C', 'Cross-over'],
    'Urutan T568B',
  ),
  SoalTkj(
    pertanyaan: 'Jelaskan urutan reset MikroTik tanpa konfigurasi bawaan!',
    tipe: TipeSoalTkj.essay,
    kategori: 'Reset MikroTik',
    level: LevelTkj.sedang,
    kataKunci: ['System', 'Reset Configuration', 'No Default Configuration'],
  ),
  SoalTkj(
    pertanyaan: 'Jelaskan cara menguji gateway dan Internet pada MikroTik!',
    tipe: TipeSoalTkj.essay,
    kategori: 'Pengujian',
    level: LevelTkj.sedang,
    kataKunci: ['ping', 'gateway', '8.8.8.8'],
  ),
  SoalTkj(
    pertanyaan: 'Cocokkan menu MikroTik berikut!',
    tipe: TipeSoalTkj.pencocokan,
    kategori: 'Pencocokan Menu',
    level: LevelTkj.mudah,
    pasangan: const [
      PasanganTkj('IP Address', 'IP > Addresses'),
      PasanganTkj('Gateway', 'IP > Routes'),
      PasanganTkj('DNS', 'IP > DNS'),
      PasanganTkj('Identity', 'System > Identity'),
    ],
  ),
];

SoalTkj _pg(
  String _,
  String pertanyaan,
  String kategori,
  String answer,
  List<String> options,
  String menu,
) => SoalTkj(
  pertanyaan: pertanyaan,
  tipe: TipeSoalTkj.pilihanGanda,
  kategori: kategori,
  level: LevelTkj.sedang,
  options: options,
  correctIndex: options.indexOf(answer),
  penjelasan: 'Jawaban sesuai langkah kerja pada menu $menu.',
);

List<SoalTkj> paketUkkTkj({int? seed}) {
  final random = seed == null ? Random() : Random(seed);
  final pg =
      bankSoalTkj.where((s) => s.tipe == TipeSoalTkj.pilihanGanda).toList()
        ..shuffle(random);
  final essay = bankSoalTkj.where((s) => s.tipe == TipeSoalTkj.essay).toList()
    ..shuffle(random);
  final cocok = bankSoalTkj
      .where((s) => s.tipe == TipeSoalTkj.pencocokan)
      .toList();
  return [...pg.take(8), ...essay.take(2), ...cocok.take(1)];
}
