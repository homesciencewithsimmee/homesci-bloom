import 'package:flutter_test/flutter_test.dart';
import '../lib/bilingual_upload_parser.dart';

String q(int n,String stem,String ans)=>'<p>Q$n. $stem</p><p>A) Alpha</p><p>B) Beta</p><p>C) Gamma</p><p>D) Delta</p><p>Ans: $ans</p>';
void main(){
  test('join reordered files by source number',(){
    final en=q(1,'First?','B')+q(2,'Second?','A');
    final hi=q(2,'दूसरा?','A')+q(1,'पहला?','B');
    final rows=parseBilingualHtml(en,hi,targetId:'u1_s1',isPyq:false);
    expect(rows.length,2);
    expect(rows[0]['questionHi'],'पहला?');
    expect(rows[0]['correctIndex'],1);
    expect(rows[1]['questionHi'],'दूसरा?');
  });
  test('reject missing question, conflicting key and duplicate question',(){
    final en=q(1,'First?','B');
    expect(()=>parseBilingualHtml(en,q(2,'दूसरा?','B'),targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml(en,q(1,'पहला?','A'),targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml(en+q(2,'First?','B'),q(1,'पहला?','B')+q(2,'दूसरा?','B'),targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml(en.replaceAll('<p>Ans: B</p>',''),q(1,'पहला?','B'),targetId:'t',isPyq:false),throwsFormatException);
  });
  test('normalize real YouTube links only',(){
    expect(youtubeUploadId('https://youtu.be/abcdefghijk'),'abcdefghijk');
    expect(youtubeUploadId('https://www.youtube.com/watch?v=abcdefghijk'),'abcdefghijk');
    expect(youtubeUploadId('https://evil.example/watch?v=abcdefghijk'),isNull);
  });
  test('notes retain tables and text but no active or external content',(){
    final result=sanitizeUploadedNotes('<script>secret()</script><h2>Notes</h2><table><tr><td colspan="2" onclick="x()">Milk</td></tr></table><img src="https://x.example/img">');
    expect(result,contains('<h2>Notes</h2>'));
    expect(result,contains('colspan="2"'));
    expect(result,contains('Milk'));
    expect(result, isNot(contains('secret')));
    expect(result, isNot(contains('onclick')));
    expect(result, isNot(contains('<img')));
  });
}
