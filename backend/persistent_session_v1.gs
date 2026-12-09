// Additive staging module. Use sessionDispatch_(b) from existing doPost.
// The existing auth_(b) remains responsible for verifying Google ID tokens.
// Store only a SHA-256 digest of a 256-bit client-generated random bearer.
const SESSION_COLUMNS_V1 = ['Digest','GoogleSubject','Email','Name','IssuedMs','LastSeenMs','Status'];
const SESSION_IDLE_MS_V1 = 90*24*60*60*1000;
const SESSION_MAX_MS_V1 = 365*24*60*60*1000;
function sessionDigest_(token) {
  if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{43}$/.test(token)) fail_('SESSION_INVALID');
  return 's:'+Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, token, Utilities.Charset.UTF_8)
    .map(x=>('0'+(x&255).toString(16)).slice(-2)).join('');
}
function sessionSheet_() {
  const ss=SpreadsheetApp.openById(prop_('SPREADSHEET_ID'));
  let s=ss.getSheetByName('AppSessionsV1');
  if (!s) s=ss.insertSheet('AppSessionsV1');
  if (!s.getLastRow()) s.appendRow(SESSION_COLUMNS_V1);
  const headers=s.getRange(1,1,1,SESSION_COLUMNS_V1.length).getValues()[0];
  if (headers.some((x,i)=>x!==SESSION_COLUMNS_V1[i])) fail_('SESSION_SCHEMA_ERROR');
  return s;
}
function sessionRows_(s) {
  return s.getLastRow()<2 ? [] : s.getRange(2,1,s.getLastRow()-1,7).getValues();
}
function sessionActive_(row,now) {
  return row[6]==='active' && Number.isFinite(row[4]) && Number.isFinite(row[5]) &&
    now>=row[4] && now-row[4]<SESSION_MAX_MS_V1 && now-row[5]<SESSION_IDLE_MS_V1;
}
function sessionWithLock_(fn) {
  const lock=LockService.getScriptLock();
  if (!lock.tryLock(10000)) fail_('BUSY_RETRY');
  try { return fn(sessionSheet_()); } finally { lock.releaseLock(); }
}
function sessionTeacher_(email) {
  return prop_('TEACHER_EMAILS').split(',').map(x=>x.trim().toLowerCase()).includes(email);
}
function sessionIdentity_(row) {
  const sub=String(row[1]).slice(2), email=String(row[2]).slice(2);
  const name=Utilities.newBlob(Utilities.base64DecodeWebSafe(String(row[3]).slice(2))).getDataAsString('UTF-8');
  if (!/^[0-9]{1,64}$/.test(sub) || !email || !email.includes('@')) fail_('SESSION_INVALID');
  // Re-evaluate teacher privileges on every request; never trust the client or a saved role.
  return {sub:sub,email:email,name:name,teacher:sessionTeacher_(email)};
}
function sessionIssue_(b,u) {
  const digest=sessionDigest_(b.newSessionToken);
  if (!u || !/^[0-9]{1,64}$/.test(String(u.sub)) || typeof u.email!=='string') fail_('AUTH_FAILED');
  const email=u.email.trim().toLowerCase();
  const name=String(u.name||'Scholar').slice(0,200);
  return sessionWithLock_(s=>{
    const now=Date.now(), rows=sessionRows_(s);
    // Reuse expired/revoked rows instead of allowing unbounded storage.
    const existing=rows.findIndex(r=>r[0]===digest);
    if(existing>=0) fail_('SESSION_TOKEN_REUSED');
    const reusable=rows.findIndex(r=>!sessionActive_(r,now));
    if(reusable<0 && rows.length>=10000) fail_('SESSION_CAPACITY');
    const data=[digest,'g:'+String(u.sub),'e:'+email,
      'n:'+Utilities.base64EncodeWebSafe(name,Utilities.Charset.UTF_8),now,now,'active'];
    if(reusable>=0) s.getRange(reusable+2,1,1,7).setValues([data]);
    else s.appendRow(data);
    SpreadsheetApp.flush();
    return {ok:true,email:email,name:name,teacher:sessionTeacher_(email)};
  });
}
function sessionRead_(token,logout) {
  const digest=sessionDigest_(token);
  return sessionWithLock_(s=>{
    const rows=sessionRows_(s), index=rows.findIndex(r=>r[0]===digest);
    if(index<0) {
      if(logout)return {ok:true};
      fail_('SESSION_INVALID');
    }
    const row=rows[index], now=Date.now();
    if(logout) {
      s.getRange(index+2,7,1,1).setValues([['revoked']]);
      SpreadsheetApp.flush();
      return {ok:true};
    }
    if(!sessionActive_(row,now)) fail_('SESSION_INVALID');
    const u=sessionIdentity_(row);
    // Renew activity at most once per day to minimize write load.
    if(now-row[5]>=24*60*60*1000) {
      s.getRange(index+2,6,1,1).setValues([[now]]);
      SpreadsheetApp.flush();
    }
    return u;
  });
}
function sessionDispatch_(b) {
  // No fallback to a Google token when a supplied session is invalid.
  if(b.action==='session_issue') {
    if(Object.prototype.hasOwnProperty.call(b,'sessionToken')) fail_('INVALID_REQUEST');
    return sessionIssue_(b,auth_(b));
  }
  if(Object.prototype.hasOwnProperty.call(b,'sessionToken')) {
    if(b.action==='session_logout') return sessionRead_(b.sessionToken,true);
    const u=sessionRead_(b.sessionToken,false);
    if(b.action==='session_check') return {ok:true,email:u.email,name:u.name,teacher:u.teacher};
    return dispatch_(b,u);
  }
  if(b.action==='session_check'||b.action==='session_logout') fail_('SESSION_INVALID');
  // Backwards compatibility for already-installed V2 APKs.
  return dispatch_(b,auth_(b));
}
