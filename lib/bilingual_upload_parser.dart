import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'question_media.dart';

const bilingualHtmlTemplate = '''<!doctype html>
<html lang="en"><meta charset="utf-8"><body>
<p>Q1. Write the first question here</p>
<p>A) Option A</p><p>B) Option B</p><p>C) Option C</p><p>D) Option D</p>
<p>Ans: B</p>
<p>Exp: Write the explanation here</p>
<p>Year: Optional verified exam session</p>
</body></html>''';

const structuredHtmlTemplate = '''<!doctype html>
<html lang="en"><meta charset="utf-8"><body>
<article data-question="1" data-type="matchList" data-answer="B">
  <p data-field="question">Match List I with List II.</p>
  <table data-field="matchRows">
    <tr><td>A. Milk</td><td>I. Iron</td></tr>
    <tr><td>B. Spinach</td><td>II. Calcium</td></tr>
  </table>
  <p data-option="A">A-I, B-II</p>
  <p data-option="B">A-II, B-I</p>
  <p data-option="C">A-I, B-I</p>
  <p data-option="D">A-II, B-II</p>
  <p data-field="explanation">Milk is a source of calcium.</p>
</article>
<article data-question="2" data-type="assertionReason" data-answer="A">
  <p data-field="question">Choose the correct assertion and reason relationship.</p>
  <p data-field="assertion">Vitamin C is water soluble.</p>
  <p data-field="reason">Vitamin C has polar hydroxyl groups that interact with water.</p>
  <p data-option="A">Both are true and the reason explains the assertion.</p>
  <p data-option="B">Both are true but the reason does not explain the assertion.</p>
  <p data-option="C">Assertion is true but reason is false.</p>
  <p data-option="D">Assertion is false but reason is true.</p>
  <p data-field="explanation">Both are true. Polar groups interact with water, explaining the solubility.</p>
</article>
</body></html>''';

const pairedHtmlPrompt = '''Create exactly TWO separate UTF-8 HTML files: one English and one Hindi, containing ALL my supplied questions in order. Do not invent or omit questions, options, answer keys, explanations or verified exam dates. Use the same unique question number, question type and option order in both files. Each article must have four options and exactly one correct answer. Use <article data-question="1" data-type="mcq" data-answer="C">. Types: mcq, matchList, assertionReason, statement, multipleStatement, sequence, chronology, caseBased, numerical, application. Use <div data-field="question"> for the complete stem, case passage, numbered statements or sequence items (use separate paragraphs or line breaks). Repeat the complete passage in each dependent question article so it is readable on its own. Preserve all long options and explanations without summarizing or shortening. There is no fixed question-count or text-length cap, but files must fit the app's upload size and device memory. For assertionReason add separate data-field="assertion" and data-field="reason" elements. For matchList add a <table data-field="matchRows"> with at least two two-cell rows (no header row, merged cells or reordered entries). Put exactly four <p data-option="A"> through D after the stem. After the options, put <div data-field="explanation"> with the full supplied explanation, in that file's language; paragraphs, line breaks and bullet lists are allowed. A written answer may also be supplied using <p data-field="answer">C</p> and must agree with data-answer. Optional data-field="year" must use the same verified exam session label in both files. Close each article before the next. For a diagram or image in the stem, an option, a matching-table cell or an explanation, embed the original static PNG/JPEG bytes as <img src="data:image/png;base64,..." alt="Short caption"> inside that field (JPEG uses image/jpeg). Never invent or redraw the original image. Include all needed images in both files. Use at most 2 MB per image and 4096 pixels per side, and keep each complete HTML file within 16 MB. Do not use external URLs, relative paths, SVG, animated images, scripts, CSS-dependent answers, unlabelled content or nested articles. If any content is unclear or missing, flag it separately for teacher review, never guess.''';

String? youtubeUploadId(String raw) {
  final value=raw.trim(), pattern=RegExp(r'^[A-Za-z0-9_-]{11}$');
  if(pattern.hasMatch(value))return value;
  final uri=Uri.tryParse(value);
  if(uri==null||!['https','http'].contains(uri.scheme)||uri.userInfo.isNotEmpty)return null;
  String? id;
  if(uri.host=='youtu.be'&&uri.pathSegments.isNotEmpty)id=uri.pathSegments.first;
  if(['youtube.com','www.youtube.com','m.youtube.com'].contains(uri.host)){
    if(uri.path=='/watch')id=uri.queryParameters['v'];
    if(uri.pathSegments.length==2&&['shorts','embed','live'].contains(uri.pathSegments.first))id=uri.pathSegments[1];
  }
  return id!=null&&pattern.hasMatch(id)?id:null;
}
const _discard={'script','style','iframe','object','embed','form','input','button','noscript','template','svg','video','audio','head','link','meta','img'};
const _noteTags={'p','div','span','br','h1','h2','h3','h4','h5','h6','b','strong','i','em','u','s','sub','sup','ul','ol','li','table','thead','tbody','tfoot','tr','td','th','blockquote','hr','pre','code','caption','dl','dt','dd'};
const _blocks={'p','div','br','h1','h2','h3','h4','h5','h6','li','tr','td','th','section','article','pre','blockquote','hr'};
String _escape(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
String sanitizeUploadedNotes(String source) {
  String render(dom.Node n){
    if(n is dom.Text)return _escape(n.data);
    if(n is! dom.Element||_discard.contains(n.localName)||n.attributes.containsKey('hidden'))return '';
    final tag=n.localName;
    final children=n.nodes.map(render).join();
    if(!_noteTags.contains(tag))return children;
    if(tag=='br'||tag=='hr')return '<$tag>';
    var attrs='';
    if(tag=='td'||tag=='th'){
      for(final name in ['rowspan','colspan']){
        final span=int.tryParse(n.attributes[name]??'');
        if(span!=null&&span>=1&&span<=50)attrs+=' $name="$span"';
      }
    }
    return '<$tag$attrs>$children</$tag>';
  }
  final result=html.parse(source).body?.nodes.map(render).join()??'';
  if((html.parse(result).body?.text.trim()??'').isEmpty)throw const FormatException('No readable notes text found.');
  return result;
}
List<String> _lines(String source){
  final out=StringBuffer();
  void visit(dom.Node n){
    if(n is dom.Text){out.write(n.data);return;}
    if(n is! dom.Element||_discard.contains(n.localName)||n.attributes.containsKey('hidden'))return;
    final block=_blocks.contains(n.localName);
    if(block)out.write('\n');
    for(final child in n.nodes){visit(child);}
    if(block)out.write('\n');
  }
  final body=html.parse(source).body;
  if(body!=null)visit(body);
  return out.toString().split(RegExp(r'[\r\n]+')).map((x)=>x.replaceAll(RegExp(r'\s+'),' ').trim()).where((x)=>x.isNotEmpty).toList();
}
// Preserve meaningful HTML paragraph/list/line breaks in plain-text question cards.
String _questionText(dom.Element root) {
  final out=StringBuffer();
  void visit(dom.Node node) {
    if(node is dom.Text) {
      if(node.data.contains(questionImageMarker))throw const FormatException('Reserved image marker in text. Use an embedded img element.');
      out.write(node.data.replaceAll(RegExp(r'\s+'),' '));
      return;
    }
    if(node is! dom.Element)return;
    if(node.localName=='img'){
      final alt=(node.attributes['alt']??'').trim();
      if(alt.contains(questionImageMarker))throw const FormatException('Reserved marker in image caption.');
      out.write('\n');
      if(alt.isNotEmpty)out.write('$alt\n');
      out.write(questionImageToken(node.attributes['src']??''));
      out.write('\n');
      return;
    }
    final block=_blocks.contains(node.localName);
    if(block)out.write('\n');
    if(node.localName=='li')out.write('• ');
    for(final child in node.nodes)visit(child);
    if(block)out.write('\n');
  }
  visit(root);
  return out.toString().split('\n').map((line)=>line.replaceAll(RegExp(r'[\t ]+'),' ').trim())
      .where((line)=>line.isNotEmpty).join('\n');
}

String _digits(String s){const hi='०१२३४५६७८९';return s.split('').map((c)=>hi.contains(c)?hi.indexOf(c).toString():c).join();}
String _norm(String s)=>s.toLowerCase().trim().replaceAll(RegExp(r'\s+'),' ');
int _choice(String s){
  const en='ABCD',hi='कखगघ';
  if(en.contains(s.toUpperCase()))return en.indexOf(s.toUpperCase());
  if(hi.contains(s))return hi.indexOf(s);
  final n=int.tryParse(_digits(s));
  return n!=null&&n>=1&&n<=4?n-1:-1;
}
class _Question{
  final int number;
  String question;
  final options=List<String>.filled(4,'');
  int answer=-1;
  String explanation='',year='',type='mcq',assertion='',reason='';
  List<List<String>>? matchRows;
  String get fingerprint => _norm([question,assertion,reason,...?matchRows?.map((r)=>r.join(' / '))].join(' | '));
  _Question(this.number,this.question);
}
Map<int,_Question> _parse(String source,String lang){
  final document=html.parse(source);
  if(document.querySelector('[data-question]')!=null)return _parseStructured(document,lang);
  if(document.querySelector('img,svg,picture,canvas')!=null)throw FormatException('$lang: use the advanced HTML template for images; no images were imported.');
  if(source.contains(questionImageMarker))throw FormatException('$lang: reserved image marker in text.');
  final questions=<int,_Question>{};
  final qp=RegExp(r'^(?:(?:Q(?:uestion)?\.?|प्रश्न)\s*)?([0-9०-९]+)\s*[.):\-]\s*(.+)$',caseSensitive:false);
  final op=RegExp(r'^\(?([A-Da-dकखगघ])\s*[.)：:]\s*(.+)$');
  final ap=RegExp(r'^(?:Ans(?:wer)?|Correct(?: Answer)?|Key|उत्तर|सही उत्तर)\s*[:：\-]\s*\(?([A-Da-d1-4१-४कखगघ])\)?[.]?$',caseSensitive:false);
  final ep=RegExp(r'^(?:Exp(?:lanation)?|Solution|व्याख्या|स्पष्टीकरण|हल)\s*[:：\-]\s*(.*)$',caseSensitive:false);
  final yp=RegExp(r'^(?:Year|Session|Exam|वर्ष)\s*[:：\-]\s*(.+)$',caseSensitive:false);
  _Question? current;
  var readingExplanation=false;
  var hasExplanationLabel=false;
  Never fail(String message)=>throw FormatException('$lang: $message');
  void finish(){
    final q=current;
    if(q==null)return;
    if(q.options.any((x)=>x.isEmpty)||q.options.map(_norm).toSet().length!=4||q.answer<0)fail('Q${q.number} needs four different options and one explicit answer.');
    if(questions.containsKey(q.number))fail('Duplicate question number ${q.number}.');
    questions[q.number]=q;
  }
  for(final line in _lines(source)){
    final q=qp.firstMatch(line);
    if(q!=null){
      finish();
      final number=int.tryParse(_digits(q.group(1)!));
      if(number==null||number<1)fail('Question number must be a positive integer.');
      current=_Question(number,q.group(2)!);
      readingExplanation=false;
      hasExplanationLabel=false;
      continue;
    }
    final active=current;
    if(active==null)continue;
    final o=op.firstMatch(line),a=ap.firstMatch(line),e=ep.firstMatch(line),y=yp.firstMatch(line);
    if(o!=null){
      if(active.answer>=0||readingExplanation)fail('Q${active.number}: option after answer or explanation. Use the advanced template for lists within explanations.');
      final idx=_choice(o.group(1)!);
      if(idx<0||active.options[idx].isNotEmpty)fail('Q${active.number}: repeated option.');
      active.options[idx]=o.group(2)!;
    }else if(a!=null){
      if(active.answer!=-1||readingExplanation||active.options.any((v)=>v.isEmpty))fail('Q${active.number}: place one answer key after all four options.');
      active.answer=_choice(a.group(1)!);
    }else if(e!=null){
      if(hasExplanationLabel||active.answer<0)fail('Q${active.number}: place one explanation after the answer.');
      hasExplanationLabel=true;
      readingExplanation=true;
      active.explanation=e.group(1)!;
    }else if(y!=null){
      if(active.year.isNotEmpty)fail('Q${active.number}: repeated year.');
      active.year=y.group(1)!;
      readingExplanation=false;
    }else if(readingExplanation){
      active.explanation=[active.explanation,line].where((v)=>v.isNotEmpty).join('\n');
    }else{fail('Q${active.number}: unsupported line. Use the advanced HTML template for complex questions.');}
  }
  finish();
  if(questions.isEmpty)fail('Upload at least one numbered question.');
  if(questions.values.map((q)=>q.fingerprint).toSet().length!=questions.length)fail('Duplicate question text.');
  return questions;
}
Map<int,_Question> _parseStructured(dom.Document document,String lang){
  final result=<int,_Question>{};
  Never fail(String message)=>throw FormatException('$lang: $message');
  final cards=document.querySelectorAll('[data-question]');
  if(cards.isEmpty)fail('Upload at least one numbered question.');
  for(final card in cards){
    if(card.localName!='article'||card.querySelector('[data-question]')!=null)fail('Use one separate article per question.');
    final n=int.tryParse(_digits(card.attributes['data-question']??''));
    if(n==null||n<1||result.containsKey(n))fail('Missing or duplicate question number.');
    final rawType=card.attributes['data-type']??'mcq';
    // These formats still use one correct choice from four options.
    const types={'mcq':'mcq','matchList':'matchList','assertionReason':'assertionReason',
      'statement':'statement','multipleStatement':'statement','sequence':'statement',
      'chronology':'statement','caseBased':'mcq','numerical':'mcq','application':'mcq'};
    final type=types[rawType];
    if(type==null)fail('Q$n: unsupported question type.');
    if(card.querySelector('script,style,iframe,object,embed,svg,picture,canvas,video,audio,template,noscript,[hidden]')!=null)fail('Q$n: remove hidden or unsupported content.');
    String visible(dom.Element e){
      try{return _questionText(e);}on FormatException catch(ex){fail('Q$n: ${ex.message}');}
    }
    dom.Element? field(String key,{bool requiredField=false}){
      final nodes=card.querySelectorAll('[data-field="$key"]');
      if(nodes.length>1||(requiredField&&nodes.isEmpty))fail('Q$n: missing or repeated $key.');
      if(nodes.isEmpty)return null;
      if(nodes.single.parent!=card)fail('Q$n: $key must be a direct field of the article.');
      if((key=='answer'||key=='year')&&(nodes.single.localName=='img'||nodes.single.querySelector('img')!=null))fail('Q$n: answer keys and exam labels must be text.');
      if(key!='matchRows'&&nodes.single.querySelector('table')!=null)fail('Q$n: use matchRows for a matching table; other tables need a supported format.');
      if(visible(nodes.single).isEmpty)fail('Q$n: empty $key.');
      return nodes.single;
    }
    final question=field('question',requiredField:true)!;
    final q=_Question(n,visible(question))..type=type;
    final answerField=field('answer');
    final attrAnswer=card.attributes['data-answer']?.trim();
    final answer=attrAnswer??(answerField==null?'':visible(answerField));
    final answerPattern=RegExp(r'^[A-Da-d1-4१-४कखगघ]$');
    if(!answerPattern.hasMatch(answer))fail('Q$n: add one explicit answer (A–D).');
    if(answerField!=null){
      final written=visible(answerField);
      if(!answerPattern.hasMatch(written)||_choice(written)!=_choice(answer))fail('Q$n: conflicting written answer and answer key.');
    }
    q.answer=_choice(answer);
    final options=card.querySelectorAll('[data-option]');
    if(options.length!=4)fail('Q$n: exactly four options are required.');
    for(final option in options){
      if(option.parent!=card||option.querySelector('table')!=null)fail('Q$n: each option must be a direct text field.');
      final key=(option.attributes['data-option']??'').trim();
      if(!RegExp(r'^[A-Da-dकखगघ]$').hasMatch(key))fail('Q$n: invalid option label.');
      final i=_choice(key), value=visible(option);
      if(i<0||value.isEmpty||q.options[i].isNotEmpty)fail('Q$n: empty or repeated option.');
      q.options[i]=value;
    }
    if(q.options.any((o)=>o.isEmpty)||q.options.map(_norm).toSet().length!=4)fail('Q$n: four distinct options are required.');
    final explanation=field('explanation'),year=field('year');
    q.explanation=explanation==null?'':visible(explanation);
    q.year=year==null?'':visible(year);
    final assertion=field('assertion'),reason=field('reason'),table=field('matchRows');
    if(type=='assertionReason'){
      if(assertion==null||reason==null||table!=null)fail('Q$n: assertion and reason are required; no match table.');
      q.assertion=visible(assertion);q.reason=visible(reason);
    }else if(type=='matchList'){
      if(table==null||table.localName!='table'||assertion!=null||reason!=null)fail('Q$n: a two-column match table is required.');
      final rows=<List<String>>[];
      for(final row in table.querySelectorAll('tr')){
        final cells=row.children.where((e)=>e.localName=='td'||e.localName=='th').toList();
        if(cells.length!=2||cells.any((c)=>c.attributes.containsKey('rowspan')||c.attributes.containsKey('colspan')||visible(c).isEmpty))fail('Q$n: match rows must have two nonempty cells without merged cells.');
        rows.add(cells.map(visible).toList());
      }
      if(rows.length<2)fail('Q$n: match table needs at least two rows.');
      q.matchRows=rows;
    }else if(assertion!=null||reason!=null||table!=null){
      fail('Q$n: use the matching question type for these fields.');
    }
    for(final f in card.querySelectorAll('[data-field]')){
      if(!['question','answer','explanation','year','assertion','reason','matchRows'].contains(f.attributes['data-field']))fail('Q$n: unsupported field.');
    }
    // Reject unlabelled visible content instead of silently dropping a question or answer.
    for(final node in card.nodes){
      if(node is dom.Text&&node.data.trim().isNotEmpty)fail('Q$n: unlabelled text inside article.');
      if(node is dom.Element){
        final field=node.attributes.containsKey('data-field'),option=node.attributes.containsKey('data-option');
        if(field==option)fail('Q$n: use exactly one field or option label per direct content element.');
      }
    }
    result[n]=q;
  }
  final body=document.body;
  if(body!=null){
    for(final node in body.nodes){
      if(node is dom.Text&&node.data.trim().isNotEmpty)fail('Place all question text inside numbered articles.');
      if(node is dom.Element&&!node.attributes.containsKey('data-question'))fail('Place all question content inside numbered articles.');
    }
  }
  if(result.values.map((q)=>q.fingerprint).toSet().length!=result.length)fail('Duplicate question text.');
  return result;
}

List<Map<String,dynamic>> parseBilingualHtml(String english,String hindi,{required String targetId,required bool isPyq,bool requireExplanations=false,int? maxQuestions}){
  final en=_parse(english,'English'),hi=_parse(hindi,'Hindi');
  if(maxQuestions!=null&&(en.length>maxQuestions||hi.length>maxQuestions))throw FormatException('This bank supports up to $maxQuestions paired questions. No questions were imported.');
  if(en.length!=hi.length||en.keys.any((n)=>!hi.containsKey(n)))throw const FormatException('English and Hindi question numbers must match exactly.');
  final ordered=en.keys.toList()..sort();
  return ordered.map((n){
    final a=en[n]!,b=hi[n]!;
    if(requireExplanations&&(a.explanation.trim().isEmpty||b.explanation.trim().isEmpty)){
      throw FormatException('Q$n: add an explanation in ${a.explanation.trim().isEmpty&&b.explanation.trim().isEmpty?"both languages":a.explanation.trim().isEmpty?"English":"Hindi"}.');
    }
    List<String> imageFields(_Question q)=>[q.question,...q.options,q.explanation,q.assertion,q.reason,...?q.matchRows?.expand((r)=>r)];
    final af=imageFields(a),bf=imageFields(b);
    if(af.length==bf.length){for(var k=0;k<af.length;k++){
      if(questionImagePattern.allMatches(af[k]).length!=questionImagePattern.allMatches(bf[k]).length)throw FormatException('Q$n: image counts differ between English and Hindi in a question field.');
    }}
    if(a.type!=b.type)throw FormatException('Q$n: English and Hindi question types disagree.');
    if(a.matchRows?.length!=b.matchRows?.length)throw FormatException('Q$n: English and Hindi match-table row counts disagree.');
    if(a.answer!=b.answer)throw FormatException('Q$n: English and Hindi answer keys disagree. Check option order.');
    if(a.year.isNotEmpty&&b.year.isNotEmpty&&_norm(a.year)!=_norm(b.year))throw FormatException('Q$n: exam session labels disagree.');
    return <String,dynamic>{
      'id':'${targetId}_${isPyq?'pyq':'mock'}_pair_$n','type':a.type,
      'question':a.question,'questionHi':b.question,'options':a.options,'optionsHi':b.options,'correctIndex':a.answer,
      'explanation':a.explanation,'explanationHi':b.explanation,
      if(a.type=='assertionReason')...{'assertion':a.assertion,'assertionHi':b.assertion,'reason':a.reason,'reasonHi':b.reason},
      if(a.type=='matchList')...{'matchRows':a.matchRows,'matchRowsHi':b.matchRows},
      if(isPyq&&(a.year.isNotEmpty||b.year.isNotEmpty))'yearTag':a.year.isNotEmpty?a.year:b.year,
    };
  }).toList();
}
