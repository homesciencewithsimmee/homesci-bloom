import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'bilingual_upload_parser.dart';
import 'question_media_widget.dart';
import 'rich_notes_document.dart';
import 'rich_notes_view.dart';

class _PickedHtml{
  final String name,text;
  const _PickedHtml(this.name,this.text);
}
const _questionFileMaxBytes=16*1024*1024;
Future<_PickedHtml?> _pickHtml({int maxBytes=1024*1024}) async{
  final file=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['html','htm']);
  if(file==null)return null;
  final message='File is larger than ${maxBytes~/ (1024*1024)} MB. No content was imported.';
  final reportedLength=await file.length();
  if(reportedLength!=null&&reportedLength>maxBytes)throw FormatException(message);
  final bytes=await file.readAsBytes();
  if(bytes.length>maxBytes)throw FormatException(message);
  return _PickedHtml(file.name,utf8.decode(bytes));
}
String _error(Object e)=>e is FormatException?e.message.toString():'Could not read or save this file. Please retry.';
Widget _fileButton(String label,_PickedHtml? file,VoidCallback onTap,bool busy)=>Padding(padding:const EdgeInsets.only(top:8),child:OutlinedButton.icon(
  onPressed:busy?null:onTap,icon:Icon(file==null?Icons.upload_file:Icons.check_circle_outline),
  label:Text(file==null?label:'$label • ${file.name}',maxLines:2,overflow:TextOverflow.ellipsis)));

/// One video and its two notes files form one lecture.
class TeacherVideoPairCard extends StatefulWidget{
  final String topicTitle;
  final Future<void> Function(Map<String,dynamic>) onSave;
  const TeacherVideoPairCard({super.key,required this.topicTitle,required this.onSave});
  @override State<TeacherVideoPairCard> createState()=>_TeacherVideoPairCardState();
}
class _TeacherVideoPairCardState extends State<TeacherVideoPairCard> with AutomaticKeepAliveClientMixin{
  @override bool get wantKeepAlive=>true;
  final _url=TextEditingController(),_title=TextEditingController();
  _PickedHtml? _en,_hi;
  bool _busy=false;
  String _message='';
  @override void dispose(){_url.dispose();_title.dispose();super.dispose();}
  Future<void> _pick(bool hi)async{
    if(_busy)return;
    setState(()=>_busy=true);
    try{
      final picked=await _pickHtml(maxBytes:4*1024*1024);
      if(picked==null||!mounted)return;
      final notes=buildRichNotes(picked.text);
      setState((){if(hi){_hi=_PickedHtml(picked.name,notes);}else{_en=_PickedHtml(picked.name,notes);} _message='';});
    }catch(e){if(mounted)setState(()=>_message=_error(e));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _review()async{
    final id=youtubeUploadId(_url.text);
    if(id==null||_en==null||_hi==null){setState(()=>_message='Enter a valid YouTube link and both notes files.');return;}
    final title=_title.text.trim().isEmpty?widget.topicTitle:_title.text.trim();
    final en=_en!,hi=_hi!;
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('Review $title'),
      content:SizedBox(width:540,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('YouTube ID: $id'),
        OutlinedButton.icon(onPressed:()=>openRichNotes(ctx,'English notes',en.text),icon:const Icon(Icons.preview),label:const Text('Preview English notes')),
        OutlinedButton.icon(onPressed:()=>openRichNotes(ctx,'Hindi notes',hi.text),icon:const Icon(Icons.preview),label:const Text('Preview Hindi notes')),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save lecture draft'))]));
    if(!mounted||confirm!=true)return;
    setState(()=>_busy=true);
    try{
      await widget.onSave({'title':title,'youtubeVideoId':id,'duration':'','notesHtml':en.text,'notesHtmlHi':hi.text});
      if(mounted)setState((){_message='Lecture and both notes saved to draft.';_en=null;_hi=null;_url.clear();_title.clear();});
    }catch(e){if(mounted)setState(()=>_message=_error(e));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){super.build(context);return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('1 • YouTube lecture + bilingual notes',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
    const Text('One link, two notes files. Notes follow the selected lecture. Browser-style CSS, colors, animations and embedded PNG/JPEG images are retained. Scripts, external resources and embeds are blocked. Up to 4 MB per notes file.'),
    const SizedBox(height:8),
    TextField(controller:_url,enabled:!_busy,keyboardType:TextInputType.url,decoration:const InputDecoration(labelText:'YouTube video link',border:OutlineInputBorder())),
    const SizedBox(height:8),
    TextField(controller:_title,enabled:!_busy,decoration:InputDecoration(labelText:'Optional lecture title',hintText:widget.topicTitle,border:const OutlineInputBorder())),
    _fileButton('English notes HTML',_en,()=>_pick(false),_busy),
    _fileButton('Hindi notes HTML',_hi,()=>_pick(true),_busy),
    TextButton.icon(
      onPressed:_busy?null:()async{
        await Clipboard.setData(const ClipboardData(text:appReadyNotesPrompt));
        if(mounted)setState(()=>_message='Notes formatting prompt copied. Paste it into your AI tool with your study material.');
      },
      icon:const Icon(Icons.auto_awesome),
      label:const Text('Copy AI notes formatting prompt'),
    ),
    if(_message.isNotEmpty)Text(_message),
    FilledButton.icon(onPressed:_busy?null:_review,icon:const Icon(Icons.preview),label:const Text('Review & save lecture')),
  ])));}
}
// Native Flutter runs compute on a worker isolate so large question banks
// do not block the teacher interface during HTML parsing and validation.
List<Map<String,dynamic>> _parseQuestionPair(Map<String,dynamic> input)=>parseBilingualHtml(
  input['en'] as String,input['hi'] as String,targetId:input['target'] as String,
  isPyq:input['isPyq'] as bool,requireExplanations:true,maxQuestions:input['maxQuestions'] as int?);

class TeacherQuestionPairCard extends StatefulWidget{
  final String title,targetId;
  final bool isPyq;
  final int existingCount;
  final int? maxQuestions;
  final Future<void> Function(List<Map<String,dynamic>>) onSave;
  const TeacherQuestionPairCard({super.key,required this.title,required this.targetId,required this.isPyq,required this.existingCount,required this.onSave,this.maxQuestions});
  @override State<TeacherQuestionPairCard> createState()=>_TeacherQuestionPairCardState();
}
class _TeacherQuestionPairCardState extends State<TeacherQuestionPairCard> with AutomaticKeepAliveClientMixin{
  @override bool get wantKeepAlive=>true;
  _PickedHtml? _en,_hi;
  bool _busy=false;
  String _message='';
  Future<void> _pick(bool hi)async{
    if(_busy)return;
    setState(()=>_busy=true);
    try{
      final picked=await _pickHtml(maxBytes:_questionFileMaxBytes);
      if(picked!=null&&mounted)setState((){if(hi){_hi=picked;}else{_en=picked;} _message='';});
    }catch(e){if(mounted)setState(()=>_message=_error(e));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _review()async{
    if(_en==null||_hi==null){setState(()=>_message='Select both language files.');return;}
    if(_busy)return;
    final target=widget.targetId,isPyq=widget.isPyq;
    setState((){_busy=true;_message='Reading and validating both question files…';});
    try{
      final questions=await compute(_parseQuestionPair,{'en':_en!.text,'hi':_hi!.text,'target':target,'isPyq':isPyq,'maxQuestions':widget.maxQuestions});
      if(!mounted)return;
      if(widget.targetId!=target||widget.isPyq!=isPyq)throw const FormatException('Destination changed. Select the question files again.');
      setState(()=>_message='');
      final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:Text('Review ${questions.length} MCQs'),
        content:TeacherQuestionLanguagePreview(questions:questions,existingCount:widget.existingCount),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Replace draft bank'))]));
      if(!mounted||confirm!=true)return;
      if(widget.targetId!=target||widget.isPyq!=isPyq)throw const FormatException('Destination changed. Select the question files again.');
      await widget.onSave(questions);
      if(mounted)setState((){_message='${questions.length} bilingual MCQs saved to draft.';_en=null;_hi=null;});
    }catch(e){if(mounted)setState(()=>_message=_error(e));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){super.build(context);return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(widget.title,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
    Text('${widget.existingCount} questions in this draft bank. Use matching question numbers, types and answer keys in both HTML files. Mix standard MCQs, matching tables, assertion–reason, statements, sequences, chronology, case-based and numerical questions in each file. Include four options, one correct answer and an explanation after each question in both languages. Use the advanced template for mixed formats and embedded PNG/JPEG diagrams in both languages. Review every image before saving.'),
    Text('Long passages, options and explanations are kept in full. ${widget.maxQuestions==null?"No fixed question-count limit.":"Up to ${widget.maxQuestions} paired questions in this bank."} Up to 16 MB per language file, subject to available device memory and storage.'),
    if(widget.isPyq)const Text('Only upload verified past-paper material and exam labels.'),
    _fileButton('English MCQ HTML',_en,()=>_pick(false),_busy),
    _fileButton('Hindi MCQ HTML',_hi,()=>_pick(true),_busy),
    Wrap(spacing:8,children:[
      TextButton.icon(onPressed:()async{await Clipboard.setData(const ClipboardData(text:bilingualHtmlTemplate));if(mounted)setState(()=>_message='HTML template copied. Use it in both languages.');},icon:const Icon(Icons.copy),label:const Text('Copy HTML template')),
      TextButton.icon(onPressed:_busy?null:()async{await Clipboard.setData(const ClipboardData(text:structuredHtmlTemplate));if(mounted)setState(()=>_message='Advanced HTML example copied.');},icon:const Icon(Icons.table_chart_outlined),label:const Text('Copy advanced template')),
      TextButton.icon(onPressed:_busy?null:()async{await Clipboard.setData(const ClipboardData(text:pairedHtmlPrompt));if(mounted)setState(()=>_message='AI formatting instructions copied.');},icon:const Icon(Icons.auto_awesome),label:const Text('Copy AI formatting prompt')),
      FilledButton.icon(onPressed:_busy?null:_review,icon:const Icon(Icons.fact_check),label:const Text('Validate & preview')),
    ]),
    if(_message.isNotEmpty)Text(_message),
  ])));}
}


/// Review either complete language bank without changing the paired answers.
class TeacherQuestionLanguagePreview extends StatefulWidget {
  final List<Map<String,dynamic>> questions;
  final int existingCount;
  const TeacherQuestionLanguagePreview({super.key,required this.questions,required this.existingCount});
  @override State<TeacherQuestionLanguagePreview> createState()=>_TeacherQuestionLanguagePreviewState();
}
class _TeacherQuestionLanguagePreviewState extends State<TeacherQuestionLanguagePreview>{
  bool _hi=false;
  @override Widget build(BuildContext context){
    return SizedBox(width:540,height:400,child:Column(children:[
      Text('Replaces ${widget.existingCount} existing draft questions. Review both languages, option order and correct answers.'),
      const SizedBox(height:8),
      SegmentedButton<bool>(
        segments:const [ButtonSegment(value:false,label:Text('English')),ButtonSegment(value:true,label:Text('हिंदी'))],
        selected:{_hi},onSelectionChanged:(v)=>setState(()=>_hi=v.single)),
      const SizedBox(height:8),
      Expanded(child:ListView.builder(itemCount:widget.questions.length,itemBuilder:(_,i){
        final q=widget.questions[i];
        final suffix=_hi?'Hi':'';
        final opts=q['options$suffix'] as List;
        final rows=q['matchRows$suffix'] as List?;
        final explanation=q['explanation$suffix'] as String? ?? '';
        return Card(child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          QuestionMediaText('${i+1}. ${q['question$suffix']}',style:const TextStyle(fontWeight:FontWeight.bold)),
          if(q['type']=='assertionReason')...[
            QuestionMediaText('${_hi?"कथन":"Assertion"}: ${q['assertion$suffix']}'),
            QuestionMediaText('${_hi?"कारण":"Reason"}: ${q['reason$suffix']}'),
          ],
          if(rows!=null) Table(border:TableBorder.all(color:Colors.pink.shade100),children:[
            for(final row in rows)TableRow(children:[
              for(final cell in row as List)Padding(padding:const EdgeInsets.all(6),child:QuestionMediaText(cell.toString())),
            ]),
          ]),
          for(var j=0;j<opts.length;j++)QuestionMediaText('${String.fromCharCode(65+j)}) ${opts[j]}',
            style:TextStyle(color:j==q['correctIndex']?Colors.green.shade800:null,fontWeight:j==q['correctIndex']?FontWeight.bold:null)),
          if(explanation.isNotEmpty)...[
            const SizedBox(height:8),
            Text(_hi?'व्याख्या':'Explanation',style:const TextStyle(fontWeight:FontWeight.bold)),
            QuestionMediaText(explanation),
          ],
        ])));
      })),
    ]));
  }
}
