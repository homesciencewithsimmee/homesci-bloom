import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'mcq_bulk_parser.dart';
import 'teacher_content_studio.dart';
import 'models_and_data.dart';
import 'remote_app_config.dart';
import 'syllabus_data.dart';
import 'teacher_design_tabs.dart';
import 'ai_doubt_service.dart';
import 'growth_and_leaderboard.dart';
import 'pilot_backend.dart';
import 'staging_orders.dart';
import 'animations.dart';

const _owner = 'homesciencewithsimmee';
const _repo = 'homesci-bloom';
const _file = 'syllabus_content.json';
const _rawUrl = 'https://raw.githubusercontent.com/$_owner/$_repo/main/$_file';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SimmeeTeacherApp());
}

class SimmeeTeacherApp extends StatelessWidget {
  const SimmeeTeacherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simmee Teacher',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF880E4F)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFDF7FA),
      ),
      home: const _TeacherLoginGate(),
    );
  }
}

class _TeacherLoginGate extends StatefulWidget {
  const _TeacherLoginGate();
  @override
  State<_TeacherLoginGate> createState() => _TeacherLoginGateState();
}
class _TeacherLoginGateState extends State<_TeacherLoginGate> {
  bool _busy = true, _allowed = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    PilotBackend.onSessionInvalidated = () {
      if (mounted) setState(() { _allowed = false; _error = 'Please sign in again to continue.'; });
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) { _busy = false; _login(restore: true); }
    });
  }
  @override
  void dispose() {
    PilotBackend.onSessionInvalidated = null;
    super.dispose();
  }
  Future<void> _login({bool restore = false}) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final account = restore ? await PilotBackend.restoreSession() : await PilotBackend.signIn();
      if (!mounted || account == null) return;
      final result = await PilotBackend.post({'action': 'teacher_students', 'limit': 1});
      if (!mounted) return;
      if (result['ok'] != true) {
        setState(() => _error = result['error'] == 'FORBIDDEN'
          ? 'This account is not authorized for teacher access. Choose your teacher account.'
          : 'Teacher access could not be verified. Retry with a connection.');
        return;
      }
      setState(() => _allowed = true);
    } on PilotSessionException catch (e) {
      if (mounted) setState(() => _error = e.code == 'SESSION_BACKEND_SETUP_REQUIRED'
        ? 'Sign-in is temporarily unavailable. Please contact support.' : 'Could not open your dashboard. Please try again.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not verify teacher access. Retry or choose your authorized account.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    if (_allowed) return TeacherAdminHome(onSignOut: () async {
      setState(() { _allowed = false; _busy = true; });
      try { await PilotBackend.signOut(); }
      catch (_) { if (mounted) setState(() => _error = 'Could not sign out. Please try again.'); }
      finally { if (mounted) setState(() => _busy = false); }
    });
    if (_busy) return const BloomLoadingScreen(teacher: true);
    return Scaffold(
      appBar: AppBar(title: const Text('Simmee Teacher • Test')),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Sign in with your authorized teacher account.'),
          const SizedBox(height: 16),
          if (_error != null) Text(_error!),
          FilledButton(onPressed: _busy ? null : () => _login(restore: true),
            child: const Text('Try again')),
          TextButton(onPressed: _busy ? null : () => _login(), child: const Text('Continue with Google')),
          TextButton(onPressed: _busy ? null : () async {
            setState(() { _busy = true; _error = null; });
            try { await PilotBackend.signOut(); }
            catch (_) { if (mounted) setState(() => _error = 'Could not sign out. Please try again.'); }
            finally { if (mounted) setState(() => _busy = false); }
          }, child: const Text('Sign out')),
        ],
      ))),
    );
  }
}

class TeacherAdminHome extends StatefulWidget {
  final Future<void> Function()? onSignOut;
  const TeacherAdminHome({super.key, this.onSignOut});
  @override
  State<TeacherAdminHome> createState() => _TeacherAdminHomeState();
}

class _TeacherAdminHomeState extends State<TeacherAdminHome> {
  final Map<String, Map<String, dynamic>> _subStore = {};
  final Map<String, Map<String, dynamic>> _paidStore = {};
  RemoteAppConfig _appConfig = const RemoteAppConfig();

  int _uIdx = 0, _sIdx = 0;
  bool _noteHi = false, _busy = false, _draftReady = false;
  String _ghToken = '', _bulkTarget = 'mock';
  String _packId = 'homesci_special_pyq_pdf';
  List<Map<String, dynamic>> _previewParsed = [];
  String? _previewTopic, _previewTarget;
  final Map<String,String> _studioVideoSelection = {};

  final _vT = TextEditingController(), _vU = TextEditingController();
  final _vD = TextEditingController(text: '18:00');
  final _nCtrl = TextEditingController();
  final _bulkCtrl = TextEditingController();
  final _bulkYear = TextEditingController(text: 'UGC NET 2026');
  final _pT = TextEditingController(), _pB = TextEditingController();
  final _pdfT = TextEditingController(), _pdfU = TextEditingController();

  SyllabusUnit get _unit => actualHomeScienceUnits[_uIdx];
  SubTopic get _sub => _unit.subTopics[_sIdx];

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  final String _draftKey = 'teacher_draft_v3:${Uri.encodeComponent(PilotBackend.email ?? "signed-out")}';

  Future<void> _loadLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('teacher_gh_token');
    if (!mounted) return;
    final raw = p.getString(_draftKey);
    if (raw != null) _mergeJson(raw);
    _syncNote();
    setState(() => _draftReady = true);
  }

  Future<void> _saveLocal() async {
    final draft = _buildJson();
    final p = await SharedPreferences.getInstance();
    if (!await p.setString(_draftKey, draft)) throw StateError('Draft save failed');
  }

  Map<String, dynamic> _curSub() => _subStore.putIfAbsent(_sub.id, () => {
        'id': _sub.id,
        'code': _sub.code,
        'title': _sub.title,
        'titleHi': _sub.titleHi ?? _sub.title,
        'description': _sub.description,
        'videos': <Map<String, dynamic>>[],
        'notesHtml': '',
        'notesHtmlHi': '',
        'mockQuestions': <Map<String, dynamic>>[],
        'pyqQuestions': <Map<String, dynamic>>[],
      });

  Map<String, dynamic> _curPack() => _paidStore.putIfAbsent(_packId, () => {
        'productId': _packId,
        'htmlModules': <Map<String, dynamic>>[],
        'pdfs': <Map<String, dynamic>>[],
        'exclusiveMocks': <Map<String, dynamic>>[],
      });

  void _syncNote() {
    final d = _curSub();
    _nCtrl.text = (_noteHi ? d['notesHtmlHi'] : d['notesHtml']) ?? '';
  }

  void _mergeJson(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['appConfig'] is Map<String, dynamic>) {
        _appConfig = RemoteAppConfig.fromJson(j['appConfig']);
      }
      for (final x in (j['subTopics'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(x);
        for (final k in ['videos', 'mockQuestions', 'pyqQuestions']) {
          m[k] = (m[k] as List? ?? [])
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        _subStore[m['id']] = m;
      }
      for (final x in (j['specialPacks'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(x);
        for (final k in ['htmlModules', 'pdfs']) {
          m[k] = (m[k] as List? ?? [])
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        _paidStore[m['productId']] = m;
      }
    } catch (_) {}
  }

  String _buildJson({bool includePrivate = true}) {
    final subs = _subStore.values.where((d) =>
        (d['videos'] as List).isNotEmpty ||
        (d['notesHtml'] as String).trim().isNotEmpty ||
        (d['notesHtmlHi'] as String).trim().isNotEmpty ||
        (d['mockQuestions'] as List).isNotEmpty ||
        (d['pyqQuestions'] as List).isNotEmpty).toList();
    final packs = _paidStore.values.where((p) =>
        (p['htmlModules'] as List).isNotEmpty ||
        (p['pdfs'] as List).isNotEmpty ||
        (p['exclusiveMocks'] as List? ?? []).isNotEmpty).toList();
    return const JsonEncoder.withIndent('  ').convert({
      'appConfig': _appConfig.toJson(),
      'subTopics': subs,
      if (includePrivate) 'specialPacks': packs,
    });
  }

  void _msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> _loadLive() async {
    final proceed = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Load live content?'),content:const Text('Matching draft topics may be replaced. Copy your draft JSON first if you need a backup.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Load'))]));
    if (!mounted || proceed != true) return;
    setState(() => _busy = true);
    try {
      final r = await http
          .get(Uri.parse('$_rawUrl?v=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (r.statusCode == 200) {
        _mergeJson(r.body);
        _contentRevisions.clear();
        await _saveLocal();
        if (!mounted) return;
        _syncNote();
        _msg('Loaded live student app settings & content! ☁️');
      } else {
        _msg('No live content yet.');
      }
    } catch (_) {
      _msg('Check internet connection.');
    }
    if (mounted) setState(() => _busy = false);
  }

  final Map<String,String?> _contentRevisions={};
  Future<void> _loadPublishedTopic() async {
    if(_busy)return;
    final id=_sub.id;
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Load published test topic?'),content:const Text('This replaces the selected local topic draft with its published test version. Copy your draft first if needed.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Load'))]));
    if(!mounted||confirm!=true||_sub.id!=id)return;
    setState(()=>_busy=true);
    try{
      final r=await PilotBackend.post({'action':'content_get_v1','topicId':id});
      if(r['ok']!=true)throw FormatException(r['error']?.toString()??'Could not load content.');
      if(!mounted||_sub.id!=id)return;
      if(r['topic']==null){_contentRevisions[id]=null;_msg('No published test version yet. Your draft is unchanged.');return;}
      final previous=_subStore[id];
      _subStore[id]=Map<String,dynamic>.from(r['topic'] as Map);
      try{await _saveLocal();}catch(_){if(previous!=null)_subStore[id]=previous;rethrow;}
      _contentRevisions[id]=r['revision'] as String?;
      if(mounted){_syncNote();_msg('Published test topic loaded.');}
    }catch(e){_msg(e is FormatException?e.message.toString():'Content service unavailable. Check backend setup.');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _publishLive() async {
    if(_busy)return;
    final id=_sub.id;
    final topic=jsonDecode(jsonEncode(_curSub())) as Map<String,dynamic>;
    if(utf8.encode(jsonEncode(topic)).length>2*1024*1024){_msg('Test publishing supports up to 2 MB per topic. Your draft is retained.');return;}
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Publish this free test topic?'),content:Text('This replaces the entire published test topic, including removed lectures and question banks. Only free content is included. Production and premium content stay unchanged. Topic: '+_sub.title),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Publish test topic'))]));
    if(!mounted||confirm!=true||_sub.id!=id)return;
    setState(()=>_busy=true);
    try{
      if(!_contentRevisions.containsKey(id)){
        final r=await PilotBackend.post({'action':'content_get_v1','topicId':id});
        if(r['ok']!=true)throw FormatException(r['error']?.toString()??'Backend setup required');
        if(r['revision']!=null)throw const FormatException('A published version exists. Load it before editing and publishing again. Back up this draft first.');
        _contentRevisions[id]=null;
      }
      final r=await PilotBackend.post({'action':'content_publish_v1','topicId':id,'expectedRevision':_contentRevisions[id],'topic':topic});
      if(r['ok']!=true)throw FormatException(r['error']?.toString()??'Publication not confirmed');
      _contentRevisions[id]=r['revision'] as String?;
      _msg('Test topic published. Students can refresh study content.');
    }catch(e){_msg(e is FormatException?e.message.toString():'Publication not confirmed. Load published content before retrying.');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _restorePublishedTopic() async {
    if(_busy)return;
    final id=_sub.id;
    if(_contentRevisions[id]==null){_msg('Load published test topic first.');return;}
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Restore previous published version?'),content:const Text('Students will receive the previous test snapshot. Your local draft is unchanged.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Restore'))]));
    if(!mounted||confirm!=true||_sub.id!=id)return;
    setState(()=>_busy=true);
    try{
      final r=await PilotBackend.post({'action':'content_restore_v1','topicId':id,'expectedRevision':_contentRevisions[id]});
      if(r['ok']!=true)throw FormatException(r['error']?.toString()??'Restore not confirmed');
      _contentRevisions.remove(id);
      _msg('Previous test version restored. Load it before further editing.');
    }catch(e){_msg(e is FormatException?e.message.toString():'Restore not confirmed.');}
    finally{if(mounted)setState(()=>_busy=false);}
  }

  void _tokenDialog() {
    _msg('No GitHub token is needed in the staging app.');
  }

  /// 1-CLICK FILE PICKER FOR BULK MCQs (.HTML, .PDF, .TXT)!
  Future<void> _pickBulkMcqFile() async {
    final topic = _sub.id;
    final target = _bulkTarget;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['html', 'htm', 'pdf', 'txt'],
      );
      if (file == null || !mounted) return;
      setState(() => _busy = true);
      final bytes = await file.readAsBytes();
      final extracted = McqBulkParser.extractTextFromBytes(bytes, file.name);
      if (!mounted) return;
      if (_sub.id != topic || _bulkTarget != target) {
        _msg('Topic or question type changed. Please select the file again.');
      } else {
        _bulkCtrl.text = extracted;
        _runBulkParse(extracted);
      }
    } catch (e) {
      _msg('Could not read file: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _runBulkParse(String text) {
    final parsed = McqBulkParser.parseBulkMcqs(
      rawText: text,
      topicId: _sub.id,
      isPyq: _bulkTarget == 'pyq',
      defaultYearTag: _bulkYear.text.trim().isEmpty
          ? 'UGC NET PYQ'
          : _bulkYear.text.trim(),
    );
    setState(() {
      _previewParsed = parsed;
      _previewTopic = _sub.id;
      _previewTarget = _bulkTarget;
    });
    _msg(parsed.isEmpty
        ? 'No MCQs detected — tap "Copy Sample" to check format!'
        : '✅ Auto-detected ${parsed.length} MCQs! Tap Import All below.');
  }

  void _importParsedMcqs() {
    if (_previewParsed.isEmpty) return;
    if (_previewTopic != _sub.id || _previewTarget != _bulkTarget) {
      return _msg('Topic or question type changed. Auto-detect again before importing.');
    }
    final key = _bulkTarget == 'mock' ? 'mockQuestions' : 'pyqQuestions';
    final target = _curSub()[key] as List;
    String fingerprint(Map q) => (q['question'] ?? '').toString().trim().toLowerCase() + '|' + jsonEncode(q['options']);
    final seen = target.whereType<Map>().map(fingerprint).toSet();
    final unique = _previewParsed.where((q) => seen.add(fingerprint(q))).toList();
    target.addAll(unique);
    final count = unique.length;
    _previewParsed = [];
    _bulkCtrl.clear();
    _saveLocal();
    setState(() {});
    _msg('🎉 Imported $count MCQs into ${_sub.code} ${_bulkTarget.toUpperCase()}!');
  }

  Future<void> _pickHtmlForNotes() async {
    final topic = _sub.id;
    final hi = _noteHi;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final content = utf8.decode(bytes, allowMalformed: true);
    if (!mounted) return;
    if (_sub.id != topic || _noteHi != hi) return _msg('Topic or language changed. Please select the file again.');
    _nCtrl.text = content;
    _curSub()[_noteHi ? 'notesHtmlHi' : 'notesHtml'] = content;
    _saveLocal();
    setState(() {});
    _msg('Loaded notes from ${file.name}! 📄');
  }

  Future<void> _pickHtmlForPaid() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    _pB.text = utf8.decode(bytes, allowMalformed: true);
    if (_pT.text.trim().isEmpty) {
      _pT.text = file.name.replaceAll(RegExp(r'\.(html?|txt)$', caseSensitive: false), '');
    }
    setState(() {});
    _msg('Loaded ${file.name}! Tap + Add Study Guide.');
  }

  void _addVid() {
    final t = _vT.text.trim(), u = _vU.text.trim();
    if (t.isEmpty || u.isEmpty) return _msg('Enter Title & YouTube Link');
    final m = RegExp(r'(?:v=|youtu\.be\/|shorts\/|embed\/)([A-Za-z0-9_-]{11})')
        .firstMatch(u);
    final videoId = m != null ? m.group(1)! : u;
    if (!RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(videoId)) return _msg('Enter a valid YouTube video ID or link.');
    (_curSub()['videos'] as List).add({
      'title': t,
      'youtubeVideoId': videoId,
      'duration': _vD.text.trim().isEmpty ? '18:00' : _vD.text.trim(),
    });
    _vT.clear();
    _vU.clear();
    _saveLocal();
    setState(() {});
    _msg('Video added! 🎬');
  }

  Future<void> _saveStudioTopic(String id, String key, dynamic value) async {
    if (_busy || _sub.id != id || !mounted) throw const FormatException('Topic changed. Select files again.');
    final d = _curSub();
    final previous = d[key];
    setState(() { _busy = true; d[key] = value; });
    try { await _saveLocal(); }
    catch (_) { d[key] = previous; rethrow; }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _saveStudioVideo(String id, Map<String,dynamic> video) async {
    if (_sub.id != id) throw const FormatException('Topic changed. Select files again.');
    final videos = List<Map<String,dynamic>>.from(_curSub()['videos'] as List);
    if (videos.any((v) => v['youtubeVideoId'] == video['youtubeVideoId'])) {
      final previous=videos.firstWhere((v)=>v['youtubeVideoId']==video['youtubeVideoId']);
      final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Replace lecture notes?'),content:const Text('This replaces both notes files and the title. Existing lecture question banks are kept.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Replace'))]));
      if(!mounted||confirm!=true)throw const FormatException('Replacement cancelled.');
      await _saveStudioTopic(id,'videos',videos.map((v)=>v==previous?{...v,...video}:v).toList());
      return;
    }
    await _saveStudioTopic(id, 'videos', [...videos, video]);
  }
  Future<void> _saveStudioPremium(String packId, List<Map<String,dynamic>> questions) async {
    if (_busy || _packId != packId || !mounted) throw const FormatException('Pack changed. Select files again.');
    final p = _curPack(), previous = p['exclusiveMocks'];
    setState(() { _busy = true; p['exclusiveMocks'] = questions; });
    try { await _saveLocal(); }
    catch (_) { p['exclusiveMocks'] = previous; rethrow; }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _saveStudioVideoBank(String topicId,String videoId,String field,List<Map<String,dynamic>> questions) async {
    if (_busy || !mounted || _sub.id != topicId || _studioVideoSelection[topicId] != videoId) {
      throw const FormatException('Lecture selection changed. Select the files again.');
    }
    final videos=List<Map<String,dynamic>>.from((_curSub()['videos'] as List).map((v)=>Map<String,dynamic>.from(v as Map)));
    final index=videos.indexWhere((v)=>v['youtubeVideoId']==videoId);
    if(index<0)throw const FormatException('Lecture no longer exists.');
    if(questions.length>2000)throw const FormatException('Maximum 2000 paired questions per lecture bank.');
    videos[index]={...videos[index],field:questions};
    await _saveStudioTopic(topicId,'videos',videos);
  }
  Future<void> _removeDraftField(String topicId,String field,{String? videoId}) async {
    if(_busy||_sub.id!=topicId)return;
    final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Remove draft content?'),
      content:Text(field=='videos'?'Remove this lecture and its notes and question banks from the local draft? This does not change live student content.':'Remove the selected content from the local draft? This does not change live student content.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Remove draft'))]));
    if(!mounted||confirm!=true||_sub.id!=topicId)return;
    try{
      if(videoId==null){
        await _saveStudioTopic(topicId,field,field.startsWith('notes')?'':<Map<String,dynamic>>[]);
      }else{
        final videos=List<Map<String,dynamic>>.from((_curSub()['videos'] as List).map((v)=>Map<String,dynamic>.from(v as Map)));
        if(field=='videos'){
          await _saveStudioTopic(topicId,'videos',videos.where((v)=>v['youtubeVideoId']!=videoId).toList());
        }else{
          final updated=videos.map((v)=>v['youtubeVideoId']==videoId?{...v,field:field.startsWith('notes')?'':<Map<String,dynamic>>[]}:v).toList();
          if(field=='notesHtml')for(final v in updated){if(v['youtubeVideoId']==videoId)v['notesHtmlHi']='';}
          await _saveStudioTopic(topicId,'videos',updated);
        }
      }
      if(mounted){_syncNote();setState((){});_msg('Draft content removed.');}
    }catch(_){_msg('Could not save removal. Draft retained.');}
  }
  Widget _studioTab() {
    final id = _sub.id, d = _curSub();
    final videos=<String,Map<String,dynamic>>{};
    for(final raw in d['videos'] as List){
      final v=Map<String,dynamic>.from(raw as Map);
      final videoId=v['youtubeVideoId'];
      if(videoId is String && videoId.isNotEmpty)videos.putIfAbsent(videoId,()=>v);
    }
    final selected=_studioVideoSelection[id];
    final video=videos[selected];
    return Column(children: [
      _topicPickerBar(),
      Expanded(child: ListView(key: ValueKey('studio-$id'),padding: const EdgeInsets.all(12),children: [
        const Text('Quick Upload Studio',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
        const Text('Select a topic, upload matching files, review and save. Drafts are saved locally. Publish only the selected free topic to the test student app after backend setup.'),
        Wrap(spacing:8,runSpacing:4,children:[FilledButton.icon(onPressed:_busy?null:_publishLive,icon:const Icon(Icons.cloud_upload_outlined),label:const Text('Publish test topic')),OutlinedButton(onPressed:_busy?null:_loadPublishedTopic,child:const Text('Load published test topic')),OutlinedButton(onPressed:_busy?null:_restorePublishedTopic,child:const Text('Restore previous version'))]),
        const Text('Test publishing: free content only; 2 MB per topic, 8 MB total. Larger drafts remain local.'),
        Text('${(d['videos'] as List).length} lectures • ${(d['pyqQuestions'] as List).length} PYQs • ${(d['mockQuestions'] as List).length} mocks'),
        TeacherVideoPairCard(key:ValueKey('video-$id'),topicTitle:_sub.title,onSave:(video)=>_saveStudioVideo(id,video)),
        const SizedBox(height:12),
        const Text('Lecture-specific question banks',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        const Text('Select a saved lecture. Each lecture supports 2000 bilingual PYQs and 2000 bilingual practice mock questions.'),
        DropdownButton<String>(
          isExpanded:true,
          hint:const Text('Select lecture'),
          value:video==null?null:selected,
          items:[for(final entry in videos.entries)DropdownMenuItem(value:entry.key,child:Text(entry.value['title']?.toString()??entry.key,overflow:TextOverflow.ellipsis))],
          onChanged:_busy?null:(v){if(v!=null)setState(()=>_studioVideoSelection[id]=v);}),
        if(video!=null && selected!=null)...[
          Wrap(spacing:8,runSpacing:4,children:[
            OutlinedButton.icon(onPressed:_busy?null:()=>_removeDraftField(id,'videos',videoId:selected),icon:const Icon(Icons.delete_outline),label:const Text('Remove lecture draft')),
            OutlinedButton(onPressed:_busy?null:()=>_removeDraftField(id,'notesHtml',videoId:selected),child:const Text('Clear both notes')),
            OutlinedButton(onPressed:_busy?null:()=>_removeDraftField(id,'pyqQuestions',videoId:selected),child:const Text('Clear lecture PYQs')),
            OutlinedButton(onPressed:_busy?null:()=>_removeDraftField(id,'mockQuestions',videoId:selected),child:const Text('Clear lecture mocks')),
          ]),
          TeacherQuestionPairCard(key:ValueKey('video-pyq-$id-$selected'),title:'Lecture PYQs',targetId:'${id}_video_$selected',isPyq:true,maxQuestions:2000,existingCount:(video['pyqQuestions'] as List? ?? []).length,onSave:(qs)=>_saveStudioVideoBank(id,selected,'pyqQuestions',qs)),
          TeacherQuestionPairCard(key:ValueKey('video-mock-$id-$selected'),title:'Lecture practice mock',targetId:'${id}_video_$selected',isPyq:false,maxQuestions:2000,existingCount:(video['mockQuestions'] as List? ?? []).length,onSave:(qs)=>_saveStudioVideoBank(id,selected,'mockQuestions',qs)),
        ],
        const Divider(),
        const Text('Shared topic banks (used when no lecture-specific bank exists)'),
        Wrap(spacing:8,children:[OutlinedButton(onPressed:_busy?null:()=>_removeDraftField(id,'pyqQuestions'),child:const Text('Clear topic PYQs')),OutlinedButton(onPressed:_busy?null:()=>_removeDraftField(id,'mockQuestions'),child:const Text('Clear topic mocks'))]),
        TeacherQuestionPairCard(key:ValueKey('pyq-$id'),title:'2 • Topic PYQ question bank',targetId:id,isPyq:true,existingCount:(d['pyqQuestions'] as List).length,onSave:(qs)=>_saveStudioTopic(id,'pyqQuestions',qs)),
        TeacherQuestionPairCard(key:ValueKey('mock-$id'),title:'3 • Topic practice mock question bank',targetId:id,isPyq:false,existingCount:(d['mockQuestions'] as List).length,onSave:(qs)=>_saveStudioTopic(id,'mockQuestions',qs)),
        const Text('For premium questions, use Premium → Bilingual test bank.'),
      ])),
    ]);
  }

  Widget _topicPickerBar() => Container(
        color: const Color(0xFFFFF0F5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          children: [
            DropdownButton<int>(
              isExpanded: true,
              value: _uIdx,
              items: List.generate(
                actualHomeScienceUnits.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(
                    '${actualHomeScienceUnits[i].romanNumeral}: ${actualHomeScienceUnits[i].title}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              onChanged: _busy ? null : (v) => setState(() {
                _uIdx = v!;
                _sIdx = 0;
                _syncNote();
              }),
            ),
            DropdownButton<int>(
              isExpanded: true,
              value: _sIdx,
              items: List.generate(
                _unit.subTopics.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(
                    '${_unit.subTopics[i].code} — ${_unit.subTopics[i].title}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              onChanged: _busy ? null : (v) => setState(() {
                _sIdx = v!;
                _syncNote();
              }),
            ),
          ],
        ),
      );

  @override
  void dispose() {
    for (final c in [_vT, _vU, _vD, _nCtrl, _bulkCtrl, _bulkYear, _pT, _pB, _pdfT, _pdfU]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_draftReady) return const Scaffold(body: Center(child:CircularProgressIndicator()));
    final d = _curSub(), p = _curPack(), currentPackId = _packId;
    return DefaultTabController(
      length: 9,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF880E4F),
          foregroundColor: Colors.white,
          title: const Text('Simmee Teacher', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(tooltip: 'Load Live', icon: const Icon(Icons.cloud_download_rounded), onPressed: _busy ? null : _loadLive),
            IconButton(
              tooltip: 'Copy free-content draft for review',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _buildJson(includePrivate: false)));
                _msg('Free-content draft copied. Premium drafts are excluded.');
              },
            ),
            IconButton(tooltip:'Sign out',icon:const Icon(Icons.logout),onPressed:widget.onSignOut),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.amberAccent,
            tabs: [
              Tab(text: '🌸 Quick Upload'),
              Tab(text: '⚡ Bulk MCQ'),
              Tab(text: '🎬 Video & Notes'),
              Tab(text: '🎨 Design'),
              Tab(text: '➕ Custom Tabs'),
              Tab(text: '💎 Premium'),
              Tab(text: '💬 Doubts'),
              Tab(text: '👥 Students'),
              Tab(text: '🧾 Test Orders'),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                children: [
                  _studioTab(),
                  // TAB 1: 1-CLICK BULK HTML / PDF MCQ UPLOADER!
                  Column(
                    children: [
                      _topicPickerBar(),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(14),
                          children: [
                            Row(children: [
                              ChoiceChip(label: const Text('Into Mock Tab'), selected: _bulkTarget == 'mock', onSelected: (_) => setState(() => _bulkTarget = 'mock')),
                              const SizedBox(width: 8),
                              ChoiceChip(label: const Text('Into PYQ Tab'), selected: _bulkTarget == 'pyq', onSelected: (_) => setState(() => _bulkTarget = 'pyq')),
                            ]),
                            if (_bulkTarget == 'pyq') ...[
                              const SizedBox(height: 8),
                              TextField(controller: _bulkYear, decoration: const InputDecoration(labelText: 'Default PYQ Year Tag', isDense: true, border: OutlineInputBorder())),
                            ],
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC2185B), padding: const EdgeInsets.symmetric(vertical: 13)),
                              onPressed: _busy ? null : _pickBulkMcqFile,
                              icon: const Icon(Icons.upload_file_rounded),
                              label: const Text('Upload Single .HTML / .PDF / .TXT File'),
                            ),
                            const SizedBox(height: 8),
                            Wrap(spacing: 8, children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(const ClipboardData(text: McqBulkParser.sampleTemplate));
                                  _msg('Sample format copied! 📄');
                                },
                                icon: const Icon(Icons.article_outlined, size: 16),
                                label: const Text('Copy Sample'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(const ClipboardData(text: McqBulkParser.aiFormatterPrompt));
                                  _msg('AI Formatter Prompt copied! Paste with messy PDFs in Gemini.');
                                },
                                icon: const Icon(Icons.auto_awesome, size: 16),
                                label: const Text('Copy AI Prompt'),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _bulkCtrl,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                labelText: 'Or Paste Bulk Bilingual MCQs Here',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _runBulkParse(_bulkCtrl.text),
                                  child: const Text('Auto-Detect Questions'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _previewParsed.isEmpty ? null : _importParsedMcqs,
                                  child: Text('Import (${_previewParsed.length})'),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            Text(
                              'Currently in ${_sub.code}: Mocks (${(d['mockQuestions'] as List).length}) • PYQs (${(d['pyqQuestions'] as List).length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF880E4F)),
                            ),
                            if (_previewParsed.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Text('Preview Detected MCQs:', style: TextStyle(fontWeight: FontWeight.bold)),
                              ..._previewParsed.take(5).map((q) => Card(
                                child: ListTile(
                                  dense: true,
                                  title: Text(q['question'], maxLines: 2, overflow: TextOverflow.ellipsis),
                                  subtitle: Text('Ans: Option ${String.fromCharCode(65 + (q['correctIndex'] as int))} • Hindi: ${q['questionHi'] != null ? "Yes ✓" : "No"}'),
                                ),
                              )),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  // TAB 2: VIDEOS & NOTES
                  Column(
                    children: [
                      _topicPickerBar(),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(14),
                          children: [
                            const Text('Add YouTube Video', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            TextField(controller: _vT, decoration: const InputDecoration(labelText: 'Video Title', isDense: true, border: OutlineInputBorder())),
                            const SizedBox(height: 6),
                            TextField(controller: _vU, decoration: const InputDecoration(labelText: 'YouTube Link or ID', isDense: true, border: OutlineInputBorder())),
                            const SizedBox(height: 6),
                            FilledButton.icon(onPressed: _addVid, icon: const Icon(Icons.add), label: const Text('Add Video')),
                            ...(d['videos'] as List).asMap().entries.map((e) => Card(
                              child: ListTile(
                                dense: true,
                                title: Text(e.value['title']),
                                subtitle: Text('ID: ${e.value['youtubeVideoId']}'),
                                trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { (d['videos'] as List).removeAt(e.key); _saveLocal(); setState(() {}); }),
                              ),
                            )),
                            const Divider(height: 24),
                            Row(children: [
                              ChoiceChip(label: const Text('EN Notes'), selected: !_noteHi, onSelected: (_) => setState(() { _noteHi = false; _syncNote(); })),
                              const SizedBox(width: 8),
                              ChoiceChip(label: const Text('हिंदी Notes'), selected: _noteHi, onSelected: (_) => setState(() { _noteHi = true; _syncNote(); })),
                              const Spacer(),
                              OutlinedButton.icon(onPressed: _pickHtmlForNotes, icon: const Icon(Icons.upload_file, size: 16), label: const Text('Upload File')),
                            ]),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _nCtrl,
                              maxLines: 6,
                              onChanged: (v) { d[_noteHi ? 'notesHtmlHi' : 'notesHtml'] = v; _saveLocal(); setState(() {}); },
                              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Type or upload notes file...'),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFF3D1E0)), borderRadius: BorderRadius.circular(12)),
                              child: HtmlWidget(_nCtrl.text.isEmpty ? '<p>Notes Preview...</p>' : _nCtrl.text),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // TAB 3: FULL APP DESIGN, COLORS, FONTS, TEXTS & TAB NAMES
                  TeacherDesignTab(
                    config: _appConfig,
                    onChanged: (next) {
                      setState(() => _appConfig = next);
                      _saveLocal();
                    },
                  ),

                  // TAB 4: CREATE NEW CUSTOM TABS
                  TeacherCustomTabsTab(
                    config: _appConfig,
                    onChanged: (next) {
                      setState(() => _appConfig = next);
                      _saveLocal();
                    },
                  ),

                  // TAB 5: PREMIUM TEST SERIES
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      DropdownButton<String>(
                        isExpanded: true,
                        value: _packId,
                        items: const [
                          DropdownMenuItem(value: 'homesci_special_pyq_pdf', child: Text('10-Year PYQ Pack (₹199)')),
                          DropdownMenuItem(value: 'homesci_special_mock_series', child: Text('JRF Mock Series (₹299)')),
                          DropdownMenuItem(value: 'homesci_complete_jrf_combo', child: Text('Complete Combo (₹399)')),
                        ],
                        onChanged: _busy ? null : (v) => setState(() => _packId = v!),
                      ),
                      const SizedBox(height: 8),
                      TeacherQuestionPairCard(key: ValueKey('premium-$currentPackId'),
                        title: 'Bilingual premium test bank (private draft)',targetId:currentPackId,isPyq:false,
                        existingCount:(p['exclusiveMocks'] as List? ?? []).length,
                        onSave:(qs)=>_saveStudioPremium(currentPackId,qs)),
                      const Text('Premium drafts are not included in the public export. Secure delivery must be configured before students receive them.'),
                      OutlinedButton.icon(onPressed: _pickHtmlForPaid, icon: const Icon(Icons.upload_file), label: const Text('Pick .HTML Study Guide File')),
                      const SizedBox(height: 8),
                      TextField(controller: _pT, decoration: const InputDecoration(labelText: 'Study Guide Title', isDense: true, border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _pB, maxLines: 4, decoration: const InputDecoration(labelText: 'Guide Content', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () {
                          if (_pT.text.trim().isEmpty || _pB.text.trim().isEmpty) return;
                          (p['htmlModules'] as List).add({'title': _pT.text.trim(), 'subtitle': 'Premium Guide', 'htmlContent': _pB.text.trim()});
                          _pT.clear(); _pB.clear(); _saveLocal(); setState(() {}); _msg('Guide added! 💎');
                        },
                        child: const Text('+ Add Study Guide'),
                      ),
                      const Divider(height: 22),
                      TextField(controller: _pdfT, decoration: const InputDecoration(labelText: 'PDF Title', isDense: true, border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _pdfU, decoration: const InputDecoration(labelText: 'PDF Link', isDense: true, border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () {
                          if (_pdfT.text.trim().isEmpty || _pdfU.text.trim().isEmpty) return;
                          (p['pdfs'] as List).add({'title': _pdfT.text.trim(), 'subtitle': 'PDF', 'pdfUrl': _pdfU.text.trim()});
                          _pdfT.clear(); _pdfU.clear(); _saveLocal(); setState(() {}); _msg('PDF added! 📕');
                        },
                        child: const Text('+ Add PDF Link'),
                      ),
                    ],
                  ),
                  TeacherLiveDoubtsTab(apiUrl: PilotBackend.endpoint),
                  TeacherStudentsTab(apiUrl: PilotBackend.endpoint),
                  const StagingOrdersTab(teacher:true),
                ],
              ),
            ),

            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: Colors.white,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), padding: const EdgeInsets.symmetric(vertical: 13)),
                  onPressed: null,
                  icon: Icon(_busy ? Icons.hourglass_top : Icons.rocket_launch_rounded),
                  label: Text(_busy ? 'Working...' : 'Publish free topics from Quick Upload', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
