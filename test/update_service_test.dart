import 'package:flutter_test/flutter_test.dart';
import 'package:radix_mobile/services/update_service.dart';

void main() {
  group('UpdateService — Semver & GitHub Release parsing', () {
    test('detects newer semantic versions accurately', () {
      expect(UpdateService.isNewerVersion('1.0.0', 'v1.0.1'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.0', 'v1.1.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.0.0', '2.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.2.0', 'v1.10.0'), isTrue);

      expect(UpdateService.isNewerVersion('1.0.0', 'v1.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('1.0.2', 'v1.0.1'), isFalse);
      expect(UpdateService.isNewerVersion('2.0.0', 'v1.9.9'), isFalse);
    });

    test('parses GitHub release JSON and extracts APK download URL', () {
      const sampleJson = '''
      {
        "tag_name": "v1.0.1",
        "html_url": "https://github.com/arnob56/radix-mobile/releases/tag/v1.0.1",
        "body": "Added auto-update support.",
        "assets": [
          {
            "name": "radix-lab-mobile.apk",
            "browser_download_url": "https://github.com/arnob56/radix-mobile/releases/download/v1.0.1/radix-lab-mobile.apk"
          }
        ]
      }
      ''';

      final info = UpdateService.parseReleaseJson(sampleJson, currentVersion: '1.0.0');
      expect(info, isNotNull);
      expect(info!.latestVersion, '1.0.1');
      expect(
        info.downloadUrl,
        'https://github.com/arnob56/radix-mobile/releases/download/v1.0.1/radix-lab-mobile.apk',
      );
      expect(info.releaseNotes, 'Added auto-update support.');

      // Same version returns null
      final same = UpdateService.parseReleaseJson(sampleJson, currentVersion: '1.0.1');
      expect(same, isNull);
    });
  });
}
