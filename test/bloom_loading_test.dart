
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/animations.dart';
import '../lib/staging_orders.dart';

void main() {
  testWidgets('branded loading supports both apps and reduced motion', (tester) async {
    for (final teacher in [false,true]) {
      await tester.pumpWidget(MaterialApp(home: MediaQuery(
        data: const MediaQueryData(disableAnimations:true),
        child: BloomLoadingScreen(teacher:teacher))));
      await tester.pumpAndSettle();
      expect(find.text(teacher?'Simmee Teacher':'Home Science with Simmee'),findsOneWidget);
      expect(find.text(teacher?'Getting your dashboard ready…':'Preparing your study space…'),findsOneWidget);
      expect(find.byType(CircularProgressIndicator),findsNothing);
      expect(tester.takeException(),isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('animated loader disposes cleanly', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:BloomLoadingIndicator(label:'Signing you in…'))));
    await tester.pump(const Duration(milliseconds:500));
    expect(find.text('Signing you in…'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(),isNull);
  });
  test('order labels are readable, not internal identifiers', () {
    expect(testPackName('homesci_special_pyq_pdf'),'10-Year Solved PYQ Premium Pack');
    expect(testOrderStatus('submitted'),'Submitted');
    expect(testOrderStatus('unknown'),'Status unavailable');
  });
}
