import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'question_media.dart';

const richNotesMarker='<!--simmee-rich-notes-v1-->';
const _tags={'main','section','article','header','footer','aside','nav','figure','figcaption','details','summary','div','span','p','br','h1','h2','h3','h4','h5','h6','b','strong','i','em','u','s','sub','sup','mark','small','ul','ol','li','table','thead','tbody','tfoot','tr','td','th','caption','colgroup','col','blockquote','hr','pre','code','dl','dt','dd','img','label'};
const _drop={'script','iframe','object','embed','form','input','button','select','textarea','noscript','template','svg','math','video','audio','canvas','link','meta','base','head','style'};
String _esc(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&#39;');

String buildRichNotes(String source){
  final doc=html.parse(source);
  final css=doc.querySelectorAll('style').map((e)=>e.text.replaceAll('<',r'\3c ')).join('\n');
  String render(dom.Node n){
    if(n is dom.Text)return _esc(n.data);
    if(n is! dom.Element)return '';
    final tag=n.localName??'';
    if(_drop.contains(tag)||n.attributes.containsKey('hidden'))return '';
    final children=n.nodes.map(render).join();
    if(!_tags.contains(tag))return children;
    var attrs='';
    for(final key in ['class','id','style','title','lang','dir','alt']){
      final value=n.attributes[key];
      if(value!=null)attrs+=' $key="${_esc(value)}"';
    }
    if(tag=='img'){
      final src=n.attributes['src']??'';
      try{questionImageToken(src);}catch(_){return '';}
      return '<img$attrs src="${_esc(src)}">';
    }
    if(tag=='td'||tag=='th'){
      for(final key in ['rowspan','colspan']){
        final nSpan=int.tryParse(n.attributes[key]??'');
        if(nSpan!=null&&nSpan>=1&&nSpan<=50)attrs+=' $key="$nSpan"';
      }
    }
    if(tag=='details'&&n.attributes.containsKey('open'))attrs+=' open';
    if(['br','hr','col'].contains(tag))return '<$tag$attrs>';
    return '<$tag$attrs>$children</$tag>';
  }
  final body=doc.body?.nodes.map(render).join()??'';
  if(body.trim().isEmpty)throw const FormatException('No readable notes found.');
  final bodyAttributes=['class','id','style','lang','dir'].where((k)=>doc.body?.attributes[k]!=null)
      .map((k)=>' $k="${_esc(doc.body!.attributes[k]!)}"').join();
  return '$richNotesMarker<html><head><style>$css</style></head><body$bodyAttributes>$body</body></html>';
}

// Uploaded scripts are intentionally disabled. Recognize simple CSS
// reveal pairs such as .food-section and .food-section.visible, so text
// cannot remain transparent merely because its observer never runs.
// Restrict the fallback to classes whose base rule hides them and whose
// explicit visible-state rule restores opacity. Do not change keyframes.
String _revealFallback(String css){
  final clean=css.replaceAll(RegExp(r'/\*[\s\S]*?\*/'),'');
  final classes=<String>{};
  final visible=RegExp(r'(?:^|[{}])\s*\.([a-zA-Z_][a-zA-Z0-9_-]*)\.(?:visible|is-visible|in-view|revealed)\s*\{([^{}]*)\}');
  for(final match in visible.allMatches(clean)){
    final name=match.group(1)!;
    if(!RegExp(r'(?:^|;)\s*opacity\s*:\s*1(?:\.0+)?\s*(?:!important\s*)?(?:;|$)').hasMatch(match.group(2)!))continue;
    final base=RegExp(r'(?:^|[{}])\s*\.'+RegExp.escape(name)+r'\s*\{([^{}]*)\}');
    if(base.allMatches(clean).any((m)=>RegExp(r'(?:^|;)\s*opacity\s*:\s*0(?:\.0+)?\s*(?:!important\s*)?(?:;|$)').hasMatch(m.group(1)!)))classes.add(name);
  }
  return classes.map((name)=>'.$name{opacity:1!important;transform:none!important;visibility:visible!important}').join('\n');
}

String isolatedNotesPage(String source,double fontSize){
  final safe=buildRichNotes(source);
  final doc=html.parse(safe);
  final css=doc.querySelectorAll('style').map((e)=>e.text.replaceAll('<',r'\3c ')).join('\n');
  final body=doc.body?.outerHtml??'<body></body>';
  final size=fontSize.clamp(12.0,24.0);
  final revealFallback=_revealFallback(css);
  return '''<!doctype html><html><head>
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:; font-src data:; script-src 'none'; connect-src 'none'; frame-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>html{font-size:15px;zoom:${size/15}}body{font-family:system-ui,sans-serif;line-height:1.55;margin:0;overflow-wrap:anywhere}img{max-width:100%;height:auto}table{max-width:100%}pre{white-space:pre-wrap}*{box-sizing:border-box}</style>
<style>$css</style><style>
/* The bounded native WebView is the scrolling viewport in either mode. */
html{height:auto!important;min-height:0;width:100%;max-width:100%;margin:0!important;padding:0!important;overflow-y:auto!important}
body{height:auto!important;min-height:0;width:100%;max-width:100%;margin:0!important;padding:0!important;overflow-y:visible!important}
$revealFallback
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>
</head>$body</html>''';
}

/// Shared copyable instructions for teacher-authored notes, not executable code.
const appReadyNotesPrompt = '''Create premium, visually engaging, responsive HTML study notes for Home Science with Simmee. Produce two separate complete self-contained HTML5 files, English and Hindi, with equivalent educational content. Preserve every explanation, example, diagram and table; do not truncate or invent facts.
Use the entire available screen width: html and body margin:0; padding:0; width:100%; use box-sizing:border-box, fluid widths, flexible grids, clamp(), rem and responsive media queries. Avoid fixed-width cards, excessive nested padding, large side margins, fixed-height reading containers or horizontal document overflow. Use modest padding within individual cards only. Support a narrow study panel beneath a playing lecture and full-screen portrait, landscape and tablet layouts from 280px upwards. Allow normal vertical document scrolling; wrap long text and allow wide tables to scroll horizontally in their own wrapper.
Use elegant feminine colours, gradients, shadows, emojis and CSS keyframe animations. Keep all educational content visible without JavaScript. Never hide chapters with opacity:0 or script-dependent scroll reveal. Use native details and summary for tap-to-expand content. Do not use JavaScript, event handlers, external fonts, libraries, CDNs, iframes or external images. Embed required PNG/JPEG diagrams as Base64 data URLs with descriptive alt text. Support prefers-reduced-motion. Ensure headings, tables and text remain readable when text size is changed. Return each complete HTML file without Markdown fences or omitted sections. Keep files within the current app upload limits; cloud publishing has a separate topic size limit.''';
