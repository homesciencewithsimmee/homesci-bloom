import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/account_storage.dart';

void main() {
  test('different accounts have different storage keys', () {
    expect(accountStorageKey('one', 'mock'), isNot(accountStorageKey('two', 'mock')));
    expect(accountStorageKey('one:two', 'mock'), isNot(accountStorageKey('one', 'two:mock')));
    expect(accountStorageKey('one', 'mock'), startsWith(accountStoragePrefix('one')));
    expect(() => accountStoragePrefix(''), throwsArgumentError);
  });
  test('corrupt and mixed rows do not crash', () {
    expect(decodeAccountRows<int>('invalid', (r) => r['n'] as int), isEmpty);
    expect(decodeAccountRows<int>('[{"n":1},null,{"n":"bad"},{"n":2}]',
        (r) => r['n'] as int), [1, 2]);
  });
}
