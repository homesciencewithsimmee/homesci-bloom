import 'dart:async';
import 'package:flutter/material.dart';
import 'pilot_backend.dart';
import 'auth_and_batch_screens.dart';
import 'remote_app_config.dart';

/// Ranked exams are distinct from local practice. No answer keys are sent to
/// this screen. All marks/ranks must come from the authenticated backend.
class RankedExamScreen extends StatefulWidget {
  const RankedExamScreen({super.key});
  @override
  State<RankedExamScreen> createState() => _RankedExamScreenState();
}
class _RankedExamScreenState extends State<RankedExamScreen> with WidgetsBindingObserver {
  Map<String,dynamic>? _info;
  List<Map<String,dynamic>> _questions = [];
  List<int> _answers = [];
  String? _examKey, _attemptId, _owner;
  String _error = '';
  bool _busy = false, _frozen = false, _finished = false;
  int _index = 0, _remaining = 0, _initialMs = 0;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  DateTime? _localDeadline;

  @override
  void initState() {
    super.initState();
    _owner = PilotBackend.email;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _load(); });
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _clock.stop();
    super.dispose();
  }
  bool get _sameOwner => _owner != null && PilotBackend.email == _owner;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  String _message(dynamic code) {
    switch (code) {
      case 'UNKNOWN_ACTION':
      case 'RANKED_NOT_CONFIGURED': return 'Ranked exams are not configured on the server yet.';
      case 'TIME_EXPIRED': return 'The server deadline has passed. This attempt cannot be ranked.';
      case 'EXAM_CHANGED': return 'The exam has changed. Refresh to see the current exam.';
      case 'ALREADY_SUBMITTED': return 'You already submitted this exam. Refresh to see your rank.';
      case 'BUSY_RETRY': return 'The server is busy. Please retry.';
      default: return 'The server could not confirm this request. Please retry.';
    }
  }

  Future<void> _load() async {
    if (_busy || !_sameOwner || !mounted) return;
    setState(() { _busy = true; _error = ''; });
    try {
      final data = await PilotBackend.post({'action':'ranked_info'});
      if (!mounted || !_sameOwner) return;
      setState(() {
        if (data['ok'] == true && data['examKey'] is String) {
          _info = data;
        } else {
          _info = null;
          _error = _message(data['error']);
        }
      });
    } catch (_) {
      if (mounted && _sameOwner) setState(() => _error = _message(null));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _start() async {
    if (_busy || !_sameOwner || _info == null) return;
    final key = _info!['examKey'] as String;
    setState(() { _busy = true; _error = ''; });
    final requestClock = Stopwatch()..start();
    try {
      final data = await PilotBackend.post({'action':'ranked_start','examKey':key});
      if (!mounted || !_sameOwner) return;
      if (data['ok'] != true) {
        setState(() => _error = _message(data['error']));
        return;
      }
      final items = (data['questions'] as List).map((q) => Map<String,dynamic>.from(q as Map)).toList();
      if (items.isEmpty || items.any((q) => q['question'] is! String ||
          q['options'] is! List || (q['options'] as List).length != 4 ||
          (q['options'] as List).any((o) => o is! String))) throw StateError('Invalid ranked questions');
      if (data['examKey'] != key || data['attemptId'] is! String) throw StateError('Wrong exam');
      final ms = ((data['deadlineMs'] as num).toInt() - (data['serverNowMs'] as num).toInt()
          - requestClock.elapsedMilliseconds).clamp(0, 6000000).toInt();
      setState(() {
        _examKey = key; _attemptId = data['attemptId'] as String;
        _questions = items; _answers = List.filled(items.length, -1);
        _index = 0; _frozen = false; _finished = false;
        _initialMs = ms; _remaining = (ms+999) ~/ 1000;
        _localDeadline = DateTime.now().add(Duration(milliseconds:ms));
      });
      _clock..reset()..start();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(milliseconds:250), (_) => _tick());
    } catch (_) {
      if (mounted && _sameOwner) setState(() => _error = _message(null));
    } finally { if (mounted) setState(() => _busy = false); }
    _tick();
  }

  void _tick() {
    if (!mounted || !_sameOwner || _questions.isEmpty || _frozen || _finished) return;
    final wall = _localDeadline!.difference(DateTime.now()).inMilliseconds;
    final mono = _initialMs - _clock.elapsedMilliseconds;
    final ms = (wall < mono ? wall : mono).clamp(0,_initialMs).toInt();
    final seconds = (ms+999) ~/ 1000;
    if (seconds != _remaining) setState(() => _remaining = seconds);
    if (seconds == 0 && !_busy) _submit();
  }

  Future<void> _submit() async {
    if (_busy || _finished || !_sameOwner || _attemptId == null) return;
    _timer?.cancel();
    _clock.stop();
    setState(() { _busy = true; _frozen = true; _error = ''; });
    bool refresh = false;
    try {
      final data = await PilotBackend.post({'action':'ranked_submit','examKey':_examKey,
        'attemptId':_attemptId,'answers':List<int>.of(_answers)});
      if (!mounted || !_sameOwner) return;
      if (data['ok'] == true && data['myResult'] is Map) {
        setState(() {
          _info = {...?_info,...data,'myStatus':'submitted'};
          _finished = true;
          _questions = [];
        });
        refresh = true;
      } else {
        setState(() {
          _error = _message(data['error']);
          if (['TIME_EXPIRED','EXAM_CHANGED','ATTEMPT_NOT_FOUND','INVALID_ANSWERS'].contains(data['error'])) {
            _finished = true;
            _questions = [];
          }
        });
      }
    } catch (_) {
      if (mounted && _sameOwner) setState(() => _error = 'Submission not confirmed. Retry the same answers.');
    } finally { if (mounted) setState(() => _busy = false); }
    if (refresh && mounted) await _load();
  }

  Future<void> _leaveAttempt() async {
    if (_busy) return;
    final yes = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Leave ranked exam?'),
      content:const Text('The server timer keeps running. Unsubmitted answers will be lost. You can resume only before the deadline.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Continue exam')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Leave'))]));
    if (!mounted || yes!=true || _busy) return;
    _timer?.cancel();
    _clock.stop();
    setState(() { _questions=[]; _answers=[]; _finished=true; _frozen=false; _error=''; });
    await _load();
  }

  Future<void> _confirm() async {
    final yes = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Submit ranked exam?'),
      content:Text('${_answers.where((x)=>x<0).length} unanswered. Only one ranked submission per exam is allowed.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Continue')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Submit'))]));
    if (yes==true && mounted) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final hi = SessionScope.of(context).isHindi;
    final color = ConfigScope.of(context).primaryColor;
    final active = _sameOwner && _questions.isNotEmpty;
    return PopScope(
      canPop: !active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && active && !_busy) {
          _leaveAttempt();
        }
      },
      child: Scaffold(
        appBar:AppBar(backgroundColor:color,foregroundColor:Colors.white,
          title:Text(hi?'रैंक वाला मॉक टेस्ट':'Ranked Mock Exam'),
          actions:[if (!active) IconButton(onPressed:_busy?null:_load,icon:const Icon(Icons.refresh))]),
        body: SafeArea(child: !_sameOwner ? const Center(child:Text('Account changed. Reopen this screen.')) :
          active ? Column(children:[
            if (_busy) const LinearProgressIndicator(),
            Padding(padding:const EdgeInsets.all(12),child:Text('Question ${_index+1} / ${_questions.length}  •  ${_remaining~/60}:${(_remaining%60).toString().padLeft(2,'0')}',
              style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),
            Text('Answered: ${_answers.where((x)=>x>=0).length} / ${_questions.length}'),
            Expanded(child:ListView(key:ValueKey(_index),padding:const EdgeInsets.all(16),children:[
              Text(_questions[_index]['question'] as String,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
              ...List.generate(4,(i)=>ListTile(
                leading:Icon(_answers[_index]==i?Icons.radio_button_checked:Icons.radio_button_off,color:color),
                title:Text((_questions[_index]['options'] as List)[i] as String),
                onTap:_busy||_frozen||_remaining==0?null:()=>setState(()=>_answers[_index]=i))),
              if (_error.isNotEmpty) Text(_error),
            ])),
            Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,runSpacing:8,children:[
              if (!_frozen) ...[
                OutlinedButton(onPressed:_index==0||_busy?null:()=>setState(()=>_index--),child:const Text('Previous')),
                OutlinedButton(onPressed:_busy||_index==_questions.length-1?null:()=>setState(()=>_index++),child:const Text('Save & Next')),
              ],
              FilledButton(onPressed:_busy?null:(_frozen?_submit:_confirm),child:Text(_frozen?'Retry submission':'Submit test')),
              TextButton(onPressed:_busy?null:_leaveAttempt,child:const Text('Leave exam')),
            ])),
          ]) : _buildBoard(color)),
      ),
    );
  }

  Widget _buildBoard(Color color) {
    final info = _info;
    final result = info?['myResult'];
    final entries = info?['entries'];
    final status = info?['myStatus'];
    return ListView(padding:const EdgeInsets.all(18),children:[
      if (_busy) const LinearProgressIndicator(),
      const Text('Server-scored leaderboard',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      const Text('Practice attempts do not determine ranks. Everyone in a ranked exam receives the same question set. One submission per exam; +2 correct, 0 incorrect or skipped.'),
      if (_error.isNotEmpty) Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(_error)),
      if (info != null) ...[
        const SizedBox(height:16),
        Text('${info['title']} • ${info['questionCount']} questions',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
        Text('${info['durationSeconds']} seconds • ${info['participants']} submitted'),
        if (status=='not_started'||status=='in_progress') FilledButton(onPressed:_busy?null:_start,
          child:Text(status=='in_progress'?'Resume ranked exam (answers not restored)':'Start ranked exam')),
        if (status=='expired') const Text('Your attempt expired without a confirmed submission.'),
        if (result is Map) Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Your marks: ${result['marks']} / ${result['maxMarks']}',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
          Text('Rank: ${result['rank']} of ${info['participants']}'),
          Text('Percentile: ${result['percentile']}'),
        ]))),
        const SizedBox(height:12),
        if (entries is List) ...entries.whereType<Map>().map((e)=>ListTile(
          leading:Text('#${e['rank']}',style:TextStyle(color:color,fontWeight:FontWeight.bold)),
          title:Text(e['isMe']==true?'You':e['alias'].toString()),
          trailing:Text('${e['marks']} / ${e['maxMarks']}'))),
        const Text('Percentile = percentage of submitted learners scoring strictly lower. Ties share a rank. Rankings update as others submit.'),
      ],
      OutlinedButton(onPressed:_busy?null:_load,child:const Text('Refresh')),
    ]);
  }
}
