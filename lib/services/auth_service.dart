import 'package:cloud_firestore/cloud_firestore.dart';

class AuthUser {
  final String username;
  final String name;
  final String role;
  final String nisn;
  final String kelas;

  const AuthUser({
    required this.username,
    required this.name,
    required this.role,
    this.nisn = '',
    this.kelas = '',
  });
}

class AuthService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _endsWithDotZero(String value) =>
      value.trim().toLowerCase().endsWith('.0');

  Future<void> cleanupDotZeroUsers() async {
    final users = await _db.collection('users').get();
    for (final doc in users.docs) {
      final data = doc.data();
      final username = (data['username'] ?? doc.id).toString();
      final nisn = (data['nisn'] ?? data['nis'] ?? '').toString();
      if (_endsWithDotZero(doc.id) ||
          _endsWithDotZero(username) ||
          _endsWithDotZero(nisn)) {
        await doc.reference.delete();
      }
    }

    final students = await _db.collection('siswa').get();
    for (final doc in students.docs) {
      final data = doc.data();
      final nisn = (data['nisn'] ?? data['nis'] ?? doc.id).toString();
      if (_endsWithDotZero(doc.id) || _endsWithDotZero(nisn)) {
        await doc.reference.delete();
      }
    }
  }

  Future<void> seedDefaultUsers() async {
    final configRef = _db.collection('app_config').doc('bootstrap');
    final config = await configRef.get();
    if (config.exists && config.data()?['initialSeedCompleted'] == true) {
      return;
    }

    final users = await _db.collection('users').limit(1).get();
    if (users.docs.isEmpty) {
      await _db.collection('users').doc('admin').set({
        'username': 'admin',
        'password': 'admin123',
        'name': 'Administrator',
        'role': 'admin',
        'nisn': '',
        'kelas': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _db.collection('users').doc('guru').set({
        'username': 'guru',
        'password': 'guru123',
        'name': 'Guru',
        'role': 'guru',
        'nisn': '',
        'kelas': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await configRef.set({
      'initialSeedCompleted': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<AuthUser?> login({
    required String username,
    required String password,
  }) async {
    final u = username.trim().toLowerCase();
    final p = password.trim();
    if (u.isEmpty || p.isEmpty) return null;

    try {
      final directUser = await _db.collection('users').doc(u).get();
      if (directUser.exists) {
        final data = directUser.data()!;
        final storedPassword =
            (data['password'] ?? data['password_siswa'] ?? '').toString();
        if (storedPassword == p) {
          final role = (data['role'] ?? '').toString().toLowerCase();
          if (['admin', 'guru', 'siswa'].contains(role)) {
            return AuthUser(
              username: u,
              name: (data['name'] ?? data['nama'] ?? u).toString(),
              role: role,
              nisn: (data['nisn'] ?? (role == 'siswa' ? u : '')).toString(),
              kelas: (data['kelas'] ?? '').toString(),
            );
          }
        }
        return null;
      }

      final snap = await _db
          .collection('users')
          .where('username', isEqualTo: u)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        final d = snap.docs.first;
        final data = d.data();
        if ((data['password'] ?? '').toString() != p) return null;
        final role = (data['role'] ?? '').toString().toLowerCase();
        if (!['admin', 'guru', 'siswa'].contains(role)) return null;
        return AuthUser(
          username: u,
          name: (data['name'] ?? data['nama'] ?? u).toString(),
          role: role,
          nisn: (data['nisn'] ?? '').toString(),
          kelas: (data['kelas'] ?? '').toString(),
        );
      }

      final directSiswa = await _db.collection('siswa').doc(u).get();
      if (directSiswa.exists) {
        final data = directSiswa.data()!;
        final storedPassword =
            (data['password'] ?? data['password_siswa'] ?? '').toString();
        if (storedPassword == p) {
          return AuthUser(
            username: u,
            name: (data['nama'] ?? data['name'] ?? 'Siswa').toString(),
            role: 'siswa',
            nisn: (data['nisn'] ?? u).toString(),
            kelas: (data['kelas'] ?? '').toString(),
          );
        }
      }

      final siswa = await _db
          .collection('siswa')
          .where('nisn', isEqualTo: u)
          .limit(1)
          .get();
      if (siswa.docs.isNotEmpty) {
        final data = siswa.docs.first.data();
        final storedPassword =
            (data['password'] ?? data['password_siswa'] ?? '').toString();
        if (storedPassword != p) return null;
        return AuthUser(
          username: u,
          name: (data['nama'] ?? 'Siswa').toString(),
          role: 'siswa',
          nisn: u,
          kelas: (data['kelas'] ?? '').toString(),
        );
      }
    } catch (_) {}

    return null;
  }

  Future<void> logout() async {}
}
