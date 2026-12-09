import 'dart:math' as math;

class MockClock {
  final Duration limit;
  final DateTime startedAt;
  final Stopwatch _watch = Stopwatch()..start();
  MockClock(this.limit, {DateTime? startedAt})
      : startedAt = startedAt ?? DateTime.now();
  int remainingSeconds({DateTime? now}) {
    final wall = (now ?? DateTime.now()).difference(startedAt).inMilliseconds;
    final elapsed = math.max(wall, _watch.elapsedMilliseconds);
    return math.max(0, ((limit.inMilliseconds - elapsed) / 1000).ceil());
  }
  int get elapsedSeconds => limit.inSeconds - remainingSeconds();
  void stop() => _watch.stop();
}
class MockScore {
  final int correct, incorrect, skipped;
  const MockScore(this.correct, this.incorrect, this.skipped);
  int get marks => correct * 2;
  int get total => correct + incorrect + skipped;
  static MockScore calculate(List<int> keys, Map<int,int> answers) {
    var correct = 0, incorrect = 0, skipped = 0;
    for (var i = 0; i < keys.length; i++) {
      final answer = answers[i];
      if (answer == null) { skipped++; }
      else if (answer == keys[i]) { correct++; }
      else { incorrect++; }
    }
    return MockScore(correct, incorrect, skipped);
  }
}
