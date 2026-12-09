import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'mcq_bulk_parser.dart';

String? youtubeVideoId(String raw) {
  final value = raw.trim();
  final pattern = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (pattern.hasMatch(value)) return value;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty ||
      (uri.hasPort && uri.port != 443)) return null;
  String? id;
  if (uri.host == 'youtu.be' && uri.pathSegments.length == 1) {
    id = uri.pathSegments.first;
  } else if (const {'youtube.com','www.youtube.com','m.youtube.com','www.youtube-nocookie.com'}.contains(uri.host)) {
    if (uri.path == '/watch') id = uri.queryParameters['v'];
    if (uri.pathSegments.length == 2 &&
        const {'shorts','embed','live'}.contains(uri.pathSegments.first)) {
      id = uri.pathSegments.last;
    }
  }
  return id != null && pattern.hasMatch(id) ? id : null;
}

String _normal(Object? value) => (value ?? '').toString().trim()
    .replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

String questionFingerprint(Map<String, dynamic> row) {
  final options = (row['options'] as List? ?? []).map(_normal).toList()..sort();
  return jsonEncode([_normal(row['question']), options]);
}

List<Map<String, dynamic>> uniqueQuestions(
    Iterable<Map<String, dynamic>> incoming, Iterable<Map<String, dynamic>> existing) {
  final seen = existing.map(questionFingerprint).toSet();
  return incoming.where((row) => seen.add(questionFingerprint(row))).toList();
}

String newQuestionId(String prefix) {
  final random = Random.secure();
  return '${prefix}_${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
}

String extractMcqFile((Uint8List, String) input) =>
    McqBulkParser.extractTextFromBytes(input.$1, input.$2);
