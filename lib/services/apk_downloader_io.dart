import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

Future<String> downloadUpdateApk(String url) async {
  final client = http.Client();
  File? file;
  try {
    final response = await client.send(
      http.Request('GET', Uri.parse(url))
        ..headers['Accept'] = 'application/vnd.android.package-archive',
    );
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Gagal mengunduh APK (HTTP ${response.statusCode}).',
      );
    }

    final directory = await getTemporaryDirectory();
    file = File('${directory.path}${Platform.pathSeparator}ukk-update.apk');
    if (await file.exists()) await file.delete();
    await response.stream.pipe(file.openWrite());
    if (await file.length() == 0) {
      throw const FormatException('File APK yang diunduh kosong.');
    }
    return file.path;
  } catch (_) {
    if (file != null && await file.exists()) await file.delete();
    rethrow;
  } finally {
    client.close();
  }
}
