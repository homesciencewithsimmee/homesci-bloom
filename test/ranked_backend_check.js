// Execute the actual Apps Script module against an in-memory staging sheet.
const fs = require('node:fs');
const vm = require('node:vm');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
let now = 1000000;
let config = {id:'test1',title:'Practice staging',questions:[
  {question:'First?',options:['A','B','C','D'],correctIndex:1},
  {question:'Second?',options:['A','B','C','D'],correctIndex:2}
]};
const rows=[];
const sheet={
 getLastRow:()=>rows.length,
 appendRow:r=>rows.push(Array.from(r)),
 getRange:(row,col,h,w)=>({
  getValues:()=>rows.slice(row-1,row-1+h).map(r=>r.slice(col-1,col-1+w)),
  setValues:values=>values.forEach((r,i)=>r.forEach((v,j)=>rows[row-1+i][col-1+j]=v))
 })
};
const sandbox={
 Date:{now:()=>now},
 PropertiesService:{getScriptProperties:()=>({getProperty:k=>k==='RANKED_EXAM_JSON'?JSON.stringify(config):'staging-sheet'})},
 SpreadsheetApp:{openById:()=>({getSheetByName:()=>sheet,insertSheet:()=>sheet}),flush:()=>{}},
 LockService:{getScriptLock:()=>({tryLock:()=>true,releaseLock:()=>{}})},
 Utilities:{getUuid:()=>crypto.randomUUID(),DigestAlgorithm:{SHA_256:'sha256'},Charset:{UTF_8:'utf8'},
 computeDigest:(_,value)=>Array.from(crypto.createHash('sha256').update(value).digest())}
};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync('backend/ranked_exam_v1.gs','utf8'),sandbox);
const call=(sub,action,extra={})=>JSON.parse(JSON.stringify(sandbox.rankedDispatch_({action,...extra},{sub})));
assert.equal(call('invalid','ranked_info').error,'AUTH_FAILED');
let board=call('1','ranked_info');
const key=board.examKey;
assert.equal(board.participants,0);
const a=call('1','ranked_start',{examKey:key});
assert.equal(a.questions.length,2);
assert.equal('correctIndex' in a.questions[0],false);
assert.equal(call('1','ranked_start',{examKey:key}).attemptId,a.attemptId);
assert.equal(call('2','ranked_submit',{examKey:key,attemptId:a.attemptId,answers:[1,2]}).error,'ATTEMPT_NOT_FOUND');
assert.equal(call('1','ranked_submit',{examKey:key,attemptId:a.attemptId,answers:[1,9]}).error,'INVALID_ANSWERS');
const first=call('1','ranked_submit',{examKey:key,attemptId:a.attemptId,answers:[1,2],score:9999});
assert.equal(first.myResult.marks,4);
assert.equal(call('1','ranked_submit',{examKey:key,attemptId:a.attemptId,answers:[-1,-1]}).myResult.marks,4);
assert.equal(call('1','ranked_start',{examKey:key}).error,'ALREADY_SUBMITTED');
const b=call('2','ranked_start',{examKey:key});
const second=call('2','ranked_submit',{examKey:key,attemptId:b.attemptId,answers:[1,-1]});
assert.equal(second.myResult.rank,2);
const c=call('3','ranked_start',{examKey:key});
call('3','ranked_submit',{examKey:key,attemptId:c.attemptId,answers:[1,2]});
board=call('1','ranked_info');
assert.equal(board.participants,3);
assert.equal(board.myResult.rank,1);
assert.equal(board.myResult.percentile,33.33);
assert.deepEqual(board.entries.map(e=>e.rank),[1,1,3]);
assert.equal(board.entries.some(e=>'email' in e||'sub' in e||'owner' in e),false);
const d=call('4','ranked_start',{examKey:key});
now=d.deadlineMs+10001;
assert.equal(call('4','ranked_submit',{examKey:key,attemptId:d.attemptId,answers:[1,2]}).error,'TIME_EXPIRED');
assert.equal(call('4','ranked_info').myStatus,'expired');
config={...config,id:'test2'};
assert.equal(call('1','ranked_info').participants,0);
assert.equal(call('1','ranked_submit',{examKey:key,attemptId:a.attemptId,answers:[1,2]}).error,'EXAM_CHANGED');
console.log('Ranked server regression checks passed.');
