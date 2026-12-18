import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mydocs_app/models/monitoring.dart';

void main() {
  group('AbsensiRecord.fromFirestore', () {
    test('menggunakan timestamp lama jika tanggal tidak tersedia', () {
      final record = AbsensiRecord.fromFirestore({
        'nisn': 1234567890,
        'nama': '  Siswa Uji  ',
        'status': 'alpha',
        'catatan': 'Izin',
        'timestamp': Timestamp.fromDate(DateTime(2026, 12, 18, 8, 30)),
      }, 'legacy');

      expect(record.nisn, '1234567890');
      expect(record.nama, 'Siswa Uji');
      expect(record.status, 'Alfa');
      expect(fmtTanggal(record.tanggal), '2026-12-18');
    });

    test('normalisasi status dan NISN', () {
      expect(normalizeNisn(' 001234 '), '001234');
      expect(normalizeAbsensiStatus('sakit'), 'Sakit');
      expect(normalizeAbsensiStatus('alpa'), 'Alfa');
      expect(normalizeAbsensiStatus('tidak diketahui'), 'Hadir');
    });
  });
}
