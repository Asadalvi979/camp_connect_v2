# Phase 12D verification

## Real-service acceptance

All registration calls used the normal public Auth API or the existing verified-applicant command. Authorized fixture inspection examined the named local database after the calls. All mail went to local capture. A status code alone was insufficient to pass an ownership test.

| Requirement | Observed outcome | Evidence |
|---|---|---|
| 1 · Student signup | Signup created a pending identity, a six-digit email code verified the mailbox and the Student became Active. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 2 · Alumni signup | Verified applicant remained Pending Admin Review, could not read Home, and became Active after assigned Admin approval. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 3–5 · Duplicate and cross-role rejection | Student→Student, Alumni→Alumni and both cross-role directions returned HTTP 409 with the same public message. The separately confirmed applicant path also returned HTTP 409. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 6 · Simultaneous signup | Ordinary overlapping Student and Alumni submissions received HTTP 200 and 500. Database and Auth checks found one owner. Repeating the lost submission received HTTP 409. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 7–8 · Original owner and failed-account cleanup | Current claims retained the original UUID, rejected public applicants had no Auth or Campus account, and their password login failed. The separately confirmed actor retained only its pre-existing Auth identity and acquired no campus account or claim. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 9 · Existing login | The successful Student could sign in again. The existing legacy account also signed in with its historical CMS ID. | [cms-final](Receipts/cms-final-20261216T095543Z.json) |
| 10–11 · Suffix scope and leading zeros | Verified distinct registrations with the same four-character leading-zero suffix across another managed session and another managed degree program. Stored canonical claims were checked. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 12 · Privacy | Conflict response matched an allowlist of field names and the exact neutral message. The hook execution grant was checked for anon, authenticated and the Auth provider. | [clean-registration-conflicts](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 13 · Availability | Browser offline during submit showed retryable feedback. A separately injected HTTP 503 tested provider failure presentation and suppression of internal text. The subsequent HTTP 409 came from the real local Auth service. | [duplicate-final](Receipts/duplicate-final-20261216T100244Z.json) |
| 14 · Correction | Same browser form and applicant email, unchanged selections and consent, new suffix, real HTTP 200 and OTP entry. A separate real-service test verified a corrected applicant through OTP. | [duplicate-final](Receipts/duplicate-final-20261216T100244Z.json) |

## Baseline and cutover

The original Phase 12C manifest verified all 395 inputs before changes. Its owner package reported 149 Flutter tests, three debug builds and 49 indexed screenshots. The original failure is preserved in the [historical Phase 08A report](../CampConnect_Phase_08A_CMS_Completion_Report.md) and [Phase 12C verification](../Phase12C/Verification.md).

A browser run against the pre-hook stack reproduced HTTP 500. The signed-up address had no identity after rollback, and the original claim survived. The private Auth log correlates the browser request with SQLSTATE 23505 and the CMS constraint. A populated cutover compared a digest over every claim and structured origin before and after migration. Reconstruction in a separate workspace applied all 29 migrations, then exercised enrollment, duplicate rejection and correction on the new database. [Filtered Auth diagnostic](Receipts/constraint-diagnostics.json) · [Source manifest](Source.sha256) · [Migration inventory](Receipts/migration-inventory.json)

## Browser evidence

The six current images show Flutter's normal Web entry using the local gateway. The two menu images show the list anchored to its field. The combined input shows the committed catalog choices. The correction image shows the retained form before resubmission. The OTP image confirms the permitted signup advanced. [Previous 49-image index](../Phase12C/Screenshot_Index.md) · [Current image hashes](Receipts/screenshots.json)

- [Admission session](screenshots/after/admission-session-menu.png)
- [Degree program](screenshots/after/degree-program-menu.png)
- [Combined CMS input](screenshots/after/combined-cms.png)
- [Duplicate feedback](screenshots/after/duplicate-rejection.png)
- [Corrected form](screenshots/after/corrected-details.png)
- [Successful signup and OTP entry](screenshots/after/permitted-signup.png)

## Final-source regressions

Flutter analysis passed. All 149 Flutter tests and the 18 focused account, CMS, accessibility and OTP tests passed. The backend suite passed 41 tests, and both architecture checks passed. Android APK, Linux and Web debug builds succeeded. Build hashes identify the local binaries and the browser profile. The earlier Phase 12C keyboard, touch, large-text, Retry and four-viewport evidence applies to the unchanged selector source; those visual scenarios retain their original dates. Phase 13 project source hashes were preserved. [Build hashes](Receipts/build-artifacts.json) · [Backend totals](Receipts/backend-totals.json) · [Source comparison](Receipts/source-comparison.json)

## Reproducing the service checks

1. From the repository root, run `python3 tools/phase03.py prepare-registration-baseline`. Use its returned workspace name for each subsequent action. This prepares the 28 earlier migrations and their pre-hook configuration.
2. Run `start-review`, `migrate`, `shared-fixtures`, `community-fixture`, `acceptance`, `cms` and `registration-baseline` through `python3 tools/phase03.py ACTION NAME`. The last check records the digest of the historical claims and origins inside the private disposable workspace.
3. Run `stage-migrations`, `migrate`, `stage-functions`, `stop`, `enable-registration-hook`, `start-review`, `registration-cutover`, and `registration-conflicts`. Run the CMS and catalog suites before the identity lifecycle regression. Stop the named stack after verification.
4. For clean reconstruction, use `prepare` and a fresh workspace name, then `start-review`, `migrate`, the same fixtures, `cms` and `registration-conflicts`. The full browser command and its Flutter profile-build command appear below. The launcher uses the disposable local test manifest.
5. Run `sha256sum --check Documentation/Phase12D/Source.sha256` from the repository root to verify source identity. Reusing historical receipts requires matching the corresponding historical source.

## Attempts and shutdown

An early baseline assertion expected a particular spelling for the provider's generic error message. The successful baseline instead verified HTTP 500, the provider code, transaction cleanup and ownership. An initial matrix assertion compared a driver-specific result object to an array. It was corrected to compare the returned rows. Two initial HTTP 503 fixture attempts failed to observe the expected browser result. In the final run the fixture matched the signup URL by origin and pathname (independent of its query), handled its POST, and returned CORS headers. Chromium observed HTTP 503 and the correct service feedback. All original command outcomes remain in the ledger.

Both named disposable workspaces were stopped. The last primary recheck and clean workspace each reported a free owner lock, zero endpoints, no matching processes and refused gateway, database and mail connections. [Primary shutdown](Receipts/recheck-shutdown.json) · [Clean shutdown](Receipts/clean-shutdown.json)

## Command receipts

| Started (UTC) | Check | Exit | Command and observations |
|---|---|---:|---|
| 2026-12-16T09:42:03 | baseline | 0 | [Receipt](Receipts/baseline-20261216T094203Z.json) |
| 2026-12-16T09:42:04 | prepare | 0 | [Receipt](Receipts/prepare-20261216T094204Z.json) |
| 2026-12-16T09:42:25 | start-review | 0 | [Receipt](Receipts/start-review-20261216T094225Z.json) |
| 2026-12-16T09:42:35 | migrate | 0 | [Receipt](Receipts/migrate-20261216T094235Z.json) |
| 2026-12-16T09:42:37 | check | 0 | [Receipt](Receipts/check-20261216T094237Z.json) |
| 2026-12-16T09:42:38 | manifest | 0 | [Receipt](Receipts/manifest-20261216T094238Z.json) |
| 2026-12-16T09:42:39 | health-review | 0 | [Receipt](Receipts/health-review-20261216T094239Z.json) |
| 2026-12-16T09:43:02 | shared-fixtures | 0 | [Receipt](Receipts/shared-fixtures-20261216T094302Z.json) |
| 2026-12-16T09:43:06 | community-fixture | 0 | [Receipt](Receipts/community-fixture-20261216T094306Z.json) |
| 2026-12-16T09:43:07 | acceptance | 0 | [Receipt](Receipts/acceptance-20261216T094307Z.json) |
| 2026-12-16T09:43:10 | cms | 0 | [Receipt](Receipts/cms-20261216T094310Z.json) |
| 2026-12-16T09:44:11 | web-before | 0 | [Receipt](Receipts/web-before-20261216T094411Z.json) |
| 2026-12-16T09:45:18 | duplicate-before | 0 | [Receipt](Receipts/duplicate-before-20261216T094518Z.json) |
| 2026-12-16T09:47:55 | registration-baseline | 1 | [Receipt](Receipts/registration-baseline-20261216T094755Z.json) |
| 2026-12-16T09:48:30 | registration-baseline | 0 | [Receipt](Receipts/registration-baseline-20261216T094830Z.json) |
| 2026-12-16T09:48:32 | stage-migrations | 0 | [Receipt](Receipts/stage-migrations-20261216T094832Z.json) |
| 2026-12-16T09:48:33 | migrate | 0 | [Receipt](Receipts/migrate-20261216T094833Z.json) |
| 2026-12-16T09:48:35 | stop | 0 | [Receipt](Receipts/stop-20261216T094835Z.json) |
| 2026-12-16T09:48:37 | enable-registration-hook | 0 | [Receipt](Receipts/enable-registration-hook-20261216T094837Z.json) |
| 2026-12-16T09:48:37 | start-review | 0 | [Receipt](Receipts/start-review-20261216T094837Z.json) |
| 2026-12-16T09:48:40 | registration-cutover | 0 | [Receipt](Receipts/registration-cutover-20261216T094840Z.json) |
| 2026-12-16T09:53:24 | web-after | 0 | [Receipt](Receipts/web-after-20261216T095324Z.json) |
| 2026-12-16T09:54:03 | stage-functions | 0 | [Receipt](Receipts/stage-functions-20261216T095403Z.json) |
| 2026-12-16T09:54:05 | check | 0 | [Receipt](Receipts/check-20261216T095405Z.json) |
| 2026-12-16T09:54:06 | registration-conflicts | 1 | [Receipt](Receipts/registration-conflicts-20261216T095406Z.json) |
| 2026-12-16T09:54:29 | registration-conflicts | 0 | [Receipt](Receipts/registration-conflicts-20261216T095429Z.json) |
| 2026-12-16T09:54:48 | duplicate-after | 0 | [Receipt](Receipts/duplicate-after-20261216T095448Z.json) |
| 2026-12-16T09:55:00 | architecture | 0 | [Receipt](Receipts/architecture-20261216T095500Z.json) |
| 2026-12-16T09:55:06 | backend | 0 | [Receipt](Receipts/backend-20261216T095506Z.json) |
| 2026-12-16T09:55:43 | cms-final | 0 | [Receipt](Receipts/cms-final-20261216T095543Z.json) |
| 2026-12-16T09:55:53 | catalog-final | 0 | [Receipt](Receipts/catalog-final-20261216T095553Z.json) |
| 2026-12-16T09:56:00 | identity-final | 0 | [Receipt](Receipts/identity-final-20261216T095600Z.json) |
| 2026-12-16T09:56:09 | analyze | 0 | [Receipt](Receipts/analyze-20261216T095609Z.json) |
| 2026-12-16T09:56:34 | focused | 0 | [Receipt](Receipts/focused-20261216T095634Z.json) |
| 2026-12-16T09:57:03 | primary-check | 0 | [Receipt](Receipts/primary-check-20261216T095703Z.json) |
| 2026-12-16T09:57:05 | primary-stop | 0 | [Receipt](Receipts/primary-stop-20261216T095705Z.json) |
| 2026-12-16T09:57:13 | full-flutter | 0 | [Receipt](Receipts/full-flutter-20261216T095713Z.json) |
| 2026-12-16T09:57:22 | clean-prepare | 0 | [Receipt](Receipts/clean-prepare-20261216T095722Z.json) |
| 2026-12-16T09:57:22 | clean-start-review | 0 | [Receipt](Receipts/clean-start-review-20261216T095722Z.json) |
| 2026-12-16T09:57:26 | architecture-direct | 0 | [Receipt](Receipts/architecture-direct-20261216T095726Z.json) |
| 2026-12-16T09:57:35 | clean-migrate | 0 | [Receipt](Receipts/clean-migrate-20261216T095735Z.json) |
| 2026-12-16T09:57:38 | clean-check | 0 | [Receipt](Receipts/clean-check-20261216T095738Z.json) |
| 2026-12-16T09:57:39 | clean-shared-fixtures | 0 | [Receipt](Receipts/clean-shared-fixtures-20261216T095739Z.json) |
| 2026-12-16T09:57:44 | clean-community-fixture | 0 | [Receipt](Receipts/clean-community-fixture-20261216T095744Z.json) |
| 2026-12-16T09:57:45 | clean-acceptance | 0 | [Receipt](Receipts/clean-acceptance-20261216T095745Z.json) |
| 2026-12-16T09:57:53 | clean-cms | 0 | [Receipt](Receipts/clean-cms-20261216T095753Z.json) |
| 2026-12-16T09:58:11 | clean-registration-conflicts | 0 | [Receipt](Receipts/clean-registration-conflicts-20261216T095811Z.json) |
| 2026-12-16T09:58:17 | clean-stop | 0 | [Receipt](Receipts/clean-stop-20261216T095817Z.json) |
| 2026-12-16T09:59:09 | baseline-workspace | 0 | [Receipt](Receipts/baseline-workspace-20261216T095909Z.json) |
| 2026-12-16T09:59:28 | android-debug | 0 | [Receipt](Receipts/android-debug-20261216T095928Z.json) |
| 2026-12-16T09:59:35 | recheck-start-review | 0 | [Receipt](Receipts/recheck-start-review-20261216T095935Z.json) |
| 2026-12-16T09:59:39 | recheck-check | 0 | [Receipt](Receipts/recheck-check-20261216T095939Z.json) |
| 2026-12-16T09:59:41 | recheck-registration-conflicts | 0 | [Receipt](Receipts/recheck-registration-conflicts-20261216T095941Z.json) |
| 2026-12-16T09:59:50 | duplicate-final | 1 | [Receipt](Receipts/duplicate-final-20261216T095950Z.json) |
| 2026-12-16T10:00:20 | recheck-stop | 0 | [Receipt](Receipts/recheck-stop-20261216T100020Z.json) |
| 2026-12-16T10:00:26 | linux-debug | 0 | [Receipt](Receipts/linux-debug-20261216T100026Z.json) |
| 2026-12-16T10:01:00 | recheck-start-review | 0 | [Receipt](Receipts/recheck-start-review-20261216T100100Z.json) |
| 2026-12-16T10:01:01 | web-debug | 0 | [Receipt](Receipts/web-debug-20261216T100101Z.json) |
| 2026-12-16T10:01:04 | recheck-check | 0 | [Receipt](Receipts/recheck-check-20261216T100104Z.json) |
| 2026-12-16T10:01:05 | recheck-registration-conflicts | 0 | [Receipt](Receipts/recheck-registration-conflicts-20261216T100105Z.json) |
| 2026-12-16T10:01:16 | duplicate-final | 1 | [Receipt](Receipts/duplicate-final-20261216T100116Z.json) |
| 2026-12-16T10:02:18 | recheck-stop | 0 | [Receipt](Receipts/recheck-stop-20261216T100218Z.json) |
| 2026-12-16T10:02:30 | recheck-start-review | 0 | [Receipt](Receipts/recheck-start-review-20261216T100230Z.json) |
| 2026-12-16T10:02:33 | recheck-check | 0 | [Receipt](Receipts/recheck-check-20261216T100233Z.json) |
| 2026-12-16T10:02:34 | recheck-registration-conflicts | 0 | [Receipt](Receipts/recheck-registration-conflicts-20261216T100234Z.json) |
| 2026-12-16T10:02:44 | duplicate-final | 0 | [Receipt](Receipts/duplicate-final-20261216T100244Z.json) |
| 2026-12-16T10:03:07 | recheck-stop | 0 | [Receipt](Receipts/recheck-stop-20261216T100307Z.json) |
