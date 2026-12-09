import '../lib/mock_exam_logic.dart';
import '../lib/practice_seed_rows.dart';

void check(bool condition, String description) {
  if (!condition) throw StateError(description);
}

void main() {
  check(remainingPracticeSeconds(60, 0) == 60, 'initial timer');
  check(remainingPracticeSeconds(60, 1001) == 59, 'round up remaining seconds');
  check(remainingPracticeSeconds(60, 59999) == 1, 'last millisecond');
  check(remainingPracticeSeconds(60, 60000) == 0, 'exact expiry');
  check(remainingPracticeSeconds(60, 90000) == 0, 'delayed callback');
  check(remainingPracticeSeconds(60, -1000) == 60, 'negative elapsed');
  final mixed = scorePractice([0, 2, 1, 3], {0: 0, 1: 1, 3: 3, 99: 0});
  check(mixed.correct == 2 && mixed.incorrect == 1 && mixed.skipped == 1, 'mixed answers');
  check(mixed.marks == 4 && mixed.maxMarks == 8 && mixed.percent == 50, 'marks and percentage');
  final empty = scorePractice([], {});
  check(empty.total == 0 && empty.percent == 0, 'empty test');
  final skipped = scorePractice([0, 1], {});
  check(skipped.skipped == 2 && skipped.marks == 0, 'all unanswered');
  final perfect = scorePractice([0, 1], {0: 0, 1: 1});
  check(perfect.percent == 100 && perfect.marks == 4, 'all correct');
  check(practiceMoveIndex(0, 0, 1, 4) == 1, 'next updates position');
  check(practiceMoveIndex(1, 0, 1, 4) == 1, 'stale double tap ignored');
  check(practiceMoveIndex(1, 1, 2, 4) == 2, 'skip updates position');
  check(practiceMoveIndex(2, 2, 1, 4) == 1, 'previous');
  check(practiceMoveIndex(3, 3, 4, 4) == 3, 'last question boundary');
  check(practiceMoveIndex(0, 0, -1, 4) == 0, 'first question boundary');
  final seeds = parsePracticeSeeds();
  check(seeds.length == 119, 'starter bank size');
  check(seeds.map((q) => q.id).toSet().length == seeds.length, 'unique seed IDs');
  check(seeds.map((q) => q.question).toSet().length == seeds.length, 'unique question texts');
  check(seeds.map((q) => q.questionHi).toSet().length == seeds.length, 'unique Hindi question texts');
  final topics = <String,int>{};
  for (final q in seeds) {
    topics[q.topicId] = (topics[q.topicId] ?? 0) + 1;
    check(q.options.length == 4 && q.optionsHi.length == 4, 'four bilingual options');
    check(q.options.toSet().length == 4 && q.optionsHi.toSet().length == 4, 'distinct options');
    check(q.correctIndex >= 0 && q.correctIndex < 4, 'valid answer key');
  }
  check(topics.length == 59 && topics.values.every((n) => n >= 2), 'all app topics covered');
  print('Practice logic and starter bank checks passed.');
}
