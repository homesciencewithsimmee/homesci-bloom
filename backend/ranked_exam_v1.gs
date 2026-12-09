// Additive staging module. Call rankedDispatch_(b, u) only AFTER existing auth.
// No client-reported marks are trusted. Never publish the private question bank.
const RANKED_HEADERS_V1 = ['ExamKey','Owner','AttemptID','StartedMs','DeadlineMs','Status','Marks','MaxMarks','FinishedMs'];
function rankedError_(code) { return {ok:false,error:code}; }
function rankedExam_() {
  const raw = PropertiesService.getScriptProperties().getProperty('RANKED_EXAM_JSON');
  if (!raw) return null;
  const e = JSON.parse(raw);
  if (!e || typeof e.id !== 'string' || !/^[a-zA-Z0-9_-]{1,80}$/.test(e.id) ||
      typeof e.title !== 'string' || !e.title.trim() || e.title.length > 160 ||
      !Array.isArray(e.questions) || e.questions.length < 2 || e.questions.length > 100)
    throw Error('Invalid ranked exam configuration');
  const stems = new Set();
  const questions = e.questions.map(q => {
    if (!q || typeof q.question !== 'string' || !q.question.trim() || q.question.length > 1500 ||
        !Array.isArray(q.options) || q.options.length !== 4 ||
        q.options.some(x => typeof x !== 'string' || !x.trim() || x.length > 500) ||
        new Set(q.options.map(x=>x.trim().toLowerCase())).size !== 4 ||
        !Number.isInteger(q.correctIndex) || q.correctIndex < 0 || q.correctIndex > 3)
      throw Error('Invalid ranked question');
    const stem = q.question.trim().toLowerCase().replace(/\s+/g,' ');
    if (stems.has(stem)) throw Error('Duplicate ranked question');
    stems.add(stem);
    return {question:q.question.trim(),options:q.options.map(x=>x.trim()),correctIndex:q.correctIndex};
  });
  const duration = questions.length * 60;
  const content = JSON.stringify({id:e.id,title:e.title.trim(),duration:duration,questions:questions});
  // Every edit creates a new cohort; scores from different exams never mix.
  const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, content, Utilities.Charset.UTF_8)
    .map(x => ('0' + (x & 255).toString(16)).slice(-2)).join('');
  return {key:'exam_'+digest,title:e.title.trim(),duration:duration,questions:questions};
}
function rankedSheet_() {
  const id = PropertiesService.getScriptProperties().getProperty('SPREADSHEET_ID');
  if (!id) throw Error('Missing staging database');
  const ss=SpreadsheetApp.openById(id);
  let s=ss.getSheetByName('RankedAttemptsV1');
  if (!s) s=ss.insertSheet('RankedAttemptsV1');
  if (!s.getLastRow()) s.appendRow(RANKED_HEADERS_V1);
  const header=s.getRange(1,1,1,RANKED_HEADERS_V1.length).getValues()[0];
  if (header.some((x,i)=>x!==RANKED_HEADERS_V1[i])) throw Error('Unexpected ranked sheet schema');
  if (s.getLastRow()>5001) throw Error('Pilot ranked capacity reached');
  return s;
}
function rankedRows_(s,e) {
  if (s.getLastRow()<2) return [];
  return s.getRange(2,1,s.getLastRow()-1,RANKED_HEADERS_V1.length).getValues()
    .map((v,i)=>({v:v,row:i+2})).filter(x=>x.v[0]===e.key);
}
function rankedStats_(rows,owner,maxMarks) {
  const completed=rows.filter(x=>x.v[5]==='submitted' &&
      Number.isInteger(x.v[6]) && x.v[6]>=0 && x.v[6]<=maxMarks && x.v[7]===maxMarks);
  completed.sort((a,b)=>b.v[6]-a.v[6] || String(a.v[2]).localeCompare(String(b.v[2])));
  const n=completed.length;
  let previous=null,rank=0;
  const entries=completed.map((x,i)=>{
    const marks=x.v[6];
    if (marks!==previous) rank=i+1;
    previous=marks;
    return {alias:'Learner '+String(x.v[2]).slice(0,8).toUpperCase(),marks:marks,maxMarks:maxMarks,
      rank:rank, isMe:x.v[1]===owner,
      percentile:Math.round(10000*completed.filter(y=>y.v[6]<marks).length/n)/100};
  });
  return {participants:n,entries:entries.slice(0,20),myResult:entries.find(x=>x.isMe)||null};
}
function rankedDispatch_(b,u) {
  if (!u || typeof u.sub!=='string' || !/^[0-9]{1,64}$/.test(u.sub)) return rankedError_('AUTH_FAILED');
  if (!['ranked_info','ranked_start','ranked_submit'].includes(b.action)) return rankedError_('UNKNOWN_ACTION');
  const owner='g:'+u.sub;
  const lock=LockService.getScriptLock();
  if (!lock.tryLock(10000)) return rankedError_('BUSY_RETRY');
  try {
    const exam=rankedExam_();
    if (!exam) return rankedError_('RANKED_NOT_CONFIGURED');
    const s=rankedSheet_(),rows=rankedRows_(s,exam);
    const my=rows.find(x=>x.v[1]===owner);
    const now=Date.now(),max=exam.questions.length*2;
    if (b.action==='ranked_info') {
      const status=!my?'not_started':my.v[5]==='submitted'?'submitted':
        now>Number(my.v[4])+10000?'expired':'in_progress';
      return Object.assign({ok:true,examKey:exam.key,title:exam.title,questionCount:exam.questions.length,
        durationSeconds:exam.duration,myStatus:status},rankedStats_(rows,owner,max));
    }
    // A changed question bank invalidates stale clients, rather than mixing scores.
    if (b.examKey!==exam.key) return rankedError_('EXAM_CHANGED');
    if (b.action==='ranked_start') {
      if (my && my.v[5]==='submitted') return rankedError_('ALREADY_SUBMITTED');
      if (my && now>Number(my.v[4])) return rankedError_('TIME_EXPIRED');
      if (!my && s.getLastRow()>=5001) return rankedError_('RANKED_CAPACITY');
      const a=my?my.v:[exam.key,owner,Utilities.getUuid(),now,now+exam.duration*1000,'started','','',''];
      if (!my) {s.appendRow(a);SpreadsheetApp.flush();}
      return {ok:true,examKey:exam.key,attemptId:a[2],deadlineMs:Number(a[4]),serverNowMs:now,
        questions:exam.questions.map(q=>({question:q.question,options:q.options}))};
    }
    if (!my || b.attemptId!==my.v[2]) return rankedError_('ATTEMPT_NOT_FOUND');
    // Idempotent receipt: a network retry cannot submit or rank twice.
    if (my.v[5]==='submitted') return Object.assign({ok:true},rankedStats_(rows,owner,max));
    // Ten seconds of transport grace, not a client-controlled timer.
    if (now>Number(my.v[4])+10000) return rankedError_('TIME_EXPIRED');
    if (!Array.isArray(b.answers) || b.answers.length!==exam.questions.length ||
        b.answers.some(x=>!Number.isInteger(x)||x<-1||x>3)) return rankedError_('INVALID_ANSWERS');
    const marks=exam.questions.reduce((sum,q,i)=>sum+(b.answers[i]===q.correctIndex?2:0),0);
    s.getRange(my.row,6,1,4).setValues([['submitted',marks,max,now]]);
    SpreadsheetApp.flush();
    my.v.splice(5,4,'submitted',marks,max,now);
    return Object.assign({ok:true},rankedStats_(rows,owner,max));
  } finally { lock.releaseLock(); }
}
