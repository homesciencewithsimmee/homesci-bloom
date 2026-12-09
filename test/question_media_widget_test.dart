import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/question_media.dart';
import '../lib/question_media_widget.dart';
void main(){
  const source='data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGM8JBHNwMDAxMDAwMDAAAAPDQE5B/j+HAAAAABJRU5ErkJggg==';
  test('image tokens reject external and invalid data',(){
    expect(()=>questionImageToken('https://example.com/image.png'),throwsFormatException);
    expect(()=>questionImageToken('data:image/png;base64,YQ=='),throwsFormatException);
    expect(()=>questionImageToken('data:image/svg+xml;base64,YQ=='),throwsFormatException);
    expect(plainQuestionText('Diagram '+questionImageToken(source)),'Diagram [Diagram]');
    expect(()=>questionImageToken('data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII='),throwsFormatException);
  });
  testWidgets('question image renders with zoom and no raw encoded text',(tester)async{
    final token=questionImageToken(source);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:QuestionMediaText('Look at this\n$token\nWhat is shown?'))));
    expect(find.byType(Image),findsOneWidget);
    expect(find.textContaining('SIMMEE_IMAGE'),findsNothing);
    await tester.tap(find.text('Zoom / बड़ा देखें'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
