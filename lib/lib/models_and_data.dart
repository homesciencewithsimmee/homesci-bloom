import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _decodeJsonInBackground(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

// ==========================================
// BILINGUAL DATA MODELS (ENGLISH + HINDI)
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

class QuizQuestion {
  final String id;
  final QuestionType type;
  final String question;
  final String? questionHi;
  final String? assertion;
  final String? assertionHi;
  final String? reason;
  final String? reasonHi;
  final List<List<String>>? matchRows;
  final List<List<String>>? matchRowsHi;
  final List<String> options;
  final List<String>? optionsHi;
  final int correctIndex;
  final String explanation;
  final String? explanationHi;
  final String? yearTag;

  const QuizQuestion({
    required this.id,
    this.type = QuestionType.mcq,
    required this.question,
    this.questionHi,
    this.assertion,
    this.assertionHi,
    this.reason,
    this.reasonHi,
    this.matchRows,
    this.matchRowsHi,
    required this.options,
    this.optionsHi,
    required this.correctIndex,
    required this.explanation,
    this.explanationHi,
    this.yearTag,
  });

  String textFor(bool hi) => (hi && questionHi != null && questionHi!.isNotEmpty)
      ? questionHi!
      : question;

  String? assertionFor(bool hi) =>
      (hi && assertionHi != null && assertionHi!.isNotEmpty)
          ? assertionHi
          : assertion;

  String? reasonFor(bool hi) =>
      (hi && reasonHi != null && reasonHi!.isNotEmpty) ? reasonHi : reason;

  List<List<String>>? matchRowsFor(bool hi) =>
      (hi && matchRowsHi != null && matchRowsHi!.isNotEmpty)
          ? matchRowsHi
          : matchRows;

  List<String> optionsFor(bool hi) =>
      (hi && optionsHi != null && optionsHi!.length == options.length)
          ? optionsHi!
          : options;

  String explanationFor(bool hi) =>
      (hi && explanationHi != null && explanationHi!.isNotEmpty)
          ? explanationHi!
          : explanation;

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
      questionHi: j['questionHi'],
      assertion: j['assertion'],
      assertionHi: j['assertionHi'],
      reason: j['reason'],
      reasonHi: j['reasonHi'],
      matchRows: j['matchRows'] != null
          ? (j['matchRows'] as List).map((r) => List<String>.from(r)).toList()
          : null,
      matchRowsHi: j['matchRowsHi'] != null
          ? (j['matchRowsHi'] as List).map((r) => List<String>.from(r)).toList()
          : null,
      options: List<String>.from(j['options'] ?? []),
      optionsHi: j['optionsHi'] != null
          ? List<String>.from(j['optionsHi'])
          : null,
      correctIndex: j['correctIndex'] ?? 0,
      explanation: j['explanation'] ?? '',
      explanationHi: j['explanationHi'],
      yearTag: j['yearTag'],
    );
  }
}

class SubTopic {
  final String id;
  final String code;
  final String title;
  final String? titleHi;
  final String description;
  final List<VideoItem> videos;
  final String notesContent;
  final String? notesContentHi;
  final List<QuizQuestion> mockQuestions;
  final List<QuizQuestion> pyqQuestions;

  const SubTopic({
    required this.id,
    required this.code,
    required this.title,
    this.titleHi,
    required this.description,
    required this.videos,
    required this.notesContent,
    this.notesContentHi,
    required this.mockQuestions,
    required this.pyqQuestions,
  });

  String titleFor(bool hi) =>
      (hi && titleHi != null && titleHi!.isNotEmpty) ? titleHi! : title;

  String notesFor(bool hi) =>
      (hi && notesContentHi != null && notesContentHi!.isNotEmpty)
          ? notesContentHi!
          : notesContent;

  factory SubTopic.fromJson(Map<String, dynamic> j) => SubTopic(
        id: j['id'] ?? '',
        code: j['code'] ?? '',
        title: j['title'] ?? '',
        titleHi: j['titleHi'],
        description: j['description'] ?? '',
        videos: (j['videos'] as List? ?? [])
            .map((v) => VideoItem.fromJson(v))
            .toList(),
        notesContent: j['notesHtml'] ?? j['notesContent'] ?? '<p>Notes coming soon.</p>',
        notesContentHi: j['notesHtmlHi'] ?? j['notesContentHi'],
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
  final String titleHi;
  final String shortTitle;
  final IconData icon;
  final Color color;
  final List<SubTopic> subTopics;

  const SyllabusUnit({
    required this.unitNumber,
    required this.romanNumeral,
    required this.title,
    required this.titleHi,
    required this.shortTitle,
    required this.icon,
    required this.color,
    required this.subTopics,
  });

  String titleFor(bool hi) => hi ? titleHi : title;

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
// UNIFIED APP CONTROLLER
// ==========================================

class StudyAppController extends ChangeNotifier {
  static const String remoteContentUrl = '';

  static const _completedKey = 'bloom_completed';
  static const _bookmarkedKey = 'bloom_bookmarked';
  static const _mistakesKey = 'bloom_mistakes';
  static const _streakKey = 'bloom_streak';
  static const _lastDateKey = 'bloom_last_date';
  static const _attemptsKey = 'bloom_mock_attempts';
  static const _lastSubKey = 'bloom_last_subtopic';
  static const _dailyDoneKey = 'bloom_daily_done_date';
  static const _doubtsKey = 'bloom_student_doubts';

  List<SyllabusUnit> _units = List.of(defaultHomeScienceUnits);
  final Set<String> _completedIds = {};
  final Set<String> _bookmarkedIds = {};
  final Set<String> _mistakeQuestionIds = {};
  final List<MockAttempt> _attempts = [];
  final List<StudentDoubt> _doubts = [];

  int _streakDays = 1;
  String? _lastSubTopicId;
  String? _dailyQuizDoneDate;

  List<SyllabusUnit> get units => _units;
  Set<String> get completedIds => _completedIds;
  Set<String> get bookmarkedIds => _bookmarkedIds;
  Set<String> get mistakeQuestionIds => _mistakeQuestionIds;
  List<MockAttempt> get attempts => List.unmodifiable(_attempts);
  List<StudentDoubt> get doubts => List.unmodifiable(_doubts);
  int get streakDays => _streakDays;
  String? get lastSubTopicId => _lastSubTopicId;

  bool get isDailyQuizDoneToday {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _dailyQuizDoneDate == today;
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
      return 'Content is already up to date ✨';
    }
    try {
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = await compute(_decodeJsonInBackground, res.body);
        final updated = <String, SubTopic>{};
        for (final item in (decoded['subTopics'] as List? ?? [])) {
          final st = SubTopic.fromJson(item);
          updated[st.id] = st;
        }
        _units = _units.map((u) {
          return SyllabusUnit(
            unitNumber: u.unitNumber,
            romanNumeral: u.romanNumeral,
            title: u.title,
            titleHi: u.titleHi,
            shortTitle: u.shortTitle,
            icon: u.icon,
            color: u.color,
            subTopics: u.subTopics.map((s) => updated[s.id] ?? s).toList(),
          );
        }).toList();
        notifyListeners();
        return 'Updated ${updated.length} topics successfully! ✨';
      }
      return 'Could not sync right now.';
    } catch (_) {
      return 'Offline mode active.';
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
// BILINGUAL NOTES & SUBTOPIC BUILDER
// ==========================================

String _defaultNotesEn(String code, String title, String desc) => '''
  <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
    <strong style="color:#880E4F;">Topic $code Overview:</strong><br/>$desc
  </div>
  <h3 style="color:#6A1B9A;">Key Exam Concepts</h3>
  <ul>
    <li>Focus on <strong>definitions, Indian standards, and classifications</strong> tested in UGC NET Paper 2.</li>
    <li>Practice <strong>Match List I & II</strong> and <strong>Chronological sequence</strong> questions.</li>
  </ul>
  <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:10px;">
    <summary style="font-weight:bold; color:#4A148C;">Tap to Reveal Exam Tip</summary>
    <p style="margin-top:8px;">Revise exact terminology and sequence order for <em>$title</em>.</p>
  </details>
''';

String _defaultNotesHi(String code, String title, String desc) => '''
  <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
    <strong style="color:#880E4F;">टॉपिक $code सारांश:</strong><br/>$title ($desc)
  </div>
  <h3 style="color:#6A1B9A;">परीक्षा के मुख्य बिंदु</h3>
  <ul>
    <li>UGC NET पेपर 2 में पूछे जाने वाली <strong>परिभाषाओं, भारतीय मानकों और वर्गीकरण</strong> पर ध्यान दें।</li>
    <li><strong>सूची I व सूची II मिलान</strong> तथा <strong>कालानुक्रमिक क्रम</strong> वाले प्रश्नों का अभ्यास करें।</li>
  </ul>
  <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:10px;">
    <summary style="font-weight:bold; color:#4A148C;">परीक्षा ट्रिक देखने के लिए टैप करें</summary>
    <p style="margin-top:8px;">इस अध्याय के प्रमुख वैज्ञानिकों और वर्षों को अवश्य दोहराएं।</p>
  </details>
''';

SubTopic _makeSub({
  required String id,
  required String code,
  required String title,
  String? titleHi,
  required String description,
  List<VideoItem>? videos,
  String? notesEn,
  String? notesHi,
  List<QuizQuestion>? mocks,
  List<QuizQuestion>? pyqs,
}) {
  return SubTopic(
    id: id,
    code: code,
    title: title,
    titleHi: titleHi,
    description: description,
    videos: videos ??
        [
          VideoItem(
            title: 'Part 1: Complete Concept — $title',
            youtubeVideoId: 'kKKM8Y-u7ds',
            duration: '20:10',
          ),
          VideoItem(
            title: 'Part 2: Rapid Revision & Tricks',
            youtubeVideoId: 'i7idZfS8t8w',
            duration: '14:25',
          ),
        ],
    notesContent: notesEn ?? _defaultNotesEn(code, title, description),
    notesContentHi: notesHi ?? _defaultNotesHi(code, titleHi ?? title, description),
    mockQuestions: mocks ??
        [
          QuizQuestion(
            id: '${id}_m1',
            type: QuestionType.assertionReason,
            question: 'Given below are two statements for "$title":',
            questionHi: '"${titleHi ?? title}" के संदर्भ में नीचे दिए गए कथन पढ़ें:',
            assertion:
                'Mastering conceptual definitions and scientific principles improves UGC NET accuracy.',
            assertionHi:
                'वैज्ञानिक सिद्धांतों और परिभाषाओं की स्पष्ट समझ UGC NET में सटीकता बढ़ाती है।',
            reason:
                'NTA frequently frames analytical and assertion-reason questions in Home Science.',
            reasonHi:
                'NTA गृह विज्ञान में अक्सर विश्लेषणात्मक और अभिकथन-कारण प्रश्न पूछता है।',
            options: const [
              'Both (A) and (R) are true and (R) is the correct explanation of (A)',
              'Both (A) and (R) are true but (R) is NOT the correct explanation of (A)',
              '(A) is true but (R) is false',
              '(A) is false but (R) is true',
            ],
            optionsHi: const [
              '(A) और (R) दोनों सत्य हैं तथा (R), (A) की सही व्याख्या है',
              '(A) और (R) दोनों सत्य हैं परंतु (R), (A) की सही व्याख्या नहीं है',
              '(A) सत्य है परंतु (R) असत्य है',
              '(A) असत्य है परंतु (R) सत्य है',
            ],
            correctIndex: 0,
            explanation: 'Both statements accurately describe UGC NET Paper 2.',
            explanationHi: 'दोनों कथन UGC NET पेपर 2 के पैटर्न की सही व्याख्या करते हैं।',
          ),
        ],
    pyqQuestions: pyqs ??
        [
          QuizQuestion(
            id: '${id}_p1',
            yearTag: 'UGC NET 2024',
            type: QuestionType.mcq,
            question:
                'In UGC NET Home Science (Code 12), how many marks does each correct Paper II MCQ carry?',
            questionHi:
                'UGC NET गृह विज्ञान (कोड 12) पेपर II में प्रत्येक सही उत्तर के कितने अंक मिलते हैं?',
            options: const ['1 Mark', '2 Marks', '4 Marks', '0.5 Marks'],
            optionsHi: const ['1 अंक', '2 अंक', '4 अंक', '0.5 अंक'],
            correctIndex: 1,
            explanation: 'Each MCQ carries 2 marks with zero negative marking.',
            explanationHi: 'प्रत्येक सही प्रश्न पर 2 अंक मिलते हैं और कोई नकारात्मक अंकन नहीं है।',
          ),
        ],
  );
}

// ==========================================
// ALL 10 UGC NET HOME SCIENCE UNITS (BILINGUAL)
// ==========================================

final List<SyllabusUnit> defaultHomeScienceUnits = [
  SyllabusUnit(
    unitNumber: 1,
    romanNumeral: 'Unit I',
    title: 'Food Science and Food Service Management',
    titleHi: 'खाद्य विज्ञान और खाद्य सेवा प्रबंधन',
    shortTitle: 'Food Science & FSM',
    icon: Icons.restaurant_menu_rounded,
    color: const Color(0xFFC2185B),
    subTopics: [
      _makeSub(
        id: 'u1_s1',
        code: '1.1',
        title: 'Properties of Food & Quality Evaluation',
        titleHi: 'भोजन के गुण और गुणवत्ता मूल्यांकन',
        description:
            'Colloidal systems, starch gelatinization, browning reactions, objective & sensory evaluation.',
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
        notesEn: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">High-Weightage Topic:</strong> 2–4 questions are asked almost every UGC NET cycle from Colloids, Pigments, and Sensory Tests!
          </div>
          <h3 style="color:#880E4F;">1. Colloidal Systems in Foods</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#F8BBD0;">
            <tr style="background:#FCE4EC; color:#880E4F;"><th>System</th><th>Phase</th><th>Examples</th></tr>
            <tr><td><strong>Sol</strong></td><td>Solid in Liquid</td><td>Starch paste, gravy</td></tr>
            <tr><td><strong>Gel</strong></td><td>Liquid in Solid</td><td>Jam, jelly, custard</td></tr>
            <tr><td><strong>O/W Emulsion</strong></td><td>Oil in Water</td><td>Milk, mayonnaise</td></tr>
            <tr><td><strong>W/O Emulsion</strong></td><td>Water in Oil</td><td>Butter, margarine</td></tr>
          </table>
          <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:12px;">
            <summary style="font-weight:bold; color:#4A148C;">Tap for Browning Memory Trick</summary>
            <p style="margin-top:8px;"><strong>Maillard:</strong> Sugar + Amino Acid<br/><strong>Caramelization:</strong> Only Sugar heated</p>
          </details>
        ''',
        notesHi: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">अत्यधिक महत्वपूर्ण:</strong> कोलाइडल सिस्टम, वर्णक (Pigments) और संवेदी परीक्षण से लगभग हर परीक्षा में 2–4 प्रश्न आते हैं!
          </div>
          <h3 style="color:#880E4F;">1. भोजन में कोलाइडल तंत्र (Colloidal Systems)</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#F8BBD0;">
            <tr style="background:#FCE4EC; color:#880E4F;"><th>तंत्र</th><th>अवस्था</th><th>उदाहरण</th></tr>
            <tr><td><strong>सोल (Sol)</strong></td><td>द्रव में ठोस</td><td>स्टार्च पेस्ट, ग्रेवी</td></tr>
            <tr><td><strong>जेल (Gel)</strong></td><td>ठोस में द्रव</td><td>जैम, जेली, कस्टर्ड</td></tr>
            <tr><td><strong>O/W पायस</strong></td><td>जल में तेल</td><td>दूध, मेयोनीज़</td></tr>
            <tr><td><strong>W/O पायस</strong></td><td>तेल में जल</td><td>मक्खन, मार्जरीन</td></tr>
          </table>
          <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:12px;">
            <summary style="font-weight:bold; color:#4A148C;">ब्राउनिंग याद रखने की ट्रिक</summary>
            <p style="margin-top:8px;"><strong>मेलार्ड अभिक्रिया:</strong> शर्करा + अमीनो अम्ल<br/><strong>कैरामलाइज़ेशन:</strong> केवल शर्करा को गर्म करना</p>
          </details>
        ''',
        mocks: const [
          QuizQuestion(
            id: 'u1_s1_m1',
            type: QuestionType.matchList,
            question: 'Match List I (Food Example) with List II (Colloidal System):',
            questionHi: 'सूची I (खाद्य उदाहरण) को सूची II (कोलाइडल तंत्र) से सुमेलित कीजिए:',
            matchRows: [
              ['A. Milk', 'I. Water-in-Oil Emulsion'],
              ['B. Butter', 'II. Gel'],
              ['C. Fruit Jelly', 'III. Oil-in-Water Emulsion'],
              ['D. Whipped Egg White', 'IV. Foam'],
            ],
            matchRowsHi: [
              ['A. दूध', 'I. तेल में जल पायस (W/O)'],
              ['B. मक्खन', 'II. जेल (Gel)'],
              ['C. फ्रूट जेली', 'III. जल में तेल पायस (O/W)'],
              ['D. फेटा हुआ अंडे का सफेद भाग', 'IV. फोम (Foam)'],
            ],
            options: [
              'A-III, B-I, C-II, D-IV',
              'A-I, B-III, C-II, D-IV',
              'A-III, B-II, C-I, D-IV',
              'A-IV, B-I, C-III, D-II',
            ],
            correctIndex: 0,
            explanation: 'Milk = O/W emulsion, Butter = W/O emulsion, Jelly = Gel, Egg White = Foam.',
            explanationHi: 'दूध = O/W पायस, मक्खन = W/O पायस, जेली = जेल, अंडे का सफेद भाग = फोम।',
          ),
          QuizQuestion(
            id: 'u1_s1_m2',
            type: QuestionType.mcq,
            question: 'Which scale measures consumer liking on a 9-point continuum?',
            questionHi: 'कौन सा पैमाना 9-बिंदु मापनी पर उपभोक्ता की पसंद को मापता है?',
            options: ['Likert Scale', 'Hedonic Rating Scale', 'Threshold Scale', 'Dilution Scale'],
            optionsHi: ['लिकर्ट स्केल', 'हेडोनिक रेटिंग स्केल', 'थ्रेशोल्ड स्केल', 'डाइल्यूशन स्केल'],
            correctIndex: 1,
            explanation: 'The 9-point Hedonic Scale measures degree of liking/disliking.',
            explanationHi: '9-बिंदु हेडोनिक स्केल भोजन की पसंद-नापसंद के स्तर को मापता है।',
          ),
        ],
        pyqs: const [
          QuizQuestion(
            id: 'u1_s1_p1',
            yearTag: 'UGC NET Dec 2023',
            type: QuestionType.mcq,
            question: 'Non-enzymatic browning between reducing sugars and amino acids is called:',
            questionHi: 'अपचायक शर्करा और अमीनो अम्लों के बीच होने वाली गैर-एंजाइमी ब्राउनिंग कहलाती है:',
            options: ['Caramelization', 'Maillard Reaction', 'Retrogradation', 'Dextrinization'],
            optionsHi: ['कैरामलाइज़ेशन', 'मेलार्ड अभिक्रिया', 'रेट्रोग्रेडेशन', 'डेक्सट्रिनाइज़ेशन'],
            correctIndex: 1,
            explanation: 'Maillard reaction occurs between reducing sugars and amino acids upon heating.',
            explanationHi: 'गर्म करने पर अपचायक शर्करा और अमीनो अम्लों के बीच मेलार्ड अभिक्रिया होती है।',
          ),
          QuizQuestion(
            id: 'u1_s1_p2',
            yearTag: 'UGC NET June 2023',
            type: QuestionType.mcq,
            question: 'Which vegetable pigment turns olive-green in acidic medium?',
            questionHi: 'कौन सा वनस्पति वर्णक अम्लीय माध्यम में जैतूनी-हरा (olive-green) हो जाता है?',
            options: ['Anthocyanin', 'Carotenoid', 'Chlorophyll', 'Flavone'],
            optionsHi: ['एंथोसायनिन', 'कैरोटीनॉयड', 'क्लोरोफिल', 'फ्लेवोन'],
            correctIndex: 2,
            explanation: 'Chlorophyll converts to olive-green pheophytin in acid.',
            explanationHi: 'अम्लीय माध्यम में क्लोरोफिल से मैग्नीशियम हटकर फियोफाइटिन (जैतूनी-हरा) बन जाता है।',
          ),
        ],
      ),
      _makeSub(id: 'u1_s2', code: '1.2', title: 'Cooking Effects & Food Preservation', titleHi: 'पाक-क्रिया का प्रभाव और खाद्य संरक्षण', description: 'Nutrient retention, pigments, food additives & preservation techniques.'),
      _makeSub(id: 'u1_s3', code: '1.3', title: 'Food Standards, HACCP & Food Safety', titleHi: 'खाद्य मानक, HACCP और खाद्य सुरक्षा', description: 'FSSAI, BIS, AGMARK, Codex, HACCP 7 principles & packaging.'),
      _makeSub(id: 'u1_s4', code: '1.4', title: 'Food Service Management & Menu Planning', titleHi: 'खाद्य सेवा प्रबंधन और मेनू नियोजन', description: 'Institutional catering, menu types, food cost control & kitchen layout.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 2,
    romanNumeral: 'Unit II',
    title: 'Nutrition and Dietetics',
    titleHi: 'पोषण और आहार विज्ञान',
    shortTitle: 'Nutrition & Dietetics',
    icon: Icons.spa_rounded,
    color: const Color(0xFF8E24AA),
    subTopics: [
      _makeSub(id: 'u2_s1', code: '2.1', title: 'Food Groups, Nutrients & ICMR-NIN RDA', titleHi: 'खाद्य समूह, पोषक तत्व और ICMR-NIN RDA', description: 'Macro & micro nutrients, deficiency disorders & latest RDA.'),
      _makeSub(id: 'u2_s2', code: '2.2', title: 'Nutrition Across Life Span', titleHi: 'जीवन चक्र में पोषण', description: 'Pregnancy, lactation, infancy, childhood, adolescence & elderly nutrition.'),
      _makeSub(id: 'u2_s3', code: '2.3', title: 'Public Health Nutrition & Programmes', titleHi: 'जन स्वास्थ्य पोषण और राष्ट्रीय कार्यक्रम', description: 'ABCD assessment, ICDS, PM POSHAN & POSHAN Abhiyaan.'),
      _makeSub(id: 'u2_s4', code: '2.4', title: 'Clinical & Therapeutic Dietetics', titleHi: 'नैदानिक और उपचारात्मक आहार विज्ञान', description: 'Diet therapy in Diabetes, CVD, Renal, Hepatic & GI disorders.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 3,
    romanNumeral: 'Unit III',
    title: 'Textiles',
    titleHi: 'वस्त्र विज्ञान',
    shortTitle: 'Textiles',
    icon: Icons.texture_rounded,
    color: const Color(0xFFAD1457),
    subTopics: [
      _makeSub(id: 'u3_s1', code: '3.1', title: 'Textile Terminologies & Fibre Classification', titleHi: 'वस्त्र शब्दावली और रेशों का वर्गीकरण', description: 'Natural & synthetic fibres; identification tests.'),
      _makeSub(id: 'u3_s2', code: '3.2', title: 'Manufacturing of Natural & Manmade Fibres', titleHi: 'प्राकृतिक और कृत्रिम रेशों का निर्माण', description: 'Cotton, linen, silk, wool, rayon, nylon & polyester.'),
      _makeSub(id: 'u3_s3', code: '3.3', title: 'Yarn Production & Fabric Construction', titleHi: 'सूत निर्माण और वस्त्र बुनाई', description: 'Spinning, yarn counts, weaves, knitting & non-wovens.'),
      _makeSub(id: 'u3_s4', code: '3.4', title: 'Finishes, Dyeing, Printing & Traditional Textiles', titleHi: 'परिसज्जा, रंगाई, छपाई और पारंपरिक वस्त्र', description: 'Mercerization, dyes & Indian heritage textiles.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 4,
    romanNumeral: 'Unit IV',
    title: 'Apparel Designing',
    titleHi: 'परिधान डिजाइनिंग',
    shortTitle: 'Apparel Designing',
    icon: Icons.checkroom_rounded,
    color: const Color(0xFFD81B60),
    subTopics: [
      _makeSub(id: 'u4_s1', code: '4.1', title: 'Body Measurements & Sewing Equipment', titleHi: 'शरीर के माप और सिलाई उपकरण', description: 'Anthropometry, figure types & sewing machines.'),
      _makeSub(id: 'u4_s2', code: '4.2', title: 'Design Elements & Fashion Theories', titleHi: 'डिजाइन के तत्व और फैशन सिद्धांत', description: 'Fashion cycle, Trickle theories & wardrobe planning.'),
      _makeSub(id: 'u4_s3', code: '4.3', title: 'Pattern Making, Draping & Dart Manipulation', titleHi: 'पैटर्न मेकिंग, ड्रेपिंग और डार्ट परिवर्तन', description: 'Drafting, slash & spread, pivot method & grading.'),
      _makeSub(id: 'u4_s4', code: '4.4', title: 'Apparel Quality Testing & Care Labels', titleHi: 'परिधान गुणवत्ता परीक्षण और केयर लेबल', description: 'Seam classes, AQL inspection & ISO care symbols.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 5,
    romanNumeral: 'Unit V',
    title: 'Resource Management and Consumer Issues',
    titleHi: 'संसाधन प्रबंधन और उपभोक्ता मुद्दे',
    shortTitle: 'Resource Mgmt',
    icon: Icons.diamond_outlined,
    color: const Color(0xFF7B1FA2),
    subTopics: [
      _makeSub(id: 'u5_s1', code: '5.1', title: 'Management Concepts & Decision Making', titleHi: 'प्रबंधन अवधारणाएं और निर्णय प्रक्रिया', description: 'Values, goals, standards, Maslow & Herzberg theories.'),
      _makeSub(id: 'u5_s2', code: '5.2', title: 'Functions of Management & Family Life Cycle', titleHi: 'प्रबंधन के कार्य और पारिवारिक जीवन चक्र', description: 'Planning, organizing, controlling & evaluating.'),
      _makeSub(id: 'u5_s3', code: '5.3', title: 'Time, Energy & Work Simplification', titleHi: 'समय, ऊर्जा और कार्य सरलीकरण', description: 'Mundel\'s Classes of Change, Pathway/Process charts & fatigue.'),
      _makeSub(id: 'u5_s4', code: '5.4', title: 'Consumer Protection & SDGs', titleHi: 'उपभोक्ता संरक्षण और सतत विकास लक्ष्य', description: 'Consumer Protection Act 2019, Eco-mark & SDGs.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 6,
    romanNumeral: 'Unit VI',
    title: 'Housing and Interior Design',
    titleHi: 'आवास और आंतरिक सज्जा',
    shortTitle: 'Housing & Interior',
    icon: Icons.chair_rounded,
    color: const Color(0xFF5E35B1),
    subTopics: [
      _makeSub(id: 'u6_s1', code: '6.1', title: 'Design Fundamentals & Colour Schemes', titleHi: 'डिजाइन के सिद्धांत और रंग योजनाएं', description: 'Prang & Munsell colour systems & colour harmonies.'),
      _makeSub(id: 'u6_s2', code: '6.2', title: 'Space Planning & Building Norms', titleHi: 'स्थान नियोजन और भवन मानदंड', description: 'Site selection, orientation, zoning & floor plans.'),
      _makeSub(id: 'u6_s3', code: '6.3', title: 'Furniture, Lighting & Ventilation', titleHi: 'फर्नीचर, प्रकाश व्यवस्था और वेंटिलेशन', description: 'Furniture arrangement, lighting & thermal comfort.'),
      _makeSub(id: 'u6_s4', code: '6.4', title: 'Ergonomics & Green Buildings', titleHi: 'एर्गोनॉमिक्स और हरित भवन', description: 'Kitchen work triangle, GRIHA & LEED standards.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 7,
    romanNumeral: 'Unit VII',
    title: 'Child / Human Development',
    titleHi: 'बाल / मानव विकास',
    shortTitle: 'Human Development',
    icon: Icons.child_friendly_rounded,
    color: const Color(0xFFE91E63),
    subTopics: [
      _makeSub(id: 'u7_s1', code: '7.1', title: 'Principles & Theories of Human Development', titleHi: 'मानव विकास के सिद्धांत', description: 'Piaget, Erikson, Freud, Vygotsky, Kohlberg & Bronfenbrenner.'),
      _makeSub(id: 'u7_s2', code: '7.2', title: 'Prenatal, Infancy & Early Childhood', titleHi: 'प्रसवपूर्व, शैशवावस्था और प्रारंभिक बाल्यावस्था', description: 'Neonatal reflexes, APGAR score & milestones.'),
      _makeSub(id: 'u7_s3', code: '7.3', title: 'Adolescence, Adulthood & Aging', titleHi: 'किशोरावस्था, वयस्कता और वृद्धावस्था', description: 'Marcia identity statuses, Havighurst tasks & aging theories.'),
      _makeSub(id: 'u7_s4', code: '7.4', title: 'Children with Special Needs & ECCE', titleHi: 'विशेष आवश्यकता वाले बच्चे और ECCE', description: 'RPwD Act 2016, inclusive education & NEP 2020 ECCE.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 8,
    romanNumeral: 'Unit VIII',
    title: 'Family Studies',
    titleHi: 'पारिवारिक अध्ययन',
    shortTitle: 'Family Studies',
    icon: Icons.favorite_rounded,
    color: const Color(0xFFAB47BC),
    subTopics: [
      _makeSub(id: 'u8_s1', code: '8.1', title: 'Marriage, Family Forms & Dynamics', titleHi: 'विवाह, परिवार के प्रकार और गतिशीलता', description: 'Mate selection theories & marital adjustment.'),
      _makeSub(id: 'u8_s2', code: '8.2', title: 'Family Crisis & Family Therapy', titleHi: 'पारिवारिक संकट और फैमिली थेरेपी', description: 'ABC-X stress model & family therapy approaches.'),
      _makeSub(id: 'u8_s3', code: '8.3', title: 'Parenting Styles & Counselling', titleHi: 'पालन-पोषण शैलियाँ और परामर्श', description: 'Baumrind parenting styles & counselling techniques.'),
      _makeSub(id: 'u8_s4', code: '8.4', title: 'Family Laws & Welfare Policies', titleHi: 'पारिवारिक कानून और कल्याण नीतियाँ', description: 'Hindu Marriage Act, Domestic Violence Act & POCSO.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 9,
    romanNumeral: 'Unit IX',
    title: 'Communication for Development',
    titleHi: 'विकास के लिए संचार',
    shortTitle: 'Communication',
    icon: Icons.record_voice_over_rounded,
    color: const Color(0xFF00897B),
    subTopics: [
      _makeSub(id: 'u9_s1', code: '9.1', title: 'Process, Types & Models of Communication', titleHi: 'संचार की प्रक्रिया, प्रकार और मॉडल', description: 'Aristotle, Shannon-Weaver, Berlo SMCR & Leagan models.'),
      _makeSub(id: 'u9_s2', code: '9.2', title: 'Mass Communication & Diffusion of Innovation', titleHi: 'जनसंचार और नवाचार का प्रसार', description: 'Everett Rogers Diffusion model & mass media theories.'),
      _makeSub(id: 'u9_s3', code: '9.3', title: 'Traditional, Folk, Print & New Media', titleHi: 'पारंपरिक, लोक, प्रिंट और न्यू मीडिया', description: 'Puppetry, community radio, ICT4D & digital literacy.'),
      _makeSub(id: 'u9_s4', code: '9.4', title: 'Development Journalism & Social Marketing', titleHi: 'विकास पत्रकारिता और सामाजिक विपणन', description: 'BCC, 4Ps of social marketing & campaign design.'),
    ],
  ),
  SyllabusUnit(
    unitNumber: 10,
    romanNumeral: 'Unit X',
    title: 'Extension Management and Community Development',
    titleHi: 'विस्तार प्रबंधन और सामुदायिक विकास',
    shortTitle: 'Extension Mgmt',
    icon: Icons.diversity_3_rounded,
    color: const Color(0xFF6A1B9A),
    subTopics: [
      _makeSub(id: 'u10_s1', code: '10.1', title: 'Philosophy & History of Extension', titleHi: 'प्रसार शिक्षा का दर्शन और इतिहास', description: 'Shriniketan, Marthandam, Gurgaon, Etawah & principles.'),
      _makeSub(id: 'u10_s2', code: '10.2', title: 'Extension Methods, AV Aids & Program Planning', titleHi: 'प्रसार विधियाँ, दृश्य-श्रव्य सामग्री और योजना', description: 'Edgar Dale Cone of Experience, PRA & PERT/CPM.'),
      _makeSub(id: 'u10_s3', code: '10.3', title: 'Community Development & Panchayati Raj', titleHi: 'सामुदायिक विकास और पंचायती राज', description: '73rd/74th Amendments, Balwant Rai Mehta & SHGs.'),
      _makeSub(id: 'u10_s4', code: '10.4', title: 'Research Methodology & Statistics', titleHi: 'अनुसंधान पद्धति और सांख्यिकी', description: 'Research designs, sampling, t-test, ANOVA & Chi-square.'),
    ],
  ),
];
