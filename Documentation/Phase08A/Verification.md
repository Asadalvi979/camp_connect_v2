# Phase 08.1 local verification

| Check | Status | Exit | Actual result |
|---|---|---:|---|
| Locked Flutter packages | Passed | 0 | Existing lockfile, offline. |
| Flutter static analysis | Passed | 0 | No issues. |
| Flutter tests | Passed | 0 | 116 passed (Phase 08 baseline 112). |
| Embedded backend | Passed | 0 | 26 tests in 17 files (baseline 21 in 16). |
| Chrome SQLite | Passed | 0 | 11 checks or groups passed. |
| Standard service suite | Passed | 0 | 14 checks or groups passed. |
| Canonical identity and release | Passed | 0 | 9 checks or groups passed. |
| Drafts and trusted receipts | Passed | 0 | 17 checks or groups passed. |
| Account and profile workflows | Passed | 0 | 7 checks or groups passed. |
| Academic catalog | Passed | 0 | 5 checks or groups passed. |
| Structured CMS, real Auth/Edge/SQL | Passed | 0 | 4 checks or groups passed. |
| Forward migration | Passed | 0 | Existing named stack reconciled through 009. |
| Historical migration | Passed | 0 | Seven UUIDs: one canonical, two noncanonical owned claims, four unresolved records. No invented origin rows. Nine related/audit records preserved. |
| Fresh reconstruction | Passed | 0 | Rebuilt from historical migrations through 009. |
| Web debug build | Passed | 0 | Production Flutter entry with local loopback manifest. |
| Linux debug build | Passed | 0 | x64 bundle. |
| Android debug build | Passed | 0 | APK with emulator manifest. |
| Independent FR-111 service gate | Failed | 1 | Positive owner control passed; six row/object denial checks failed. |
| Embedded architecture gate | Failed | 1 | R1 failed; R3 passed. |

## Commands and boundaries

The service and fixture workspace was `campconnect-p03-d1a4f69b1c3bec63`. Historical rehearsal used `campconnect-p03-fefb7beccaf7ae7a`. Empty reconstruction used `campconnect-p03-9b467a95890f4b8f`. All three used local synthetic data.

```sh
flutter pub get --offline --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=2 --reporter expanded
npm test --prefix supabase
node supabase/integration/architecture-gates.mjs
CHROME_EXECUTABLE=/opt/google/chrome/chrome node tools/phase05_browser.mjs
python3 tools/phase03.py prepare
python3 tools/phase03.py prepare-legacy
python3 tools/phase03.py start "$STACK"
python3 tools/phase03.py manifest "$STACK"
python3 tools/phase03.py manifest "$STACK" --emulator
python3 tools/phase03.py migrate "$STACK"
python3 tools/phase03.py stage-migrations "$STACK"
python3 tools/phase03.py migrate "$STACK"
python3 tools/phase03.py integration "$STACK"
python3 tools/phase03.py identity "$STACK"
python3 tools/phase03.py drafts "$STACK"
python3 tools/phase03.py profiles "$STACK"
python3 tools/phase03.py catalog "$STACK"
python3 tools/phase03.py cms "$STACK"
python3 tools/phase03.py acceptance "$STACK"
python3 tools/phase03.py rehearse "$HISTORICAL_STACK"
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase08a-web --dart-define-from-file=.phase03/"$STACK"/test.json
flutter build linux --debug --no-pub --dart-define-from-file=.phase03/"$STACK"/test.json
flutter build apk --debug --no-pub --dart-define-from-file=.phase03/"$STACK"/test-android.json
node tools/phase07_ui.cjs "$STACK" cms-student
node tools/phase07_ui.cjs "$STACK" cms-alumni
node tools/phase07_ui.cjs "$STACK" cms-admin
node tools/phase07_ui.cjs "$STACK" cms-owner
node tools/phase07_ui.cjs "$STACK" cms-duplicate
python3 tools/phase03.py stop "$STACK"
```

The first compact 200% Flutter test attempted to tap a scrolled-off session option. The test now scrolls the real dropdown list before selection. The first production capture also revealed a degree/session dialog losing its result when the viewport crossed a breakpoint. The final layout keeps the picker mounted. A regression test opens a degree dialog on desktop, resizes to mobile, picks the degree and verifies the selected CMS code. Initial analysis reported three unbraced statements; final analysis used the same rules. Chrome SQLite checks used a persistent browser profile. Native compilation did not exercise an actual handset or desktop session.

The real duplicate signup returned HTTP 500. The Dart Auth SDK exposed its status but omitted the provider's error code. After the registration handler was updated, browser automation verified the failure and captured visible feedback on desktop and mobile. An earlier browser diagnostic included a disposable fixture password. The saved diagnostic was sanitized and form-content logging was removed. Before shutdown the shared password was rotated for all 29 matching Auth fixtures and the local Admin fixture's new password hash was verified.
