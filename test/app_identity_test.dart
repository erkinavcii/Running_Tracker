import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The application id is written in several native files that no compiler
/// compares with each other, and it is permanent after the first store upload.
const appId = 'com.arkintech.sprinttracker';

void main() {
  String read(String path) => File(path).readAsStringSync();

  test('Android namespace, application id and Kotlin package agree', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('namespace = "$appId"'));
    expect(gradle, contains('applicationId = "$appId"'));

    final dir = appId.replaceAll('.', '/');
    expect(
      read('android/app/src/main/kotlin/$dir/MainActivity.kt'),
      startsWith('package $appId'),
    );
  });

  test('iOS bundle id is the same', () {
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
        .allMatches(read('ios/Runner.xcodeproj/project.pbxproj'))
        .map((m) => m[1])
        .toSet();
    expect(ids, {appId, '$appId.RunnerTests'});
  });

  test('OpenStreetMap gets the real id as user agent', () {
    expect(
      read('lib/features/map/route_map.dart'),
      contains("_userAgentPackage = '$appId'"),
    );
  });

  test('release builds may load map tiles', () {
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      contains('android.permission.INTERNET'),
    );
  });
}
