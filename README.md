# Home Science with Simmee

Flutter student learning app and separate teacher administration app. The canonical Dart source lives in `lib/`; do not create nested copies.

## Build and validation

Use Flutter **3.50.2**, Java 17 and the Android SDK. The GitHub Actions workflows currently generate the Android host project, apply legacy source integration scripts, fetch dependencies, run Flutter analysis and unit tests, and build APKs. Android hosts are now generated in a temporary directory without deleting tracked source files. Validation runs upload a generated-project artifact (without signing keys or local Android settings) containing the resolved lockfile, generated Android project and integrated source. Review and commit the generated files before removing the legacy integration steps. Avoid running flutter create over the source tree manually.

Open a pull request targeting main for both validation builds. Download the student-validation-apk and teacher-validation-apk artifacts from the corresponding Actions runs. These are test builds, not upgrade-compatible releases. Do not distribute them to existing users. Review analysis failures before merging.

## Release identity and versioning

Student app ID: com.homescibloom.homesci_bloom_net. Teacher app ID: com.simmeeteacher.homesci_bloom_net. Keep these IDs unchanged. Student release tag and installed version use 6.2.<workflow run number>; teacher uses 3.0.<workflow run number>. Verify the next build number is higher than existing installed versions. Publish only from main. Set cloud appConfig.latestAppVersion to the full numeric student release version only after its APK is published. Updates use the exact student APK asset URL, not the mixed releases page.

## Preserve existing signing keys before merging

Recover the original keystore used to sign each existing distributed APK from a secure backup or the existing trusted build environment. Never create a replacement key for the same installed app. Verify the SHA-256 certificate digest using Android SDK apksigner verify --print-certs on the original published APK. Confirm each recovered keystore matches that digest.

In GitHub repository Settings > Secrets and variables > Actions, securely configure:
- STUDENT_LEGACY_KEYSTORE_BASE64 and STUDENT_APK_CERT_SHA256
- TEACHER_LEGACY_KEYSTORE_BASE64 and TEACHER_APK_CERT_SHA256

The current legacy signing setup expects alias androiddebugkey and the original debug keystore password. Base64 is an encoding, not encryption; store the encoded key only in encrypted Actions secrets, never commit it or paste it into chat. Maintain a separate encrypted offline backup. If a key is unavailable or differs from the existing APK certificate, stop and investigate; users cannot normally install an update signed with another key. Because the previous signing cache may have been accessible to untrusted builds, evaluate key compromise and migration options before distributing releases. Do not assume legacy debug signing provides production-grade security.

Main builds fail closed if the original key or expected certificate is missing. The final APK certificate is checked again before publishing. PR builds use temporary signing keys and do not publish releases.

## Pending work

Track Android host scaffolding, lockfile, removal of build-time source rewrites, verification of restored Android lint checks, authentication, payment authorization and cloud synchronization separately. A successful APK build is not proof of runtime security or correctness.

## Student authentication and privacy migration

Configure a Google OAuth Web client ID as the repository Actions variable GOOGLE_SERVER_CLIENT_ID. Register the Android package and matching signing SHA fingerprints in Google Cloud; configure the consent screen. For local builds pass --dart-define=GOOGLE_SERVER_CLIENT_ID=<your web client ID>. The app no longer accepts manually typed email or a stored email as login. A fresh Google sign-in is required after cold launch. Previous unscoped learning data is retained but not exposed or assigned to a new account, because ownership cannot be established. Existing local entitlements are not trusted; paid purchases and premium grants are temporarily blocked in this branch until verified backend authorization is implemented. Do not deploy this migration to paying students without a tested recovery and entitlement restoration plan.

Server work remaining: verify Google ID tokens against expected audience, issuer, expiry and subject; derive identity from verified tokens rather than email in request bodies; authorize all private operations and entitlements; return authoritative grants including revocations; migrate protected content to private storage with server-enforced access; implement verified server-side deletion and document retention. Never send tokens to a URL supplied by public remote configuration. This repository does not contain the backend; no server fix is claimed.

## Payment service requirements (not yet connected)

Purchases, direct UPI launches and payment-help transmission through the unauthenticated doubt API are disabled. Public syllabus JSON supplies catalogue metadata only; do not publish paid content or private PDF URLs in that JSON. Unknown packs require a productId, title and positive integer priceAmount. Existing empty catalogue data is not invented or marked available.

Before enabling payment, implement a trusted authenticated backend: server-created order with verified payee and price; verify actual bank/provider settlement; globally unique transaction reference constraint and durable idempotency key per order; return the same order ID in acknowledgement after persistence; distinguish submitted, verified, rejected, refunded and revoked status; obtain current entitlements on resume and enforce them server-side for every private content request. Use short-lived authenticated PDF links on explicitly allowlisted hosts. Do not treat a valid 12-digit reference or launching a UPI app as evidence of payment. The client OrderSubmissionGuard is tested in isolation, not a deployed order service; production needs persistent retry IDs and backend uniqueness. Existing purchasers require a verified restoration path. No private content is cached without a secure storage and expiry policy.

## Teacher administration migration

Teacher editor requires a fresh GitHub repository credential with push permission and a successful latest-content read before opening. Tokens are session-memory only; revoke/rotate credentials previously stored in plaintext. This is GitHub authorization for content editing, not teacher identity verification for student records. Legacy teacher PIN tabs are disabled; rotate the old backend PIN and replace PIN authorization on the server. Publishing requires the draft's original SHA, explicit review, local backup and a matching GitHub conditional write. A stale draft is retained for manual reconciliation; export recovery before editing. Private premium materials must not be published to public JSON. Local backups are on the device, not a disaster-recovery backup; keep a secure separate copy. Never merge or distribute until validation and backend integration are complete.

The teacher Doubts and Students tabs now live directly in source; the teacher build no longer rewrites Dart to insert them. Both are deliberately blocked until secure backend authorization is available.

## MCQ and online-service safety

Teacher editors can add/edit/delete bilingual MCQs and premium mock drafts locally. Exact normalized duplicate questions with the same options (regardless of ordering) are skipped; semantic duplicates still need editorial review. Premium drafts cannot publish publicly. PDF text extraction runs in a background isolate and has a 20 MB limit; image-only scans require OCR separately. YouTube input accepts only valid-format IDs or recognized HTTPS YouTube URLs; video existence is not verified.

Legacy doubt and leaderboard network requests are blocked at the API boundary. Service-unavailable states are distinct from empty histories. Backend integration must verify student and teacher tokens, restrict topic histories to stable IDs, rate-limit AI requests, issue server-owned test attempts, score against authoritative answer keys, prevent repeated submissions and implement audited grant/revoke actions. No production backend is included, so these functions remain unavailable rather than trusting email, PIN or client scores.

## Educational content integrity

The 13 existing app sections are an internal study organization, not the official UGC NET Home Science (code 12) ten-unit structure. Refer to https://www.ugcnetonline.in/syllabus-new.php and map every topic to the official syllabus before claiming complete coverage. IDs remain unchanged. Removed bundled synthetic PYQs, generic mock templates and placeholder YouTube IDs. Retained two substantive Food Groups practice questions; no claim of official provenance. Detailed notes and Hindi translations must be supplied by the educator. Three known test-note entries and one test MCQ were cleared in the branch JSON; runtime also filters these exact legacy entries from main. Cloud topic overlay preserves existing nonempty content on absent/empty fields, allows explicit clearFields, and supports new topic IDs with a valid internal unitNumber. The old workflow content-cache rewrite is removed; persistent cache migration is still pending. PYQ session month/year and sourceReference are mandatory metadata, but genuine source verification is still an editorial obligation. Plain-text parser rejects missing answers/options and matching/assertion formats requiring structured JSON. Structured JSON retains supported types; other formats need further renderer work. No verified PYQs or notes were fabricated.

## Practice test integrity

Each started attempt freezes its question list. Practice timer defaults to 72 seconds per question (configurable per widget, not an official standalone Paper 2 duration); wall deadline and monotonic elapsed time are checked after foreground resume. Correct answers earn two marks; wrong and omitted earn zero, and omissions do not enter the mistake bank. Daily completion follows submission instead of score. Grand mock titles reflect the actual pool size. Local result saves are not transactional across two preference keys; process-death recovery and secure premium mistake history remain pending. Image-only PDF import reports the need for OCR but has no built-in OCR engine. Verify timer and layout on real Android, including background/resume. Lecture source now directly contains the previously injected AI sheet, question palette and responsive wrapper. Global duration rewriting was removed. Reduced motion is handled in the major repeating animations; a full accessibility audit remains outstanding.

## Unified cloud and adaptive layout

One public snapshot supplies app configuration, syllabus and metadata-only premium catalogue. A single in-flight HTTPS request to the fixed repository path validates schema, question fields and duplicate IDs, strips unsafe service destinations/private premium payloads, prepares all controllers, then applies and caches the snapshot. The last validated public cache can load before network refresh. Errors and stale timestamps are visible; successful downloads do not imply backend health. Omission reverts to bundled baseline or removes cloud-only topics; explicit clearFields clears bundled content. Old split cache keys are no longer used. Student registration, payments and cross-device progress remain disabled/not implemented pending verified backend identity. The app preserves native system text scaling, stable navigation IDs and adaptive narrow-window layout. Dark mode improvements cover main navigation and core study controls; authored HTML retains its light canvas to preserve contrast. Full accessibility, translation and device testing remain required. Both APK workflows now use canonical Dart without build-time source rewrites (Android host generation and resource setup remain).

## Optional study reminders

Notifications are opt-in, request permission only on explicit enable, use IDs 100–105 for feature-specific cleanup, verify scheduled IDs and show failures. Four daytime reminders are scheduled at 6, 10, 14 and 18 IST; device timezone support remains pending. No rescheduling on pause. Sign-out disables reminders. Student build manifest includes scheduled notification receivers and boot permissions; verify on physical Android after reboot and permission changes. Removed score-gated five-star solicitation.

## Web editor draft protection

Load a complete live document before editing; configuration and unknown root fields are preserved. Browser drafts are not a reliable backup: download private draft backups and retain them securely. Old unversioned and invalid saved records can be downloaded for recovery, not silently merged. Public exports compare the live raw document to the original baseline, validate the candidate and require explicit review. A standalone imported JSON without a recorded baseline cannot be exported publicly. Paid material is preserved in private backups but blocked from public export. Preview uses a restricted HTML allowlist; exported public notes/custom-tab HTML is sanitized, which can remove external media and advanced styling. The editor does not publish directly; manual upload after export can still race with newer changes. Use a version-checked publisher and reconcile conflicts. JavaScript syntax CI is not a browser/security test.

## Permanent Android hosts and reproducible builds (supersedes temporary-host instructions)

Both inspected hosts are tracked: `android/` is the student application, `android_teacher/` is the teacher application. The checked-in `pubspec.lock`, Gradle 9.5.0 wrappers, assets and Flutter metadata were recovered from the successful student and teacher validation runs at commit 75db5c8. Their lockfiles were byte-identical. No generated Java registrant, machine-local properties, signing keys, Gradle caches or build outputs were imported. The student manifest includes the later scheduled notification receivers. The temporary migration workflow has been removed; its script remains as provenance only.

Use Flutter 3.50.2 and Java 17. Run `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings`, `flutter test --no-pub`, then `flutter build apk --release --no-pub` for student validation (add the Google OAuth dart-define when configured). The SDK constraints match the recovered lockfile. For teacher validation use a separate disposable clone, move its student `android` directory out of the clone, copy `android_teacher` to `android`, then build with `-t lib/teacher_admin_app.dart`. Do not commit the temporary swap. CI follows this approach and checks application IDs and unchanged dependency manifests; it does not regenerate either host or rewrite Dart. Gradle caching reduces repeated network downloads, but repository availability and Android SDK installation still affect builds. PR builds have read-only repository permissions; the separate main-only publish job has write access only after a certificate-verified release candidate is uploaded. Original release signing secrets and runtime validation remain required.
