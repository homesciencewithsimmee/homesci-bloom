import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'syllabus_data.dart';
import 'account_storage.dart';
import 'question_validation.dart';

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
  final String? sourceReference;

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
    this.sourceReference,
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
    validateQuestion(j);
    final typeStr = (j['type'] ?? 'mcq').toString();
    final type = QuestionType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => QuestionType.mcq,
    );
    return QuizQuestion(
      id: stableQuestionId(j),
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
      correctIndex: j['correctIndex'] as int,
      explanation: j['explanation'] ?? '',
      explanationHi: j['explanationHi'],
      yearTag: j['yearTag'],
      sourceReference: j['sourceReference'],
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

  static List<QuizQuestion> _questions(Object? value, {bool pyq = false}) {
    final result = <QuizQuestion>[];
    final ids = <String>{};
    if (value is! List) return result;
    for (final row in value) {
      if (row is! Map<String, dynamic>) continue;
      if (row['id'] == 'u13_s1_mock_1796646049533') continue;
      if (pyq && !hasPyqSource(row)) continue;
      try {
        final q = QuizQuestion.fromJson(row);
        if (ids.add(q.id)) result.add(q);
      } on FormatException {
        // Invalid items are excluded; do not invent missing choices or answers.
      } catch (_) {}
    }
    return result;
  }

  static String? _meaningfulNotes(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    final plain = value.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    if (const {'hey there','hey there raj','hey there heading','zbbzb hjan'}.contains(plain)) return null;
    return value;
  }

  factory SubTopic.fromJson(Map<String, dynamic> j) => SubTopic(
        id: j['id'] ?? '',
        code: j['code'] ?? '',
        title: j['title'] ?? '',
        titleHi: j['titleHi'],
        description: j['description'] ?? '',
        videos: (j['videos'] as List? ?? []).whereType<Map<String,dynamic>>()
            .where((v) => v['youtubeVideoId'] is String &&
                RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(v['youtubeVideoId']) &&
                !const ['kKKM8Y-u7ds','i7idZfS8t8w'].contains(v['youtubeVideoId']))
            .map(VideoItem.fromJson).toList(),
        notesContent: _meaningfulNotes(j['notesHtml'] ?? j['notesContent']) ?? '',
        notesContentHi: _meaningfulNotes(j['notesHtmlHi'] ?? j['notesContentHi']),
        mockQuestions: _questions(j['mockQuestions']),
        pyqQuestions: _questions(j['pyqQuestions'], pyq: true),
      );

  SubTopic overlay(SubTopic remote, Set<String> clearFields) => SubTopic(
    id: id, code: remote.code.isEmpty ? code : remote.code,
    title: remote.title.isEmpty ? title : remote.title,
    titleHi: remote.titleHi ?? titleHi,
    description: remote.description.isEmpty ? description : remote.description,
    videos: clearFields.contains('videos') ? const [] : remote.videos.isEmpty ? videos : remote.videos,
    notesContent: clearFields.contains('notesHtml') ? '<p>Notes not yet available.</p>' :
      remote.notesContent.isEmpty ? notesContent : remote.notesContent,
    notesContentHi: clearFields.contains('notesHtmlHi') ? '<p>हिंदी नोट्स अभी उपलब्ध नहीं हैं।</p>' :
      remote.notesContentHi ?? notesContentHi,
    mockQuestions: clearFields.contains('mockQuestions') ? const [] :
      remote.mockQuestions.isEmpty ? mockQuestions : remote.mockQuestions,
    pyqQuestions: clearFields.contains('pyqQuestions') ? const [] :
      remote.pyqQuestions.isEmpty ? pyqQuestions : remote.pyqQuestions,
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
  static const String remoteContentUrl = 'https://raw.githubusercontent.com/homesciencewithsimmee/homesci-bloom/main/syllabus_content.json';
  int _syncGeneration = 0;

  String get _completedKey => accountStorageKey(_accountId!, 'bloom_completed');
  String get _bookmarkedKey => accountStorageKey(_accountId!, 'bloom_bookmarked');
  String get _mistakesKey => accountStorageKey(_accountId!, 'bloom_mistakes');
  String get _streakKey => accountStorageKey(_accountId!, 'bloom_streak');
  String get _lastDateKey => accountStorageKey(_accountId!, 'bloom_last_date');
  String get _attemptsKey => accountStorageKey(_accountId!, 'bloom_mock_attempts');
  String get _lastSubKey => accountStorageKey(_accountId!, 'bloom_last_subtopic');
  String get _dailyDoneKey => accountStorageKey(_accountId!, 'bloom_daily_done_date');
  String get _doubtsKey => accountStorageKey(_accountId!, 'bloom_student_doubts');

  String? _accountId;
  SharedPreferences? _accountPrefs;
  int _accountGeneration = 0;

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

  Future<void> setAccount(String? id) async {
    final generation = ++_accountGeneration;
    _accountId = id;
    _accountPrefs = null;
    _completedIds.clear();
    _bookmarkedIds.clear();
    _mistakeQuestionIds.clear();
    _attempts.clear();
    _doubts.clear();
    _lastSubTopicId = null;
    _dailyQuizDoneDate = null;
    _streakDays = 1;
    notifyListeners();
    if (id == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (generation != _accountGeneration) return;
    _accountPrefs = prefs;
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

    _attempts.addAll(decodeAccountRows<MockAttempt>(
        prefs.getString(_attemptsKey), MockAttempt.fromJson));
    _doubts.addAll(decodeAccountRows<StudentDoubt>(
        prefs.getString(_doubtsKey), StudentDoubt.fromJson));

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastDate = prefs.getString(_lastDateKey);
    int savedStreak = prefs.getInt(_streakKey) ?? 1;
    final parsedLastDate = lastDate == null ? null : DateTime.tryParse(lastDate);
    if (parsedLastDate != null && lastDate != today) {
      final diff = DateTime.parse(today).difference(parsedLastDate).inDays;
      if (diff == 1) {
        savedStreak += 1;
      } else if (diff > 1) {
        savedStreak = 1;
      }
    }
    _streakDays = savedStreak;
    final streakKey = _streakKey;
    final lastDateKey = _lastDateKey;
    await prefs.setInt(streakKey, _streakDays);
    await prefs.setString(lastDateKey, today);
    if (generation != _accountGeneration) return;
    notifyListeners();
  }

  List<SyllabusUnit> mergeCloudDocument(Map<String, dynamic> decoded) {
    final rows = decoded['subTopics'];
    if (rows is! List) throw const FormatException('Invalid cloud topic list.');
    final updated = <String, Map<String, dynamic>>{};
    for (final item in rows) {
      if (item is! Map<String, dynamic> || item['id'] is! String) continue;
      if (updated.containsKey(item['id'])) throw const FormatException('Duplicate topic ID.');
      updated[item['id'] as String] = item;
    }
    final known = _units.expand((u) => u.subTopics).map((s) => s.id).toSet();
    return _units.map((u) {
      final topics = <SubTopic>[];
      for (final s in u.subTopics) {
        final row = updated[s.id];
        if (row == null) { topics.add(s); continue; }
        try {
          topics.add(s.overlay(SubTopic.fromJson(row),
            (row['clearFields'] as List? ?? []).whereType<String>().toSet()));
        } catch (_) { topics.add(s); }
      }
      for (final row in updated.values) {
        if (known.contains(row['id']) || row['unitNumber'] != u.unitNumber) continue;
        try {
          final topic = SubTopic.fromJson(row);
          if (topic.id.trim().isNotEmpty && topic.title.trim().isNotEmpty &&
              topic.code.trim().isNotEmpty) topics.add(topic);
        } catch (_) {}
      }
      return SyllabusUnit(unitNumber: u.unitNumber, romanNumeral: u.romanNumeral,
        title: u.title, titleHi: u.titleHi, shortTitle: u.shortTitle,
        icon: u.icon, color: u.color, subTopics: topics);
    }).toList();
  }

  Future<String> syncFromCloud([String? customUrl]) async {
    final generation = ++_syncGeneration;
    final url = customUrl != null && customUrl.isNotEmpty ? customUrl : remoteContentUrl;
    try {
      final uri = Uri.parse(url);
      final fresh = uri.replace(queryParameters: {...uri.queryParameters,
        'v': DateTime.now().millisecondsSinceEpoch.toString()});
      final res = await http.get(fresh, headers: const {'Cache-Control':'no-cache'})
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return 'Could not sync right now.';
      final decoded = await compute(_decodeJsonInBackground, res.body);
      if (generation != _syncGeneration) return 'Newer sync in progress.';
      _units = mergeCloudDocument(decoded);
      notifyListeners();
      return 'Content updated.';
    } catch (_) {
      return 'Cloud update unavailable. Existing content retained.';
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
    if (_accountId == null || _accountPrefs == null) return;
    _lastSubTopicId = subTopicId;
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setString(_lastSubKey, subTopicId);
  }

  Future<void> toggleComplete(String id) async {
    if (_accountId == null || _accountPrefs == null) return;
    if (_completedIds.contains(id)) {
      _completedIds.remove(id);
    } else {
      _completedIds.add(id);
    }
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setStringList(_completedKey, _completedIds.toList());
  }

  Future<void> toggleBookmark(String id) async {
    if (_accountId == null || _accountPrefs == null) return;
    if (_bookmarkedIds.contains(id)) {
      _bookmarkedIds.remove(id);
    } else {
      _bookmarkedIds.add(id);
    }
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setStringList(_bookmarkedKey, _bookmarkedIds.toList());
  }

  Future<void> addMistake(String questionId) async {
    if (_accountId == null || _accountPrefs == null) return;
    if (_mistakeQuestionIds.add(questionId)) {
      notifyListeners();
      final prefs = _accountPrefs!;
      await prefs.setStringList(_mistakesKey, _mistakeQuestionIds.toList());
    }
  }

  Future<void> removeMistake(String questionId) async {
    if (_accountId == null || _accountPrefs == null) return;
    if (_mistakeQuestionIds.remove(questionId)) {
      notifyListeners();
      final prefs = _accountPrefs!;
      await prefs.setStringList(_mistakesKey, _mistakeQuestionIds.toList());
    }
  }

  Future<void> recordMockResult(MockAttempt attempt, List<String> wrongIds) async {
    final prefs = _accountPrefs;
    if (_accountId == null || prefs == null) throw StateError('Account unavailable.');
    final attemptKey = _attemptsKey, mistakeKey = _mistakesKey;
    _attempts.insert(0, attempt);
    _mistakeQuestionIds.addAll(wrongIds);
    final attempts = jsonEncode(_attempts.map((a) => a.toJson()).toList());
    final mistakes = _mistakeQuestionIds.toList();
    notifyListeners();
    final saved = await prefs.setString(attemptKey, attempts);
    final savedMistakes = await prefs.setStringList(mistakeKey, mistakes);
    if (!saved || !savedMistakes) throw StateError('Mock result could not be saved.');
  }

  Future<void> recordAttempt(MockAttempt attempt) async {
    if (_accountId == null || _accountPrefs == null) return;
    _attempts.insert(0, attempt);
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setString(
      _attemptsKey,
      jsonEncode(_attempts.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> markDailyQuizDone() async {
    if (_accountId == null || _accountPrefs == null) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _dailyQuizDoneDate = today;
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setString(_dailyDoneKey, today);
  }

  Future<void> addDoubt(String topicTag, String text) async {
    if (_accountId == null || _accountPrefs == null) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _doubts.insert(
      0,
      StudentDoubt(topicTag: topicTag, questionText: text, date: today),
    );
    notifyListeners();
    final prefs = _accountPrefs!;
    await prefs.setString(
      _doubtsKey,
      jsonEncode(_doubts.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> removeDoubt(int index) async {
    if (_accountId == null || _accountPrefs == null) return;
    _doubts.removeAt(index);
    notifyListeners();
    final prefs = _accountPrefs!;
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
