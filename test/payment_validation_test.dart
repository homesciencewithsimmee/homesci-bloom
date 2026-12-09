import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/payment_validation.dart';

void main() {
  test('UPI reference format is exactly 12 ASCII digits', () {
    expect(isValidPaymentReference('012345678901'), isTrue);
    for (final bad in ['', '123', '1234567890123', '12345678901x', '123 45678901']) {
      expect(isValidPaymentReference(bad), isFalse);
    }
  });
  test('random order identifiers are not truncated timestamps', () {
    final ids = List.generate(100, (_) => newOrderId()).toSet();
    expect(ids.length, 100);
    expect(ids.every((id) => RegExp(r'^SIM-[a-f0-9]{32}$').hasMatch(id)), isTrue);
  });
  test('submission requires matching acknowledgement and retries same ID', () async {
    final guard = OrderSubmissionGuard();
    String? first;
    expect(await guard.submit('012345678901', (id, ref) async {
      first = id;
      return null;
    }), isFalse);
    expect(guard.state, OrderSubmissionState.uncertain);
    expect(await guard.submit('012345678902', (id, ref) async => id), isFalse);
    expect(await guard.submit('012345678901', (id, ref) async {
      expect(id, first);
      return id;
    }), isTrue);
    expect(await guard.submit('012345678901', (id, ref) async => id), isFalse);
  });
  test('PDF URL requires HTTPS and an exact allowlisted host', () {
    const hosts = {'files.example.com'};
    expect(validatedPdfUri('https://files.example.com/a.pdf', hosts), isNotNull);
    for (final bad in ['http://files.example.com/a.pdf', 'https://files.example.com.evil.test/a.pdf',
      'file:///tmp/a.pdf', 'https://files.example.com@evil.test/a.pdf']) {
      expect(validatedPdfUri(bad, hosts), isNull);
    }
    expect(validatedPdfUri('https://files.example.com/a.pdf', {}), isNull);
  });
}
