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
  test('structured match and assertion cards preserve both languages',(){
    final en=structuredHtmlTemplate;
    final hi=en.replaceAll('Match List I with List II.','सूची का मिलान करें।').replaceAll('A. Milk','A. दूध').replaceAll('Vitamin C is water soluble.','विटामिन सी जल में घुलनशील है।');
    final qs=parseBilingualHtml(en,hi,targetId:'topic',isPyq:true);
    expect(qs.length,2);
    expect(qs.first['type'],'matchList');
    expect(qs.first['matchRowsHi'][0][0],'A. दूध');
    expect(qs.first['correctIndex'],1);
    expect(qs.last['type'],'assertionReason');
    expect(qs.last['assertionHi'],'विटामिन सी जल में घुलनशील है।');
  });
  test('structured banks fail on conflicting keys, missing cells and mixed content',(){
    final en=structuredHtmlTemplate;
    List<Map<String,dynamic>> parse(String hi)=>parseBilingualHtml(en,hi,targetId:'t',isPyq:false);
    expect(()=>parse(en.replaceFirst('data-answer="B"','data-answer="A"')),throwsFormatException);
    expect(()=>parse(en.replaceFirst('<td>I. Iron</td>','')),throwsFormatException);
    expect(()=>parse(en.replaceFirst('</body>','<p>Q3. Unlabelled question</p></body>')),throwsFormatException);
    expect(()=>parse(en.replaceFirst('<td>A. Milk</td>','<td hidden>A. Milk</td>')),throwsFormatException);
    expect(()=>parse(en.replaceFirst('data-option="D"','data-option="A"')),throwsFormatException);
  });
  test('structured statement questions keep the complete stem',(){
    final doc='<article data-question="1" data-type="statement" data-answer="C"><p data-field="question">Statement I: Milk contains calcium. Statement II: Water is a nutrient.</p><p data-option="A">One</p><p data-option="B">Two</p><p data-option="C">Both</p><p data-option="D">Neither</p></article>';
    final q=parseBilingualHtml(doc,doc,targetId:'t',isPyq:false).single;
    expect(q['type'],'statement');
    expect(q['question'],contains('Statement II'));
  });
  test('structured whitespace is normalized',(){
    final source=structuredHtmlTemplate.replaceFirst('Match List I with List II.','Match    List I with List II.');
    final q=parseBilingualHtml(source,source,targetId:'t',isPyq:false).first;
    expect(q['question'],'Match List I with List II.');
  });
  test('mixed question files keep all explanations and multi-line stems',(){
    final extra='<article data-question="3" data-type="chronology" data-answer="B">'
      '<div data-field="question"><p>Arrange the events.</p><p>I. First event</p><p>II. Second event</p></div>'
      '<p data-option="A">II only</p><p data-option="B">I, II</p><p data-option="C">I only</p><p data-option="D">II, I</p>'
      '<p data-field="answer">B</p><div data-field="explanation"><p>First paragraph.</p><p>Second paragraph.</p></div></article>';
    final en=structuredHtmlTemplate.replaceFirst('</body>',extra+'</body>');
    final hi=en.replaceFirst('Arrange the events.','घटनाओं को क्रम में रखें।')
      .replaceFirst('First paragraph.','पहला अनुच्छेद।').replaceFirst('Second paragraph.','दूसरा अनुच्छेद।');
    final qs=parseBilingualHtml(en,hi,targetId:'t',isPyq:false,requireExplanations:true);
    expect(qs.length,3);
    expect(qs.last['type'],'statement');
    expect(qs.last['question'],'Arrange the events.\nI. First event\nII. Second event');
    expect(qs.last['explanation'],'First paragraph.\nSecond paragraph.');
    expect(qs.last['explanationHi'],'पहला अनुच्छेद।\nदूसरा अनुच्छेद।');
    expect(qs.last['correctIndex'],1);
    expect(()=>parseBilingualHtml(en,hi.replaceFirst('<p data-field="answer">B</p>','<p data-field="answer">C</p>'),targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml(en,hi.replaceFirst('<div data-field="explanation"><p>पहला अनुच्छेद।</p><p>दूसरा अनुच्छेद।</p></div>',''),targetId:'t',isPyq:false,requireExplanations:true),throwsFormatException);
  });
  test('plain numbered explanations can span paragraphs',(){
    final en=q(1,'First?','B')+'<p>Explanation: First line.</p><p>Second line.</p>'+q(2,'Next?','A')+'<p>Exp: Another explanation.</p>';
    final hi=en.replaceFirst('First line.','पहली पंक्ति।').replaceFirst('Second line.','दूसरी पंक्ति।');
    final qs=parseBilingualHtml(en,hi,targetId:'t',isPyq:false,requireExplanations:true);
    expect(qs.length,2);
    expect(qs.first['explanation'],'First line.\nSecond line.');
    expect(qs.first['explanationHi'],'पहली पंक्ति।\nदूसरी पंक्ति।');
  });
  test('new studio uploads reject absent explanations',(){
    expect(()=>parseBilingualHtml(q(1,'First?','B'),q(1,'पहला?','B'),targetId:'t',isPyq:false,requireExplanations:true),throwsFormatException);
  });
  test('numbered banks accept more than 300 questions',(){
    final doc=List.generate(1001,(i)=>q(i+100001,'Question ${i+1}?','B')).join();
    final qs=parseBilingualHtml(doc,doc,targetId:'large',isPyq:false);
    expect(qs.length,1001);
    expect(qs.last['id'],'large_mock_pair_101001');
  });
  test('large structured banks retain complete passage, options and explanation',(){
    final passage=List.filled(300,'This is a full paragraph in the reading passage.').join(' ');
    final option=List.filled(200,'A detailed option sentence.').join(' ');
    final explanation=List.filled(400,'This is a detailed explanation with context.').join(' ');
    String card(int i)=>'<article data-question="$i" data-type="caseBased" data-answer="B">'
      '<div data-field="question"><p>$passage</p><p>Question $i?</p></div>'
      '<p data-option="A">Wrong</p><p data-option="B">$option</p><p data-option="C">Another</p><p data-option="D">Neither</p>'
      '<div data-field="explanation"><p>$explanation</p><p>Final paragraph.</p></div></article>';
    final doc=card(1)+List.generate(320,(i)=>'<article data-question="${i+2}" data-answer="A"><p data-field="question">Short question ${i+2}</p><p data-option="A">A1</p><p data-option="B">B1</p><p data-option="C">C1</p><p data-option="D">D1</p><p data-field="explanation">Explanation.</p></article>').join();
    final qs=parseBilingualHtml(doc,doc,targetId:'large',isPyq:false,requireExplanations:true);
    expect(qs.length,321);
    expect(qs.first['question'],'$passage\nQuestion 1?');
    expect(qs.first['questionHi'],'$passage\nQuestion 1?');
    expect(qs.first['options'][1],option);
    expect(qs.first['explanation'],'$explanation\nFinal paragraph.');
    expect(qs.first['explanationHi'],'$explanation\nFinal paragraph.');
  });
  test('matching tables retain more than 20 rows',(){
    final doc='<article data-question="1" data-type="matchList" data-answer="A"><p data-field="question">Match the list.</p><table data-field="matchRows">'+List.generate(25,(i)=>'<tr><td>Left $i</td><td>Right $i</td></tr>').join()+'</table><p data-option="A">A1</p><p data-option="B">B1</p><p data-option="C">C1</p><p data-option="D">D1</p><p data-field="explanation">Explanation.</p></article>';
    expect(parseBilingualHtml(doc,doc,targetId:'t',isPyq:false).single['matchRows'].length,25);
  });
  test('lecture banks accept 2000 bilingual questions and reject 2001 without truncation',(){
    String en(int count)=>List.generate(count,(i)=>q(i+1,'English question ${i+1}?','B')+'<p>Exp: English explanation.</p>').join();
    String hi(int count)=>List.generate(count,(i)=>q(i+1,'हिंदी प्रश्न ${i+1}?','B')+'<p>Exp: हिंदी व्याख्या।</p>').join();
    final bank=parseBilingualHtml(en(2000),hi(2000),targetId:'topic_video_a',isPyq:true,requireExplanations:true,maxQuestions:2000);
    expect(bank.length,2000);
    expect(bank.last['questionHi'],'हिंदी प्रश्न 2000?');
    expect(bank.last['explanationHi'],'हिंदी व्याख्या।');
    expect(bank.last['id'],'topic_video_a_pyq_pair_2000');
    expect(()=>parseBilingualHtml(en(2001),hi(2001),targetId:'topic_video_a',isPyq:true,maxQuestions:2000),throwsFormatException);
  });
  test('embedded diagrams preserve stem, option and explanation in each language',(){
    const image='<img src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGM8JBHNwMDAxMDAwMDAAAAPDQE5B/j+HAAAAABJRU5ErkJggg==" alt="Diagram">';
    String doc(String stem)=>'<article data-question="1" data-type="mcq" data-answer="B"><div data-field="question">$stem$image</div><p data-option="A">One</p><div data-option="B">$image</div><p data-option="C">Three</p><p data-option="D">Four</p><div data-field="explanation">Explanation$image</div></article>';
    final en=doc('Study the figure.'),hi=doc('चित्र देखें।');
    final q=parseBilingualHtml(en,hi,targetId:'diagram',isPyq:false,requireExplanations:true).single;
    expect(q['question'],contains('[[SIMMEE_IMAGE:'));
    expect(q['questionHi'],contains('चित्र देखें।'));
    expect(q['options'][1],contains('[[SIMMEE_IMAGE:'));
    expect(q['explanationHi'],contains('[[SIMMEE_IMAGE:'));
    expect(q['correctIndex'],1);
    expect(()=>parseBilingualHtml(en,hi.replaceFirst(image,''),targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml(en.replaceFirst('data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGM8JBHNwMDAxMDAwMDAAAAPDQE5B/j+HAAAAABJRU5ErkJggg==','https://example.com/x.png'),hi,targetId:'t',isPyq:false),throwsFormatException);
    expect(()=>parseBilingualHtml('<p>Q1. Figure?</p>'+image,'<p>Q1. Figure?</p>'+image,targetId:'t',isPyq:false),throwsFormatException);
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
