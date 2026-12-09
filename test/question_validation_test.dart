import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/question_validation.dart';
import 'package:homesci_bloom_net/mcq_bulk_parser.dart';

void main() {
  final valid = <String,dynamic>{'question':'Which nutrient?', 'options':['A choice','B choice','C choice','D choice'], 'correctIndex':2};
  test('missing and invalid answers are rejected; IDs remain stable', () {
    expect(() => validateQuestion({...valid,'correctIndex':null}), throwsFormatException);
    expect(() => validateQuestion({...valid,'correctIndex':4}), throwsFormatException);
    expect(() => validateQuestion({...valid,'options':['a','b']}), throwsFormatException);
    expect(stableQuestionId(valid), stableQuestionId(Map.of(valid)));
  });
  test('parser rejects missing answer and keeps wrapped option text', () {
    const raw = 'Q1. Question?\nA) First part\nsecond part\nB) Two\nC) Three\nD) Four';
    expect(McqBulkParser.parseBulkMcqs(rawText:raw,topicId:'x',isPyq:false), isEmpty);
    final rows = McqBulkParser.parseBulkMcqs(rawText:'$raw\nAns: B',topicId:'x',isPyq:false);
    expect(rows.single['options'][0], 'First part second part');
    expect(rows.single['correctIndex'],1);
  });
  test('PYQ needs session and source; metadata is not proof of authenticity', () {
    expect(hasPyqSource(valid),isFalse);
    expect(hasPyqSource({...valid,'yearTag':'June 2024','sourceReference':'Official paper Q12'}),isTrue);
  });
}
