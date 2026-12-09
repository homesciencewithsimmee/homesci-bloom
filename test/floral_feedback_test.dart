
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/animations.dart';
void main() {
  testWidgets('correct and wrong responses give distinct encouraging feedback', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Column(children:[
      FloralAnswerFeedback(correct:true,isHindi:false),
      FloralAnswerFeedback(correct:false,isHindi:false),
    ]))));
    await tester.pump(const Duration(milliseconds:350));
    expect(find.text('Lovely work! Correct answer.'),findsOneWidget);
    expect(find.text('Keep blooming! Learn from the solution.'),findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
}
