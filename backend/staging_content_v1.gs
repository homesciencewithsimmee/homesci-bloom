// Additive staging-only module. Requires existing fail_, teacher_, session verification,
// locked_ and a private Drive folder. Never publish premium or personal information.
const CONTENT_PREFIX_V1='SIMMEE_STAGE_TOPIC_V1_';
const CONTENT_MAX_V1=2*1024*1024;
const CONTENT_TOTAL_V1=8*1024*1024;
function contentIdV1_(id){
  if(typeof id!=='string'||!/^[a-zA-Z0-9_.-]{1,100}$/.test(id))fail_('INVALID_TOPIC_ID');
  return id;
}
function contentFolderV1_(){
  const f=DriveApp.getFolderById(prop_('STAGING_CONTENT_FOLDER_ID'));
  if(f.getSharingAccess()!==DriveApp.Access.PRIVATE)fail_('CONTENT_FOLDER_NOT_PRIVATE');
  return f;
}
function contentMetaV1_(id){
  const raw=PropertiesService.getScriptProperties().getProperty(CONTENT_PREFIX_V1+id);
  return raw?JSON.parse(raw):null;
}
function contentListV1_(){
  const props=PropertiesService.getScriptProperties().getProperties();
  return Object.keys(props).filter(k=>k.startsWith(CONTENT_PREFIX_V1)).map(k=>{
    const m=JSON.parse(props[k]);return {id:k.slice(CONTENT_PREFIX_V1.length),revision:m.revision,bytes:m.bytes};
  });
}
function contentGetV1_(id){
  const m=contentMetaV1_(id);
  if(!m)return {ok:true,revision:null,topic:null};
  const text=DriveApp.getFileById(m.fileId).getBlob().getDataAsString('UTF-8');
  const topic=JSON.parse(text);
  if(topic.id!==id)fail_('CONTENT_STORAGE_ERROR');
  return {ok:true,revision:m.revision,topic:topic};
}
function contentValidateV1_(id,t){
  if(!t||typeof t!=='object'||Array.isArray(t)||t.id!==id)fail_('INVALID_TOPIC');
  function keys(o,allowed){
    if(!o||typeof o!=='object'||Array.isArray(o)||Object.keys(o).some(k=>!allowed.includes(k)))fail_('INVALID_CONTENT_FIELD');
  }
  function strings(o,ks){ks.forEach(k=>{if(typeof o[k]!=='string')fail_('INVALID_CONTENT_FIELD');});}
  function questions(qs){
    if(!Array.isArray(qs)||qs.length>2000)fail_('QUESTION_BANK_LIMIT');
    const ids=new Set();
    qs.forEach(q=>{
      keys(q,['id','type','question','questionHi','assertion','assertionHi','reason','reasonHi','matchRows','matchRowsHi','options','optionsHi','correctIndex','explanation','explanationHi','yearTag']);
      strings(q,['id','question','questionHi','explanation','explanationHi']);
      if(!q.id||ids.has(q.id)||!q.question.trim()||!q.questionHi.trim()||!q.explanation.trim()||!q.explanationHi.trim())fail_('INVALID_QUESTION');
      ids.add(q.id);
      for(const k of ['options','optionsHi']){
        if(!Array.isArray(q[k])||q[k].length!==4||q[k].some(v=>typeof v!=='string'||!v.trim()))fail_('INVALID_OPTIONS');
      }
      if(!Number.isInteger(q.correctIndex)||q.correctIndex<0||q.correctIndex>3)fail_('INVALID_ANSWER');
    });
  }
  keys(t,['id','code','title','titleHi','description','videos','notesHtml','notesHtmlHi','pyqQuestions','mockQuestions']);
  strings(t,['id','code','title','titleHi','description','notesHtml','notesHtmlHi']);
  if(!Array.isArray(t.videos)||t.videos.length>100)fail_('INVALID_LECTURES');
  const seen=new Set();
  t.videos.forEach(v=>{
    keys(v,['title','youtubeVideoId','duration','notesHtml','notesHtmlHi','pyqQuestions','mockQuestions']);
    strings(v,['title','youtubeVideoId']);
    if(!/^[A-Za-z0-9_-]{11}$/.test(v.youtubeVideoId)||seen.has(v.youtubeVideoId))fail_('INVALID_VIDEO');
    seen.add(v.youtubeVideoId);
    for(const k of ['notesHtml','notesHtmlHi','duration'])if(v[k]!=null&&typeof v[k]!=='string')fail_('INVALID_CONTENT_FIELD');
    for(const k of ['pyqQuestions','mockQuestions'])if(v[k]!=null)questions(v[k]);
  });
  questions(t.pyqQuestions);questions(t.mockQuestions);
}
function contentPublishV1_(b,u){
  teacher_(u);
  const id=contentIdV1_(b.topicId);
  contentValidateV1_(id,b.topic);
  const json=JSON.stringify(b.topic);
  const blob=Utilities.newBlob(json,'application/json');
  const bytes=blob.getBytes().length;
  if(bytes>CONTENT_MAX_V1)fail_('CONTENT_TOPIC_TOO_LARGE');
  return locked_(()=>{
    const old=contentMetaV1_(id);
    if((old?old.revision:null)!==b.expectedRevision)fail_('CONTENT_REVISION_CONFLICT');
    const manifest=contentListV1_();
    if(!old&&manifest.length>=100)fail_('CONTENT_TOPIC_LIMIT');
    if(manifest.filter(m=>m.id!==id).reduce((n,m)=>n+m.bytes,0)+bytes>CONTENT_TOTAL_V1)fail_('CONTENT_TOTAL_LIMIT');
    const folder=contentFolderV1_(), revision=Utilities.getUuid();
    const file=folder.createFile(blob.setName('topic-'+id+'-'+revision+'.json'));
    // A new immutable file is created first. A single pointer switches versions.
    const meta={revision:revision,fileId:file.getId(),bytes:bytes,previous:old?{fileId:old.fileId,bytes:old.bytes}:null};
    PropertiesService.getScriptProperties().setProperty(CONTENT_PREFIX_V1+id,JSON.stringify(meta));
    return {ok:true,revision:revision};
  });
}
function contentRestoreV1_(b,u){
  teacher_(u);const id=contentIdV1_(b.topicId);
  return locked_(()=>{
    const old=contentMetaV1_(id);
    if(!old||old.revision!==b.expectedRevision)fail_('CONTENT_REVISION_CONFLICT');
    if(!old.previous)fail_('CONTENT_NO_PREVIOUS_VERSION');
    contentFolderV1_();
    if(contentListV1_().filter(m=>m.id!==id).reduce((n,m)=>n+m.bytes,0)+old.previous.bytes>CONTENT_TOTAL_V1)fail_('CONTENT_TOTAL_LIMIT');
    const meta={revision:Utilities.getUuid(),fileId:old.previous.fileId,bytes:old.previous.bytes,previous:{fileId:old.fileId,bytes:old.bytes}};
    PropertiesService.getScriptProperties().setProperty(CONTENT_PREFIX_V1+id,JSON.stringify(meta));
    return {ok:true,revision:meta.revision};
  });
}
function contentDispatchV1_(b,u){
  switch(b.action){
    case 'content_manifest_v1':return {ok:true,topics:contentListV1_()};
    case 'content_get_v1':return contentGetV1_(contentIdV1_(b.topicId));
    case 'content_publish_v1':return contentPublishV1_(b,u);
    case 'content_restore_v1':return contentRestoreV1_(b,u);
    default:fail_('UNKNOWN_ACTION');
  }
}
