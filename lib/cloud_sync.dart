import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models_and_data.dart';
import 'premium_store.dart';
import 'remote_app_config.dart';
import 'question_validation.dart';
import 'release_version.dart';

const _cacheKey = 'simmee_public_snapshot_v2';
const _maxBytes = 12 * 1024 * 1024;

Map<String, dynamic> decodePublicSnapshot(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic> ||
      decoded['appConfig'] is! Map<String,dynamic> ||
      decoded['subTopics'] is! List || decoded['specialPacks'] is! List) {
    throw const FormatException('Incomplete cloud snapshot.');
  }
  final config = Map<String,dynamic>.from(decoded['appConfig']);
  final tabs = config['customTabs'] ?? [];
  final tabIds = <String>{};
  if (tabs is! List) throw const FormatException('Invalid custom tabs.');
  for (final tab in tabs) {
    if (tab is! Map<String,dynamic> || tab['id'] is! String ||
        (tab['id'] as String).trim().isEmpty || !tabIds.add(tab['id'])) {
      throw const FormatException('Missing or duplicate custom tab ID.');
    }
  }
  final ids = <String>{};
  for (final topic in decoded['subTopics'] as List) {
    if (topic is! Map<String,dynamic> || topic['id'] is! String ||
        (topic['id'] as String).trim().isEmpty || !ids.add(topic['id'])) {
      throw const FormatException('Invalid or duplicate topic ID.');
    }
    for (final key in ['code','title','titleHi','description','notesHtml','notesHtmlHi','notesContent','notesContentHi']) {
      if (topic[key] != null && topic[key] is! String) throw const FormatException('Invalid topic text.');
    }
    final clears = topic['clearFields'] ?? [];
    if (clears is! List || clears.any((x) => !const ['videos','notesHtml','notesHtmlHi','mockQuestions','pyqQuestions'].contains(x))) {
      throw const FormatException('Invalid topic clear fields.');
    }
    final videos = topic['videos'] ?? [];
    if (videos is! List || videos.any((v) => v is! Map<String,dynamic> ||
        v['title'] is! String || v['youtubeVideoId'] is! String ||
        (v['duration'] != null && v['duration'] is! String) ||
        !RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(v['youtubeVideoId']))) {
      throw const FormatException('Invalid lecture entries.');
    }
    for (final key in ['mockQuestions','pyqQuestions']) {
      final rows = topic[key] ?? [];
      if (rows is! List) throw const FormatException('Invalid question list.');
      final questionIds = <String>{};
      for (final q in rows) {
        if (q is! Map<String,dynamic>) throw const FormatException('Invalid question.');
        validateQuestion(q);
        QuizQuestion.fromJson(q);
        if (!questionIds.add(stableQuestionId(q))) throw const FormatException('Duplicate question ID.');
        if (key == 'pyqQuestions' && !hasPyqSource(q)) {
          throw const FormatException('PYQ source metadata missing.');
        }
      }
    }
  }
  // Public config is not authority for payment destinations or private APIs.
  config['upiId'] = '';
  config['doubtApiUrl'] = '';
  config['updateUrl'] = studentUpdateUri((config['latestAppVersion'] ?? '').toString())?.toString() ?? '';
  RemoteAppConfig.fromJson(config);
  final packs = <Map<String,dynamic>>[];
  final packIds = <String>{};
  for (final pack in decoded['specialPacks'] as List) {
    if (pack is! Map<String,dynamic> || pack['productId'] is! String ||
        !RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(pack['productId']) ||
        !packIds.add(pack['productId'])) throw const FormatException('Invalid or duplicate product ID.');
    if (pack['title'] != null && pack['title'] is! String ||
        pack['subtitle'] != null && pack['subtitle'] is! String ||
        pack['priceAmount'] != null && (pack['priceAmount'] is! int || pack['priceAmount'] <= 0)) {
      throw const FormatException('Invalid catalogue metadata.');
    }
    // Never persist private paid notes/questions or PDF links in this cache.
    packs.add({for (final key in ['productId','title','subtitle','priceAmount'])
      if (pack.containsKey(key)) key: pack[key]});
  }
  return {'appConfig':config, 'subTopics':decoded['subTopics'], 'specialPacks':packs};
}

class CloudSyncController extends ChangeNotifier {
  final StudyAppController app;
  final RemoteConfigController config;
  final PremiumBillingController billing;
  CloudSyncController(this.app, this.config, this.billing);
  Future<String>? _inFlight;
  String? warning;
  DateTime? lastUpdated;
  bool get busy => _inFlight != null;

  void _apply(Map<String,dynamic> snapshot) {
    // Prepare all three before applying anything; one synchronous update.
    final nextConfig = RemoteAppConfig.fromJson(snapshot['appConfig']);
    final units = app.mergeCloudDocument(snapshot);
    final catalogue = billing.prepareCatalogue(snapshot);
    config.applyConfig(nextConfig);
    app.applyCloudUnits(units);
    billing.applyCatalogue(catalogue);
  }

  Future<void> loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return;
      final envelope = jsonDecode(raw) as Map<String,dynamic>;
      final stamp = DateTime.parse(envelope['updatedAt'] as String);
      final snapshot = await compute(decodePublicSnapshot, jsonEncode(envelope['snapshot']));
      _apply(snapshot);
      lastUpdated = stamp;
      warning = 'Showing saved content; cloud not yet checked.';
    } catch (_) {
      warning = 'Saved content is invalid or unavailable; using bundled content.';
    }
    notifyListeners();
  }

  Future<String> sync() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final future = _download();
    _inFlight = future;
    notifyListeners();
    return future;
  }

  Future<String> _download() async {
    // Yield once so the shared in-flight future is assigned even for early failures.
    await Future<void>.value();
    try {
      final uri = Uri.tryParse(StudyAppController.remoteContentUrl);
      if (uri == null || uri.scheme != 'https' ||
          uri.host != 'raw.githubusercontent.com' ||
          uri.path != '/homesciencewithsimmee/homesci-bloom/main/syllabus_content.json') {
        throw StateError('Content URL is not configured.');
      }
      final request = http.Request('GET', uri.replace(queryParameters: {
        'v': DateTime.now().millisecondsSinceEpoch.toString()}))
        ..followRedirects = false
        ..headers['Cache-Control'] = 'no-cache';
      final client = http.Client();
      late String body;
      try {
        body = await (() async {
          final res = await client.send(request);
          if (res.statusCode != 200) throw StateError('Content endpoint unavailable.');
          final bytes = <int>[];
          await for (final chunk in res.stream) {
            if (bytes.length + chunk.length > _maxBytes) throw const FormatException('Cloud document too large.');
            bytes.addAll(chunk);
          }
          return utf8.decode(bytes);
        })().timeout(const Duration(seconds: 15));
      } finally { client.close(); }
      final snapshot = await compute(decodePublicSnapshot, body);
      _apply(snapshot);
      lastUpdated = DateTime.now();
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(_cacheKey, jsonEncode({
          'updatedAt':lastUpdated!.toIso8601String(), 'snapshot':snapshot,
        }))) throw StateError('Cache write failed.');
        warning = null;
      } catch (_) {
        warning = 'Content updated, but offline saving failed.';
      }
      return warning ?? 'Content updated.';
    } catch (_) {
      warning = 'Cloud content unavailable or invalid. Last valid content retained.';
      return warning!;
    } finally {
      _inFlight = null;
      notifyListeners();
    }
  }
}

class CloudSyncScope extends InheritedNotifier<CloudSyncController> {
  const CloudSyncScope({super.key, required CloudSyncController controller,
      required super.child}) : super(notifier:controller);
  static CloudSyncController of(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<CloudSyncScope>()!.notifier!;
}
