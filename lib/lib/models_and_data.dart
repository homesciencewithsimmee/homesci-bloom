import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Top-level background isolate JSON parser (zero UI lag on budget phones!)
Map<String, dynamic> _decodeJsonInBackground(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

// ==========================================
// DATA MODELS (JSON-READY FOR LIVE UPLOADS)
// ==========================================

enum QuestionType { mcq, assertionReason, matchList, statement }

class VideoItem {
  final String title;
  final String youtubeVideoId;
  final String duration;

  const VideoItem({
    required this.title,
    required this.youtubeVideoId,
    required this.duration,
  });

  factory VideoItem.fromJson(Map<String, dynamic> j) => VideoItem(
        title: j['title'] ?? '',
        youtubeVideoId: j['youtubeVideoId'] ?? '',
        duration: j['duration'] ?? '15:00',
      );
}

class FlashcardItem {
  final String tag;
  final String front;
  final String back;

  const FlashcardItem({
    required this.tag,
    required this.front,
    required this.back,
  });

  factory FlashcardItem.fromJson(Map<String, dynamic> j) => FlashcardItem(
        tag: j['tag'] ?? 'QUICK RECALL',
        front: j['front'] ?? '',
        back: j['back'] ?? '',
      );
}

class QuizQuestion {
  final String id;
  final QuestionType type;
  final String question;
  final String? assertion;
  final String? reason;
  final List<List<String>>? matchRows;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String? yearTag;

  const QuizQuestion({
    required this.id,
    this.type = QuestionType.mcq,
    required this.question,
    this.assertion,
    this.reason,
    this.matchRows,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.yearTag,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    final typeStr = (j['type'] ?? 'mcq').toString();
    final type = QuestionType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => QuestionType.mcq,
    );
    return QuizQuestion(
      id: j['id']?.toString() ?? UniqueKey().toString(),
      type: type,
      question: j['question'] ?? '',
      assertion: j['assertion'],
      reason: j['reason'],
      matchRows: j['matchRows'] != null
          ? (j['matchRows'] as List)
              .map((row) => List<String>.from(row))
              .toList()
          : null,
      options: List<String>.from(j['options'] ?? []),
      correctIndex: j['correctIndex'] ?? 0,
      explanation: j['explanation'] ?? '',
      yearTag: j['yearTag'],
    );
  }
}

class SubTopic {
  final String id;
  final String code;
  final String title;
  final String description;
  final List<VideoItem> videos;
  final String notesHtml;
  final List<FlashcardItem> flashcards;
  final List<QuizQuestion> mockQuestions;
  final List<QuizQuestion> pyqQuestions;

  const SubTopic({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.videos,
    required this.notesHtml,
    required this.flashcards,
    required this.mockQuestions,
    required this.pyqQuestions,
  });

  factory SubTopic.fromJson(Map<String, dynamic> j) => SubTopic(
        id: j['id'] ?? '',
        code: j['code'] ?? '',
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        videos: (j['videos'] as List? ?? [])
            .map((v) => VideoItem.fromJson(v))
            .toList(),
        notesHtml: j['notesHtml'] ?? '<p>Notes coming soon.</p>',
        flashcards: (j['flashcards'] as List? ?? [])
            .map((f) => FlashcardItem.fromJson(f))
            .toList(),
        mockQuestions: (j['mockQuestions'] as List? ?? [])
            .map((q) => QuizQuestion.fromJson(q))
            .toList(),
        pyqQuestions: (j['pyqQuestions'] as List? ?? [])
            .map((q) => QuizQuestion.fromJson(q))
            .toList(),
      );
}

class SyllabusUnit {
  final int unitNumber;
  final String romanNumeral;
  final String title;
  final String shortTitle;
  final IconData icon;
  final Color color;
  final List<SubTopic> subTopics;

  const SyllabusUnit({
    required this.unitNumber,
    required this.romanNumeral,
    required this.title,
    required this.shortTitle,
    required this.icon,
    required this.color,
    required this.subTopics,
  });

  int get totalVideos =>
      subTopics.fold(0, (sum, sub) => sum + sub.videos.length);
}

class MockAttempt {
  final String title;
  final int unitNumber;
  final int correct;
  final int total;
  final int secondsTaken;
  final String dateIso;

  const MockAttempt({
    required this.title,
    required this.unitNumber,
    required this.correct,
    required this.total,
    required this.secondsTaken,
    required this.dateIso,
  });

  double get accuracy => total == 0 ? 0 : (correct / total);

  Map<String, dynamic> toJson() => {
        'title': title,
        'unitNumber': unitNumber,
        'correct': correct,
        'total': total,
        'secondsTaken': secondsTaken,
        'dateIso': dateIso,
      };

  factory MockAttempt.fromJson(Map<String, dynamic> j) => MockAttempt(
        title: j['title'] ?? 'Mock Test',
        unitNumber: j['unitNumber'] ?? 0,
        correct: j['correct'] ?? 0,
        total: j['total'] ?? 1,
        secondsTaken: j['secondsTaken'] ?? 60,
        dateIso: j['dateIso'] ?? '',
      );
}

class StudentDoubt {
  final String topicTag;
  final String questionText;
  final String date;

  const StudentDoubt({
    required this.topicTag,
    required this.questionText,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'topicTag': topicTag,
        'questionText': questionText,
        'date': date,
      };

  factory StudentDoubt.fromJson(Map<String, dynamic> j) => StudentDoubt(
        topicTag: j['topicTag'] ?? 'General',
        questionText: j['questionText'] ?? '',
        date: j['date'] ?? '',
      );
}

// ==========================================
// UNIFIED APP CONTROLLER (PROGRESS, ANALYTICS, STREAK, DOUBTS & CLOUD SYNC)
// ==========================================

class StudyAppController extends ChangeNotifier {
  // Paste your GitHub Raw JSON URL here later to push new HTML Notes, Mocks & PYQs live!
  static const String remoteContentUrl = '';

  static const _completedKey = 'bloom_completed';
  static const _bookmarkedKey = 'bloom_bookmarked';
  static const _mistakesKey = 'bloom_mistakes';
  static const _streakKey = 'bloom_streak';
  static const _lastDateKey = 'bloom_last_date';
  static const _attemptsKey = 'bloom_mock_attempts';
  static const _lastSubKey = 'bloom_last_subtopic';
  static const _examDateKey = 'bloom_exam_date';
  static const _dailyDoneKey = 'bloom_daily_done_date';
  static const _doubtsKey = 'bloom_student_doubts';

  List<SyllabusUnit> _units = List.of(defaultHomeScienceUnits);
  final Set<String> _completedIds = {};
  final Set<String> _bookmarkedIds = {};
  final Set<String> _mistakeQuestionIds = {};
  final List<MockAttempt> _attempts = [];
  final List<StudentDoubt> _doubts = [];

  int _streakDays = 1;
  bool _isSyncing = false;
  String? _lastSubTopicId;
  DateTime _targetExamDate = DateTime(2027, 6, 18);
  String? _dailyQuizDoneDate;

  List<SyllabusUnit> get units => _units;
  Set<String> get completedIds => _completedIds;
  Set<String> get bookmarkedIds => _bookmarkedIds;
  Set<String> get mistakeQuestionIds => _mistakeQuestionIds;
  List<MockAttempt> get attempts => List.unmodifiable(_attempts);
  List<StudentDoubt> get doubts => List.unmodifiable(_doubts);
  int get streakDays => _streakDays;
  bool get isSyncing => _isSyncing;
  String? get lastSubTopicId => _lastSubTopicId;
  DateTime get targetExamDate => _targetExamDate;

  bool get isDailyQuizDoneToday {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _dailyQuizDoneDate == today;
  }

  int get daysUntilExam {
    final diff = _targetExamDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _completedIds
      ..clear()
      ..addAll(prefs.getStringList(_completedKey) ?? []);
    _bookmarkedIds
      ..clear()
      ..addAll(prefs.getStringList(_bookmarkedKey) ?? []);
    _mistakeQuestionIds
      ..clear()
      ..addAll(prefs.getStringList(_mistakesKey) ?? []);
    _lastSubTopicId = prefs.getString(_lastSubKey);
    _dailyQuizDoneDate = prefs.getString(_dailyDoneKey);

    final savedDate = prefs.getString(_examDateKey);
    if (savedDate != null) {
      _targetExamDate = DateTime.tryParse(savedDate) ?? _targetExamDate;
    }

    final rawAttempts = prefs.getString(_attemptsKey);
    if (rawAttempts != null) {
      final list = jsonDecode(rawAttempts) as List;
      _attempts
        ..clear()
        ..addAll(list.map((e) => MockAttempt.fromJson(e)));
    }

    final rawDoubts = prefs.getString(_doubtsKey);
    if (rawDoubts != null) {
      final list = jsonDecode(rawDoubts) as List;
      _doubts
        ..clear()
        ..addAll(list.map((e) => StudentDoubt.fromJson(e)));
    }

    // Daily study streak calculation
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastDate = prefs.getString(_lastDateKey);
    int savedStreak = prefs.getInt(_streakKey) ?? 1;
    if (lastDate != null && lastDate != today) {
      final diff =
          DateTime.parse(today).difference(DateTime.parse(lastDate)).inDays;
      if (diff == 1) {
        savedStreak += 1;
      } else if (diff > 1) {
        savedStreak = 1;
      }
    }
    _streakDays = savedStreak;
    await prefs.setInt(_streakKey, _streakDays);
    await prefs.setString(_lastDateKey, today);
    notifyListeners();
  }

  Future<String> syncFromCloud([String? customUrl]) async {
    final url = (customUrl != null && customUrl.isNotEmpty)
        ? customUrl
        : remoteContentUrl;
    if (url.isEmpty) {
      return 'Add your GitHub Raw JSON link in remoteContentUrl to sync live!';
    }
    _isSyncing = true;
    notifyListeners();
    try {
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = await compute(_decodeJsonInBackground, res.body);
        final updatedSubTopics = <String, SubTopic>{};
        for (final item in (decoded['subTopics'] as List? ?? [])) {
          final st = SubTopic.fromJson(item);
          updatedSubTopics[st.id] = st;
        }
        _units = _units.map((u) {
          final mergedSubs =
              u.subTopics.map((s) => updatedSubTopics[s.id] ?? s).toList();
          return SyllabusUnit(
            unitNumber: u.unitNumber,
            romanNumeral: u.romanNumeral,
            title: u.title,
            shortTitle: u.shortTitle,
            icon: u.icon,
            color: u.color,
            subTopics: mergedSubs,
          );
        }).toList();
        _isSyncing = false;
        notifyListeners();
        return 'Synced ${updatedSubTopics.length} topics live! ✨';
      }
      _isSyncing = false;
      notifyListeners();
      return 'Cloud returned status ${res.statusCode}';
    } catch (_) {
      _isSyncing = false;
      notifyListeners();
      return 'Offline mode active (could not reach cloud).';
    }
  }

  (SyllabusUnit, SubTopic)? findSubTopicById(String id) {
    for (final u in _units) {
      for (final s in u.subTopics) {
        if (s.id == id) return (u, s);
      }
    }
    return null;
  }

  bool isCompleted(String id) => _completedIds.contains(id);
  bool isBookmarked(String id) => _bookmarkedIds.contains(id);

  Future<void> setLastSubTopic(String subTopicId) async {
    _lastSubTopicId = subTopicId;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSubKey, subTopicId);
  }

  Future<void> setTargetExamDate(DateTime date) async {
    _targetExamDate = date;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_examDateKey, date.toIso8601String());
  }

  Future<void> toggleComplete(String id) async {
    if (_completedIds.contains(id)) {
      _completedIds.remove(id);
    } else {
      _completedIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_completedKey, _completedIds.toList());
  }

  Future<void> toggleBookmark(String id) async {
    if (_bookmarkedIds.contains(id)) {
      _bookmarkedIds.remove(id);
    } else {
      _bookmarkedIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_bookmarkedKey, _bookmarkedIds.toList());
  }

  Future<void> addMistake(String questionId) async {
    if (_mistakeQuestionIds.add(questionId)) {
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_mistakesKey, _mistakeQuestionIds.toList());
    }
  }

  Future<void> removeMistake(String questionId) async {
    if (_mistakeQuestionIds.remove(questionId)) {
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_mistakesKey, _mistakeQuestionIds.toList());
    }
  }

  Future<void> recordAttempt(MockAttempt attempt) async {
    _attempts.insert(0, attempt);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _attemptsKey,
      jsonEncode(_attempts.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> markDailyQuizDone() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _dailyQuizDoneDate = today;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dailyDoneKey, today);
  }

  Future<void> addDoubt(String topicTag, String text) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _doubts.insert(
      0,
      StudentDoubt(topicTag: topicTag, questionText: text, date: today),
    );
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _doubtsKey,
      jsonEncode(_doubts.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> removeDoubt(int index) async {
    _doubts.removeAt(index);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _doubtsKey,
      jsonEncode(_doubts.map((d) => d.toJson()).toList()),
    );
  }

  List<QuizQuestion> get allMistakeQuestions {
    final allQs = _units
        .expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions]);
    final map = <String, QuizQuestion>{};
    for (final q in allQs) {
      if (_mistakeQuestionIds.contains(q.id)) map[q.id] = q;
    }
    return map.values.toList();
  }

  double get overallAccuracy {
    if (_attempts.isEmpty) return 0;
    final c = _attempts.fold(0, (s, a) => s + a.correct);
    final t = _attempts.fold(0, (s, a) => s + a.total);
    return t == 0 ? 0 : c / t;
  }

  int get avgSecondsPerQuestion {
    if (_attempts.isEmpty) return 0;
    final sec = _attempts.fold(0, (s, a) => s + a.secondsTaken);
    final t = _attempts.fold(0, (s, a) => s + a.total);
    return t == 0 ? 0 : (sec / t).round();
  }

  double? accuracyForUnit(int unitNumber) {
    final list = _attempts.where((a) => a.unitNumber == unitNumber).toList();
    if (list.isEmpty) return null;
    final c = list.fold(0, (s, a) => s + a.correct);
    final t = list.fold(0, (s, a) => s + a.total);
    return t == 0 ? 0 : c / t;
  }

  double unitProgress(SyllabusUnit unit) {
    if (unit.subTopics.isEmpty) return 0;
    final done = unit.subTopics.where((s) => _completedIds.contains(s.id)).length;
    return done / unit.subTopics.length;
  }

  int get totalSubTopics =>
      _units.fold(0, (sum, u) => sum + u.subTopics.length);

  double get overallProgress =>
      totalSubTopics == 0 ? 0 : _completedIds.length / totalSubTopics;

  Future<void> resetAll() async {
    _completedIds.clear();
    _bookmarkedIds.clear();
    _mistakeQuestionIds.clear();
    _attempts.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completedKey);
    await prefs.remove(_bookmarkedKey);
    await prefs.remove(_mistakesKey);
    await prefs.remove(_attemptsKey);
  }
}

class AppScope extends InheritedNotifier<StudyAppController> {
  const AppScope({
    super.key,
    required StudyAppController controller,
    required super.child,
  }) : super(notifier: controller);

  static StudyAppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found');
    return scope!.notifier!;
  }
}

// ==========================================
// INTERACTIVE HTML NOTES TEMPLATE GENERATOR
// ==========================================

String _defaultHtmlNotes(String code, String title, String description) => '''
  <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
    <strong style="color:#880E4F;">Topic $code Overview:</strong><br/>
    $description
  </div>
  <h3 style="color:#6A1B9A;">Key Exam Concepts</h3>
  <ul>
    <li>Focus on <strong>definitions, Indian standards, and classifications</strong> tested in UGC NET Paper 2.</li>
    <li>Prepare for <strong>Match List I & II</strong> and <strong>Chronological sequence</strong> questions.</li>
    <li>Revise key theorists, committee years, and practical applications.</li>
  </ul>
  <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:10px;">
    <summary style="font-weight:bold; color:#4A148C;">Tap to Reveal High-Yield Exam Tip</summary>
    <p style="margin-top:8px;">In NTA UGC NET Home Science, always verify exact terminology and sequence order for <em>$title</em>.</p>
  </details>
''';

SubTopic _makeSub({
  required String id,
  required String code,
  required String title,
  required String description,
  List<VideoItem>? videos,
  String? notesHtml,
  List<FlashcardItem>? flashcards,
  List<QuizQuestion>? mocks,
  List<QuizQuestion>? pyqs,
}) {
  return SubTopic(
    id: id,
    code: code,
    title: title,
    description: description,
    videos: videos ??
        [
          VideoItem(
            title: 'Part 1: Complete Concept — $title',
            youtubeVideoId: 'kKKM8Y-u7ds', // Replace with your YouTube Video ID
            duration: '20:10',
          ),
          VideoItem(
            title: 'Part 2: NTA Tricks & Rapid Revision',
            youtubeVideoId: 'i7idZfS8t8w', // Replace with your YouTube Video ID
            duration: '14:25',
          ),
        ],
    notesHtml: notesHtml ?? _defaultHtmlNotes(code, title, description),
    flashcards: flashcards ??
        [
          FlashcardItem(
            tag: 'TOPIC $code RECALL',
            front: 'What is the core focus area of "$title" in UGC NET Paper 2?',
            back: description,
          ),
          const FlashcardItem(
            tag: 'EXAM STRATEGY',
            front: 'How many marks does each Home Science Paper 2 MCQ carry?',
            back: '+2 Marks for each correct answer, with ZERO negative marking.',
          ),
        ],
    mockQuestions: mocks ??
        [
          QuizQuestion(
            id: '${id}_m1',
            type: QuestionType.assertionReason,
            question: 'Given below are two statements for "$title":',
            assertion:
                'Mastering conceptual definitions and scientific principles in $title improves NTA UGC NET accuracy.',
            reason:
                'NTA frequently frames analytical, assertion-reason, and match-the-following questions in Home Science.',
            options: const [
              'Both (A) and (R) are true and (R) is the correct explanation of (A)',
              'Both (A) and (R) are true but (R) is NOT the correct explanation of (A)',
              '(A) is true but (R) is false',
              '(A) is false but (R) is true',
            ],
            correctIndex: 0,
            explanation:
                'Both statements accurately describe the analytical pattern of UGC NET Home Science Paper 2.',
          ),
        ],
    pyqQuestions: pyqs ??
        [
          QuizQuestion(
            id: '${id}_p1',
            yearTag: 'UGC NET 2024',
            type: QuestionType.mcq,
            question:
                'In UGC NET Home Science (Subject Code 12), "$title" is studied under which core paper?',
            options: const [
              'Paper I (General Aptitude)',
              'Paper II (Home Science Core)',
              'Paper III (Descriptive)',
              'Practical Viva Only',
            ],
            correctIndex: 1,
            explanation:
                'All 10 official Home Science units are evaluated in Paper II (100 objective MCQs, 200 marks).',
          ),
        ],
  );
}

// ==========================================
// ALL 10 UGC NET HOME SCIENCE UNITS (CODE 12)
// ==========================================

final List<SyllabusUnit> defaultHomeScienceUnits = [
  SyllabusUnit(
    unitNumber: 1,
    romanNumeral: 'Unit I',
    title: 'Food Science and Food Service Management',
    shortTitle: 'Food Science & FSM',
    icon: Icons.restaurant_menu_rounded,
    color: const Color(0xFFC2185B),
    subTopics: [
      _makeSub(
        id: 'u1_s1',
        code: '1.1',
        title: 'Properties of Food & Quality Evaluation',
        description:
            'Colloidal systems, starch gelatinization, browning reactions, objective & sensory evaluation methods.',
        videos: const [
          VideoItem(
            title: 'Part 1: Colloids, Emulsions & Food Chemistry',
            youtubeVideoId: 'kKKM8Y-u7ds',
            duration: '24:15',
          ),
          VideoItem(
            title: 'Part 2: Sensory Evaluation Tests (Triangle, Hedonic)',
            youtubeVideoId: 'i7idZfS8t8w',
            duration: '17:50',
          ),
        ],
        notesHtml: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">High-Weightage Topic:</strong> 2–4 questions are asked almost every UGC NET cycle from Colloids, Pigments, and Sensory Tests!
          </div>
          <h3 style="color:#880E4F;">1. Colloidal Systems in Foods</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#F8BBD0;">
            <tr style="background:#FCE4EC; color:#880E4F;">
              <th>System</th>
              <th>Dispersed Phase</th>
              <th>Examples</th>
            </tr>
            <tr><td><strong>Sol</strong></td><td>Solid in Liquid</td><td>Starch paste, gravy</td></tr>
            <tr><td><strong>Gel</strong></td><td>Liquid in Solid</td><td>Jam, jelly, custard</td></tr>
            <tr><td><strong>O/W Emulsion</strong></td><td>Oil in Water</td><td>Milk, mayonnaise</td></tr>
            <tr><td><strong>W/O Emulsion</strong></td><td>Water in Oil</td><td>Butter, margarine</td></tr>
          </table>
          <h3 style="color:#6A1B9A; margin-top:16px;">2. Sensory Evaluation Tests</h3>
          <ul>
            <li><strong>Triangle Test:</strong> 3 coded samples (2 alike, 1 odd) — judge finds the odd sample.</li>
            <li><strong>Duo-Trio Test:</strong> 1 reference sample + 2 coded samples.</li>
            <li><strong>9-Point Hedonic Scale:</strong> Measures degree of liking/disliking.</li>
          </ul>
          <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:12px;">
            <summary style="font-weight:bold; color:#4A148C;">Tap for Quick Memory Trick (Browning Reactions)</summary>
            <p style="margin-top:8px;">
              <strong>M = Maillard</strong> (Sugar + Amino Acid, Non-enzymatic)<br/>
              <strong>C = Caramelization</strong> (Only Sugar heated to high temp)<br/>
              <strong>P = Polyphenol Oxidase</strong> (Enzymatic browning in cut apples/bananas)
            </p>
          </details>
        ''',
        flashcards: const [
          FlashcardItem(
            tag: 'COLLOIDS',
            front: 'Milk vs Butter: Which is O/W and which is W/O emulsion?',
            back: 'Milk = Oil-in-Water (O/W) Emulsion\nButter = Water-in-Oil (W/O) Emulsion',
          ),
          FlashcardItem(
            tag: 'SENSORY TEST',
            front: 'How many samples are given in a Triangle Test?',
            back: '3 coded samples (2 identical + 1 odd sample). Panellist identifies the odd one.',
          ),
          FlashcardItem(
            tag: 'PLANT PIGMENTS',
            front: 'What happens to Chlorophyll when cooked in an acidic medium?',
            back: 'Magnesium is replaced by Hydrogen, forming olive-green Pheophytin.',
          ),
        ],
        mocks: const [
          QuizQuestion(
            id: 'u1_s1_m1',
            type: QuestionType.matchList,
            question: 'Match List I (Food Example) with List II (Colloidal System):',
            matchRows: [
              ['A. Milk', 'I. Water-in-Oil Emulsion'],
              ['B. Butter', 'II. Gel'],
              ['C. Fruit Jelly', 'III. Oil-in-Water Emulsion'],
              ['D. Whipped Egg White', 'IV. Foam'],
            ],
            options: [
              'A-III, B-I, C-II, D-IV',
              'A-I, B-III, C-II, D-IV',
              'A-III, B-II, C-I, D-IV',
              'A-IV, B-I, C-III, D-II',
            ],
            correctIndex: 0,
            explanation:
                'Milk is O/W emulsion, Butter is W/O emulsion, Fruit Jelly is a Gel, and Whipped Egg White is a Foam.',
          ),
          QuizQuestion(
            id: 'u1_s1_m2',
            type: QuestionType.assertionReason,
            question: 'Read Assertion (A) and Reason (R) carefully:',
            assertion:
                'Addition of lemon juice to cut apple slices prevents enzymatic browning.',
            reason:
                'Acidic pH and ascorbic acid inhibit the enzyme polyphenol oxidase.',
            options: [
              'Both (A) and (R) are true and (R) is the correct explanation of (A)',
              'Both (A) and (R) are true but (R) is NOT the correct explanation of (A)',
              '(A) is true but (R) is false',
              '(A) is false but (R) is true',
            ],
            correctIndex: 0,
            explanation:
                'Polyphenol oxidase activity drops sharply below pH 4.0, and vitamin C acts as an antioxidant.',
          ),
          QuizQuestion(
            id: 'u1_s1_m3',
            type: QuestionType.mcq,
            question:
                'Which scale measures consumer liking and preference on a 9-point continuum?',
            options: [
              'Likert Scale',
              'Hedonic Rating Scale',
              'Threshold Scale',
              'Dilution Scale',
            ],
            correctIndex: 1,
            explanation:
                'The 9-point Hedonic Scale ranges from "Like Extremely" (9) to "Dislike Extremely" (1).',
          ),
        ],
        pyqs: const [
          QuizQuestion(
            id: 'u1_s1_p1',
            yearTag: 'UGC NET Dec 2023',
            type: QuestionType.mcq,
            question:
                'Non-enzymatic browning between reducing sugars and amino groups of proteins is known as:',
            options: [
              'Caramelization',
              'Maillard Reaction',
              'Retrogradation',
              'Dextrinization',
            ],
            correctIndex: 1,
            explanation:
                'Maillard reaction occurs between reducing sugars and amino acids upon heating.',
          ),
          QuizQuestion(
            id: 'u1_s1_p2',
            yearTag: 'UGC NET June 2023',
            type: QuestionType.mcq,
            question: 'Which vegetable pigment turns olive-green in acidic medium?',
            options: ['Anthocyanin', 'Carotenoid', 'Chlorophyll', 'Flavone'],
            correctIndex: 2,
            explanation:
                'Chlorophyll loses its magnesium ion in acid and converts into olive-green pheophytin.',
          ),
        ],
      ),
      _makeSub(
        id: 'u1_s2',
        code: '1.2',
        title: 'Cooking Effects, Food Preservation & Additives',
        description:
            'Nutrient retention during cooking, pigments, food additives, and thermal/non-thermal preservation.',
      ),
      _makeSub(
        id: 'u1_s3',
        code: '1.3',
        title: 'Food Standards, HACCP & Food Safety',
        description:
            'FSSAI, BIS, AGMARK, Codex Alimentarius, HACCP 7 principles, foodborne illnesses & packaging.',
      ),
      _makeSub(
        id: 'u1_s4',
        code: '1.4',
        title: 'Food Service Management & Menu Planning',
        description:
            'Institutional catering, menu types, food cost control, kitchen layout & nanotechnology.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 2,
    romanNumeral: 'Unit II',
    title: 'Nutrition and Dietetics',
    shortTitle: 'Nutrition & Dietetics',
    icon: Icons.spa_rounded,
    color: const Color(0xFF8E24AA),
    subTopics: [
      _makeSub(
        id: 'u2_s1',
        code: '2.1',
        title: 'Food Groups, Nutrients & ICMR-NIN RDA',
        description:
            'Macro & micro nutrients, deficiency disorders, EAR & RDA for Indians (ICMR-NIN latest).',
      ),
      _makeSub(
        id: 'u2_s2',
        code: '2.2',
        title: 'Nutrition Across Life Span',
        description:
            'Pregnancy, lactation, infancy, childhood, adolescence, adulthood & geriatric nutrition.',
      ),
      _makeSub(
        id: 'u2_s3',
        code: '2.3',
        title: 'Public Health Nutrition & National Programmes',
        description:
            'ABCD nutritional assessment, ICDS, PM POSHAN, Anaemia Mukt Bharat & POSHAN Abhiyaan.',
      ),
      _makeSub(
        id: 'u2_s4',
        code: '2.4',
        title: 'Clinical & Therapeutic Dietetics',
        description:
            'Medical nutrition therapy in Diabetes, CVD, Renal, Hepatic, GI disorders & diet counselling.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 3,
    romanNumeral: 'Unit III',
    title: 'Textiles',
    shortTitle: 'Textiles',
    icon: Icons.texture_rounded,
    color: const Color(0xFFAD1457),
    subTopics: [
      _makeSub(
        id: 'u3_s1',
        code: '3.1',
        title: 'Textile Terminologies & Fibre Classification',
        description:
            'Natural, regenerated & synthetic fibres; burning, microscopic & solubility identification tests.',
      ),
      _makeSub(
        id: 'u3_s2',
        code: '3.2',
        title: 'Manufacturing of Natural & Manmade Fibres',
        description:
            'Cotton, linen, silk, wool, viscose rayon, nylon & polyester production and properties.',
      ),
      _makeSub(
        id: 'u3_s3',
        code: '3.3',
        title: 'Yarn Production & Fabric Construction',
        description:
            'Spinning, yarn count systems (Tex, Denier), weaves, knitting & non-woven fabrics.',
      ),
      _makeSub(
        id: 'u3_s4',
        code: '3.4',
        title: 'Finishes, Dyeing, Printing & Traditional Textiles',
        description:
            'Mercerization, sanforizing, dye classes, Indian heritage textiles (Patola, Ikat, Kalamkari).',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 4,
    romanNumeral: 'Unit IV',
    title: 'Apparel Designing',
    shortTitle: 'Apparel Designing',
    icon: Icons.checkroom_rounded,
    color: const Color(0xFFD81B60),
    subTopics: [
      _makeSub(
        id: 'u4_s1',
        code: '4.1',
        title: 'Body Measurements, Anthropometry & Sewing Equipment',
        description:
            'Figure types, anthropometric standards, sewing machine mechanisms & stitch classes.',
      ),
      _makeSub(
        id: 'u4_s2',
        code: '4.2',
        title: 'Elements of Design & Fashion Theories',
        description:
            'Fashion cycle, Trickle-down/up/across theories, fashion forecasting & wardrobe planning.',
      ),
      _makeSub(
        id: 'u4_s3',
        code: '4.3',
        title: 'Pattern Making, Draping & Dart Manipulation',
        description:
            'Drafting, flat pattern making, slash & spread, pivot method, grading & fitting.',
      ),
      _makeSub(
        id: 'u4_s4',
        code: '4.4',
        title: 'Apparel Quality Testing & Care Labels',
        description:
            'Seam classes, AQL inspection, garment defects, laundry agents & ISO care symbols.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 5,
    romanNumeral: 'Unit V',
    title: 'Resource Management and Consumer Issues',
    shortTitle: 'Resource Mgmt',
    icon: Icons.diamond_outlined,
    color: const Color(0xFF7B1FA2),
    subTopics: [
      _makeSub(
        id: 'u5_s1',
        code: '5.1',
        title: 'Management Concepts, Motivation & Decision Making',
        description:
            'Values, goals & standards; Maslow & Herzberg theories; types & steps of decision making.',
      ),
      _makeSub(
        id: 'u5_s2',
        code: '5.2',
        title: 'Functions of Management & Family Life Cycle',
        description:
            'Planning, organizing, controlling, evaluating & resource allocation across life stages.',
      ),
      _makeSub(
        id: 'u5_s3',
        code: '5.3',
        title: 'Time, Energy & Work Simplification',
        description:
            'Mundel\'s Classes of Change, Pathway & Process charts, Micromotion & fatigue management.',
      ),
      _makeSub(
        id: 'u5_s4',
        code: '5.4',
        title: 'Consumer Protection, Resources & SDGs',
        description:
            'Consumer Protection Act 2019, consumer rights, Eco-mark, waste management & SDGs.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 6,
    romanNumeral: 'Unit VI',
    title: 'Housing and Interior Design',
    shortTitle: 'Housing & Interior',
    icon: Icons.chair_rounded,
    color: const Color(0xFF5E35B1),
    subTopics: [
      _makeSub(
        id: 'u6_s1',
        code: '6.1',
        title: 'Design Fundamentals & Colour Schemes',
        description:
            'Prang & Munsell colour systems, dimensions of colour, harmonies & interior aesthetics.',
      ),
      _makeSub(
        id: 'u6_s2',
        code: '6.2',
        title: 'Space Planning, House Plans & Building Norms',
        description:
            'Site selection, orientation, zoning, floor plans, elevations & NBC guidelines.',
      ),
      _makeSub(
        id: 'u6_s3',
        code: '6.3',
        title: 'Furniture, Furnishings, Lighting & Ventilation',
        description:
            'Furniture arrangement, window treatments, lighting types & thermal comfort.',
      ),
      _makeSub(
        id: 'u6_s4',
        code: '6.4',
        title: 'Ergonomics & Green Buildings',
        description:
            'Kitchen work triangle, anthropometry, GRIHA, LEED & sustainable interiors.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 7,
    romanNumeral: 'Unit VII',
    title: 'Child / Human Development',
    shortTitle: 'Human Development',
    icon: Icons.child_friendly_rounded,
    color: const Color(0xFFE91E63),
    subTopics: [
      _makeSub(
        id: 'u7_s1',
        code: '7.1',
        title: 'Principles & Theories of Human Development',
        description:
            'Piaget, Erikson, Freud, Vygotsky, Kohlberg, Bronfenbrenner & Bowlby attachment.',
      ),
      _makeSub(
        id: 'u7_s2',
        code: '7.2',
        title: 'Prenatal, Infancy & Early Childhood',
        description:
            'Prenatal stages, neonatal reflexes, APGAR score, motor, cognitive & language milestones.',
      ),
      _makeSub(
        id: 'u7_s3',
        code: '7.3',
        title: 'Adolescence, Adulthood & Aging',
        description:
            'Marcia\'s identity statuses, Havighurst developmental tasks & theories of aging.',
      ),
      _makeSub(
        id: 'u7_s4',
        code: '7.4',
        title: 'Children with Special Needs & ECCE',
        description:
            'RPwD Act 2016, inclusive education, IEP, giftedness & NEP 2020 ECCE framework.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 8,
    romanNumeral: 'Unit VIII',
    title: 'Family Studies',
    shortTitle: 'Family Studies',
    icon: Icons.favorite_rounded,
    color: const Color(0xFFAB47BC),
    subTopics: [
      _makeSub(
        id: 'u8_s1',
        code: '8.1',
        title: 'Marriage, Family Forms & Dynamics',
        description:
            'Marriage forms, mate selection theories, marital adjustment & Indian family transitions.',
      ),
      _makeSub(
        id: 'u8_s2',
        code: '8.2',
        title: 'Family Crisis & Family Therapy',
        description:
            'ABC-X stress model, Structural, Strategic & Bowenian family therapy approaches.',
      ),
      _makeSub(
        id: 'u8_s3',
        code: '8.3',
        title: 'Parenting Styles, Guidance & Counselling',
        description:
            'Baumrind parenting styles, Directive/Non-directive/Eclectic counselling techniques.',
      ),
      _makeSub(
        id: 'u8_s4',
        code: '8.4',
        title: 'Family Laws & Welfare Policies',
        description:
            'Hindu Marriage Act, Domestic Violence Act, POCSO, Dowry Prohibition & Juvenile Justice Act.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 9,
    romanNumeral: 'Unit IX',
    title: 'Communication for Development',
    shortTitle: 'Communication',
    icon: Icons.record_voice_over_rounded,
    color: const Color(0xFF00897B),
    subTopics: [
      _makeSub(
        id: 'u9_s1',
        code: '9.1',
        title: 'Process, Types & Models of Communication',
        description:
            'Aristotle, Shannon-Weaver, Berlo SMCR, Schramm, Leagan\'s models & communication barriers.',
      ),
      _makeSub(
        id: 'u9_s2',
        code: '9.2',
        title: 'Mass Communication & Diffusion of Innovation',
        description:
            'Everett Rogers Diffusion model, adopter categories, Agenda Setting & Cultivation theory.',
      ),
      _makeSub(
        id: 'u9_s3',
        code: '9.3',
        title: 'Traditional, Folk, Print & New Media',
        description:
            'Puppetry, folk theatre, community radio, ICT4D & digital media literacy.',
      ),
      _makeSub(
        id: 'u9_s4',
        code: '9.4',
        title: 'Development Journalism & Social Marketing',
        description:
            'Behavior Change Communication (BCC), 4Ps of social marketing & campaign design.',
      ),
    ],
  ),
  SyllabusUnit(
    unitNumber: 10,
    romanNumeral: 'Unit X',
    title: 'Extension Management and Community Development',
    shortTitle: 'Extension Mgmt',
    icon: Icons.diversity_3_rounded,
    color: const Color(0xFF6A1B9A),
    subTopics: [
      _makeSub(
        id: 'u10_s1',
        code: '10.1',
        title: 'Philosophy, Principles & History of Extension',
        description:
            'Shriniketan, Marthandam, Gurgaon, Etawah projects, principles & steps of extension teaching.',
      ),
      _makeSub(
        id: 'u10_s2',
        code: '10.2',
        title: 'Extension Methods, AV Aids & Program Planning',
        description:
            'Edgar Dale\'s Cone of Experience, Individual/Group/Mass methods, PRA & PERT/CPM.',
      ),
      _makeSub(
        id: 'u10_s3',
        code: '10.3',
        title: 'Community Development & Panchayati Raj',
        description:
            '73rd & 74th Amendments, Balwant Rai Mehta Committee, SHGs, NGOs & rural development.',
      ),
      _makeSub(
        id: 'u10_s4',
        code: '10.4',
        title: 'Research Methodology & Statistics',
        description:
            'Research designs, sampling, validity/reliability, t-test, ANOVA & Chi-square tests.',
      ),
    ],
  ),
];
