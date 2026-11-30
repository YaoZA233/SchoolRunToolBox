import 'package:flutter_test/flutter_test.dart';
import 'package:schoolrun_flutter/update.dart';

void main() {
  test('compares release versions and prereleases', () {
    expect(compareVersions('v2.10.0', '2.9.9'), greaterThan(0));
    expect(compareVersions('2.1', '2.1.0+20100'), 0);
    expect(compareVersions('2.1.0-rc.2', '2.1.0-rc.10'), lessThan(0));
    expect(compareVersions('2.1.0', '2.1.0-rc.1'), greaterThan(0));
    expect(() => compareVersions('latest', '2.1.0'), throwsFormatException);
  });

  test('extracts APK and preserves markdown from release', () {
    final release = UpdateRelease.fromJson({
      'tag_name': 'v2.2.0',
      'body': '## New\n- feature',
      'assets': [
        {
          'name': 'source.zip',
          'browser_download_url': 'https://gitee.com/source.zip'
        },
        {
          'name': 'app.apk',
          'browser_download_url': 'https://gitee.com/app.apk'
        },
      ],
    });
    expect(release.notes, '## New\n- feature');
    expect(release.apkUrl, 'https://gitee.com/app.apk');
    expect(
        UpdateRelease.fromJson({'tag_name': 'v2.2.0', 'assets': <Object>[]})
            .apkUrl,
        isNull);
  });
}
