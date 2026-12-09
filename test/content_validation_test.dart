import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/content_validation.dart';

void main() {
  test('YouTube IDs and trusted HTTPS links only', () {
    const id = 'AbCdEf12345';
    expect(youtubeVideoId(id), id);
    expect(youtubeVideoId('https://youtu.be/$id'), id);
    expect(youtubeVideoId('https://www.youtube.com/watch?v=$id'), id);
    expect(youtubeVideoId('https://evil.test/watch?v=$id'), isNull);
    expect(youtubeVideoId('https://youtube.com.evil.test/watch?v=$id'), isNull);
    expect(youtubeVideoId('not a video'), isNull);
  });
  test('duplicate detection ignores case, whitespace and option ordering', () {
    final a = <String,dynamic>{'question':' What is X? ', 'options':['a','b','c','d']};
    final b = <String,dynamic>{'question':'what is x?', 'options':['D','C','B','A']};
    expect(uniqueQuestions([b], [a]), isEmpty);
    expect(uniqueQuestions([a,b], []), hasLength(1));
  });
}
