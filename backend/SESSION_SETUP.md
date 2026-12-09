# Persistent session staging integration

Do not replace your existing Code.gs. The deployed source is not available in this repo. Back up the staging Apps Script project first.
1. In Simmee Secure Backend V2 add a Script file named PersistentSessionV1. Paste the entire persistent_session_v1.gs module.
2. In Code.gs, find the existing authenticated dispatch call inside doPost. Change only:
   return jsonOut(dispatch_(b,auth_(b)));
   to:
   return jsonOut(sessionDispatch_(b));
   Match the actual variable names in your deployed code. Preserve the request-size/JSON checks, try/catch, doGet, auth_ and dispatch_ definitions. If your actual code differs, inspect it before changing anything.
3. Save. Deploy > Manage deployments > edit the existing STAGING deployment > New version > Deploy. Keep the same /exec URL. No additional script properties needed. The existing TEACHER_EMAILS and SPREADSHEET_ID properties are reused.
4. Install the new staging APKs over the old apps. First sign-in is required once to migrate. AppSessionsV1 is created by the first verified login; do not share that spreadsheet or expose session digests. Never log raw requests or session tokens. Old APKs still use their existing verified Google ID-token path.
5. Test student and teacher: initial explicit Google login, close from recents, reopen, restart, install an update, sign out, reopen. Also check offline restart shows retry, not an account popup. Verify unauthorized Google accounts still cannot open teacher screens.
Session credentials are random 256-bit values, encrypted on the phone, and only their hashes are stored in the private database. They expire after 90 days of inactivity or 365 days from issuance. Existing teacher allowlist is checked on every request. An operator can revoke a session by setting its Status cell to revoked. Online logout revokes the server record, offline logout removes the local credential but server revocation is best effort. The existing Google tokeninfo verifier remains staging-only, and removing a Google account or revoking consent does not instantly revoke these independent app sessions; revoke the relevant server session as well. Do not use for production without a proper production identity/session service, abuse limits, revocation monitoring and security review. Uninstall/clear data/signing-key changes can require sign-in. Existing progress, drafts, payment and exam logic are not replaced.
