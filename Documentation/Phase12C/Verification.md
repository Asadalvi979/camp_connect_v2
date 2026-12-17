# Phase 12C verification

All service checks used the named, unlinked Phase 12C workspace with synthetic identities and local mail. The browser launcher rejects external origins. Three views of the same form are covered separately by the Flutter widget tests, the Chromium production-entry checks, and debug compilation. Chrome at 360 × 800 used touch input. The 390 × 844 run used real browser keyboard events. The enlarged mode used a 32-pixel browser root font and reduced motion. Flutter also ran its 320-pixel / 200% widget case.

The earlier Phase 13 source manifest validated in full before implementation. Afterward the comparison lists all changed inputs. All PostgreSQL migrations, Supabase code, authorization, Auth settings, project code and shared academic selector implementation match Phase 13. The new browser harness and changed registration tests are included in the new manifest. [Source comparison](Receipts/source-comparison.json)

## Checks run in this phase

| Local check | Outcome and exact command |
|---|---|
| Phase 13 input baseline | Passed · [baseline-sha-20261216T051532Z.json](Receipts/baseline-sha-20261216T051532Z.json) |
| Flutter analysis | Passed · [analyze-20261216T091030Z.json](Receipts/analyze-20261216T091030Z.json) |
| Registration widget tests | Passed · [focus-suite-20261216T090050Z.json](Receipts/focus-suite-20261216T090050Z.json) |
| Mobile app registration entry | Passed · [entry-regression-20261216T090516Z.json](Receipts/entry-regression-20261216T090516Z.json) |
| Auth accessibility, account and OTP widgets | Passed · [auth-widgets-20261216T090843Z.json](Receipts/auth-widgets-20261216T090843Z.json) |
| Complete Flutter suite | Passed · [full-final-20261216T091046Z.json](Receipts/full-final-20261216T091046Z.json) |
| Debug Android APK | Passed · [android-debug-20261216T090654Z.json](Receipts/android-debug-20261216T090654Z.json) |
| Debug Linux bundle | Passed · [linux-debug-20261216T090759Z.json](Receipts/linux-debug-20261216T090759Z.json) |
| Debug Web | Passed · [web-debug-20261216T090836Z.json](Receipts/web-debug-20261216T090836Z.json) |
| Browser profile build | Passed · [profile-final-20261216T085933Z.json](Receipts/profile-final-20261216T085933Z.json) |
| Rebuilt profile equivalence | Passed · [profile-equivalence-20261216T091417Z.json](Receipts/profile-equivalence-20261216T091417Z.json) |
| Trusted structured CMS | Passed · [cms-20261216T051703Z.json](Receipts/cms-20261216T051703Z.json) |
| Academic catalog | Passed · [catalog-20261216T051709Z.json](Receipts/catalog-20261216T051709Z.json) |
| Identity and session regression | Passed · [identity-20261216T090523Z.json](Receipts/identity-20261216T090523Z.json) |
| Local email recovery | Passed · [auth-recovery-20261216T090450Z.json](Receipts/auth-recovery-20261216T090450Z.json) |
| Student signup and CMS | Passed · [registration-student-20261216T090421Z.json](Receipts/registration-student-20261216T090421Z.json) |
| Alumni signup and CMS | Passed · [registration-alumni-20261216T090330Z.json](Receipts/registration-alumni-20261216T090330Z.json) |
| Existing CMS signup feedback | Passed · [registration-duplicate-20261216T090353Z.json](Receipts/registration-duplicate-20261216T090353Z.json) |
| Anchored menu 1440 | Passed · [anchor-1440-20261216T090102Z.json](Receipts/anchor-1440-20261216T090102Z.json) |
| Anchored menu 360 | Passed · [anchor-360-20261216T090122Z.json](Receipts/anchor-360-20261216T090122Z.json) |
| Anchored menu 390 | Passed · [anchor-390-20261216T090137Z.json](Receipts/anchor-390-20261216T090137Z.json) |
| Anchored menu 768 | Passed · [anchor-768-20261216T090151Z.json](Receipts/anchor-768-20261216T090151Z.json) |
| Anchored menu alumni | Passed · [anchor-alumni-20261216T090208Z.json](Receipts/anchor-alumni-20261216T090208Z.json) |
| Anchored menu retry | Passed · [anchor-retry-20261216T090223Z.json](Receipts/anchor-retry-20261216T090223Z.json) |
| Anchored menu long | Passed · [anchor-long-20261216T090238Z.json](Receipts/anchor-long-20261216T090238Z.json) |
| Anchored menu large | Passed · [anchor-large-20261216T090253Z.json](Receipts/anchor-large-20261216T090253Z.json) |

## Evidence boundaries and earlier attempts

- A first sandboxed formatter call exited 1 because the Flutter SDK cache was read-only. The permitted rerun formatted the changed files. An orchestration process waiting for the debug builds exited 143 before starting its final checks. The individual analysis, full-suite and profile-rebuild receipts below identify the resulting verification run.
- The first desktop render showed the legacy compact desktop button density. The final capture measured a 48-pixel field. Short session lists used their content height; the long-list run measured 264 pixels and exercised scrolling and filtering of synthetic records entered through the local Admin catalog interface.
- The widget geometry check initially counted the existing Navigator route barrier. Its replacement compares the actual barrier objects before and after opening. The Flutter harness already enables semantics; removing a redundant handle corrected the test teardown. The final regression checks selected semantics, absence of a new modal barrier, arrow keys, Enter, Escape and focus restoration.
- The original Student browser assertion counted every catalog response while switching degrees. The final check records each request by kind, parent, historical scope and page. Only one first-time semester request is allowed for the newly selected degree; the warmed session and degree data must generate zero further requests.
- Two older app-entry assertions searched for the previous picker key. The replacement F01/F02 tests locate and exercise the visible controls, check bounds on phone and verify that Alumni have their own fields at 200% scale. The ledger retains the original suite result.
- The public Auth signup path returned HTTP 500 for the deliberately duplicated synthetic CMS ID and displayed the existing non-identifying message. The guarded CMS test separately verified HTTP 409, unchanged original ownership and equivalent-ID duplicate protection. The 500 remains an existing backend reporting issue.
- The current browser signup reached the numeric verification page for both roles. The recovery test used local mail and a replacement credential. Hosted SMTP delivery and physical assistive technology remain external. The account and session path has its own guarded receipt.
- The previous Phase 13 results remain attributable to their original source. The 41 embedded backend tests, two architecture gates, 11 project browser groups and 12 browser SQLite scenarios were not repeated for this presentation-only change. The unchanged inputs and historical receipts are included in the owner package.

## Reproduction

Run each command from the repository root as listed in its receipt, using a fresh name returned by `python3 tools/phase03.py prepare` in place of the recorded local workspace. Parameterized build commands take only the local test manifest. Run `sha256sum --check Documentation/Phase12C/Source.sha256` in the checkout to verify source identity. Use the [screenshot index](Screenshot_Index.md) to verify archived images.

## Command ledger

| Started (UTC) | Check | Exit | Receipt |
|---|---|---:|---|
| 2026-12-16T05:15:32 | baseline-sha | 0 | [baseline-sha-20261216T051532Z.json](Receipts/baseline-sha-20261216T051532Z.json) |
| 2026-12-16T05:15:33 | prepare | 0 | [prepare-20261216T051533Z.json](Receipts/prepare-20261216T051533Z.json) |
| 2026-12-16T05:15:53 | start-review | 0 | [start-review-20261216T051553Z.json](Receipts/start-review-20261216T051553Z.json) |
| 2026-12-16T05:16:03 | migrate | 0 | [migrate-20261216T051603Z.json](Receipts/migrate-20261216T051603Z.json) |
| 2026-12-16T05:16:05 | check | 0 | [check-20261216T051605Z.json](Receipts/check-20261216T051605Z.json) |
| 2026-12-16T05:16:06 | manifest | 0 | [manifest-20261216T051606Z.json](Receipts/manifest-20261216T051606Z.json) |
| 2026-12-16T05:16:07 | health-review | 0 | [health-review-20261216T051607Z.json](Receipts/health-review-20261216T051607Z.json) |
| 2026-12-16T05:16:56 | shared-fixtures | 0 | [shared-fixtures-20261216T051656Z.json](Receipts/shared-fixtures-20261216T051656Z.json) |
| 2026-12-16T05:16:59 | community-fixture | 0 | [community-fixture-20261216T051659Z.json](Receipts/community-fixture-20261216T051659Z.json) |
| 2026-12-16T05:17:00 | acceptance | 0 | [acceptance-20261216T051700Z.json](Receipts/acceptance-20261216T051700Z.json) |
| 2026-12-16T05:17:03 | cms | 0 | [cms-20261216T051703Z.json](Receipts/cms-20261216T051703Z.json) |
| 2026-12-16T05:17:09 | catalog | 0 | [catalog-20261216T051709Z.json](Receipts/catalog-20261216T051709Z.json) |
| 2026-12-16T05:17:16 | focused | 0 | [focused-20261216T051716Z.json](Receipts/focused-20261216T051716Z.json) |
| 2026-12-16T05:17:47 | web-profile | 0 | [web-profile-20261216T051747Z.json](Receipts/web-profile-20261216T051747Z.json) |
| 2026-12-16T05:19:40 | pilot-render | 0 | [pilot-render-20261216T051940Z.json](Receipts/pilot-render-20261216T051940Z.json) |
| 2026-12-16T08:58:56 | focused-final | 1 | [focused-final-20261216T085856Z.json](Receipts/focused-final-20261216T085856Z.json) |
| 2026-12-16T08:59:33 | profile-final | 0 | [profile-final-20261216T085933Z.json](Receipts/profile-final-20261216T085933Z.json) |
| 2026-12-16T08:59:48 | focus-controls | 1 | [focus-controls-20261216T085948Z.json](Receipts/focus-controls-20261216T085948Z.json) |
| 2026-12-16T09:00:50 | focus-suite | 0 | [focus-suite-20261216T090050Z.json](Receipts/focus-suite-20261216T090050Z.json) |
| 2026-12-16T09:01:02 | anchor-1440 | 0 | [anchor-1440-20261216T090102Z.json](Receipts/anchor-1440-20261216T090102Z.json) |
| 2026-12-16T09:01:22 | anchor-360 | 0 | [anchor-360-20261216T090122Z.json](Receipts/anchor-360-20261216T090122Z.json) |
| 2026-12-16T09:01:34 | analyze | 0 | [analyze-20261216T090134Z.json](Receipts/analyze-20261216T090134Z.json) |
| 2026-12-16T09:01:37 | anchor-390 | 0 | [anchor-390-20261216T090137Z.json](Receipts/anchor-390-20261216T090137Z.json) |
| 2026-12-16T09:01:51 | anchor-768 | 0 | [anchor-768-20261216T090151Z.json](Receipts/anchor-768-20261216T090151Z.json) |
| 2026-12-16T09:02:08 | anchor-alumni | 0 | [anchor-alumni-20261216T090208Z.json](Receipts/anchor-alumni-20261216T090208Z.json) |
| 2026-12-16T09:02:23 | anchor-retry | 0 | [anchor-retry-20261216T090223Z.json](Receipts/anchor-retry-20261216T090223Z.json) |
| 2026-12-16T09:02:38 | anchor-long | 0 | [anchor-long-20261216T090238Z.json](Receipts/anchor-long-20261216T090238Z.json) |
| 2026-12-16T09:02:53 | anchor-large | 0 | [anchor-large-20261216T090253Z.json](Receipts/anchor-large-20261216T090253Z.json) |
| 2026-12-16T09:03:08 | registration-student | 1 | [registration-student-20261216T090308Z.json](Receipts/registration-student-20261216T090308Z.json) |
| 2026-12-16T09:03:30 | registration-alumni | 0 | [registration-alumni-20261216T090330Z.json](Receipts/registration-alumni-20261216T090330Z.json) |
| 2026-12-16T09:03:53 | registration-duplicate | 0 | [registration-duplicate-20261216T090353Z.json](Receipts/registration-duplicate-20261216T090353Z.json) |
| 2026-12-16T09:04:10 | full-flutter | 1 | [full-flutter-20261216T090410Z.json](Receipts/full-flutter-20261216T090410Z.json) |
| 2026-12-16T09:04:21 | registration-student | 0 | [registration-student-20261216T090421Z.json](Receipts/registration-student-20261216T090421Z.json) |
| 2026-12-16T09:04:50 | auth-recovery | 0 | [auth-recovery-20261216T090450Z.json](Receipts/auth-recovery-20261216T090450Z.json) |
| 2026-12-16T09:05:16 | entry-regression | 0 | [entry-regression-20261216T090516Z.json](Receipts/entry-regression-20261216T090516Z.json) |
| 2026-12-16T09:05:23 | identity | 0 | [identity-20261216T090523Z.json](Receipts/identity-20261216T090523Z.json) |
| 2026-12-16T09:06:54 | android-debug | 0 | [android-debug-20261216T090654Z.json](Receipts/android-debug-20261216T090654Z.json) |
| 2026-12-16T09:07:27 | phase12c-services | 0 | [phase12c-services-20261216T090727Z.json](Receipts/phase12c-services-20261216T090727Z.json) |
| 2026-12-16T09:07:29 | phase12c-stop | 0 | [phase12c-stop-20261216T090729Z.json](Receipts/phase12c-stop-20261216T090729Z.json) |
| 2026-12-16T09:07:59 | linux-debug | 0 | [linux-debug-20261216T090759Z.json](Receipts/linux-debug-20261216T090759Z.json) |
| 2026-12-16T09:08:36 | web-debug | 0 | [web-debug-20261216T090836Z.json](Receipts/web-debug-20261216T090836Z.json) |
| 2026-12-16T09:08:43 | auth-widgets | 0 | [auth-widgets-20261216T090843Z.json](Receipts/auth-widgets-20261216T090843Z.json) |
| 2026-12-16T09:10:30 | analyze | 0 | [analyze-20261216T091030Z.json](Receipts/analyze-20261216T091030Z.json) |
| 2026-12-16T09:10:46 | full-final | 0 | [full-final-20261216T091046Z.json](Receipts/full-final-20261216T091046Z.json) |
| 2026-12-16T09:13:01 | profile-rebuild | 0 | [profile-rebuild-20261216T091301Z.json](Receipts/profile-rebuild-20261216T091301Z.json) |
| 2026-12-16T09:14:17 | profile-equivalence | 0 | [profile-equivalence-20261216T091417Z.json](Receipts/profile-equivalence-20261216T091417Z.json) |

Only the owned Phase 12C workspace was stopped. Its gateway, database and mail ports refused connections, its owner lock was available and the CLI reported zero endpoints. [Shutdown evidence](Receipts/phase12c-shutdown.json)
