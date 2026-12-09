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
  String explanation='',year='';
  _Question(this.number,this.question);
}
Map<int,_Question> _parse(String source,String lang){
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
  if(questions.values.map((q)=>_norm(q.question)).toSet().length!=questions.length)fail('Duplicate question text.');
  return questions;
}
List<Map<String,dynamic>> parseBilingualHtml(String english,String hindi,{required String targetId,required bool isPyq}){
  final en=_parse(english,'English'),hi=_parse(hindi,'Hindi');
  if(en.length!=hi.length||en.keys.any((n)=>!hi.containsKey(n)))throw const FormatException('English and Hindi question numbers must match exactly.');
  final ordered=en.keys.toList()..sort();
  return ordered.map((n){
    final a=en[n]!,b=hi[n]!;
    if(a.answer!=b.answer)throw FormatException('Q$n: English and Hindi answer keys disagree. Check option order.');
    if(a.year.isNotEmpty&&b.year.isNotEmpty&&_norm(a.year)!=_norm(b.year))throw FormatException('Q$n: exam session labels disagree.');
    return <String,dynamic>{
      'id':'${targetId}_${isPyq?'pyq':'mock'}_pair_$n','type':'mcq',
      'question':a.question,'questionHi':b.question,'options':a.options,'optionsHi':b.options,'correctIndex':a.answer,
      'explanation':a.explanation,'explanationHi':b.explanation,
      if(isPyq&&(a.year.isNotEmpty||b.year.isNotEmpty))'yearTag':a.year.isNotEmpty?a.year:b.year,
    };
  }).toList();
}
