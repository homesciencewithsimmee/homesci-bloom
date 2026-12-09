const fs=require('node:fs'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
let now=1000000,teachers='teacher@example.com',rows=[];
const sheet={
 getLastRow:()=>rows.length,
 appendRow:r=>rows.push(Array.from(r)),
 getRange:(row,col,h,w)=>({getValues:()=>rows.slice(row-1,row-1+h).map(r=>r.slice(col-1,col-1+w)),
 setValues:values=>values.forEach((r,i)=>r.forEach((v,j)=>rows[row-1+i][col-1+j]=v))})
};
const fail_=code=>{throw Error(code)};
const sandbox={Date:{now:()=>now},fail_,prop_:k=>k==='TEACHER_EMAILS'?teachers:'sheet',
 auth_:b=>{if(b.idToken!=='verified')fail_('AUTH_FAILED');return {sub:'123',email:'teacher@example.com',name:'=Example',teacher:true}},
 dispatch_:(b,u)=>({ok:true,teacher:u.teacher,sub:u.sub}),
 SpreadsheetApp:{openById:()=>({getSheetByName:()=>sheet,insertSheet:()=>sheet}),flush:()=>{}},
 LockService:{getScriptLock:()=>({tryLock:()=>true,releaseLock:()=>{}})},
 Utilities:{DigestAlgorithm:{SHA_256:'sha256'},Charset:{UTF_8:'utf8'},computeDigest:(_,v)=>Array.from(crypto.createHash('sha256').update(v).digest()),
 base64EncodeWebSafe:v=>Buffer.from(v).toString('base64url'),base64DecodeWebSafe:v=>Array.from(Buffer.from(v,'base64url')),
 newBlob:b=>({getDataAsString:()=>Buffer.from(b).toString('utf8')})}
};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync('backend/persistent_session_v1.gs','utf8'),sandbox);
const call=b=>JSON.parse(JSON.stringify(sandbox.sessionDispatch_(b)));
const token=()=>crypto.randomBytes(32).toString('base64url'),a=token();
assert.throws(()=>call({action:'session_issue',newSessionToken:a}),/AUTH_FAILED/);
assert.equal(call({action:'session_issue',idToken:'verified',newSessionToken:a}).teacher,true);
assert.equal(rows.flat().includes(a),false);
assert.equal(call({action:'session_check',sessionToken:a}).name,'=Example');
assert.equal(call({action:'teacher_students',sessionToken:a}).teacher,true);
teachers='other@example.com';
assert.equal(call({action:'teacher_students',sessionToken:a}).teacher,false);
assert.throws(()=>call({action:'teacher_students',sessionToken:token(),idToken:'verified'}),/SESSION_INVALID/);
assert.throws(()=>call({action:'session_issue',newSessionToken:a,idToken:'verified'}),/SESSION_TOKEN_REUSED/);
assert.equal(call({action:'teacher_students',idToken:'verified'}).ok,true);
assert.equal(call({action:'session_logout',sessionToken:a}).ok,true);
assert.throws(()=>call({action:'session_check',sessionToken:a}),/SESSION_INVALID/);
const b=token();call({action:'session_issue',idToken:'verified',newSessionToken:b});
now+=91*86400000;
assert.throws(()=>call({action:'session_check',sessionToken:b}),/SESSION_INVALID/);
const c=token();call({action:'session_issue',idToken:'verified',newSessionToken:c});
now+=89*86400000;
assert.equal(call({action:'session_check',sessionToken:c}).ok,true);
now+=89*86400000;
assert.equal(call({action:'session_check',sessionToken:c}).ok,true);
now+=89*86400000;
assert.equal(call({action:'session_check',sessionToken:c}).ok,true);
now+=89*86400000;
assert.equal(call({action:'session_check',sessionToken:c}).ok,true);
now+=10*86400000;
assert.throws(()=>call({action:'session_check',sessionToken:c}),/SESSION_INVALID/);
const client=fs.readFileSync('lib/pilot_backend.dart','utf8');
assert.equal(client.includes('attemptLightweightAuthentication'),false);
assert.equal((client.match(/\.authenticate\(/g)||[]).length,1);
assert.equal(client.includes('FlutterSecureStorage'),true);
console.log('Persistent session backend checks passed.');
