import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'pilot_backend.dart';
import 'syllabus_data.dart';
import 'study_content_sync.dart';

Map<String, dynamic> _decodeJsonInBackground(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

enum QuestionType { mcq, assertionReason, matchList, statement }

class VideoItem {
  final String title;
  final String youtubeVideoId;
  final String duration;
  final String? notesHtml, notesHtmlHi;
  final List<QuizQuestion>? pyqQuestions, mockQuestions;

  const VideoItem({
    required this.title,
    required this.youtubeVideoId,
    required this.duration,
    this.notesHtml, this.notesHtmlHi,
    this.pyqQuestions, this.mockQuestions,
  });

  factory VideoItem.fromJson(Map<String, dynamic> j) => VideoItem(
        title: j['title'] ?? '',
        youtubeVideoId: j['youtubeVideoId'] ?? '',
        duration: j['duration'] ?? '15:00',
        notesHtml: j['notesHtml'] is String ? j['notesHtml'] : null,
        notesHtmlHi: j['notesHtmlHi'] is String ? j['notesHtmlHi'] : null,
        pyqQuestions: j['pyqQuestions'] is List ? _readQuestionList(j['pyqQuestions']) : null,
        mockQuestions: j['mockQuestions'] is List ? _readQuestionList(j['mockQuestions']) : null,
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
      correctIndex: j['correctIndex'] is int ? j['correctIndex'] as int : -1,
      explanation: j['explanation'] ?? '',
      explanationHi: j['explanationHi'],
      yearTag: j['yearTag'],
    );
  }
}

String _normalizedQuestionText(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool isUsablePracticeQuestion(QuizQuestion q) {
  final prompt = _normalizedQuestionText(q.question);
  final assertion = _normalizedQuestionText(q.assertion ?? '');
  // Known legacy generated scaffolding and the exact test entry in live JSON.
  if (prompt.isEmpty || prompt == 'hey there raj' ||
      prompt.startsWith('which topic covers:') ||
      (prompt.startsWith('read the following statements regarding') &&
       assertion.startsWith('thorough preparation of'))) return false;
  if (q.options.length < 2 || q.correctIndex < 0 ||
      q.correctIndex >= q.options.length ||
      q.options.any((s) => s.trim().isEmpty) ||
      q.options.map(_normalizedQuestionText).toSet().length != q.options.length) return false;
  if (q.matchRows?.any((r) => r.isEmpty) == true ||
      q.matchRowsHi?.any((r) => r.isEmpty) == true) return false;
  return true;
}

List<QuizQuestion> uniquePracticeQuestions(Iterable<QuizQuestion> input) {
  final ids = <String>{}, prompts = <String>{};
  final result = <QuizQuestion>[];
  for (final q in input) {
    if (!isUsablePracticeQuestion(q)) continue;
    final fingerprint = _normalizedQuestionText([
      q.question, q.assertion ?? '', q.reason ?? '',
      ...?q.matchRows?.map((row) => row.join(' / ')),
    ].join(' | '));
    if (ids.contains(q.id) || prompts.contains(fingerprint)) continue;
    ids.add(q.id);
    prompts.add(fingerprint);
    result.add(q);
  }
  return result;
}

List<QuizQuestion> _readQuestionList(dynamic raw) {
  final out = <QuizQuestion>[];
  if (raw is List) {
    for (final item in raw) {
      if (item is! Map) continue;
      try { out.add(QuizQuestion.fromJson(Map<String, dynamic>.from(item))); } catch (_) {}
    }
  }
  return uniquePracticeQuestions(out);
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
        mockQuestions: _readQuestionList(j['mockQuestions']),
        pyqQuestions: _readQuestionList(j['pyqQuestions']),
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
  final String? attemptId;
  final int? incorrect, skipped;
  final String title;
  final int unitNumber;
  final int correct;
  final int total;
  final int secondsTaken;
  final String dateIso;

  const MockAttempt({
    this.attemptId,
    this.incorrect,
    this.skipped,
    required this.title,
    required this.unitNumber,
    required this.correct,
    required this.total,
    required this.secondsTaken,
    required this.dateIso,
  });

  double get accuracy => total == 0 ? 0 : (correct / total);

  Map<String, dynamic> toJson() => {
        'attemptId': attemptId,
        'incorrect': incorrect,
        'skipped': skipped,
        'title': title,
        'unitNumber': unitNumber,
        'correct': correct,
        'total': total,
        'secondsTaken': secondsTaken,
        'dateIso': dateIso,
      };

  factory MockAttempt.fromJson(Map<String, dynamic> j) => MockAttempt(
        attemptId: j['attemptId'] as String?,
        incorrect: j['incorrect'] as int?,
        skipped: j['skipped'] as int?,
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

  String? _owner;
  SharedPreferences? _prefs;
  int _generation = 0;
  int get accountGeneration => _generation;
  bool get canRecordPractice => _canWrite;
  String _key(String k) => 'study_v3:${Uri.encodeComponent(_owner!)}:$k';
  bool get _canWrite => _owner != null && _owner == PilotBackend.email && _prefs != null;
  Future<void> load() => loadForAccount(null);
  Future<void> loadForAccount(String? email) async {
    final generation = ++_generation;
    _owner = null; _prefs = null;
    _completedIds.clear(); _bookmarkedIds.clear(); _mistakeQuestionIds.clear();
    _attempts.clear(); _doubts.clear();
    _lastSubTopicId = null; _dailyQuizDoneDate = null; _streakDays = 0;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (generation != _generation) return;
    if (email == null) {
      final cached = prefs.getString('bloom_cached_cloud_json');
      if (cached != null) {
        try {
          final decoded = await compute(_decodeJsonInBackground, cached);
          if (generation != _generation) return;
          _units = _mergePublicContent(decoded);
        } catch (_) {}
      }
      if (generation == _generation) notifyListeners();
      return;
    }
    if (PilotBackend.email != email) return;
    _owner = email; _prefs = prefs;
    _completedIds.addAll(prefs.getStringList(_key(_completedKey)) ?? []);
    _bookmarkedIds.addAll(prefs.getStringList(_key(_bookmarkedKey)) ?? []);
    _mistakeQuestionIds.addAll(prefs.getStringList(_key(_mistakesKey)) ?? []);
    _lastSubTopicId = prefs.getString(_key(_lastSubKey));
    _dailyQuizDoneDate = prefs.getString(_key(_dailyDoneKey));
    for (final item in _safeList(prefs.getString(_key(_attemptsKey)))) {
      try { _attempts.add(MockAttempt.fromJson(Map<String,dynamic>.from(item as Map))); } catch (_) {}
    }
    for (final item in _safeList(prefs.getString(_key(_doubtsKey)))) {
      try { _doubts.add(StudentDoubt.fromJson(Map<String,dynamic>.from(item as Map))); } catch (_) {}
    }
    final today = DateTime.now().toIso8601String().substring(0,10);
    final last = DateTime.tryParse(prefs.getString(_key(_lastDateKey)) ?? '');
    final date = DateTime.parse(today);
    final diff = last == null ? 2 : DateTime.utc(date.year,date.month,date.day).difference(DateTime.utc(last.year,last.month,last.day)).inDays;
    final saved = prefs.getInt(_key(_streakKey)) ?? 1;
    _streakDays = diff == 0 ? saved : diff == 1 ? saved + 1 : 1;
    final w1 = prefs.setInt(_key(_streakKey), _streakDays);
    final w2 = prefs.setString(_key(_lastDateKey), today);
    await Future.wait([w1,w2]);
    if (generation == _generation) notifyListeners();
  }
  List<dynamic> _safeList(String? raw) {
    try { final data = jsonDecode(raw ?? '[]'); return data is List ? data : []; } catch (_) { return []; }
  }

  List<SyllabusUnit> _mergePublicContent(Map<String, dynamic> decoded) {
    final raw = decoded['subTopics'];
    if (raw is! List) throw const FormatException('Invalid public syllabus content');
    final updated = <String, SubTopic>{};
    final stagingIds=<String>{};
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final topic = SubTopic.fromJson(Map<String, dynamic>.from(item));
        if (topic.id.isNotEmpty) {updated[topic.id] = topic;if(item['_stagingRevision'] is String)stagingIds.add(topic.id);}
      } catch (_) {}
    }
    return actualHomeScienceUnits.map((unit) => SyllabusUnit(
      unitNumber: unit.unitNumber, romanNumeral: unit.romanNumeral,
      title: unit.title, titleHi: unit.titleHi, shortTitle: unit.shortTitle,
      icon: unit.icon, color: unit.color,
      subTopics: unit.subTopics.map((base) {
        final uploaded = updated[base.id];
        if (uploaded == null) return base;
        final mocks = uniquePracticeQuestions(uploaded.mockQuestions);
        return SubTopic(id: base.id, code: base.code,
          title: uploaded.title.trim().isEmpty ? base.title : uploaded.title,
          titleHi: uploaded.titleHi ?? base.titleHi,
          description: uploaded.description.trim().isEmpty ? base.description : uploaded.description,
          videos: uploaded.videos.where((v)=>isRealLectureId(v.youtubeVideoId)).toList(), notesContent: uploaded.notesContent,
          notesContentHi: uploaded.notesContentHi,
          mockQuestions: mocks.isEmpty && !stagingIds.contains(base.id) ? base.mockQuestions : mocks,
          pyqQuestions: uniquePracticeQuestions(uploaded.pyqQuestions));
      }).toList(),
    )).toList();
  }

  int _syncGeneration=0;
  Future<String>? _syncInFlight;
  String? _syncAccount;
  int? _syncOwnerGeneration;
  String? _syncUrl;

  Future<String> syncFromCloud([String? customUrl]) {
    final account=PilotBackend.email;
    final ownerGeneration=_generation;
    if(_syncInFlight!=null&&_syncAccount==account&&_syncOwnerGeneration==ownerGeneration&&_syncUrl==customUrl)return _syncInFlight!;
    final sync=++_syncGeneration;
    _syncAccount=account;_syncOwnerGeneration=ownerGeneration;_syncUrl=customUrl;
    final future=_refreshStudyContent(sync,account,ownerGeneration,customUrl);
    _syncInFlight=future;
    future.whenComplete((){if(sync==_syncGeneration)_syncInFlight=null;});
    return future;
  }

  Future<String> _refreshStudyContent(int sync,String? account,int ownerGeneration,String? customUrl) async {
    bool current()=>sync==_syncGeneration&&PilotBackend.email==account&&_generation==ownerGeneration;
    final url=(customUrl!=null&&customUrl.isNotEmpty)?customUrl:remoteContentUrl;
    try{
      final prefs=await SharedPreferences.getInstance();
      Future<Map<String,dynamic>> readCache(String key)async{
        try{
          final raw=prefs.getString(key);
          if(raw!=null)return await compute(_decodeJsonInBackground,raw);
        }catch(_){}
        return <String,dynamic>{};
      }
      final old=await readCache('bloom_cached_cloud_json');
      final savedPublic=await readCache('bloom_public_content_v2');
      final priorPublic=studyTopics(savedPublic['subTopics'] is List?savedPublic:old,staging:false);
      final priorOverlay=studyTopics(old,staging:true);
      if(!current())return 'Content refresh interrupted.';
      var publicFailed=false;
      Future<Map<String,Map<String,dynamic>>> refreshPublic()async{
        try{
          final uri=Uri.parse(url);
          final fresh=uri.replace(queryParameters:{...uri.queryParameters,'v':DateTime.now().millisecondsSinceEpoch.toString()});
          final res=await http.get(fresh,headers:const {'Cache-Control':'no-cache'}).timeout(const Duration(seconds:12));
          if(res.statusCode!=200)throw StateError('Content unavailable');
          final decoded=await compute(_decodeJsonInBackground,res.body);
          if(decoded['subTopics'] is! List)throw const FormatException('Invalid content');
          return studyTopics(decoded,staging:false);
        }catch(_){publicFailed=true;return priorPublic;}
      }
      // Start the authenticated teacher feed independently of public GitHub.
      final overlayFuture=account!=null&&customUrl==null
          ? fetchStudyOverlay(post:PilotBackend.post,previous:priorOverlay,current:current)
          : Future.value(StudyOverlayResult(priorOverlay,true));
      final publicFuture=refreshPublic();
      final overlay=await overlayFuture;
      if(!current())return 'Content refresh interrupted.';
      final publicTopics=await publicFuture;
      if(!current())return 'Content refresh interrupted.';
      final combined=combineStudyTopics(publicTopics,overlay.topics);
      final merged=_mergePublicContent(combined);
      if(!publicFailed){
        await prefs.setString('bloom_public_content_v2',jsonEncode(combineStudyTopics(publicTopics,{})));
      }
      if(!current())return 'Content refresh interrupted.';
      if(!await prefs.setString('bloom_cached_cloud_json',jsonEncode(combined)))return 'Could not save study content.';
      if(!current())return 'Content refresh interrupted.';
      _units=merged;notifyListeners();
      if(!overlay.complete)return 'Saved study content available. New study content could not be fully refreshed.';
      if(publicFailed&&overlay.topics.isEmpty)return 'Saved study content available.';
      return 'Study content updated successfully.';
    }catch(_){return 'Saved study content available. Refresh unavailable.';}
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
    if (!_canWrite) return;
    _lastSubTopicId = subTopicId;
    final write = _prefs!.setString(_key(_lastSubKey), subTopicId);
    notifyListeners();
    await write;
  }

  Future<void> toggleComplete(String id) async {
    if (!_canWrite) return;
    if (_completedIds.contains(id)) {
      _completedIds.remove(id);
    } else {
      _completedIds.add(id);
    }
    final write = _prefs!.setStringList(_key(_completedKey), _completedIds.toList());
    notifyListeners();
    await write;
  }

  Future<void> toggleBookmark(String id) async {
    if (!_canWrite) return;
    if (_bookmarkedIds.contains(id)) {
      _bookmarkedIds.remove(id);
    } else {
      _bookmarkedIds.add(id);
    }
    final write = _prefs!.setStringList(_key(_bookmarkedKey), _bookmarkedIds.toList());
    notifyListeners();
    await write;
  }

  Future<void> addMistake(String questionId) async {
    if (!_canWrite) return;
    if (_mistakeQuestionIds.add(questionId)) {
      final write = _prefs!.setStringList(_key(_mistakesKey), _mistakeQuestionIds.toList());
      notifyListeners();
      await write;
    }
  }

  Future<void> removeMistake(String questionId) async {
    if (!_canWrite) return;
    if (_mistakeQuestionIds.remove(questionId)) {
      final write = _prefs!.setStringList(_key(_mistakesKey), _mistakeQuestionIds.toList());
      notifyListeners();
      await write;
    }
  }

  Future<bool> recordAttempt(MockAttempt attempt) async {
    if (!_canWrite) return false;
    if (attempt.attemptId != null &&
        _attempts.any((a) => a.attemptId == attempt.attemptId)) return false;
    _attempts.insert(0, attempt);
    final write = _prefs!.setString(_key(_attemptsKey),
      jsonEncode(_attempts.map((a) => a.toJson()).toList()),
    );
    notifyListeners();
    return write;
  }

  Future<void> addPracticeMistakes(Iterable<String> ids) async {
    if (!_canWrite) return;
    final before = _mistakeQuestionIds.length;
    _mistakeQuestionIds.addAll(ids);
    if (before == _mistakeQuestionIds.length) return;
    final write = _prefs!.setStringList(_key(_mistakesKey), _mistakeQuestionIds.toList());
    notifyListeners();
    await write;
  }

  Future<void> markDailyQuizDone() async {
    if (!_canWrite) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _dailyQuizDoneDate = today;
    final write = _prefs!.setString(_key(_dailyDoneKey), today);
    notifyListeners();
    await write;
  }

  Future<void> addDoubt(String topicTag, String text) async {
    if (!_canWrite) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _doubts.insert(
      0,
      StudentDoubt(topicTag: topicTag, questionText: text, date: today),
    );
    final write = _prefs!.setString(_key(_doubtsKey),
      jsonEncode(_doubts.map((d) => d.toJson()).toList()),
    );
    notifyListeners();
    await write;
  }

  Future<void> removeDoubt(int index) async {
    if (!_canWrite) return;
    if (index < 0 || index >= _doubts.length) return;
    _doubts.removeAt(index);
    final write = _prefs!.setString(_key(_doubtsKey),
      jsonEncode(_doubts.map((d) => d.toJson()).toList()),
    );
    notifyListeners();
    await write;
  }

  List<QuizQuestion> get allMistakeQuestions {
    final allQs = _units
        .expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions, for(final v in s.videos) ...[...?v.mockQuestions, ...?v.pyqQuestions]]);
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
