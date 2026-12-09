import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/responsive_layout.dart';

void main() {
  testWidgets('Mock and PYQs keep video visible until manual full-screen', (tester) async {
    const panelKey = ValueKey('study-panel');
    final headerStates = <bool>[];
    var full=false;
    late StateSetter change;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(builder:(context,setState){change=setState;return Scaffold(body: Center(
      child: SizedBox(width: 320, height: 400,
        child: DefaultTabController(length: 3,
          child: LectureStudyTabLayout(
            isFullScreenStudy: full,
            videoFrame: const ColoredBox(color: Colors.pink),
            studyPanelBuilder: (context, hideHeader) {
              headerStates.add(hideHeader);
              return Material(key: panelKey, child: Column(children: [
                const TabBar(tabs: [Tab(text: 'Notes'), Tab(text: 'PYQs'), Tab(text: 'Mock')]),
                const Expanded(child: TabBarView(children: [
                  Center(child: Text('Notes content')),
                  Center(child: Text('PYQ content')),
                  Center(child: Text('Mock content')),
                ])),
              ]));
            },
          ),
        ),
      ),
    ));})));
    await tester.pumpAndSettle();
    final notesHeight = tester.getSize(find.byKey(panelKey)).height;
    expect(notesHeight, lessThan(400));
    expect(headerStates.last, isFalse);
    await tester.tap(find.text('Mock'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(panelKey)).height, notesHeight);
    expect(headerStates.last, isFalse);
    expect(find.text('Mock content'), findsOneWidget);
    change(()=>full=true);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(panelKey)).height,400);
    expect(find.text('Mock content'),findsOneWidget);
    change(()=>full=false);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(panelKey)).height,notesHeight);
    expect(find.text('Mock content'),findsOneWidget);
    await tester.tap(find.text('PYQs'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(panelKey)).height,notesHeight);
    expect(find.text('PYQ content'),findsOneWidget);
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(panelKey)).height, notesHeight);
    expect(headerStates.last, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Start button can be reached in a short viewport', (tester) async {
    var started = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: SizedBox(width: 300, height: 145,
        child: PracticeStartScroll(child: Column(children: [
          const SizedBox(height: 220, child: Center(child: Text('Instructions'))),
          FilledButton(key: const ValueKey('start-practice-mock'),
            onPressed: () => started = true, child: const Text('Start Practice Mock')),
        ])),
      ),
    ))));
    final button = find.byKey(const ValueKey('start-practice-mock'));
    expect(button.hitTestable(), findsNothing);
    await tester.drag(find.byKey(const ValueKey('practice-start-scroll')), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
    await tester.tap(button);
    expect(started, isTrue);
    expect(tester.takeException(), isNull);
  });
}
