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
