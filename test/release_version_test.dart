import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/release_version.dart';

void main() {
  test('numeric comparison handles patch versions and multi-digit components', () {
    expect(isNewerRelease('6.2.11', '6.2.9'), isTrue);
    expect(isNewerRelease('6.2', '6.2.0'), isFalse);
    expect(isNewerRelease('6.1.99', '6.2.0'), isFalse);
    expect(isNewerRelease('6.2.9', '6.2.11'), isFalse);
  });
  test('reject malformed or teacher release identifiers', () {
    expect(isNewerRelease('teacher-v3.0.99', '6.2.0'), isFalse);
    expect(isNewerRelease('6.2.x', '6.2.0'), isFalse);
    expect(studentUpdateUri('6.2'), isNull);
    expect(studentUpdateUri('teacher-v3.0.99'), isNull);
  });
  test('student updates point to the exact student APK asset', () {
    expect(studentUpdateUri('6.2.57').toString(),
      'https://github.com/homesciencewithsimmee/homesci-bloom/releases/download/v6.2.57/Home-Science-with-Simmee.apk');
  });
}
