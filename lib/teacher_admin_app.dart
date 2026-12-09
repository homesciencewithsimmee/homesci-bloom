import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'content_validation.dart';
import 'question_validation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'mcq_bulk_parser.dart';
import 'models_and_data.dart';
import 'remote_app_config.dart';
import 'syllabus_data.dart';
import 'teacher_design_tabs.dart';
import 'ai_doubt_service.dart';
import 'growth_and_leaderboard.dart';

const _owner = 'homesciencewithsimmee';
const _repo = 'homesci-bloom';
const _file = 'syllabus_content.json';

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
      home: const TeacherAdminHome(),
    );
  }
}

class TeacherAdminHome extends StatefulWidget {
  const TeacherAdminHome({super.key});
  @override
  State<TeacherAdminHome> createState() => _TeacherAdminHomeState();
}

class _TeacherAdminHomeState extends State<TeacherAdminHome> {
  final Map<String, Map<String, dynamic>> _subStore = {};
  final Map<String, Map<String, dynamic>> _paidStore = {};
  RemoteAppConfig _appConfig = const RemoteAppConfig();

  int _uIdx = 0, _sIdx = 0;
  bool _noteHi = false, _busy = false;
  String _ghToken = '', _bulkTarget = 'mock';
  String? _baseSha, _baseBody, _previewTopic, _previewTarget, _previewYear, _previewText;
  Map<String, dynamic> _root = {};
  bool _authorized = false, _dirty = false;
  String? _loginError;
  final _tokenCtrl = TextEditingController();
  String _packId = 'homesci_special_pyq_pdf';
  List<Map<String, dynamic>> _previewParsed = [];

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
    _removeLegacyCredentials();
  }

  static final _contentsUri = Uri.parse(
      'https://api.github.com/repos/$_owner/$_repo/contents/$_file?ref=main');
  Map<String, String> get _headers => {
    'Authorization': 'Bearer $_ghToken',
    'Accept': 'application/vnd.github+json',
    'Content-Type': 'application/json',
  };

  Future<void> _removeLegacyCredentials() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('teacher_gh_token');
    await p.remove('simmee_teacher_pin');
  }

  Future<({String sha, String body})> _fetchLive() async {
    final r = await http.get(_contentsUri, headers: _headers)
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw StateError('Cloud read failed (${r.statusCode}).');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final sha = j['sha'];
    if (sha is! String || sha.isEmpty || j['content'] is! String) {
      throw const FormatException('Cloud file response is incomplete.');
    }
    final body = utf8.decode(base64Decode((j['content'] as String).replaceAll(RegExp(r'\s'), '')));
    _decodeDocument(body);
    return (sha: sha, body: body);
  }

  Future<void> _connect() async {
    if (_busy || _tokenCtrl.text.trim().isEmpty) return;
    setState(() { _busy = true; _loginError = null; });
    _ghToken = _tokenCtrl.text.trim();
    _tokenCtrl.clear();
    try {
      await _removeLegacyCredentials();
      final repo = await http.get(Uri.parse('https://api.github.com/repos/$_owner/$_repo'),
          headers: _headers).timeout(const Duration(seconds: 20));
      if (repo.statusCode != 200 ||
          (jsonDecode(repo.body)['permissions'] as Map?)?['push'] != true) {
        throw StateError('A GitHub credential with repository write permission is required.');
      }
      final live = await _fetchLive();
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('teacher_draft_v2');
      final legacy = p.getString('teacher_draft_json');
      if (!mounted) return;
      _applyDocument(live.body);
      _baseSha = live.sha;
      _baseBody = live.body;
      _authorized = true;
      if (raw != null) {
        try {
          final saved = jsonDecode(raw) as Map<String, dynamic>;
          if (saved['sha'] == live.sha && saved['body'] is String) {
            _applyDocument(saved['body'] as String);
            _dirty = true;
          } else {
            _msg('A stale draft was retained. Export it before editing the current cloud version.');
          }
        } catch (_) {
          _msg('Saved draft is invalid. It was retained for recovery.');
        }
      } else if (legacy != null) {
        _msg('An older unversioned draft was retained. Export it for manual recovery.');
      }
      _syncNote();
    } catch (e) {
      _ghToken = '';
      _authorized = false;
      _loginError = 'Unable to authorize or load live content. Check token permission and connectivity.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveLocal() async {
    _dirty = true;
    final p = await SharedPreferences.getInstance();
    final previous = p.getString('teacher_draft_v2');
    if (previous != null) {
      try {
        if (jsonDecode(previous)['sha'] != _baseSha &&
            !await p.setString('teacher_recovery_draft', previous)) {
          _msg('Could not preserve stale draft. Current edit remains in memory.');
          return;
        }
      } catch (_) {
        if (!await p.setString('teacher_recovery_draft', previous)) return;
      }
    }
    if (!await p.setString('teacher_draft_v2',
        jsonEncode({'sha': _baseSha, 'body': _buildJson()}))) {
      _msg('Draft could not be saved locally.');
    }
  }

  Future<void> _copyRecovery() async {
    final p = await SharedPreferences.getInstance();
    final text = p.getString('teacher_recovery_draft') ??
        p.getString('teacher_draft_v2') ?? p.getString('teacher_draft_json');
    if (text == null) return _msg('No saved draft.');
    await Clipboard.setData(ClipboardData(text: text));
    _msg('Saved draft copied. Keep it private.');
  }

  Map<String, dynamic> _curSub() => _subStore.putIfAbsent(_sub.id, () => {
        'id': _sub.id,
        'code': _sub.code,
        'unitNumber': _unit.unitNumber,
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
    final d = _subStore[_sub.id];
    _nCtrl.text = (d?[_noteHi ? 'notesHtmlHi' : 'notesHtml'] ?? '').toString();
  }

  Map<String, dynamic> _decodeDocument(String body) {
    final j = jsonDecode(body);
    if (j is! Map<String, dynamic> || j['appConfig'] is! Map<String, dynamic> ||
        j['subTopics'] is! List || j['specialPacks'] is! List) {
      throw const FormatException('Invalid syllabus document.');
    }
    for (final spec in [('subTopics', 'id', ['videos', 'mockQuestions', 'pyqQuestions']),
                        ('specialPacks', 'productId', ['htmlModules', 'pdfs', 'exclusiveMocks'])]) {
      final seen = <String>{};
      for (final row in j[spec.$1] as List) {
        if (row is! Map<String, dynamic> || row[spec.$2] is! String ||
            (row[spec.$2] as String).isEmpty || !seen.add(row[spec.$2] as String)) {
          throw const FormatException('Missing or duplicate item ID.');
        }
        for (final key in spec.$3) {
          if (row[key] != null && (row[key] is! List ||
              (row[key] as List).any((e) => e is! Map<String, dynamic>))) {
            throw const FormatException('Invalid content list.');
          }
          row[key] ??= <Map<String, dynamic>>[];
        }
      }
    }
    RemoteAppConfig.fromJson(j['appConfig']);
    return j;
  }

  void _applyDocument(String body) {
    final j = _decodeDocument(body);
    final cfg = RemoteAppConfig.fromJson(j['appConfig']);
    final subs = <String, Map<String, dynamic>>{};
    final packs = <String, Map<String, dynamic>>{};
    for (final row in j['subTopics'] as List) {
      subs[row['id'] as String] = Map<String, dynamic>.from(row);
    }
    for (final row in j['specialPacks'] as List) {
      packs[row['productId'] as String] = Map<String, dynamic>.from(row);
    }
    _root = j;
    _appConfig = cfg;
    _subStore..clear()..addAll(subs);
    _paidStore..clear()..addAll(packs);
    _previewParsed = [];
  }

  String _buildJson() {
    // Preserve unknown top-level/config keys and all existing rows, including
    // mock-only premium packs and intentionally empty fields.
    final original = _root['appConfig'] as Map? ?? {};
    final originalSubs = {for (final row in (_root['subTopics'] as List? ?? [])) row['id']};
    final originalPacks = {for (final row in (_root['specialPacks'] as List? ?? [])) row['productId']};
    final subs = _subStore.values.where((d) => originalSubs.contains(d['id']) ||
        ['videos', 'mockQuestions', 'pyqQuestions'].any((k) => (d[k] as List? ?? []).isNotEmpty) ||
        ['notesHtml', 'notesHtmlHi'].any((k) => (d[k] ?? '').toString().trim().isNotEmpty));
    final packs = _paidStore.values.where((p) => originalPacks.contains(p['productId']) ||
        ['htmlModules', 'pdfs', 'exclusiveMocks'].any((k) => (p[k] as List? ?? []).isNotEmpty));
    return const JsonEncoder.withIndent('  ').convert({
      ..._root,
      'appConfig': {...original, ..._appConfig.toJson()},
      'subTopics': subs.toList(),
      'specialPacks': packs.toList(),
    });
  }

  bool _containsPrivateContent(Map<String, dynamic> doc) =>
      (doc['specialPacks'] as List).any((p) =>
          ['htmlModules', 'pdfs', 'exclusiveMocks'].any((k) =>
              (p[k] as List? ?? []).isNotEmpty));

  void _msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> _loadLive() async {
    if (_busy || !_authorized) return;
    if (_dirty) {
      _msg('Unsaved draft retained. Copy JSON and resolve changes before reloading.');
      return;
    }
    setState(() => _busy = true);
    try {
      final live = await _fetchLive();
      if (!mounted) return;
      _applyDocument(live.body);
      _baseSha = live.sha;
      _baseBody = live.body;
      _syncNote();
      _msg('Loaded latest live content.');
    } catch (_) {
      _msg('Cloud load failed or contains invalid JSON. Draft unchanged.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publishLive() async {
    if (_busy || !_authorized || _baseSha == null || _baseBody == null) return;
    setState(() => _busy = true);
    try {
      final draft = _buildJson();
      final decoded = _decodeDocument(draft);
      if (_containsPrivateContent(decoded)) {
        _msg('Publishing blocked: paid content must be moved to private storage first.');
        return;
      }
      final before = await _fetchLive();
      if (!mounted) return;
      if (before.sha != _baseSha) {
        _msg('Conflict: live content changed. Your draft is retained; reconcile before publishing.');
        return;
      }
      final old = _decodeDocument(before.body);
      final oldSubs = {for (final row in old['subTopics'] as List) row['id']: jsonEncode(row)};
      final newSubs = {for (final row in decoded['subTopics'] as List) row['id']: jsonEncode(row)};
      final changed = {...oldSubs.keys, ...newSubs.keys}.where((id) => oldSubs[id] != newSubs[id]).toList();
      final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Review live publish'),
        content: SizedBox(width: 500, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Topics: ${oldSubs.length} → ${newSubs.length}'),
            Text('Changed topic IDs: ${changed.join(', ')}'),
            Text('App settings changed: ${jsonEncode(old['appConfig']) != jsonEncode(decoded['appConfig'])}'),
            Text('Premium catalogue changed: ${jsonEncode(old['specialPacks']) != jsonEncode(decoded['specialPacks'])}'),
            const Text('Review the exact JSON below. This updates the live public syllabus.'),
            SelectableText(draft),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Back up & publish')),
        ],
      ));
      if (!mounted || confirmed != true) return;
      final p = await SharedPreferences.getInstance();
      final backupKey = 'teacher_backup_${before.sha}';
      if (!await p.setString(backupKey, before.body) || p.getString(backupKey) != before.body) {
        _msg('Backup failed. Nothing published.');
        return;
      }
      final put = await http.put(Uri.parse(
        'https://api.github.com/repos/$_owner/$_repo/contents/$_file'),
        headers: _headers, body: jsonEncode({
          'message': 'Reviewed live update from Simmee Teacher App',
          'content': base64Encode(utf8.encode(draft)),
          'branch': 'main', 'sha': before.sha,
        })).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (put.statusCode == 200) {
        final sha = jsonDecode(put.body)['content']?['sha'];
        if (sha is! String || sha.isEmpty) {
          _msg('Publish outcome uncertain. Check GitHub before retrying.');
          return;
        }
        _baseSha = sha;
        _baseBody = draft;
        _root = decoded;
        await p.remove('teacher_draft_v2');
        _dirty = false;
        _msg('Reviewed update published. Previous version backed up.');
      } else if (put.statusCode == 409 || put.statusCode == 422) {
        _msg('Publish rejected or conflicting version. Draft retained.');
      } else {
        _msg('Publish failed (${put.statusCode}). Draft retained.');
      }
    } catch (_) {
      _msg('Publish outcome uncertain or validation failed. Check GitHub; draft retained.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tokenDialog() {
    // Never redisplay or persist the token. Reconnect after signing out.
    if (_busy) return;
    for (final c in [_tokenCtrl, _vT, _vU, _nCtrl, _bulkCtrl, _pT, _pB, _pdfT, _pdfU]) { c.clear(); }
    setState(() {
      _ghToken = '';
      _authorized = false;
      _baseSha = null;
      _baseBody = null;
      _root = {};
      _subStore.clear();
      _paidStore.clear();
      _previewParsed = [];
      _dirty = false;
    });
  }

  @override
  void dispose() {
    _ghToken = '';
    for (final c in [_tokenCtrl, _vT, _vU, _vD, _nCtrl, _bulkCtrl,
        _bulkYear, _pT, _pB, _pdfT, _pdfU]) {
      c.dispose();
    }
    super.dispose();
  }

  /// 1-CLICK FILE PICKER FOR BULK MCQs (.HTML, .PDF, .TXT)!
  Future<void> _pickBulkMcqFile() async {
    try {
      final topic = _sub.id, target = _bulkTarget, year = _bulkYear.text;
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['html', 'htm', 'pdf', 'txt'],
      );
      if (file == null || !mounted || !_authorized || _busy || _sub.id != topic || _bulkTarget != target || _bulkYear.text != year) return;
      setState(() => _busy = true);
      final bytes = await file.readAsBytes();
      if (!mounted || _sub.id != topic || _bulkTarget != target || _bulkYear.text != year) return;
      if (bytes.length > 20 * 1024 * 1024) {
        _msg('File exceeds 20 MB. Split it into smaller files.');
        return;
      }
      final extracted = await compute(extractMcqFile, (bytes, file.name));
      if (!mounted || !_authorized || _sub.id != topic || _bulkTarget != target || _bulkYear.text != year) return;
      if (extracted.trim().isEmpty) { _msg('No extractable text. A scanned PDF requires OCR first.'); return; }
      _bulkCtrl.text = extracted;
      _runBulkParse(extracted);
    } catch (_) {
      _msg('Could not extract file text. Check file format.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _runBulkParse(String text) {
    final rejected = <String>[];
    List<Map<String,dynamic>> parsed;
    try {
    parsed = McqBulkParser.parseBulkMcqs(
      rejected: rejected,
      rawText: text,
      topicId: _sub.id,
      isPyq: _bulkTarget == 'pyq',
      defaultYearTag: _bulkYear.text.trim().isEmpty
          ? 'UGC NET PYQ'
          : _bulkYear.text.trim(),
    );
    } catch (_) { _msg('Invalid question document.'); setState(() => _previewParsed = []); return; }
    setState(() {
      _previewParsed = parsed;
      _previewTopic = _sub.id;
      _previewTarget = _bulkTarget;
      _previewYear = _bulkYear.text;
      _previewText = text;
    });
    _msg('Accepted ${parsed.length}; rejected ${rejected.length}. Review rejected questions and source references.');
    if (rejected.isNotEmpty) showDialog<void>(context: context, builder: (ctx) => AlertDialog(title: const Text('Rejected questions'), content: SingleChildScrollView(child: SelectableText(rejected.join('\n\n'))), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))]));
  }

  void _importParsedMcqs() {
    if (_previewParsed.isEmpty) return;
    if (_previewTopic != _sub.id || _previewTarget != _bulkTarget ||
        _previewYear != _bulkYear.text || _previewText != _bulkCtrl.text) {
      _msg('Import destination or source changed. Parse again before importing.');
      return;
    }
    final key = _bulkTarget == 'mock' ? 'mockQuestions' : 'pyqQuestions';
    final rows = _curSub()[key] as List;
    final unique = uniqueQuestions(_previewParsed, rows.map((r) => Map<String, dynamic>.from(r)));
    final skipped = _previewParsed.length - unique.length;
    for (final q in unique) {
      q['id'] = newQuestionId('${_sub.id}_$_bulkTarget');
    }
    rows.addAll(unique);
    final count = unique.length;
    _previewParsed = [];
    _bulkCtrl.clear();
    _saveLocal();
    setState(() {});
    _msg('Imported $count MCQs; skipped $skipped duplicate(s).');
  }

  Future<void> _pickHtmlForNotes() async {
    final topic = _sub.id, hi = _noteHi;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final content = utf8.decode(bytes, allowMalformed: true);
    if (!mounted || !_authorized || _busy || _sub.id != topic || _noteHi != hi) return;
    _nCtrl.text = content;
    _curSub()[_noteHi ? 'notesHtmlHi' : 'notesHtml'] = content;
    _saveLocal();
    setState(() {});
    _msg('Loaded notes from ${file.name}! 📄');
  }

  Future<void> _pickHtmlForPaid() async {
    final pack = _packId;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted || !_authorized || _busy || _packId != pack) return;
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
    final id = youtubeVideoId(u);
    if (id == null) return _msg('Enter a valid HTTPS YouTube link or 11-character video ID.');
    (_curSub()['videos'] as List).add({
      'title': t,
      'youtubeVideoId': id,
      'duration': _vD.text.trim().isEmpty ? '18:00' : _vD.text.trim(),
    });
    _vT.clear();
    _vU.clear();
    _saveLocal();
    setState(() {});
    _msg('Video added! 🎬');
  }

  Future<void> _manageQuestions(List rows, String prefix, String title) async {
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => AlertDialog(
        title: Text(title),
        content: SizedBox(width: 560, height: 420, child: Column(children: [
          OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Add MCQ'),
            onPressed: () async {
              final q = await _editQuestion(null, prefix);
              if (!mounted || !ctx.mounted || q == null) return;
              if (uniqueQuestions([q], rows.map((r) => Map<String, dynamic>.from(r))).isEmpty) {
                _msg('Duplicate question.'); return;
              }
              rows.add(q); await _saveLocal();
              if (ctx.mounted) refresh(() {});
              if (mounted) setState(() {});
            }),
          Expanded(child: ListView.builder(itemCount: rows.length, itemBuilder: (_, i) {
            final row = Map<String, dynamic>.from(rows[i]);
            return ListTile(
              title: Text((row['question'] ?? '').toString()),
              subtitle: Text('Answer: ${(row['correctIndex'] is int ? (row['correctIndex'] as int) + 1 : '?')}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit), onPressed: () async {
                  final q = await _editQuestion(row, prefix);
                  if (!mounted || !ctx.mounted || q == null) return;
                  if (uniqueQuestions([q], rows.asMap().entries.where((e) => e.key != i)
                      .map((e) => Map<String, dynamic>.from(e.value))).isEmpty) {
                    _msg('Duplicate question.'); return;
                  }
                  rows[i] = q; await _saveLocal();
                  if (ctx.mounted) refresh(() {});
                  if (mounted) setState(() {});
                }),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
                  final ok = await showDialog<bool>(context: ctx, builder: (c) => AlertDialog(
                    title: const Text('Delete this question?'),
                    actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete'))]));
                  if (!mounted || !ctx.mounted || ok != true) return;
                  rows.removeAt(i); await _saveLocal();
                  if (ctx.mounted) refresh(() {});
                  if (mounted) setState(() {});
                }),
              ]),
            );
          })),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))],
      ),
    ));
  }

  Future<Map<String, dynamic>?> _editQuestion(Map<String, dynamic>? old, String prefix) async {
    final row = old ?? <String, dynamic>{};
    final fields = <String, TextEditingController>{
      for (final key in ['question','questionHi','explanation','explanationHi','yearTag','sourceReference'])
        key: TextEditingController(text: (row[key] ?? '').toString()),
    };
    final en = row['options'] as List? ?? [];
    final hi = row['optionsHi'] as List? ?? [];
    final opts = List.generate(4, (i) => TextEditingController(text: i < en.length ? en[i].toString() : ''));
    final optsHi = List.generate(4, (i) => TextEditingController(text: i < hi.length ? hi[i].toString() : ''));
    int? correct = row['correctIndex'] is int && (row['correctIndex'] as int) >= 0 &&
        (row['correctIndex'] as int) < 4 ? row['correctIndex'] as int : null;
    String? error;
    try {
      return await showDialog<Map<String, dynamic>>(context: context, builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text(old == null ? 'Add bilingual MCQ' : 'Edit bilingual MCQ'),
          content: SizedBox(width: 560, child: SingleChildScrollView(child: Column(children: [
            for (final key in ['question','questionHi'])
              TextField(controller: fields[key], maxLines: 3, decoration: InputDecoration(labelText: key)),
            for (var i = 0; i < 4; i++) ...[
              TextField(controller: opts[i], decoration: InputDecoration(labelText: 'Option ${i+1} (English)')),
              TextField(controller: optsHi[i], decoration: InputDecoration(labelText: 'Option ${i+1} (Hindi)')),
            ],
            DropdownButtonFormField<int>(initialValue: correct, decoration: const InputDecoration(labelText: 'Correct option'),
              items: List.generate(4, (i) => DropdownMenuItem(value: i, child: Text('Option ${i+1}'))),
              onChanged: (v) => refresh(() => correct = v)),
            for (final key in ['explanation','explanationHi','yearTag','sourceReference'])
              TextField(controller: fields[key], maxLines: key == 'yearTag' ? 1 : 3, decoration: InputDecoration(labelText: key)),
            if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
          ]))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              final choices = opts.map((c) => c.text.trim()).toList();
              final translations = optsHi.map((c) => c.text.trim()).toList();
              if (fields['question']!.text.trim().isEmpty || choices.any((s) => s.isEmpty) ||
                  choices.map((s) => s.toLowerCase()).toSet().length != 4 || correct == null ||
                  (translations.any((s) => s.isNotEmpty) && translations.any((s) => s.isEmpty))) {
                refresh(() => error = 'Enter a question, four distinct options, a correct answer and all four Hindi options if translating.'); return;
              }
              final next = <String, dynamic>{...row, 'id': row['id'] ?? newQuestionId(prefix),
                'type': row['type'] ?? 'mcq', 'options': choices, 'correctIndex': correct};
              for (final e in fields.entries) {
                final value = e.value.text.trim();
                if (value.isEmpty && e.key != 'question' && e.key != 'explanation') {
                  next.remove(e.key);
                } else { next[e.key] = value; }
              }
              if (translations.every((s) => s.isNotEmpty)) { next['optionsHi'] = translations; }
              else { next.remove('optionsHi'); }
              try { validateQuestion(next); if (prefix.endsWith('_pyq') && !hasPyqSource(next)) throw const FormatException('Provide exam month/year and source reference.'); }
              catch (e) { refresh(() => error = e.toString()); return; }
              Navigator.pop(ctx, next);
            }, child: const Text('Save')),
          ],
        ),
      ));
    } finally {
      for (final c in [...fields.values, ...opts, ...optsHi]) { c.dispose(); }
    }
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
              onChanged: (v) => setState(() {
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
              onChanged: (v) => setState(() {
                _sIdx = v!;
                _syncNote();
              }),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!_authorized) {
      return Scaffold(appBar: AppBar(title: const Text('Teacher sign-in')),
        body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          const Text('Connect with an authorized GitHub repository credential. The token stays in memory only.'),
          TextField(controller: _tokenCtrl, obscureText: true, autocorrect: false,
            enableSuggestions: false, decoration: const InputDecoration(labelText: 'GitHub token')),
          if (_loginError != null) Text(_loginError!),
          FilledButton(onPressed: _busy ? null : _connect, child: Text(_busy ? 'Checking…' : 'Connect')),
        ])));
    }
    final d = _curSub(), p = _curPack();
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF880E4F),
          foregroundColor: Colors.white,
          title: const Text('Simmee Teacher', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(tooltip: 'Load Live', icon: const Icon(Icons.cloud_download_rounded), onPressed: _busy ? null : _loadLive),
            IconButton(
              tooltip: 'Copy JSON',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _buildJson()));
                _msg('JSON copied! 📋');
              },
            ),
            IconButton(tooltip: 'Copy recovery draft', icon: const Icon(Icons.restore), onPressed: _busy ? null : _copyRecovery),
            IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout), onPressed: _busy ? null : _tokenDialog),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.amberAccent,
            tabs: [
              Tab(text: '⚡ Bulk MCQ'),
              Tab(text: '🎬 Video & Notes'),
              Tab(text: '🎨 Design'),
              Tab(text: '➕ Custom Tabs'),
              Tab(text: '💎 Premium'),
              Tab(text: '💬 Doubts'),
              Tab(text: '👥 Students'),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: AbsorbPointer(absorbing: _busy, child: TabBarView(
                children: [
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
                            OutlinedButton.icon(onPressed: () => _manageQuestions(d[_bulkTarget == 'mock' ? 'mockQuestions' : 'pyqQuestions'] as List, '${_sub.id}_$_bulkTarget', 'Manage ${_bulkTarget.toUpperCase()} questions'), icon: const Icon(Icons.edit_note), label: const Text('Edit / delete saved questions')),
                            if (_previewParsed.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Text('Preview Detected MCQs:', style: TextStyle(fontWeight: FontWeight.bold)),
                              ..._previewParsed.map((q) => Card(
                                child: ListTile(
                                  dense: true,
                                  title: Text(q['question']),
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
                        onChanged: (v) => setState(() => _packId = v!),
                      ),
                      const SizedBox(height: 8),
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
                      const Divider(),
                      const Text('Premium mock drafts (private local editing only; public publishing blocked)'),
                      OutlinedButton.icon(onPressed: () => _manageQuestions(p['exclusiveMocks'] as List, '${_packId}_premium_mock', 'Premium mock questions'), icon: const Icon(Icons.edit_note), label: Text('Manage premium mocks (${(p['exclusiveMocks'] as List).length})')),
                    ],
                  ),
                  TeacherLiveDoubtsTab(apiUrl: _appConfig.doubtApiUrl),
                  TeacherStudentsTab(apiUrl: _appConfig.doubtApiUrl),
                ],
              )),
            ),

            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: Colors.white,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), padding: const EdgeInsets.symmetric(vertical: 13)),
                  onPressed: _busy ? null : _publishLive,
                  icon: Icon(_busy ? Icons.hourglass_top : Icons.rocket_launch_rounded),
                  label: Text(_busy ? 'Working...' : 'Review & publish live', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
