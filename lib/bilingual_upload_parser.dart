import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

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
</article>
</body></html>''';

const pairedHtmlPrompt = '''Prepare TWO separate UTF-8 HTML files from my supplied questions: English and Hindi. Do not invent, omit, or change questions, correct answers, explanations, or verified exam dates. Translate accurately. Use one article per question, with matching unique data-question numbers, data-type and data-answer (A/B/C/D) in both files. Keep option order identical across languages. Types: mcq, matchList, assertionReason, statement. Use <p data-field="question"> for the complete stem (include all statements for statement questions), exactly four <p data-option="A"> through D, and optional <p data-field="explanation"> and <p data-field="year">. For matchList use a <table data-field="matchRows"> with exactly two nonempty cells per row and the same row order in both languages. For assertionReason use separate <p data-field="assertion"> and <p data-field="reason">. Do not include question headings outside articles, nested articles, scripts, images, or CSS-dependent answer keys. If an answer or translation is missing or ambiguous, flag it separately for teacher review rather than guessing.''';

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
  final String question;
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
  final questions=<int,_Question>{};
  final qp=RegExp(r'^(?:(?:Q(?:uestion)?\.?|प्रश्न)\s*)?([0-9०-९]+)\s*[.):\-]\s*(.+)$',caseSensitive:false);
  final op=RegExp(r'^\(?([A-Da-dकखगघ])\s*[.)：:]\s*(.+)$');
  final ap=RegExp(r'^(?:Ans(?:wer)?|Correct(?: Answer)?|Key|उत्तर|सही उत्तर)\s*[:：\-]\s*\(?([A-Da-d1-4१-४कखगघ])\)?[.]?$',caseSensitive:false);
  final ep=RegExp(r'^(?:Exp(?:lanation)?|Solution|व्याख्या|हल)\s*[:：\-]\s*(.+)$',caseSensitive:false);
  final yp=RegExp(r'^(?:Year|Session|Exam|वर्ष)\s*[:：\-]\s*(.+)$',caseSensitive:false);
  _Question? current;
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
      final number=int.parse(_digits(q.group(1)!));
      if(number<1||number>100000)fail('Question number out of range.');
      current=_Question(number,q.group(2)!);
      continue;
    }
    final active=current;
    if(active==null)continue;
    final o=op.firstMatch(line),a=ap.firstMatch(line),e=ep.firstMatch(line),y=yp.firstMatch(line);
    if(o!=null){
      final idx=_choice(o.group(1)!);
      if(idx<0||active.options[idx].isNotEmpty)fail('Q${active.number}: repeated option.');
      active.options[idx]=o.group(2)!;
    }else if(a!=null){
      if(active.answer!=-1)fail('Q${active.number}: repeated answer key.');
      active.answer=_choice(a.group(1)!);
    }else if(e!=null){
      if(active.explanation.isNotEmpty)fail('Q${active.number}: repeated explanation.');
      active.explanation=e.group(1)!;
    }else if(y!=null){
      if(active.year.isNotEmpty)fail('Q${active.number}: repeated year.');
      active.year=y.group(1)!;
    }else{fail('Q${active.number}: unsupported line. Use the numbered HTML template.');}
  }
  finish();
  if(questions.isEmpty||questions.length>300)fail('Upload 1–300 numbered questions per file.');
  if(questions.values.map((q)=>q.fingerprint).toSet().length!=questions.length)fail('Duplicate question text.');
  return questions;
}
Map<int,_Question> _parseStructured(dom.Document document,String lang){
  final result=<int,_Question>{};
  Never fail(String message)=>throw FormatException('$lang: $message');
  final cards=document.querySelectorAll('[data-question]');
  if(cards.isEmpty||cards.length>300)fail('Upload 1–300 numbered questions per file.');
  for(final card in cards){
    if(card.localName!='article'||card.querySelector('[data-question]')!=null)fail('Use one separate article per question.');
    final n=int.tryParse(_digits(card.attributes['data-question']??''));
    if(n==null||n<1||n>100000||result.containsKey(n))fail('Missing or duplicate question number.');
    final type=card.attributes['data-type']??'mcq';
    if(!['mcq','matchList','assertionReason','statement'].contains(type))fail('Q$n: unsupported question type.');
    if(card.querySelector('script,style,img,iframe,object,embed,svg,[hidden]')!=null)fail('Q$n: remove hidden or unsupported content.');
    String visible(dom.Element e)=>e.text.replaceAll(RegExp(r'\s+'),' ').trim();
    dom.Element? field(String key,{bool requiredField=false}){
      final nodes=card.querySelectorAll('[data-field="$key"]');
      if(nodes.length>1||(requiredField&&nodes.isEmpty))fail('Q$n: missing or repeated $key.');
      if(nodes.isEmpty)return null;
      if(visible(nodes.single).isEmpty)fail('Q$n: empty $key.');
      return nodes.single;
    }
    final question=field('question',requiredField:true)!;
    final q=_Question(n,visible(question))..type=type;
    final answer=(card.attributes['data-answer']??'').trim();
    if(!RegExp(r'^[A-Da-d1-4१-४कखगघ]$').hasMatch(answer))fail('Q$n: add one explicit answer (A–D).');
    q.answer=_choice(answer);
    final options=card.querySelectorAll('[data-option]');
    if(options.length!=4)fail('Q$n: exactly four options are required.');
    for(final option in options){
      final key=(option.attributes['data-option']??'').trim();
      if(!RegExp(r'^[A-Da-dकखगघ]$').hasMatch(key))fail('Q$n: invalid option label.');
      final i=_choice(key), value=visible(option);
      if(i<0||value.isEmpty||q.options[i].isNotEmpty)fail('Q$n: empty or repeated option.');
      q.options[i]=value;
    }
    if(q.options.any((o)=>o.isEmpty)||q.options.map(_norm).toSet().length!=4)fail('Q$n: four distinct options are required.');
    q.explanation=field('explanation')?.text.trim()??'';
    q.year=field('year')?.text.trim()??'';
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
      if(rows.length<2||rows.length>20)fail('Q$n: match table needs 2–20 rows.');
      q.matchRows=rows;
    }else if(assertion!=null||reason!=null||table!=null){
      fail('Q$n: use the matching question type for these fields.');
    }
    for(final f in card.querySelectorAll('[data-field]')){
      if(!['question','explanation','year','assertion','reason','matchRows'].contains(f.attributes['data-field']))fail('Q$n: unsupported field.');
    }
    // Reject unlabelled visible content instead of silently dropping a question or answer.
    for(final node in card.nodes){
      if(node is dom.Text&&node.data.trim().isNotEmpty)fail('Q$n: unlabelled text inside article.');
      if(node is dom.Element&&!node.attributes.containsKey('data-field')&&!node.attributes.containsKey('data-option'))fail('Q$n: label each direct content element.');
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

List<Map<String,dynamic>> parseBilingualHtml(String english,String hindi,{required String targetId,required bool isPyq}){
  final en=_parse(english,'English'),hi=_parse(hindi,'Hindi');
  if(en.length!=hi.length||en.keys.any((n)=>!hi.containsKey(n)))throw const FormatException('English and Hindi question numbers must match exactly.');
  final ordered=en.keys.toList()..sort();
  return ordered.map((n){
    final a=en[n]!,b=hi[n]!;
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
