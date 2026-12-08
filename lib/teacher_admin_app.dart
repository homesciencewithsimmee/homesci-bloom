import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'mcq_bulk_parser.dart';
import 'models_and_data.dart';
import 'remote_app_config.dart';
import 'syllabus_data.dart';
import 'teacher_design_tabs.dart';
import 'pilot_backend.dart';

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
  bool _busy = false, _allowed = false;
  String? _error;
  Future<void> _login() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await PilotBackend.signIn();
      final result = await PilotBackend.post({'action': 'teacher_students', 'limit': 1});
      if (result['ok'] != true) {
        await PilotBackend.signOut();
        throw StateError('Teacher account not authorized.');
      }
      if (mounted) setState(() => _allowed = true);
    } catch (_) {
      await PilotBackend.signOut();
      if (mounted) setState(() => _error = 'Sign in with your authorized teacher Google account and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    if (_allowed) return const TeacherAdminHome();
    return Scaffold(
      appBar: AppBar(title: const Text('Simmee Teacher • Test')),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Teacher access requires a verified Google account.'),
          const SizedBox(height: 16),
          if (_error != null) Text(_error!),
          FilledButton(onPressed: _busy ? null : _login,
            child: Text(_busy ? 'Checking access…' : 'Sign in with Google')),
        ],
      ))),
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
  String _packId = 'homesci_special_pyq_pdf';
  List<Map<String, dynamic>> _previewParsed = [];
  String? _previewTopic, _previewTarget;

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

  Future<void> _loadLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('teacher_gh_token');
    final raw = p.getString('teacher_draft_json');
    if (raw != null) _mergeJson(raw);
    if (!mounted) return;
    _syncNote();
    setState(() {});
  }

  Future<void> _saveLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('teacher_draft_json', _buildJson());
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

  String _buildJson() {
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
      'specialPacks': packs,
    });
  }

  void _msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> _loadLive() async {
    setState(() => _busy = true);
    try {
      final r = await http
          .get(Uri.parse('$_rawUrl?v=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        _mergeJson(r.body);
        await _saveLocal();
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

  Future<void> _publishLive() async {
    _msg('Publishing is disabled in the staging app. Your live content is protected.');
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
    if (!RegExp(r'^[A-Za-z0-9_-]{11}
      'duration': _vD.text.trim().isEmpty ? '18:00' : _vD.text.trim(),
    });
    _vT.clear();
    _vU.clear();
    _saveLocal();
    setState(() {});
    _msg('Video added! 🎬');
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
  void dispose() {
    for (final c in [_vT, _vU, _vD, _nCtrl, _bulkCtrl, _bulkYear, _pT, _pB, _pdfT, _pdfU]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = _curSub(), p = _curPack();
    return DefaultTabController(
      length: 5,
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
            IconButton(tooltip: 'Token', icon: const Icon(Icons.key_rounded), onPressed: _tokenDialog),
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
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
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
                    ],
                  ),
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
                  label: Text(_busy ? 'Working...' : 'Live publishing disabled in test', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
).hasMatch(videoId)) return _msg('Enter a valid YouTube video ID or link.');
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
    final d = _curSub(), p = _curPack();
    return DefaultTabController(
      length: 5,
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
            IconButton(tooltip: 'Token', icon: const Icon(Icons.key_rounded), onPressed: _tokenDialog),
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
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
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
                    ],
                  ),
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
                  onPressed: _busy ? null : _publishLive,
                  icon: Icon(_busy ? Icons.hourglass_top : Icons.rocket_launch_rounded),
                  label: Text(_busy ? 'Working...' : 'Publish EVERYTHING Live 🚀', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
