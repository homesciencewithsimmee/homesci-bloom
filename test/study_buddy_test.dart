import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/app_strings_and_notifications.dart';

void main() {
  test('all twenty buddies have distinct primary glow colors', () {
    expect(studyBuddyGlowColors.length, 20);
    expect(studyBuddyGlowColors.values.toSet().length, 20);
    expect(studyBuddyHeartPalette('🌸').first, isNot(studyBuddyHeartPalette('🐬').first));
  });
  testWidgets('buddy appears after three minutes and pops into colored hearts', (tester) async {
    var backgroundTaps = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Stack(children: [
      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque,
        onTap: () => backgroundTaps++, child: const SizedBox.expand())),
      const Positioned.fill(child: CuteStudyBuddyOverlay(active: true)),
    ]))));
    final overlay = find.byType(CuteStudyBuddyOverlay);
    final buddies = find.descendant(of: overlay, matching: find.byType(GestureDetector));
    await tester.pump(const Duration(minutes: 2, seconds: 59));
    expect(buddies, findsNothing);
    await tester.tapAt(const Offset(10, 10));
    expect(backgroundTaps, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(buddies, findsOneWidget);
    await tester.tap(buddies);
    await tester.pump();
    expect(buddies, findsNothing);
    for (var i=0;i<7;i++) {
      final icon = tester.widget<Icon>(find.byKey(ValueKey('study-heart-$i')));
      expect(icon.shadows, isNotEmpty);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
