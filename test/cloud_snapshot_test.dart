import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/cloud_sync.dart';

void main() {
  Map<String,dynamic> document() => {'appConfig':{'upiId':'unsafe@upi','doubtApiUrl':'https://bad.test','updateUrl':'https://bad.test'},
    'subTopics':[], 'specialPacks':[{'productId':'p','title':'Pack','priceAmount':100,'htmlModules':[{'html':'private'}]}]};
  test('snapshot sanitizes untrusted service destinations and paid content', () {
    final doc = decodePublicSnapshot(jsonEncode(document()));
    expect(doc['appConfig']['upiId'], '');
    expect(doc['appConfig']['doubtApiUrl'], '');
    expect(doc['appConfig']['updateUrl'], '');
    expect(doc['specialPacks'][0].containsKey('htmlModules'), isFalse);
  });
  test('malformed and duplicate topics are rejected', () {
    final doc = document()..['subTopics'] = [{'id':'a'}, {'id':'a'}];
    expect(() => decodePublicSnapshot(jsonEncode(doc)), throwsFormatException);
    expect(() => decodePublicSnapshot('{}'), throwsFormatException);
  });
}
