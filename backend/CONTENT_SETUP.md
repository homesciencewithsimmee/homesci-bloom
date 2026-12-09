# Staging free-content publishing setup (not production)
Keep the previous staging deployment and spreadsheet. Back up all existing script files, and do not delete or replace the original Code.gs. The deployed script is not directly accessible from this repository.
1. Create a new **private, unshared** Google Drive folder in the script owner's account (not a shared drive). In Apps Script Project Settings → Script properties add STAGING_CONTENT_FOLDER_ID with that folder's ID. Never share this folder.
2. Add a new Script file named StagingContentV1 and paste the entire staging_content_v1.gs module.
3. In your existing persistent-session module (or the session code appended to Code.gs), inside sessionDispatch_(b), find the authenticated session branch after const u=sessionRead_(b.sessionToken,false); and after session_check handling, immediately before return dispatch_(b,u); insert:
```js
if (['content_manifest_v1','content_get_v1','content_publish_v1','content_restore_v1'].includes(b.action)) return contentDispatchV1_(b,u);
```
Do not route these actions through unauthenticated code. Leave Google authentication and all other dispatch branches untouched.
4. In existing doPost, preserve JSON parsing, catch and validation. If the raw body limit is 30000, raise only the initial hard cap to 3000000 characters, then immediately after parsing and object validation, before sessionDispatch_(b), insert:
```js
if(raw.length>30000 && (b.action!=='content_publish_v1' || !Object.prototype.hasOwnProperty.call(b,'sessionToken'))) fail_('INVALID_REQUEST');
```
The module independently enforces 2 MiB/topic and 8 MiB aggregate UTF-8 storage. Do not remove the existing validation. If the deployed variable names differ, match them. Do not log raw requests.
5. Save, authorize Drive access as script owner if prompted, and edit the existing **staging** deployment to a new version (same /exec URL). Keep production unchanged.
6. Install both staging APKs as updates. Teacher: choose a topic, upload a small lecture and bilingual questions, publish selected free topic. Student: refresh content after login or restart, open same topic. Remove a draft bank and publish again. Test restore previous published version. Test nonteacher publish/restore rejection, stale revision conflict, offline retention, and no changes to production GitHub or premium content.
The pilot stores immutable private Drive snapshots and a revision pointer per topic, with one-click previous-version rollback. It does not publish premium content, ranked exams or student records. Existing public GitHub content stays untouched. Storage limits are intentionally lower than local draft capacity; do not publish huge image banks until scalable storage is implemented. Old snapshots are retained and require owner-managed cleanup. The existing staging authentication is not production-ready. Do not enable production distribution without a separate security review.
