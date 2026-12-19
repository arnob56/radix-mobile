import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const String kCurrentAppVersion = '1.0.1';
const String kLatestReleaseApiUrl =
    'https://api.github.com/repos/arnob56/radix-mobile/releases/latest';

class UpdateInfo {
  const UpdateInfo({
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseNotes,
  });

  final String latestVersion;
  final String downloadUrl;
  final String releaseNotes;
}

class UpdateService {
  static List<int> _parseSemver(String raw) {
    final clean = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
    final parts = clean.split('.');
    return List.generate(3, (i) {
      if (i >= parts.length) return 0;
      final digitsOnly = parts[i].replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(digitsOnly) ?? 0;
    });
  }

  static bool isNewerVersion(String current, String latestTag) {
    final cur = _parseSemver(current);
    final lat = _parseSemver(latestTag);
    for (var i = 0; i < 3; i++) {
      if (lat[i] > cur[i]) return true;
      if (lat[i] < cur[i]) return false;
    }
    return false;
  }

  static UpdateInfo? parseReleaseJson(
    String jsonBody, {
    String currentVersion = kCurrentAppVersion,
  }) {
    final decoded = jsonDecode(jsonBody);
    if (decoded is! Map<String, dynamic>) return null;

    final tagName = (decoded['tag_name'] ?? '').toString().trim();
    if (tagName.isEmpty || !isNewerVersion(currentVersion, tagName)) {
      return null;
    }

    final cleanLatest = tagName.replaceFirst(RegExp(r'^[vV]'), '');
    var downloadUrl = (decoded['html_url'] ?? '').toString();
    final assets = decoded['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] ?? '').toString();
          final url = (asset['browser_download_url'] ?? '').toString();
          if (name.endsWith('.apk') && url.isNotEmpty) {
            downloadUrl = url;
            break;
          }
        }
      }
    }

    if (downloadUrl.isEmpty) return null;

    return UpdateInfo(
      latestVersion: cleanLatest,
      downloadUrl: downloadUrl,
      releaseNotes: (decoded['body'] ?? '').toString().trim(),
    );
  }

  static Future<UpdateInfo?> checkForUpdate({
    String currentVersion = kCurrentAppVersion,
  }) async {
    if (kIsWeb) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client.getUrl(Uri.parse(kLatestReleaseApiUrl));
      request.headers.set('Accept', 'application/vnd.github+json');
      request.headers.set('User-Agent', 'RadixLab-Mobile/$currentVersion');
      final response = await request.close();
      if (response.statusCode != 200) return null;
      final body = await response.transform(utf8.decoder).join();
      return parseReleaseJson(body, currentVersion: currentVersion);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> launchDownload(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
