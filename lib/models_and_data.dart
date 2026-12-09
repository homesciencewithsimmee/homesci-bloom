import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'syllabus_data.dart';

Map<String, dynamic> _decodeJsonInBackground(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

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

  List<SyllabusUnit> _units = List.of(actualHomeScienceUnits);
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
    if (url.isEmpty) return 'Content is up to date ✨';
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
