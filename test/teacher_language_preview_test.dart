
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/teacher_content_studio.dart';

void main(){
  testWidgets('preview shows exactly one complete language at a time',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:TeacherQuestionLanguagePreview(
      existingCount:0,questions:[{
        'type':'assertionReason','question':'English stem','questionHi':'हिंदी प्रश्न',
        'options':['One','Two','Three','Four'],'optionsHi':['एक','दो','तीन','चार'],
        'assertion':'English assertion','assertionHi':'हिंदी कथन',
        'reason':'English reason','reasonHi':'हिंदी कारण',
        'correctIndex':1,'explanation':'English explanation','explanationHi':'हिंदी व्याख्या'
      }]))));
    expect(find.text('1. English stem'),findsOneWidget);
    expect(find.text('1. हिंदी प्रश्न'),findsNothing);
    await tester.tap(find.text('हिंदी'));await tester.pumpAndSettle();
    expect(find.text('1. हिंदी प्रश्न'),findsOneWidget);
    expect(find.text('1. English stem'),findsNothing);
    expect(find.text('B) दो'),findsOneWidget);
    expect(find.text('B) Two'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
