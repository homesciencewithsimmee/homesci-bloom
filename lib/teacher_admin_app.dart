import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models_and_data.dart';
import 'syllabus_data.dart';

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

  int _uIdx = 0, _sIdx = 0, _qCor = 0;
  bool _noteHi = false, _busy = false;
  String _ghToken = '', _qCat = 'mock', _qType = 'mcq';
  String _packId = 'homesci_special_pyq_pdf';

  final _vT = TextEditingController(), _vU = TextEditingController();
  final _vD = TextEditingController(text: '18:00');
  final _nCtrl = TextEditingController();
  final _qYr = TextEditingController(text: 'UGC NET 2026');
  final _qEn = TextEditingController(), _qHi = TextEditingController();
  final _qA = TextEditingController(), _qR = TextEditingController();
  final _opts = List.generate(4, (_) => TextEditingController());
  final _optsHi = List.generate(4, (_) => TextEditingController());
  final _qEx = TextEditingController(), _qExHi = TextEditingController();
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
    _ghToken = p.getString('teacher_gh_token') ?? '';
    final raw = p.getString('teacher_draft_json');
    if (raw != null) _mergeJson(raw);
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
        (p['pdfs'] as List).isNotEmpty).toList();
    return const JsonEncoder.withIndent('  ')
        .convert({'subTopics': subs, 'specialPacks': packs});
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
        _msg('Loaded live content! ☁️');
      } else {
        _msg('No live content yet.');
      }
    } catch (_) {
      _msg('Check internet connection.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _publishLive() async {
    if (_ghToken.trim().isEmpty) {
      _tokenDialog();
      return;
    }
    setState(() => _busy = true);
    try {
      final uri = Uri.parse(
          'https://api.github.com/repos/$_owner/$_repo/contents/$_file');
      final hdr = {
        'Authorization': 'Bearer ${_ghToken.trim()}',
        'Accept': 'application/vnd.github+json',
        'Content-Type': 'application/json',
      };
      String? sha;
      final g = await http.get(uri, headers: hdr);
      if (g.statusCode == 200) sha = jsonDecode(g.body)['sha'];
      final put = await http.put(
        uri,
        headers: hdr,
        body: jsonEncode({
          'message': 'Live update from Simmee Teacher App',
          'content': base64Encode(utf8.encode(_buildJson())),
          'branch': 'main',
          if (sha != null) 'sha': sha,
        }),
      );
      if (put.statusCode == 200 || put.statusCode == 201) {
        _msg('🎉 Published LIVE to all students!');
      } else {
        _msg('Failed (${put.statusCode}). Check GitHub Token.');
      }
    } catch (_) {
      _msg('Network error while publishing.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _tokenDialog() {
    final c = TextEditingController(text: _ghToken);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🔑 Connect 1-Tap Publish'),
        content: TextField(
          controller: c,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Paste GitHub Token',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              _ghToken = c.text.trim();
              final p = await SharedPreferences.getInstance();
              await p.setString('teacher_gh_token', _ghToken);
              if (ctx.mounted) Navigator.pop(ctx);
              _msg('Token saved on your phone! 🔑');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addVid() {
    final t = _vT.text.trim(), u = _vU.text.trim();
    if (t.isEmpty || u.isEmpty) return _msg('Enter Title & YouTube Link');
    final m = RegExp(r'(?:v=|youtu\.be\/|shorts\/|embed\/)([A-Za-z0-9_-]{11})')
        .firstMatch(u);
    (_curSub()['videos'] as List).add({
      'title': t,
      'youtubeVideoId': m != null ? m.group(1)! : u,
      'duration': _vD.text.trim().isEmpty ? '18:00' : _vD.text.trim(),
    });
    _vT.clear();
    _vU.clear();
    _saveLocal();
    setState(() {});
    _msg('Video added! 🎬');
  }

  void _ins(String s) {
    _nCtrl.text = '${_nCtrl.text}$s';
    _curSub()[_noteHi ? 'notesHtmlHi' : 'notesHtml'] = _nCtrl.text;
    _saveLocal();
    setState(() {});
  }

  void _addQ() {
    final q = _qEn.text.trim();
    final o = _opts.map((e) => e.text.trim()).toList();
    if (q.isEmpty || o.any((x) => x.isEmpty)) return _msg('Fill Question & A–D');
    final oHi = _optsHi.map((e) => e.text.trim()).toList();
    final obj = <String, dynamic>{
      'id': '${_sub.id}_${_qCat}_${DateTime.now().millisecondsSinceEpoch}',
      'type': _qType,
      'question': q,
      'options': o,
      'correctIndex': _qCor,
      'explanation': _qEx.text.trim().isEmpty ? 'See notes.' : _qEx.text.trim(),
    };
    if (_qHi.text.trim().isNotEmpty) obj['questionHi'] = _qHi.text.trim();
    if (_qExHi.text.trim().isNotEmpty) obj['explanationHi'] = _qExHi.text.trim();
    if (oHi.every((x) => x.isNotEmpty)) obj['optionsHi'] = oHi;
    if (_qCat == 'pyq') obj['yearTag'] = _qYr.text.trim();
    if (_qType != 'mcq') {
      obj['assertion'] = _qA.text.trim();
      obj['reason'] = _qR.text.trim();
    }
    (_curSub()[_qCat == 'mock' ? 'mockQuestions' : 'pyqQuestions'] as List).add(obj);
    for (final c in [_qEn, _qHi, _qA, _qR, _qEx, _qExHi, ..._opts, ..._optsHi]) {
      c.clear();
    }
    _saveLocal();
    setState(() {});
    _msg('Question added! ✨');
  }

  @override
  Widget build(BuildContext context) {
    final d = _curSub(), p = _curPack();
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF880E4F),
          foregroundColor: Colors.white,
          title: const Text('Simmee Teacher', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.cloud_download_rounded), onPressed: _busy ? null : _loadLive),
            IconButton(
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _buildJson()));
                _msg('JSON copied! 📋');
              },
            ),
            IconButton(icon: const Icon(Icons.key_rounded), onPressed: _tokenDialog),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.amberAccent,
            tabs: [Tab(text: 'Videos'), Tab(text: 'Notes'), Tab(text: 'PYQ/Mock'), Tab(text: 'Premium')],
          ),
        ),
        body: Column(
          children: [
            Container(
              color: const Color(0xFFFFF0F5),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  DropdownButton<int>(
                    isExpanded: true,
                    value: _uIdx,
                    items: List.generate(actualHomeScienceUnits.length, (i) => DropdownMenuItem(
                      value: i,
                      child: Text('${actualHomeScienceUnits[i].romanNumeral}: ${actualHomeScienceUnits[i].title}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    )),
                    onChanged: (v) => setState(() { _uIdx = v!; _sIdx = 0; _syncNote(); }),
                  ),
                  DropdownButton<int>(
                    isExpanded: true,
                    value: _sIdx,
                    items: List.generate(_unit.subTopics.length, (i) => DropdownMenuItem(
                      value: i,
                      child: Text('${_unit.subTopics[i].code} — ${_unit.subTopics[i].title}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                    )),
                    onChanged: (v) => setState(() { _sIdx = v!; _syncNote(); }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      TextField(controller: _vT, decoration: const InputDecoration(labelText: 'Video Title', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _vU, decoration: const InputDecoration(labelText: 'YouTube Link or ID', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _vD, decoration: const InputDecoration(labelText: 'Duration', border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      FilledButton.icon(onPressed: _addVid, icon: const Icon(Icons.add), label: const Text('Add Video')),
                      ...(d['videos'] as List).asMap().entries.map((e) => Card(
                        child: ListTile(
                          title: Text(e.value['title']),
                          subtitle: Text('ID: ${e.value['youtubeVideoId']}'),
                          trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { (d['videos'] as List).removeAt(e.key); _saveLocal(); setState(() {}); }),
                        ),
                      )),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(children: [
                        ChoiceChip(label: const Text('English'), selected: !_noteHi, onSelected: (_) => setState(() { _noteHi = false; _syncNote(); })),
                        const SizedBox(width: 8),
                        ChoiceChip(label: const Text('हिंदी'), selected: _noteHi, onSelected: (_) => setState(() { _noteHi = true; _syncNote(); })),
                      ]),
                      Wrap(spacing: 6, children: [
                        ActionChip(label: const Text('+ Heading'), onPressed: () => _ins('<h3 style="color:#880E4F;">Heading</h3>\n')),
                        ActionChip(label: const Text('+ Bullets'), onPressed: () => _ins('<ul><li><b>Point:</b> Text</li></ul>\n')),
                        ActionChip(label: const Text('+ Tip'), onPressed: () => _ins('<div style="background:#FFF0F5;border-left:4px solid #C2185B;padding:10px;border-radius:10px;"><b>Tip:</b> Point</div>\n')),
                        ActionChip(label: const Text('+ Trick'), onPressed: () => _ins('<details style="background:#F3E5F5;padding:10px;border-radius:10px;"><summary><b>Tap for Trick</b></summary><p>Answer</p></details>\n')),
                      ]),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nCtrl,
                        maxLines: 6,
                        onChanged: (v) { d[_noteHi ? 'notesHtmlHi' : 'notesHtml'] = v; _saveLocal(); setState(() {}); },
                        decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Write notes here...'),
                      ),
                      const SizedBox(height: 10),
                      const Text('Live Preview:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFF3D1E0)), borderRadius: BorderRadius.circular(12)),
                        child: HtmlWidget(_nCtrl.text.isEmpty ? '<p>Preview...</p>' : _nCtrl.text),
                      ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(children: [
                        Expanded(child: DropdownButton<String>(isExpanded: true, value: _qCat, items: const [DropdownMenuItem(value: 'mock', child: Text('Mock')), DropdownMenuItem(value: 'pyq', child: Text('PYQ'))], onChanged: (v) => setState(() => _qCat = v!))),
                        const SizedBox(width: 8),
                        Expanded(child: DropdownButton<String>(isExpanded: true, value: _qType, items: const [DropdownMenuItem(value: 'mcq', child: Text('MCQ')), DropdownMenuItem(value: 'assertionReason', child: Text('Assertion-Reason')), DropdownMenuItem(value: 'statement', child: Text('Statement I & II'))], onChanged: (v) => setState(() => _qType = v!))),
                      ]),
                      if (_qCat == 'pyq') TextField(controller: _qYr, decoration: const InputDecoration(labelText: 'Year Tag', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _qEn, maxLines: 2, decoration: const InputDecoration(labelText: 'Question (EN)', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _qHi, maxLines: 2, decoration: const InputDecoration(labelText: 'प्रश्न (हिंदी)', border: OutlineInputBorder())),
                      if (_qType != 'mcq') ...[
                        const SizedBox(height: 8),
                        TextField(controller: _qA, decoration: const InputDecoration(labelText: 'Assertion (A) / Statement I', border: OutlineInputBorder())),
                        const SizedBox(height: 8),
                        TextField(controller: _qR, decoration: const InputDecoration(labelText: 'Reason (R) / Statement II', border: OutlineInputBorder())),
                      ],
                      const SizedBox(height: 8),
                      ...List.generate(4, (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          Expanded(child: TextField(controller: _opts[i], decoration: InputDecoration(labelText: '${String.fromCharCode(65 + i)} (EN)', border: const OutlineInputBorder()))),
                          const SizedBox(width: 6),
                          Expanded(child: TextField(controller: _optsHi[i], decoration: InputDecoration(labelText: '${String.fromCharCode(65 + i)} (हिं)', border: const OutlineInputBorder()))),
                        ]),
                      )),
                      DropdownButton<int>(isExpanded: true, value: _qCor, items: List.generate(4, (i) => DropdownMenuItem(value: i, child: Text('Correct: Option ${String.fromCharCode(65 + i)}'))), onChanged: (v) => setState(() => _qCor = v!)),
                      TextField(controller: _qEx, decoration: const InputDecoration(labelText: 'Explanation (EN)', border: OutlineInputBorder())),
                      const SizedBox(height: 6),
                      TextField(controller: _qExHi, decoration: const InputDecoration(labelText: 'व्याख्या (हिंदी)', border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      FilledButton.icon(onPressed: _addQ, icon: const Icon(Icons.add), label: const Text('Add Question')),
                      const SizedBox(height: 8),
                      Text('Saved → Mocks: ${(d['mockQuestions'] as List).length} • PYQs: ${(d['pyqQuestions'] as List).length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      DropdownButton<String>(isExpanded: true, value: _packId, items: const [
                        DropdownMenuItem(value: 'homesci_special_pyq_pdf', child: Text('10-Year PYQ Pack (₹199)')),
                        DropdownMenuItem(value: 'homesci_special_mock_series', child: Text('JRF Mock Series (₹299)')),
                        DropdownMenuItem(value: 'homesci_complete_jrf_combo', child: Text('Complete Combo (₹399)')),
                      ], onChanged: (v) => setState(() => _packId = v!)),
                      const SizedBox(height: 8),
                      TextField(controller: _pT, decoration: const InputDecoration(labelText: 'Study Guide Title', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _pB, maxLines: 4, decoration: const InputDecoration(labelText: 'Guide Content', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: () {
                        if (_pT.text.trim().isEmpty || _pB.text.trim().isEmpty) return;
                        (p['htmlModules'] as List).add({'title': _pT.text.trim(), 'subtitle': 'Premium Guide', 'htmlContent': _pB.text.trim()});
                        _pT.clear(); _pB.clear(); _saveLocal(); setState(() {}); _msg('Guide added! 💎');
                      }, child: const Text('+ Add Study Guide')),
                      const Divider(height: 22),
                      TextField(controller: _pdfT, decoration: const InputDecoration(labelText: 'PDF Title', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _pdfU, decoration: const InputDecoration(labelText: 'PDF Link', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: () {
                        if (_pdfT.text.trim().isEmpty || _pdfU.text.trim().isEmpty) return;
                        (p['pdfs'] as List).add({'title': _pdfT.text.trim(), 'subtitle': 'PDF', 'pdfUrl': _pdfU.text.trim()});
                        _pdfT.clear(); _pdfU.clear(); _saveLocal(); setState(() {}); _msg('PDF added! 📕');
                      }, child: const Text('+ Add PDF Link')),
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
                  label: Text(_busy ? 'Publishing...' : 'Publish LIVE to Student App 🚀', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
