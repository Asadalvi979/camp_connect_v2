# Phase 08 verification ledger

This record applies to work on `main` at `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6` plus the preserved working tree. The initial short-status listing had 72 entries, including 25 untracked paths or directories. The index was empty. All service tests used operator-owned disposable workspaces and synthetic accounts. No hosted testing or deployment took place.

## Recorded results

| Check | Status | Exit | Observed result |
|---|---|---:|---|
| Locked Flutter dependency resolution | Passed | 0 | Offline; existing lockfile enforced. |
| Flutter static analysis | Passed | 0 | No issues in final analysis. |
| Full Flutter suite | Passed | 0 | 112 tests |
| Embedded PostgreSQL backend suite | Passed | 0 | 21 tests across 16 suite files |
| Chrome SQLite suite | Passed | 0 | 11 passed |
| Local service health | Passed | 0 | 8 passed |
| Standard service suite | Passed | 0 | 14 passed |
| Phase 04 identity | Passed | 0 | 9 passed |
| Phase 05 trusted receipts | Passed | 0 | 17 passed |
| Phase 07 accounts and profiles | Passed | 0 | 7 passed |
| Phase 08 real REST, Edge and PostgreSQL | Passed | 0 | 5 passed |
| Guarded forward migration | Passed | 0 | Reconciled local ledger through 202612120007. |
| Historical cutover through 006 | Passed | 0 | Seven original academic labels and IDs preserved; zero inferred academic assignments. |
| Archify ERD | Passed | 0 | Nine artifact checks; no composition errors or warnings. |
| Web debug build | Passed | 0 | Production Flutter entry, loopback-only test manifest, local renderer resources. |
| Linux debug build | Passed | 0 | Local x64 bundle. |
| Android debug build | Passed | 0 | APK with the test emulator manifest. |
| Independent embedded architecture assertions | Failed | 1 | R1 failed; R3 passed. |
| Independent real FR-111 community privacy gate | Failed | 1 | Owner positive control passed. Six expected row/object denials failed for Alumni, outsider and moved member. |
| Fresh reconstruction through 007 | Passed | 0 | Guarded disposable installation. |
| Historical rehearsal through 007 | Passed | 0 | Guarded disposable installation. |
| A08 lists and filters | Passed | 0 | Production Flutter Web screenshots, synthetic local sessions. |
| A08 forms and lifecycle confirmation | Passed | 0 | Production Flutter Web screenshots, synthetic local sessions. |
| A08 denied management | Passed | 0 | Production Flutter Web screenshots, synthetic local sessions. |
| Registration and dependent selectors | Passed | 0 | Production Flutter Web screenshots, synthetic local sessions. |
| Member profiles and correction | Passed | 0 | Production Flutter Web screenshots, synthetic local sessions. |

## Local services and historical verification

The final application/service workspace was `campconnect-p03-cfd558b9f1692e76`. The final fresh database used `campconnect-p03-5facaefd6f91b0bf`, and the final four-migration historical cutover used `campconnect-p03-c8ec70ec1f803c79`. The earlier historical run used `campconnect-p03-af5f7c930ab2de01`. The local health suite reported PostgreSQL 17.12. The SRS hash matched the designated baseline. The guarded fixture loader alone enables synthetic catalog availability. New migrations seed no university records.

The historical rehearsal checks planned rollback, committed cutover, repeat reconciliation, an acknowledged post-cutover edit, seven source academic identities, preserved label case, three mapped identities, four holds, nine related/audit records and the original restricted announcement audience. Distinct identity and academic holds are evaluated separately.

The catalog service tests exercise minimal registration reads; current Admin, Student, Alumni and pending sessions; direct mutation denial; concurrent duplicate creation; revisions and lifecycle; correction review; retired historical references; session invalidation and concurrency between selection and retirement. The dedicated two-connection test observes the reader waiting for the writer's advisory lock and checks the actual SQL rejection after commit.

## Diagnostic failures and corrections

- Early static analysis found missing braces. Final lint checking retained all rules.
- The embedded correction test caught assignment-only metadata being read on a correction request and an ambiguous review-reason reference. A forward correction and regression assertions cover both.
- The synthetic standard publication fixture originally supplied only a department label. It now supplies an explicitly reviewed synthetic academic assignment and community UUID. The positive publish replay and original denial assertions remain in the suite.
- An initial clean-stack catalog run completed three groups and timed out during a synthetic profile save after the academic decision. The final run used a fresh login and fetched the current profile revision. A successful rerun cannot establish the cause of the earlier timeout.
- A widget measurement originally used Flutter's test font. The final test loads the shipped Inter asset and applies the production theme. It measures text overflow and the interactive row's height.
- The initial production screenshot run used a text locator for records that Flutter announced as semantic groups. The capture harness now waits for the actual semantic group or dialog action.
- The first A08 capture revealed a truncated Academic management label. The wider Admin sidebar uses a design token and a real-font regression check for both Academic management and Announcements.
- Prior intermittent Realtime failures remain in Phase 07 history. The final standard local suite checked private-topic membership independently of the failed R1 row/object gate.

## Selected command output

### Real catalog groups

```text
PASSED Scoped public and pending registration reads; current member domains
PASSED Active Admin mutation, concurrent scoped uniqueness and role rejection
PASSED Proposal review, effective availability, stale revision and historical read
PASSED Member request, Admin decision, epoch fencing and reauthentication
PASSED A queued selection revalidates after concurrent retirement commits
```

### Final historical migration

```text
PASSED synthetic historical baseline, migration checks and pre-cutover rollback
PASSED catalog migration: seven original identifiers and labels retained; zero inferred assignments, fixtures or published records
PASSED committed cutover, three UUID mappings, four holds, restricted audience, nine relationship and audit records and acknowledged write retained across reconciliation
```

### Independent community gate

```text
PASSED R1 positive control: owner can read the private post and file
FAILED R1 row denial for alumni AssertionError  
FAILED R1 file denial for alumni AssertionError  
FAILED R1 row denial for outsider AssertionError  
FAILED R1 file denial for outsider AssertionError  
FAILED R1 row denial for moved AssertionError  
FAILED R1 file denial for moved AssertionError  
```

## Commands

Commands below use `STACK` for an explicitly named workspace created by the guard. Local service settings and fixture credentials were kept out of this document.

```sh
git status --short --branch
git rev-parse HEAD
git diff --cached --name-only
sha256sum Documentation/SRS/CampConnect_SRS_v1.3.docx
flutter pub get --offline --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=2 --reporter expanded
flutter test --no-pub test/phase08_catalog_test.dart --reporter expanded
npm test --prefix supabase
node supabase/tests/academic_catalog.test.mjs
node supabase/integration/architecture-gates.mjs
CHROME_EXECUTABLE=/opt/google/chrome/chrome node tools/phase05_browser.mjs
python3 tools/phase03.py prepare
python3 tools/phase03.py prepare-legacy
python3 tools/phase03.py start "$STACK"
python3 tools/phase03.py manifest "$STACK"
python3 tools/phase03.py manifest "$STACK" --emulator
python3 tools/phase03.py check "$STACK"
python3 tools/phase03.py stage-migrations "$STACK"
python3 tools/phase03.py migrate "$STACK"
python3 tools/phase03.py health "$STACK"
python3 tools/phase03.py integration "$STACK"
python3 tools/phase03.py identity "$STACK"
python3 tools/phase03.py drafts "$STACK"
python3 tools/phase03.py profiles "$STACK"
python3 tools/phase03.py catalog "$STACK"
python3 tools/phase03.py acceptance "$STACK"
python3 tools/phase03.py rehearse "$LEGACY_STACK"
flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase08-web --dart-define-from-file=.phase03/"$STACK"/test.json
flutter build linux --debug --no-pub --dart-define-from-file=.phase03/"$STACK"/test.json
flutter build apk --debug --no-pub --dart-define-from-file=.phase03/"$STACK"/test-android.json
node tools/phase07_ui.cjs "$STACK" p08-admin
node tools/phase07_ui.cjs "$STACK" p08-forms
node tools/phase07_ui.cjs "$STACK" p08-denied
node tools/phase07_ui.cjs "$STACK" p08-register
node tools/phase07_ui.cjs "$STACK" p08-profiles
python3 tools/phase03.py stop "$STACK"
git diff --check
```

Archify used the installed CLI's `validate erd` and `render erd` against [the Phase 08 source](catalog.erd.json). The screenshot harness uses a local Playwright installation with Chrome, an owner marker, a loopback API and the production Flutter entry. The denied screen uses an actual ordinary-member read credential after the Admin shell opens. Local policies and session tokens are never logged.

## Evidence boundaries

**Blocked** — University-approved catalog, ownership of CMS identifiers, approved verification/transfer/semester rules and final policy documents.

**Deferred** — Resource delivery, community read authorization cutover and category publication in their respective approved phases.

**Not run** — Hosted services, external mail, production import or deployment, physical devices, iOS/macOS/Windows builds and assistive-technology hardware.

[Completion report](../CampConnect_Phase_08_Completion_Report.md) · [Screenshot directory](screenshots/) · [Catalog operations](Catalog_operations.md)
