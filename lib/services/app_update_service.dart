import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
    if (latest == null) return null;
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
      throw UnsupportedError(
        'Pembaruan aplikasi hanya tersedia di Android dan web.',
      );
    }
    final info = await PackageInfo.fromPlatform();
    return (
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }

  Future<AppUpdateInfo?> _latestWebBuild() async {
    final manifestUrl = Uri.base.resolve('update-manifest.json');
    final response = await _client.get(manifestUrl);
    if (response.statusCode != 200) {
      if (response.statusCode == 404) return null;
      throw Exception(
        'Gagal memeriksa versi web (HTTP ${response.statusCode}).',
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

  Future<AppUpdateInfo?> _latestAndroidRelease() async {
    final latestReleaseUrl = Uri.parse(
      '$_githubReleaseApi?ts=${DateTime.now().millisecondsSinceEpoch}',
    );
    final response = await _client.get(
      latestReleaseUrl,
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'User-Agent': 'ukk-flutter-app',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );
    if (response.statusCode != 200) {
      if (response.statusCode == 404) return null;
      throw Exception(
        'Gagal memeriksa pembaruan (HTTP ${response.statusCode}).',
      );
    }
    final release = jsonDecode(response.body) as Map<String, dynamic>;
    final assets = (release['assets'] as List? ?? []).whereType<Map>().map(
      (asset) => Map<String, dynamic>.from(asset),
    );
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

  Future<void> checkAndPrompt(
    BuildContext context, {
    bool showLoading = true,
    bool showNoUpdateDialog = true,
    bool showErrorDialog = true,
  }) async {
    var loadingDialogShown = false;
    try {
      if (showLoading) {
        unawaited(
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const AlertDialog(
              content: Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 16),
                  Expanded(child: Text('Memeriksa pembaruan...')),
                ],
              ),
            ),
          ),
        );
        loadingDialogShown = true;
      }

      final update = await checkForUpdate();
      if (!context.mounted) return;
      if (loadingDialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingDialogShown = false;
      }

      if (update == null) {
        if (showNoUpdateDialog) {
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Aplikasi sudah terbaru'),
              content: const Text('Tidak ada pembaruan yang tersedia.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        return;
      }

      final shouldUpdate = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pembaruan tersedia'),
          content: Text(
            'Versi ${update.version} tersedia. '
            '${update.isWeb ? 'Muat ulang aplikasi untuk memakai versi terbaru?' : 'Unduh dan pasang sekarang?'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Nanti'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(update.isWeb ? 'Muat ulang' : 'Perbarui'),
            ),
          ],
        ),
      );
      if (shouldUpdate != true || !context.mounted) return;

      if (!update.isWeb) {
        unawaited(
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const AlertDialog(
              content: Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 16),
                  Expanded(child: Text('Mengunduh pembaruan...')),
                ],
              ),
            ),
          ),
        );
        loadingDialogShown = true;
      }

      final installerOpened = await installOrReload(update);
      if (!context.mounted) return;
      if (loadingDialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingDialogShown = false;
      }
      if (!installerOpened) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Perlu izin pemasangan'),
            content: const Text(
              'Aktifkan “Izinkan dari sumber ini” pada pengaturan Android, '
              'kembali ke aplikasi, lalu tekan ikon update lagi.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      if (loadingDialogShown) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (!showErrorDialog) return;

      final message = e is UnsupportedError
          ? e.message?.toString() ??
                'Pembaruan belum tersedia untuk perangkat ini.'
          : e is FormatException
          ? 'Informasi pembaruan tidak valid.'
          : 'Tidak dapat memeriksa pembaruan saat ini. Periksa koneksi internet lalu coba lagi.';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pembaruan gagal'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  static bool _isNewer(
    String latestVersion,
    int latestBuild,
    String currentVersion,
    int currentBuild,
  ) {
    if (latestBuild != currentBuild) {
      return latestBuild > currentBuild;
    }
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
