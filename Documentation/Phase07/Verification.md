# Phase 07 verification record

Tests used synthetic identities, loopback services and the Flutter production entry in `lib/main.dart`. The production repository stayed on its existing branch with its index untouched.

## Environment and outcomes

| Check | Actual result | Exit |
|---|---|---:|
| Locked Flutter resolution | `Got dependencies!` with the existing lockfile and offline cache | 0 |
| Starting Flutter analysis and tests | No issues, 99 tests passed | 0 |
| Final Flutter analysis | No issues | 0 |
| Final Flutter tests | 104 passed. Five Phase 07 widget tests are additional to the 99 baseline tests. Two older registration assertions were revised for F01/FR-092. | 0 |
| Embedded backend, before / after | 14 test files before. 15 test files and 17 passing tests after adding three Phase 07 tests. | 0 |
| Chrome SQLite suite | 11 checks passed, including restart, unsupported worker, denied IndexedDB and clearing device data. | 0 |
| Standard local integration | 14 passed on the final stack after restart. Two earlier runs each passed 13 and failed the Realtime private-topic check. | 1, 1, then 0 |
| Disposable harness unit tests | 3 passed for the local guard and configuration checks. | 0 |
| Final service health | 8 positive checks, including Auth, PostgreSQL, Storage, Edge, Mailpit and a connected Realtime socket | 0 |
| Phase 04 real identity suite | All 9 passed, including serialized CMS reservation and the restored claim-release transition. | 0 |
| Phase 05 real receipts | All 17 passed, including stale-epoch denial, retry and owner isolation. | 0 |
| Phase 07 real accounts, REST, Edge and Storage | All 7 groups passed. Covered real F01/F02 signup, applicant isolation, assigned/unassigned reviewer contrast, protected corrections, private file ownership and byte reads, closed-case denial, profile privacy, photo cleanup, idempotent deletion, graduation and prepared rendering fixtures. | 0 |
| Actual Auth expiry | A signup code was rejected after the configured five minutes. | 0 |
| Extended Auth/Mailpit sequence | 3 groups passed for superseded signup code, password replacement and old credential denial, expired/replayed recovery and same-UID reset. | 0 |
| Applicant decision mail | 6 final-stack notices delivered into Mailpit. Separate run delivered 9, then 0 on replay. | 0 |
| Clean and legacy migration verification | All seven chronological project migrations reconstructed, including the three new forward migrations. Two rehearsal stages passed on the final disposable legacy copy. | 0 |
| Independent SRS gates | FR-111 / R1 failed. Canonical Student role gate passed. | 1 |
| Android debug | Built `build/app/outputs/flutter-apk/app-debug.apk` | 0 |
| Linux debug | Built `build/linux/x64/debug/bundle/camp_connect_v2` | 0 |
| Web debug | Built `build/phase07-web` with local CanvasKit assets. Chrome rendered the production entry. | 0 |
| Architecture diagram | Archify validated and rendered `account-access.html` after adjusting a diagram-label overlap. | 0 |

The Realtime recheck used one running native disposable stack. Health, the standard integration matrix and account-specific checks then passed. The successful configuration is reproducible. The cause of the earlier timeouts remains unconfirmed. A separate initial regression in the embedded demo seed was fixed by making the fixture update the already-created projection. A CMS-release regression returned HTTP 403 on an intermediate stack. The forward migration in §18 of the report restored the protected projection guarantee. The independent R1 failure was preserved throughout.

## Named local environments

- `campconnect-p03-bf9d162aaba9d5a6` was the pre-change baseline.
- `campconnect-p03-79aaaaa91f425c34` exercised the first candidate, the ordinary Auth/identity/receipt suites and the real signup expiry window. `campconnect-p03-9db1cc9a36ec5652` rehearsed the first legacy cutover.
- `campconnect-p03-806e4331bd828a51` exercised the forward claim-release correction, secure two-mailbox graduation, recovery policy sequence and the first UI captures. `campconnect-p03-b323068e6e8d94c1` and `campconnect-p03-12615ef21f271bfa` rehearsed intermediate candidates.
- `campconnect-p03-7796c76406889170` is the final reconstruction and acceptance stack. `campconnect-p03-58b7e5a8719d0f6f` is its independently reconstructed legacy rehearsal. Credentials and local manifests remain inside the ignored workspace.

## Commands and evidence

Commands below group repeated invocations under their actual named instance. `STACK` refers to the final reconstruction above and `LEGACY` to the final legacy instance. Commands requiring SDK caches, local service sockets or native browsers ran with the sandbox's reviewed local permission. Local settings output was restricted to host and port.

```sh
git branch --show-current
git rev-parse HEAD
git status --short
git diff --cached --stat
sha256sum Documentation/SRS/CampConnect_SRS_v1.3.docx
flutter pub get --offline --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=2 --reporter expanded
npm test --prefix supabase
node supabase/tests/account_management.test.mjs
node supabase/integration/architecture-gates.mjs
python3 -m unittest discover -s tools -p 'test_phase03.py'
CHROME_EXECUTABLE=/opt/google/chrome/chrome node tools/phase05_browser.mjs
python3 tools/phase03.py prepare
python3 tools/phase03.py start "$STACK"
python3 tools/phase03.py check "$STACK"
python3 tools/phase03.py migrate "$STACK"
python3 tools/phase03.py manifest "$STACK"
python3 tools/phase03.py manifest "$STACK" --emulator
python3 tools/phase03.py health "$STACK"
python3 tools/phase03.py integration "$STACK"
python3 tools/phase03.py identity "$STACK"
python3 tools/phase03.py drafts "$STACK"
python3 tools/phase03.py profiles "$STACK"
python3 tools/phase03.py review-mail "$STACK"
python3 tools/phase03.py expiry campconnect-p03-79aaaaa91f425c34
python3 tools/phase03.py password-policy campconnect-p03-806e4331bd828a51
python3 tools/phase03.py stage-migrations campconnect-p03-806e4331bd828a51
python3 tools/phase03.py prepare-legacy
python3 tools/phase03.py start "$LEGACY"
python3 tools/phase03.py rehearse "$LEGACY"
python3 tools/phase03.py stop "$LEGACY"
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --dart-define-from-file=".phase03/$STACK/test.json" --output=build/phase07-web
flutter build linux --debug --no-pub --dart-define-from-file=".phase03/$STACK/test.json"
flutter build apk --debug --no-pub --dart-define-from-file=".phase03/$STACK/test-android.json"
node tools/phase07_ui.cjs "$STACK" public
node tools/phase07_ui.cjs "$STACK" status
node tools/phase07_ui.cjs "$STACK" member
node tools/phase07_ui.cjs "$STACK" admin
node tools/phase07_ui.cjs "$STACK" member-detail
node tools/phase07_ui.cjs "$STACK" otp
python3 tools/phase03.py stop "$STACK"
git diff --check
```

The Chrome harness used the installed Playwright module and Chrome executable and denied non-loopback page requests. Authenticated route captures restored sessions issued by the real local Auth API for synthetic users. Recovery and verification captures used the public forms. Initial capture attempts timed out when they matched Flutter group text or filled an input before Flutter accepted it. The harness was corrected to use the rendered semantics and keyboard input. A host interruption required restarting the named local stack and unfinished builds. Static tools also included `dart format`, file-scoped Dart brace fixes, syntax checking, and formatting the added JavaScript files. Normalizing the two new service modules produced an exact match with the modules exercised by the final Edge stack.

## Screenshots and presentation

All 42 PNG files were decoded and checked for dimensions. Each of these basenames has a `-mobile.png` (390 × 844) and a `-desktop.png` (1440 × 960) in [screenshots](screenshots/).

| Area | Basenames |
|---|---|
| Public account flows | `login`, `student-registration`, `alumni-registration`, `otp`, `otp-invalid`, `recovery-request`, `password-reset` |
| Status and evidence | `pending`, `needs-information`, `rejected`, `suspended`, `secure-evidence` |
| Profiles and privacy | `student-profile`, `alumni-profile`, `edit-profile`, `member-profile`, `settings-privacy` |
| Administration | `verification-queue`, `assigned-review-decision` |
| Large text | `login-large-text` |

Additional captures are `login-compact.png` (320 × 740) and `login-tablet.png` (768 × 1024). Flutter widget checks exercised explicit 200% text scaling, keyboard traversal, the 48-pixel primary target, role-specific fields and restart with a previously delivered recovery code. Native operating-system accessibility and touch hardware remain unqualified.

## Phase 07 file inventory

- **Flutter** — `lib/main.dart`, `lib/backend/{campus_backend,academic_catalog}.dart`, `lib/features/{account_profile,account_settings,campus_workspace,people_directory,profile_components,verification_case}.dart`.
- **Backend** — `supabase/functions/campus/{account_management,identity_storage,actions,database,accounts_communities_mentorship,registration}.mjs`, `supabase/functions/campus/index.ts`, and the three `20261212*.sql` migrations. The removed profile writer was replaced by the guarded profile action.
- **Mail and local configuration** — `supabase/config.toml`, `supabase/templates/{confirmation,recovery,email_change}.html`.
- **Tests, fixtures and tools** — `test/{widget_test,phase07_account_test}.dart`, `supabase/tests/{database,accounts.test,identity.test,account_management.test}.mjs`, `supabase/demo-fixtures.mjs`, `supabase/integration/{architecture-gates,phase04,phase07,password-policy,review-mail}.mjs`, `tools/{phase03.py,phase07_ui.cjs}`.
- **Project record** — `README.md`, `Documentation/{DESIGN,SCREENS,ARCHITECTURE,DATABASE,SECURITY,MIGRATION,DECISIONS,TRACEABILITY,TESTING,RISKS,PROGRESS,ROADMAP,CHANGELOG}.md`, the [completion report](../CampConnect_Phase_07_Completion_Report.md), and this Phase 07 evidence directory. Existing Phase 06B work remained in place.

## Open qualification

**Failed** — independent R1 access gate. **Blocked** — formal attempt cap, trusted inactivity, institutional identity/evidence/retention policy, and hosted Brevo qualification. **Deferred** — academic catalog, full discovery, mentorship, full administrative management and delivery/cleanup operations. **Not Run** — external delivery, live migrations, physical device journeys and production-scale testing.
