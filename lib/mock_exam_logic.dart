// Pure practice scoring and countdown helpers. Not authoritative server scoring.
int remainingPracticeSeconds(int durationSeconds, int elapsedMilliseconds) {
  if (durationSeconds <= 0) return 0;
  final elapsed = elapsedMilliseconds < 0 ? 0 : elapsedMilliseconds;
  final remaining = durationSeconds * 1000 - elapsed;
  return remaining <= 0 ? 0 : (remaining + 999) ~/ 1000;
}

class PracticeResult {
  final int correct, incorrect, skipped;
  const PracticeResult(this.correct, this.incorrect, this.skipped);
  int get total => correct + incorrect + skipped;
  int get marks => correct * 2;
  int get maxMarks => total * 2;
  int get percent => total == 0 ? 0 : (100 * correct / total).round();
}

PracticeResult scorePractice(List<int> keys, Map<int, int> answers) {
  var correct = 0, incorrect = 0, skipped = 0;
  for (var i = 0; i < keys.length; i++) {
    final answer = answers[i];
    if (answer == null) {
      skipped++;
    } else if (answer == keys[i]) {
      correct++;
    } else {
      incorrect++;
    }
  }
  return PracticeResult(correct, incorrect, skipped);
}

// Reject stale callbacks (e.g. a double tap dispatched for an old question)
// and navigation beyond the attempt snapshot.
int practiceMoveIndex(int current, int expected, int target, int total) {
  if (current != expected || target < 0 || target >= total) return current;
  return target;
}
