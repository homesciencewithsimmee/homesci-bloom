import 'package:flutter_test/flutter_test.dart';
import '../lib/study_content_sync.dart';
void main(){
  test('sample videos never play, valid uploaded videos remain',(){
    expect(isRealLectureId('kKKM8Y-u7ds'),isFalse);
    expect(isRealLectureId('i7idZfS8t8w'),isFalse);
    expect(isRealLectureId(''),isFalse);
    expect(isRealLectureId('A1b2C3d4E5F'),isTrue);
  });
  test('published content works without public feed and takes precedence',()async{
    final topic={'id':'u1_s1','videos':[{'youtubeVideoId':'A1b2C3d4E5F'}],'notesHtml':'New notes'};
    final overlay=await fetchStudyOverlay(previous:{},current:()=>true,post:(body)async=>body['action']=='content_manifest_v1'
      ? {'ok':true,'topics':[{'id':'u1_s1','revision':'v1'}]}
      : {'ok':true,'revision':'v1','topic':topic});
    expect(overlay.complete,isTrue);
    expect((combineStudyTopics({},overlay.topics)['subTopics'] as List).single['notesHtml'],'New notes');
    final old={'u1_s1':<String,dynamic>{'id':'u1_s1','notesHtml':'Old notes'}};
    expect((combineStudyTopics(old,overlay.topics)['subTopics'] as List).single['notesHtml'],'New notes');
  });
  test('same revision avoids fetch; failed changed topic retains previous',()async{
    final old={'a':<String,dynamic>{'id':'a','_stagingRevision':'v1'},'b':<String,dynamic>{'id':'b','_stagingRevision':'v1'}};
    final calls=<String>[];
    final result=await fetchStudyOverlay(previous:old,current:()=>true,post:(b)async{
      if(b['action']=='content_manifest_v1')return {'ok':true,'topics':[{'id':'a','revision':'v1'},{'id':'b','revision':'v2'},{'id':'c','revision':'v1'}]};
      calls.add(b['topicId'] as String);
      if(b['topicId']=='b')return {'ok':false};
      return {'ok':true,'revision':'v1','topic':{'id':'c'}};
    });
    expect(calls,['b','c']);expect(result.complete,isFalse);
    expect(result.topics['b'],old['b']);expect(result.topics['c']?['_stagingRevision'],'v1');
  });
  test('failed manifest or changed account retains old snapshot',()async{
    final old={'a':<String,dynamic>{'id':'a','_stagingRevision':'v1'}};
    final failed=await fetchStudyOverlay(previous:old,current:()=>true,post:(_)async=>{'ok':false});
    expect(failed.topics,old);expect(failed.complete,isFalse);
    final cancelled=await fetchStudyOverlay(previous:old,current:()=>false,post:(_)async=>{'ok':true,'topics':[]});
    expect(cancelled.topics,old);
  });
}
