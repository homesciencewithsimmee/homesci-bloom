import 'dart:convert';

bool validChoices(Object? value) =>
    value is List && value.length == 4 &&
    value.every((v) => v is String && v.trim().isNotEmpty &&
      !RegExp(r'^Option [A-D]$', caseSensitive: false).hasMatch(v.trim())) &&
    value.map((v) => (v as String).trim().toLowerCase()).toSet().length == 4;

bool hasPyqSource(Map<String, dynamic> row) {
  final year = row['yearTag'];
  final source = row['sourceReference'];
  return year is String && RegExp(r'\b(?:19|20)\d{2}\b').hasMatch(year) &&
    RegExp(r'\b(?:June|December|January|July|August|September|October|November|February|March|April|May)\b', caseSensitive: false).hasMatch(year) &&
    source is String && source.trim().isNotEmpty;
}

void validateQuestion(Map<String, dynamic> row) {
  final text = row['question'];
  final answer = row['correctIndex'];
  if (text is! String || text.trim().isEmpty || !validChoices(row['options']) ||
      answer is! int || answer < 0 || answer > 3) {
    throw const FormatException('Question, four distinct choices and explicit answer required.');
  }
  if (row['optionsHi'] != null && !validChoices(row['optionsHi'])) {
    throw const FormatException('Incomplete Hindi choices.');
  }
  final type = row['type'] ?? 'mcq';
  if (!const ['mcq','assertionReason','matchList','statement'].contains(type)) {
    throw const FormatException('Unsupported question format.');
  }
  if (type == 'assertionReason' &&
      [row['assertion'], row['reason']].any((v) => v is! String || v.trim().isEmpty)) {
    throw const FormatException('Assertion and reason required.');
  }
  if (type == 'matchList') {
    final rows = row['matchRows'];
    if (rows is! List || rows.isEmpty ||
        rows.any((r) => r is! List || r.length != 2 ||
          r.any((v) => v is! String || v.trim().isEmpty))) {
      throw const FormatException('Matching table rows required.');
    }
  }
}

String stableQuestionId(Map<String, dynamic> row) {
  final given = row['id'];
  if (given is String && given.trim().isNotEmpty) return given.trim();
  // Deterministic FNV-1a over question content, not runtime hashCode.
  final content = jsonEncode([row['type'],row['question'],row['assertion'],
    row['reason'],row['matchRows'],row['options'],row['correctIndex'],row['yearTag']]);
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(content)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return 'question_${hash.toRadixString(16).padLeft(8,'0')}';
}
