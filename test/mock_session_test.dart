import 'package:flutter_test/flutter_test.dart';
import 'package:homesci_bloom_net/mock_session.dart';
void main() {
  test('deadline uses elapsed time rather than tick count', () {
    final start = DateTime(2026, 1, 1);
    final clock = MockClock(const Duration(minutes: 2), startedAt:start);
    expect(clock.remainingSeconds(now:start.add(const Duration(seconds: 75))),45);
    expect(clock.remainingSeconds(now:start.add(const Duration(seconds: 125))),0);
    clock.stop();
  });
  test('skipped and wrong answers are separate with no penalty', () {
    final score = MockScore.calculate([1,2,3], {0:1,1:0});
    expect(score.correct,1); expect(score.incorrect,1); expect(score.skipped,1); expect(score.marks,2);
  });
}
