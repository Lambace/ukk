import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const _dark = Color(0xFF2B2559);
const _accent = Color(0xFF6B6BF7);
const _light = Color(0xFFEDEFF9);
const _ink = Color(0xFF3B3663);
const _muted = Color(0xFFA7AAC9);
const _red = Color(0xFFE5484D);
const _green = Color(0xFF4CAF50);

class AdminUsers extends StatefulWidget {
  const AdminUsers({super.key});

  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  final _db = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream;
  String _roleFilter = 'Semua';

  static const _roleFilters = ['Semua', 'admin', 'guru', 'siswa'];

  @override
  void initState() {
    super.initState();
    _usersStream = _db.collection('users').snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _roleFilter = 'Semua';
    });
    _searchFocusNode.unfocus();
  }

  Future<void> _deleteUser({
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    final role = (data['role'] ?? '').toString().toLowerCase();
    final name = (data['name'] ?? data['nama'] ?? docId).toString();
    final nisn = (data['nisn'] ?? '').toString().trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengguna'),
        content: Text(
          'Hapus $name dari database? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final batch = _db.batch();
      batch.delete(_db.collection('users').doc(docId));
      if (role == 'siswa') {
        final siswaId = nisn.isNotEmpty ? nisn : docId;
        final studentDocs = await _db.collection('siswa').get();
        for (final studentDoc in studentDocs.docs) {
          final studentData = studentDoc.data();
          final studentNisn =
              (studentData['nisn'] ?? studentData['nis'] ?? studentDoc.id)
                  .toString()
                  .trim();
          final studentName = (studentData['nama'] ?? studentData['name'] ?? '')
              .toString()
              .trim();
          if (studentNisn == siswaId ||
              studentDoc.id == siswaId ||
              studentNisn == docId ||
              studentName == name) {
            batch.delete(studentDoc.reference);
          }
        }

        batch.delete(_db.collection('attendance_devices').doc(siswaId));
        batch.delete(_db.collection('attendance_devices').doc(docId));

        final attendanceDocs = await _db.collection('absensi').get();
        for (final attendanceDoc in attendanceDocs.docs) {
          final attendanceData = attendanceDoc.data();
          final attendanceNisn = (attendanceData['nisn'] ?? '')
              .toString()
              .trim();
          final attendanceName = (attendanceData['nama'] ?? '')
              .toString()
              .trim();
          if (attendanceNisn == siswaId ||
              attendanceNisn == docId ||
              attendanceNisn == nisn ||
              attendanceName == name) {
            batch.delete(attendanceDoc.reference);
          }
        }
      }
      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name berhasil dihapus dari database'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pengguna: $e'),
          backgroundColor: _red,
        ),
      );
    }
  }

  Future<void> _saveUser({
    required String username,
    required String password,
    required String name,
    required String role,
    String nisn = '',
    String kelas = '',
    String oldNisn = '',
    String oldUsername = '',
    bool isEdit = false,
  }) async {
    final u = username.trim().toLowerCase();
    if (u.isEmpty || password.trim().isEmpty) return;
    await _db.collection('users').doc(u).set({
      'username': u,
      'password': password.trim(),
      'name': name.trim().isEmpty ? u : name.trim(),
      'role': role,
      'nisn': nisn.trim(),
      'kelas': kelas.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final oldU = oldUsername.trim().toLowerCase();
    if (isEdit && oldU.isNotEmpty && oldU != u) {
      await _db.collection('users').doc(oldU).delete();
    }

    if (role == 'siswa') {
      if (isEdit &&
          oldNisn.trim().isNotEmpty &&
          oldNisn.trim() != nisn.trim()) {
        await _db.collection('siswa').doc(oldNisn.trim()).delete();
      }
      await _db
          .collection('siswa')
          .doc(nisn.trim().isEmpty ? u : nisn.trim())
          .set({
            'nisn': nisn.trim().isEmpty ? u : nisn.trim(),
            'nama': name.trim().isEmpty ? u : name.trim(),
            'kelas': kelas.trim(),
            'password': password.trim(),
            'progress': 45,
          }, SetOptions(merge: true));
    } else if (isEdit && oldNisn.trim().isNotEmpty) {
      await _db.collection('siswa').doc(oldNisn.trim()).delete();
    }
  }

  Future<void> _editUser({
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    final usernameController = TextEditingController(
      text: (data['username'] ?? docId).toString(),
    );
    final password = TextEditingController(
      text: (data['password'] ?? '').toString(),
    );
    final name = TextEditingController(
      text: (data['name'] ?? data['nama'] ?? '').toString(),
    );
    final nisn = TextEditingController(text: (data['nisn'] ?? '').toString());
    final kelas = TextEditingController(text: (data['kelas'] ?? '').toString());
    String role = (data['role'] ?? 'siswa').toString();
    final oldUsername = (data['username'] ?? docId).toString();
    final oldNisn = (data['nisn'] ?? '').toString();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Edit Pengguna',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'guru', child: Text('Guru')),
                    DropdownMenuItem(value: 'siswa', child: Text('Siswa')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => role = value ?? role),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (role == 'siswa') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: nisn,
                    decoration: const InputDecoration(
                      labelText: 'NISN',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: kelas,
                    decoration: const InputDecoration(
                      labelText: 'Kelas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (password.text.trim().isEmpty) return;
                final newUsername = usernameController.text
                    .trim()
                    .toLowerCase();
                if (newUsername.isEmpty) return;
                final oldU = oldUsername.trim().toLowerCase();
                if (oldU != newUsername) {
                  final existing = await _db
                      .collection('users')
                      .doc(newUsername)
                      .get();
                  if (existing.exists) {
                    if (!dialogContext.mounted) return;
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('Username sudah digunakan'),
                        backgroundColor: _red,
                      ),
                    );
                    return;
                  }
                }
                await _saveUser(
                  username: newUsername,
                  password: password.text,
                  name: name.text,
                  role: role,
                  nisn: nisn.text,
                  kelas: kelas.text,
                  oldNisn: oldNisn,
                  oldUsername: oldUsername,
                  isEdit: true,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pengguna berhasil diperbarui'),
                    backgroundColor: _green,
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    usernameController.dispose();
    password.dispose();
    name.dispose();
    nisn.dispose();
    kelas.dispose();
  }

  Future<void> _form() async {
    final username = TextEditingController();
    final password = TextEditingController(text: '1234');
    final name = TextEditingController();
    final nisn = TextEditingController();
    final kelas = TextEditingController();
    String role = 'siswa';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Tambah Pengguna',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'guru', child: Text('Guru')),
                    DropdownMenuItem(value: 'siswa', child: Text('Siswa')),
                  ],
                  onChanged: (v) => setDialogState(() => role = v ?? 'siswa'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: username,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (role == 'siswa') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: nisn,
                    decoration: const InputDecoration(
                      labelText: 'NISN',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: kelas,
                    decoration: const InputDecoration(
                      labelText: 'Kelas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (username.text.trim().isEmpty ||
                    password.text.trim().isEmpty) {
                  return;
                }
                await _saveUser(
                  username: username.text,
                  password: password.text,
                  name: name.text,
                  role: role,
                  nisn: nisn.text,
                  kelas: kelas.text,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pengguna berhasil disimpan'),
                    backgroundColor: _green,
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  String _cellValue(dynamic value) {
    if (value == null) return '';
    if (value is TextCellValue) return value.value.text ?? '';
    if (value is IntCellValue) return value.value.toString();
    if (value is DoubleCellValue) {
      final d = value.value;
      return d == d.roundToDouble() ? d.toInt().toString() : d.toString();
    }
    if (value is num) return value.toString();
    return value.toString();
  }

  Future<void> _importExcel() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final bytes = picked.files.first.bytes;
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File Excel tidak dapat dibaca'),
          backgroundColor: _red,
        ),
      );
      return;
    }

    try {
      final excel = Excel.decodeBytes(bytes);
      var imported = 0;
      for (final sheet in excel.tables.values) {
        if (sheet.rows.isEmpty) continue;
        final header = sheet.rows.first;
        final headerText = header
            .map((cell) => _cellValue(cell?.value).trim().toLowerCase())
            .toList();
        final hasExpectedHeader =
            headerText.length >= 3 &&
            (headerText[0].contains('no') || headerText[0].contains('#')) &&
            headerText[1].contains('nis') &&
            headerText[2].contains('nama');
        if (!hasExpectedHeader) continue;

        for (var i = 1; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          String getCell(int index) =>
              index < row.length ? _cellValue(row[index]?.value) : '';
          final nisn = getCell(1).trim();
          final name = getCell(2).trim();
          if (nisn.isEmpty || name.isEmpty) continue;

          final username = name
              .split(RegExp(r'\s+'))
              .first
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9_]'), '');
          if (username.isEmpty) continue;

          await _saveUser(
            username: username,
            password: nisn,
            name: name,
            role: 'siswa',
            nisn: nisn,
            kelas: '',
          );
          imported++;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$imported pengguna berhasil diimport'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal import Excel: $e'),
          backgroundColor: _red,
        ),
      );
    }
  }

  Future<void> _exportExcel() async {
    try {
      final snap = await _db.collection('users').get();
      final excel = Excel.createExcel();
      final sheet = excel['Daftar Siswa'];
      excel.delete('Sheet1');

      sheet.appendRow([
        TextCellValue('No.'),
        TextCellValue('NIS'),
        TextCellValue('Nama Siswa'),
      ]);

      var number = 1;
      var studentCount = 0;
      for (final doc in snap.docs) {
        final d = doc.data();
        final role = (d['role'] ?? '').toString().toLowerCase();
        if (role != 'siswa') continue;
        sheet.appendRow([
          IntCellValue(number),
          TextCellValue((d['nisn'] ?? d['username'] ?? doc.id).toString()),
          TextCellValue((d['name'] ?? d['nama'] ?? '').toString()),
        ]);
        number++;
        studentCount++;
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Gagal membuat file Excel');

      String? path;
      if (kIsWeb) {
        path = await FilePicker.platform.saveFile(
          dialogTitle: 'Simpan Format Pengguna',
          fileName: 'format_daftar_siswa.xlsx',
          bytes: Uint8List.fromList(bytes),
          type: FileType.custom,
          allowedExtensions: ['xlsx'],
        );
      } else {
        try {
          path = await const MethodChannel('app/export')
              .invokeMethod<String>('saveExcel', {
                'fileName': 'format_daftar_siswa.xlsx',
                'bytes': Uint8List.fromList(bytes),
              });
        } on MissingPluginException {
          throw Exception(
            'Fitur penyimpanan Android belum aktif. Jalankan ulang aplikasi.',
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            path == null
                ? 'Ekspor dibatalkan'
                : '$studentCount siswa berhasil diekspor',
          ),
          backgroundColor: path == null ? _accent : _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal ekspor Excel: $e'),
          backgroundColor: _red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _light,
      appBar: AppBar(
        backgroundColor: _dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Kelola Pengguna',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _usersStream,
        builder: (context, snap) {
          final users = snap.data?.docs ?? [];
          final query = _searchController.text.trim().toLowerCase();
          final filteredUsers = users.where((doc) {
            final data = doc.data();
            final role = (data['role'] ?? '-').toString().toLowerCase();
            final matchesRole = _roleFilter == 'Semua' || role == _roleFilter;
            if (!matchesRole) return false;
            if (query.isEmpty) return true;
            final name = (data['name'] ?? data['nama'] ?? '')
                .toString()
                .toLowerCase();
            final username = (data['username'] ?? doc.id)
                .toString()
                .toLowerCase();
            final nisn = (data['nisn'] ?? '').toString().toLowerCase();
            return name.contains(query) ||
                username.contains(query) ||
                nisn.contains(query);
          }).toList();
          int roleCount(String role) => filteredUsers.where((doc) {
            final data = doc.data();
            return (data['role'] ?? '').toString().toLowerCase() == role;
          }).length;
          final allCount = filteredUsers.length;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _form,
                        icon: const Icon(Icons.person_add),
                        label: Text(
                          'Tambah',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          maximumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _importExcel,
                        icon: const Icon(Icons.file_upload),
                        label: Text(
                          'Import',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _green,
                          minimumSize: const Size.fromHeight(48),
                          maximumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _exportExcel,
                        icon: const Icon(Icons.file_download),
                        label: Text(
                          'Ekspor',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _accent,
                          minimumSize: const Size.fromHeight(48),
                          maximumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Total: $allCount',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: _ink,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Admin: ${roleCount('admin')}',
                            style: GoogleFonts.poppins(
                              color: _muted,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            'Guru: ${roleCount('guru')}',
                            style: GoogleFonts.poppins(
                              color: _muted,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            'Siswa: ${roleCount('siswa')}',
                            style: GoogleFonts.poppins(
                              color: _muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const ValueKey('admin_users_search'),
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Cari nama, username, atau NISN',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _roleFilter,
                                isExpanded: true,
                                items: _roleFilters
                                    .map(
                                      (role) => DropdownMenuItem(
                                        value: role,
                                        child: Text(
                                          role == 'Semua'
                                              ? 'Semua role'
                                              : role == 'admin'
                                              ? 'Admin'
                                              : role == 'guru'
                                              ? 'Guru'
                                              : 'Siswa',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: _ink,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _roleFilter = value);
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _resetFilters,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reset'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _accent,
                            minimumSize: const Size(96, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredUsers.isEmpty
                    ? Center(
                        child: Text(
                          'Pengguna tidak ditemukan',
                          style: GoogleFonts.poppins(color: _muted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: filteredUsers.length,
                        itemBuilder: (context, i) {
                          final d = filteredUsers[i].data();
                          final role = (d['role'] ?? '-').toString();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _accent.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Icon(
                                    role == 'admin'
                                        ? Icons.admin_panel_settings
                                        : role == 'guru'
                                        ? Icons.school
                                        : Icons.person,
                                    color: _accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (d['name'] ??
                                                d['nama'] ??
                                                d['username'])
                                            .toString(),
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.bold,
                                          color: _ink,
                                        ),
                                      ),
                                      Text(
                                        '${d['username']} • ${role.toUpperCase()}'
                                        '${role == 'siswa' ? ' • ${d['nisn'] ?? ''}' : ''}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: _muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit, color: _accent),
                                  onPressed: () => _editUser(
                                    docId: filteredUsers[i].id,
                                    data: d,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus',
                                  icon: const Icon(Icons.delete, color: _red),
                                  onPressed: () => _deleteUser(
                                    docId: filteredUsers[i].id,
                                    data: d,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
