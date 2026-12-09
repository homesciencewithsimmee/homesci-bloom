# Secure authentication and backend restoration

The production Apps Script project has not been inspected or modified. Do not enable production releases yet.

## Google OAuth setup

1. Open https://console.cloud.google.com/auth/clients in the Google Cloud project that owns the application. Check OAuth audience, consent configuration and test users.
2. Create or locate the Web application OAuth client. Set its client ID (not secret) as repository Actions variable GOOGLE_SERVER_CLIENT_ID at https://github.com/homesciencewithsimmee/homesci-bloom/settings/variables/actions.
3. Register Android OAuth client package com.homescibloom.homesci_bloom_net with the actual signing certificate SHA-1. The teacher package is com.simmeeteacher.homesci_bloom_net. Register a separate development certificate for testing; never send production keys to PR builds.
4. PR validation APKs can have different ephemeral signing certificates on each build. The new workflow prints only public certificate fingerprints. For repeatable local login tests use a dedicated development key. Inspect a known APK with apksigner verify --print-certs path/to/app.apk.
5. Test login, cancel/retry, account switching, sign-out and relaunch. Current app requires fresh sign-in after cold launch. SDK sign-in is not server authorization.

References: https://pub.dev/packages/google_sign_in_android and https://developers.google.com/identity/sign-in/android/backend-auth.

## Retrieve backend safely

Open https://script.google.com/home and locate the backend (possibly Extensions > Apps Script in its linked Sheet). Export every .gs file and appsscript.json into a private source archive with credentials redacted. Include anonymized sheet column names, no student records, transaction references, API keys, GitHub tokens, client secrets or private keys. The deployed /exec URL is not source-code access. Preserve current deployed version and back up existing data privately; use a separate test deployment.

## Backend acceptance requirements

- Identity: verify token signature, audience, issuer, expiry and Google subject using a production-supported verifier. Enforce verified email policy and derive account identity and teacher role server-side. Reject email/PIN-only requests. Never log tokens or accept destinations from public syllabus configuration.
- Student registration and progress: verified account ownership, safe migration of legacy records, revisioned sync and conflict handling.
- Payments: server-owned order ID, product, payee and price; actual settlement verification; unique provider transaction reference; persistent idempotency; pending, verified, rejected, refunded and revoked states.
- Entitlements: account-bound grants, revocations and private storage with authenticated access. Reconcile existing verified purchases before enabling checkout.
- AI: authenticated per-student quotas, rate limits, server-held API keys, stable topic IDs, truthful errors and private histories.
- Teacher: verified role, scoped permissions, audited grant/revoke and replies.
- Leaderboard: server-issued attempt IDs, authoritative scoring, replay prevention and minimal display data.
- Deletion: verified server-side deletion and documented retention.

Test wrong audience, expired/invalid token, cross-account access, unauthorized teacher, duplicated transaction, revoked grant, concurrent edits, unavailable services and Android login.

## Release safety

Student and teacher production jobs require the respective repository variables STUDENT_PRODUCTION_RELEASE_READY and TEACHER_PRODUCTION_RELEASE_READY to equal true, plus original signing key and certificate requirements. Keep both unset until backend and device testing passes. These manual gates are not proof of security. Student publishing also requires a valid-format web OAuth client ID. PR validation builds do not require the production flags. No backend deployment performed.

## Dedicated student development APK

Non-production student builds now use package com.homescibloom.homesci_bloom_net.dev and launcher label Simmee Student (Dev). The production application ID and signing gates are unchanged. This lets the development app coexist with the production installation. Its app data is separate.

Create a new Android OAuth client in the same Google Cloud project, with the development package name and certificate SHA-1 C5:FA:34:6E:62:22:B7:C5:B4:DD:54:B9:9C:8F:5D:B1:B4:99:F3:56. Keep existing student and teacher clients unchanged. The development certificate SHA-256 is 0C:27:44:AB:C9:96:98:FB:D1:18:FA:1A:90:15:6D:B8:9D:86:2C:4C:FF:CD:DF:BE:74:AD:0B:9B:9B:CF:DC:DB.

Owner must set the private repository Actions secret STUDENT_DEV_KEYSTORE_BASE64 using the generated development-only key. Never commit the key or secret value, share it in chat, use it for production or give access to untrusted contributors. The key uses Android debug alias and password for the isolated validation app only. Keep a private backup. The secret is used only for same-repository repair-branch PRs or manual dispatch of that branch; other validation builds remain ephemeral. A missing secret permits compilation but not repeatable Google login testing. With the secret set, the workflow checks both the restored certificate and final APK certificate against the pinned fingerprint and verifies the development application ID. Run the Student APK workflow manually on fix/study-buddy-build-blocker after setting the secret and registering OAuth. Do not run main or enable production release flags. Google sign-in remains untested until installed on Android.
