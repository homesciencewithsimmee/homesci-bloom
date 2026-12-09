const fs=require('node:fs');
const vm=require('node:vm');
const assert=require('node:assert/strict');
const crypto=require('node:crypto');
const props=new Map(), files=new Map();
const folder={getSharingAccess:()=> 'PRIVATE',createFile:blob=>{
  const id=crypto.randomUUID();files.set(id,blob);return {getId:()=>id};
}};
const sandbox={
  fail_:code=>{throw Error(code);},
  teacher_:u=>{if(!u.teacher)throw Error('FORBIDDEN');},
  prop_:()=> 'private-folder',
  locked_:fn=>fn(),
  PropertiesService:{getScriptProperties:()=>({
    getProperty:k=>props.get(k)||null,
    setProperty:(k,v)=>props.set(k,v),
    getProperties:()=>Object.fromEntries(props)
  })},
  Utilities:{getUuid:()=>crypto.randomUUID(),newBlob:text=>({
    getBytes:()=>Buffer.from(text,'utf8'),getDataAsString:()=>text,setName(){return this;}
  })},
  DriveApp:{Access:{PRIVATE:'PRIVATE'},getFolderById:()=>folder,getFileById:id=>({getBlob:()=>files.get(id)})}
};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync('backend/staging_content_v1.gs','utf8'),sandbox);
const call=(action,extra={},teacher=true)=>JSON.parse(JSON.stringify(sandbox.contentDispatchV1_({action,...extra},{teacher})));
const topic={id:'u1_1',code:'1.1',title:'Food groups',titleHi:'खाद्य समूह',description:'Study',notesHtml:'<p>English</p>',notesHtmlHi:'<p>हिंदी</p>',videos:[],pyqQuestions:[],mockQuestions:[]};
const publish=(topic,expectedRevision=null,teacher=true)=>call('content_publish_v1',{topicId:topic.id,topic,expectedRevision},teacher);
assert.throws(()=>publish(topic,null,false),/FORBIDDEN/);
assert.throws(()=>publish({...topic,specialPacks:[]}),/INVALID_CONTENT_FIELD/);
assert.equal(call('content_get_v1',{topicId:topic.id},false).topic,null);
const first=publish(topic);
assert.equal(call('content_manifest_v1',{},false).topics.length,1);
assert.equal(call('content_get_v1',{topicId:topic.id},false).topic.notesHtml,topic.notesHtml);
assert.throws(()=>publish(topic),/CONTENT_REVISION_CONFLICT/);
const second=publish({...topic,notesHtml:'',notesHtmlHi:''},first.revision);
assert.equal(call('content_get_v1',{topicId:topic.id},false).topic.notesHtml,'');
assert.throws(()=>call('content_restore_v1',{topicId:topic.id,expectedRevision:second.revision},false),/FORBIDDEN/);
const restored=call('content_restore_v1',{topicId:topic.id,expectedRevision:second.revision});
assert.notEqual(restored.revision,first.revision);
assert.equal(call('content_get_v1',{topicId:topic.id},false).topic.notesHtml,topic.notesHtml);
assert.throws(()=>publish({...topic,notesHtml:'x'.repeat(2*1024*1024)},restored.revision),/CONTENT_TOPIC_TOO_LARGE/);
assert.equal(files.size,2);
console.log('Staging content publication, authorization, deletion, revision checks and restore passed.');
