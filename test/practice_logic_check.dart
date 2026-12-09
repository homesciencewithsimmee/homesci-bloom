import '../lib/mock_exam_logic.dart';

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
  print('Practice logic checks passed.');
}
