import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'apk_downloader.dart';

const _githubReleaseApi =
    'https://api.github.com/repos/Lambace/ukk/releases/latest';
const _updateChannel = MethodChannel('app/update');
const _webVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);
const _webBuildNumber = int.fromEnvironment(
  'APP_BUILD_NUMBER',
  defaultValue: 1,
);

class AppUpdateInfo {
  final String version;
  final int buildNumber;
  final String downloadUrl;
  final bool isWeb;

  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.downloadUrl,
    required this.isWeb,
  });
}

class AppUpdateService {
  final http.Client _client;

  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  Future<AppUpdateInfo?> checkForUpdate() async {
    final current = await _currentVersion();
    final latest = kIsWeb
        ? await _latestWebBuild()
        : await _latestAndroidRelease();
    if (!_isNewer(
      latest.version,
      latest.buildNumber,
      current.version,
      current.buildNumber,
    )) {
      return null;
    }
    return latest;
  }

  Future<({String version, int buildNumber})> _currentVersion() async {
    if (kIsWeb) {
      return (version: _webVersion, buildNumber: _webBuildNumber);
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('Pembaruan aplikasi hanya tersedia di Android dan web.');
    }
    final info = await PackageInfo.fromPlatform();
    return (
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }

  Future<AppUpdateInfo> _latestWebBuild() async {
    final manifestUrl = Uri.base.resolve('update-manifest.json');
    final response = await _client.get(manifestUrl);
    if (response.statusCode != 200) {
      throw Exception(
        'Manifest versi web tidak ditemukan (HTTP ${response.statusCode}). '
        'Pastikan GitHub Pages sudah aktif dan workflow deployment selesai.',
      );
    }
    final manifest = jsonDecode(response.body) as Map<String, dynamic>;
    final version = manifest['version']?.toString();
    final buildNumber = int.tryParse('${manifest['buildNumber']}');
    if (version == null || buildNumber == null) {
      throw const FormatException('Manifest versi web tidak valid.');
    }
    return AppUpdateInfo(
      version: version,
      buildNumber: buildNumber,
      downloadUrl: manifestUrl.toString(),
      isWeb: true,
    );
  }

  Future<AppUpdateInfo> _latestAndroidRelease() async {
    final response = await _client.get(
      Uri.parse(_githubReleaseApi),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'User-Agent': 'ukk-flutter-app',
      },
    );
    if (response.statusCode != 200) {
      throw Exception(
        response.statusCode == 404
            ? 'Belum ada GitHub Release. Buat tag versi seperti v1.0.1 untuk menerbitkan update.'
            : 'Gagal memeriksa GitHub Release (HTTP ${response.statusCode}).',
      );
    }
    final release = jsonDecode(response.body) as Map<String, dynamic>;
    final assets = (release['assets'] as List? ?? [])
        .whereType<Map>()
        .map((asset) => Map<String, dynamic>.from(asset));
    String? downloadUrl;
    String? manifestUrl;
    for (final asset in assets) {
      if (asset['name'] == 'app-release.apk') {
        downloadUrl = asset['browser_download_url']?.toString();
      } else if (asset['name'] == 'update-manifest.json') {
        manifestUrl = asset['browser_download_url']?.toString();
      }
    }
    if (downloadUrl == null || manifestUrl == null) {
      throw const FormatException(
        'GitHub Release belum berisi APK dan manifest versi.',
      );
    }

    final manifestResponse = await _client.get(Uri.parse(manifestUrl));
    if (manifestResponse.statusCode != 200) {
      throw Exception(
        'Gagal membaca manifest update (HTTP ${manifestResponse.statusCode}).',
      );
    }
    final manifest = jsonDecode(manifestResponse.body) as Map<String, dynamic>;
    final version = manifest['version']?.toString();
    final buildNumber = int.tryParse('${manifest['buildNumber']}');
    if (version == null || buildNumber == null) {
      throw const FormatException('Manifest release tidak valid.');
    }
    return AppUpdateInfo(
      version: version,
      buildNumber: buildNumber,
      downloadUrl: downloadUrl,
      isWeb: false,
    );
  }

  Future<bool> installOrReload(AppUpdateInfo update) async {
    if (update.isWeb) {
      return launchUrl(Uri.base, mode: LaunchMode.platformDefault);
    }
    final path = await downloadUpdateApk(update.downloadUrl);
    return await _updateChannel.invokeMethod<bool>('installApk', {
          'path': path,
        }) ??
        false;
  }

  static bool _isNewer(
    String latestVersion,
    int latestBuild,
    String currentVersion,
    int currentBuild,
  ) {
    final latest = _versionParts(latestVersion);
    final current = _versionParts(currentVersion);
    for (var i = 0; i < 3; i++) {
      final comparison = latest[i].compareTo(current[i]);
      if (comparison != 0) return comparison > 0;
    }
    return latestBuild > currentBuild;
  }

  static List<int> _versionParts(String version) {
    final parts = RegExp(r'\d+')
        .allMatches(version)
        .take(3)
        .map((match) => int.parse(match.group(0)!))
        .toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts;
  }

  void dispose() => _client.close();
}
