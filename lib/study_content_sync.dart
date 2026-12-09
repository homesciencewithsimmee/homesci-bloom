// Free study content only. Published teacher revisions override public seed content.
typedef StudyContentPost = Future<Map<String,dynamic>> Function(Map<String,dynamic> body);

bool isRealLectureId(String id) =>
    RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id.trim()) &&
    !const {'kKKM8Y-u7ds','i7idZfS8t8w'}.contains(id.trim());

Map<String,Map<String,dynamic>> studyTopics(Map<String,dynamic> data,{required bool staging}){
  final result=<String,Map<String,dynamic>>{};
  final list=data['subTopics'];
  if(list is! List)return result;
  for(final row in list){
    if(row is! Map||row['id'] is! String||row['id']=='')continue;
    if((row['_stagingRevision'] is String)!=staging)continue;
    result[row['id'] as String]=Map<String,dynamic>.from(row);
  }
  return result;
}

class StudyOverlayResult{
  final Map<String,Map<String,dynamic>> topics;
  final bool complete;
  const StudyOverlayResult(this.topics,this.complete);
}

Future<StudyOverlayResult> fetchStudyOverlay({
  required StudyContentPost post,
  required Map<String,Map<String,dynamic>> previous,
  required bool Function() current,
})async{
  try{
    final manifest=await post({'action':'content_manifest_v1'});
    if(!current()||manifest['ok']!=true||manifest['topics'] is! List)throw StateError('Manifest unavailable');
    final entries=<String,String>{};
    for(final entry in manifest['topics'] as List){
      if(entry is! Map||entry['id'] is! String||entry['revision'] is! String)throw const FormatException('Invalid manifest');
      entries[entry['id'] as String]=entry['revision'] as String;
    }
    final next=<String,Map<String,dynamic>>{};
    var complete=true;
    for(final entry in entries.entries){
      if(!current())return StudyOverlayResult(previous,false);
      final id=entry.key,revision=entry.value;
      if(previous[id]?['_stagingRevision']==revision){next[id]=previous[id]!;continue;}
      try{
        final r=await post({'action':'content_get_v1','topicId':id});
        if(!current())return StudyOverlayResult(previous,false);
        if(r['ok']!=true||r['revision']!=revision||r['topic'] is! Map||(r['topic'] as Map)['id']!=id)throw StateError('Topic unavailable');
        next[id]={...Map<String,dynamic>.from(r['topic'] as Map),'_stagingRevision':revision};
      }catch(_){
        complete=false;
        if(previous.containsKey(id))next[id]=previous[id]!;
      }
    }
    return StudyOverlayResult(next,complete);
  }catch(_){return StudyOverlayResult(previous,false);}
}

Map<String,dynamic> combineStudyTopics(Map<String,Map<String,dynamic>> publicTopics,Map<String,Map<String,dynamic>> overlay)=>
    {'subTopics':{...publicTopics,...overlay}.values.toList()};
