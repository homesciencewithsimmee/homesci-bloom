import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/oauth_config.dart';

void main() {
  test('OAuth configuration rejects blank, placeholder and malformed values', () {
    for (final bad in ['', 'example.apps.googleusercontent.com',
      'https://123-abc.apps.googleusercontent.com', '123-abc.apps.googleusercontent.com.evil.test',
      ' 123-abc.apps.googleusercontent.com']) {
      expect(hasGoogleOAuthClientId(bad), isFalse);
    }
    expect(hasGoogleOAuthClientId('123456789-abc123.apps.googleusercontent.com'), isTrue);
  });
}
