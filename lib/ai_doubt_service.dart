import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LiveDoubtRecord {
  final String id, date, studentEmail, topic, question, aiAnswer, teacherReply, status;
  const LiveDoubtRecord({
    required this.id,
    required this.date,
    required this.studentEmail,
    required this.topic,
    required this.question,
    required this.aiAnswer,
    required this.teacherReply,
    required this.status,
  });

  bool get isAnswered => teacherReply.trim().isNotEmpty || status == 'answered';

  factory LiveDoubtRecord.fromJson(Map<String, dynamic> j) => LiveDoubtRecord(
        id: (j['id'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        studentEmail: (j['studentEmail'] ?? '').toString(),
        topic: (j['topic'] ?? '').toString(),
        question: (j['question'] ?? '').toString(),
        aiAnswer: (j['aiAnswer'] ?? '').toString(),
        teacherReply: (j['teacherReply'] ?? '').toString(),
        status: (j['status'] ?? 'pending').toString(),
      );
}

class AiDoubtApi {
  static Future<Map<String, dynamic>> _postGas(
    String url,
    Map<String, dynamic> body,
  ) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) {
      return {'ok': false, 'error': 'Doubt service URL not set yet.'};
    }
    var res = await http
        .post(
          Uri.parse(cleanUrl),
          headers: const {'Content-Type': 'text/plain; charset=utf-8'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode == 302 ||
        res.statusCode == 301 ||
        res.statusCode == 303) {
      final loc = res.headers['location'];
      if (loc != null && loc.isNotEmpty) {
        res = await http.get(Uri.parse(loc)).timeout(const Duration(seconds: 25));
      }
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<String> askAi({
    required String url,
    required String topic,
    required String question,
    required bool isHindi,
  }) async {
    try {
      final data = await _postGas(url, {
        'action': 'ask_ai',
        'topic': topic,
        'question': question,
        'isHindi': isHindi,
      });
      if (data['ok'] == true && data['answer'] != null) {
        return data['answer'].toString();
      }
      return data['error']?.toString() ?? 'Could not get an answer right now.';
    } catch (_) {
      return isHindi
          ? 'नेटवर्क धीमा है। कृपया पुनः प्रयास करें या सिम्मी मैम को भेजें।'
          : 'Network issue. Please try again or tap "Send to Simmee Ma\'am".';
    }
  }

  static Future<bool> submitToTeacher({
    required String url,
    required String studentEmail,
    required String topic,
    required String question,
    required String aiAnswer,
  }) async {
    try {
      final data = await _postGas(url, {
        'action': 'submit_doubt',
        'studentEmail': studentEmail,
        'topic': topic,
        'question': question,
        'aiAnswer': aiAnswer,
      });
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<LiveDoubtRecord>> listDoubts({
    required String url,
    String? studentEmail,
    String? teacherPin,
  }) async {
    try {
      final data = await _postGas(url, {
        'action': 'list_doubts',
        if (studentEmail != null) 'studentEmail': studentEmail,
        if (teacherPin != null) 'pin': teacherPin,
      });
      if (data['ok'] == true) {
        return (data['doubts'] as List? ?? [])
            .map((e) => LiveDoubtRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> replyToDoubt({
    required String url,
    required String teacherPin,
    required String doubtId,
    required String reply,
  }) async {
    try {
      final data = await _postGas(url, {
        'action': 'reply_doubt',
        'pin': teacherPin,
        'id': doubtId,
        'reply': reply,
      });
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }
}

// ==========================================
// STUDENT APP: DOUBT SOLVE 24/7 + MA'AM'S REPLIES (SMOOTH SCROLL!)
// ==========================================

class StudentAiDoubtSheet extends StatefulWidget {
  final String apiUrl;
  final String studentEmail;
  final String topicTag;
  final Color accentColor;
  final bool isHindi;

  const StudentAiDoubtSheet({
    super.key,
    required this.apiUrl,
    required this.studentEmail,
    required this.topicTag,
    required this.accentColor,
    required this.isHindi,
  });

  @override
  State<StudentAiDoubtSheet> createState() => _StudentAiDoubtSheetState();
}

class _StudentAiDoubtSheetState extends State<StudentAiDoubtSheet> {
  final _qCtrl = TextEditingController();
  bool _askingAi = false, _sendingToMaam = false, _loadingReplies = false;
  bool _sentToMaam = false;
  String? _aiReply;
  String _lastQuestion = '';
  List<LiveDoubtRecord> _myDoubts = [];

  @override
  void initState() {
    super.initState();
    _loadMyReplies();
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  /// Auto-detects Hindi script (देवनागरी) or Hinglish words in the typed question!
  bool _looksLikeHindi(String text) {
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return true;
    final lower = ' ${text.toLowerCase()} ';
    const hints = [
      ' kya ', ' kaise ', ' batao ', ' samjhao ', ' hindi ', ' kaun ',
      ' kyun ', ' kyon ', ' matlab ', ' hota hai ', ' hoti hai ', ' kise ',
    ];
    return hints.any((w) => lower.contains(w));
  }

  Future<void> _askBot() async {
    final q = _qCtrl.text.trim();
    if (q.isEmpty) return;
    // Drop keyboard immediately so full answer scrolls cleanly!
    FocusScope.of(context).unfocus();
    final replyInHindi = _looksLikeHindi(q) || widget.isHindi;

    setState(() {
      _askingAi = true;
      _aiReply = null;
      _sentToMaam = false;
      _lastQuestion = q;
    });
    final ans = await AiDoubtApi.askAi(
      url: widget.apiUrl,
      topic: widget.topicTag,
      question: q,
      isHindi: replyInHindi,
    );
    if (mounted) {
      setState(() {
        _askingAi = false;
        _aiReply = ans;
      });
    }
  }

  Future<void> _sendToMaam() async {
    final q = _lastQuestion.isNotEmpty ? _lastQuestion : _qCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => _sendingToMaam = true);
    final ok = await AiDoubtApi.submitToTeacher(
      url: widget.apiUrl,
      studentEmail: widget.studentEmail,
      topic: widget.topicTag,
      question: q,
      aiAnswer: _aiReply ?? '',
    );
    if (!mounted) return;
    setState(() {
      _sendingToMaam = false;
      _sentToMaam = ok;
    });
    if (ok) {
      _loadMyReplies();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isHindi
                ? 'आपका प्रश्न सिम्मी मैम को भेज दिया गया है! ✨'
                : 'Sent to Simmee Ma\'am! Check "Ma\'am\'s Replies" ✨',
          ),
        ),
      );
    }
  }

  Future<void> _loadMyReplies() async {
    if (widget.apiUrl.trim().isEmpty) return;
    setState(() => _loadingReplies = true);
    final list = await AiDoubtApi.listDoubts(
      url: widget.apiUrl,
      studentEmail: widget.studentEmail,
    );
    if (mounted) {
      setState(() {
        _myDoubts = list;
        _loadingReplies = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hi = widget.isHindi;
    final sheetH = MediaQuery.of(context).size.height * 0.88;

    return SizedBox(
      height: sheetH,
      child: DefaultTabController(
        length: 2,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              TabBar(
                labelColor: widget.accentColor,
                indicatorColor: widget.accentColor,
                tabs: [
                  Tab(text: hi ? 'संदेह समाधान 24/7' : 'Doubt Solve 24/7'),
                  Tab(
                    text:
                        '${hi ? "👩‍🏫 मैम के उत्तर" : "👩‍🏫 Ma\'am\'s Replies"} (${_myDoubts.length})',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // TAB 1: SMOOTH SCROLLABLE DOUBT SOLVE 24/7
                    SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.topicTag,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: widget.accentColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _qCtrl,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: hi
                                  ? 'अपना संदेह यहाँ लिखें (हिंदी या English)...'
                                  : 'Type your doubt in English or हिंदी...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: widget.accentColor,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _askingAi ? null : _askBot,
                            icon: _askingAi
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              _askingAi
                                  ? (hi ? 'उत्तर तैयार हो रहा है...' : 'Solving...')
                                  : (hi ? 'भेजें' : 'Send'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (_aiReply != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF2F7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: widget.accentColor.withAlpha(80),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        hi ? '✨ उत्तर:' : '✨ Answer:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: widget.accentColor,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Copy',
                                        icon: const Icon(Icons.copy_rounded, size: 17),
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(text: _aiReply!),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              duration: Duration(seconds: 1),
                                              content: Text('Answer copied!'),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  // Normal Text so vertical scrolling works 100% smoothly!
                                  Text(
                                    _aiReply!,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      height: 1.55,
                                      color: Color(0xFF2D1B2A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF6A1B9A),
                                side: const BorderSide(color: Color(0xFF6A1B9A)),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                              ),
                              onPressed: (_sendingToMaam || _sentToMaam)
                                  ? null
                                  : _sendToMaam,
                              icon: Icon(
                                _sentToMaam
                                    ? Icons.check_circle
                                    : Icons.person_pin_rounded,
                              ),
                              label: Text(
                                _sentToMaam
                                    ? (hi
                                        ? 'सिम्मी मैम को भेज दिया गया ✓'
                                        : 'Sent to Simmee Ma\'am ✓')
                                    : (hi
                                        ? 'अभी भी संदेह है? सिम्मी मैम को भेजें'
                                        : 'Still unsure? Send to Simmee Ma\'am'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // TAB 2: MA'AM'S LIVE REPLIES
                    Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _loadingReplies ? null : _loadMyReplies,
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: Text(hi ? 'रिफ्रेश' : 'Refresh'),
                          ),
                        ),
                        Expanded(
                          child: _loadingReplies
                              ? const Center(child: CircularProgressIndicator())
                              : _myDoubts.isEmpty
                                  ? Center(
                                      child: Text(
                                        hi
                                            ? 'आपने अभी सिम्मी मैम को कोई संदेह नहीं भेजा है 🌸'
                                            : 'No doubts sent to Simmee Ma\'am yet 🌸',
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 40),
                                      itemCount: _myDoubts.length,
                                      itemBuilder: (_, i) {
                                        final d = _myDoubts[i];
                                        return Card(
                                          margin: const EdgeInsets.only(bottom: 10),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${d.topic} • ${d.date}',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: widget.accentColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  d.question,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Container(
                                                  width: double.infinity,
                                                  padding: const EdgeInsets.all(10),
                                                  decoration: BoxDecoration(
                                                    color: d.isAnswered
                                                        ? Colors.green.shade50
                                                        : Colors.amber.shade50,
                                                    borderRadius:
                                                        BorderRadius.circular(10),
                                                  ),
                                                  child: Text(
                                                    d.isAnswered
                                                        ? '👩‍🏫 Simmee Ma\'am: ${d.teacherReply}'
                                                        : '⏳ Waiting for Simmee Ma\'am\'s reply...',
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      color: d.isAnswered
                                                          ? Colors.green.shade900
                                                          : Colors.brown.shade800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// TEACHER APP: LIVE STUDENT DOUBTS REPLY TAB
// ==========================================

class TeacherLiveDoubtsTab extends StatefulWidget {
  final String apiUrl;
  const TeacherLiveDoubtsTab({super.key, required this.apiUrl});

  @override
  State<TeacherLiveDoubtsTab> createState() => _TeacherLiveDoubtsTabState();
}

class _TeacherLiveDoubtsTabState extends State<TeacherLiveDoubtsTab> {
  String _pin = 'simmee2026';
  bool _loading = false;
  List<LiveDoubtRecord> _doubts = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = await SharedPreferences.getInstance();
    _pin = p.getString('simmee_teacher_pin') ?? 'simmee2026';
    _fetchAll();
  }

  Future<void> _fetchAll() async {
    if (widget.apiUrl.trim().isEmpty) return;
    setState(() => _loading = true);
    final list = await AiDoubtApi.listDoubts(
      url: widget.apiUrl,
      teacherPin: _pin,
    );
    if (mounted) {
      setState(() {
        _doubts = list;
        _loading = false;
      });
    }
  }

  void _openReplyBox(LiveDoubtRecord d) {
    final ctrl = TextEditingController(text: d.teacherReply);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reply to ${d.studentEmail}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              d.question,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Your Live Reply',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(ctx);
              final ok = await AiDoubtApi.replyToDoubt(
                url: widget.apiUrl,
                teacherPin: _pin,
                doubtId: d.id,
                reply: text,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? 'Live reply sent! ✨' : 'Reply failed. Check URL.',
                    ),
                  ),
                );
                if (ok) _fetchAll();
              }
            },
            child: const Text('Send Live Reply ✨'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.apiUrl.trim().isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Paste your Apps Script URL in 🎨 Design tab and tap Publish LIVE first!',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Student Doubts (${_doubts.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: _loading ? null : _fetchAll,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _doubts.isEmpty
                  ? const Center(child: Text('No student doubts pending 🌸'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _doubts.length,
                      itemBuilder: (_, i) {
                        final d = _doubts[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${d.studentEmail} • ${d.date}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: d.isAnswered
                                            ? Colors.green.shade100
                                            : Colors.pink.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        d.isAnswered ? 'Answered ✓' : 'Pending',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: d.isAnswered
                                              ? Colors.green.shade900
                                              : Colors.pink.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  d.topic,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF880E4F),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  d.question,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (d.isAnswered) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Your Reply: ${d.teacherReply}',
                                    style: TextStyle(
                                      color: Colors.green.shade800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.tonal(
                                    onPressed: () => _openReplyBox(d),
                                    child: Text(
                                      d.isAnswered ? 'Edit Reply' : 'Reply Live',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
