# Phase 14 · Verification ledger

## Local environment

The application ran against the guarded disposable Supabase native workspace. All actors and files used for verification were synthetic. The named workspace identifies a loopback-only authority. Rehearsal uses the same guard and a clean database. Flutter Web captures use headless Chromium. Android and Linux debug builds establish compilation. A physical device was outside this run.

| Check | Disposition | Result | Receipt |
|---|---|---|---|
| Final static analysis | Passed | Dart application and tests | [final-profile-analysis](Receipts/final-profile-analysis.json) |
| Flutter tests | Passed | 155 passed, 0 failed | [flutter-final](Receipts/flutter-final.json) |
| Embedded backend | Passed | 45 passed, 0 failed | [backend-final](Receipts/backend-final.json) |
| Architecture | Passed | 2 passed, 0 failed | [architecture-final](Receipts/architecture-final.json) |
| SQLite in Chrome | Passed | 14 scenarios passed | [sqlite-final](Receipts/sqlite-final.json) |
| Android debug | Passed | APK | [android-final](Receipts/android-final.json) |
| Linux debug | Passed | Desktop bundle | [linux-final](Receipts/linux-final.json) |
| Web debug | Passed | Production entry, local test configuration | [final-profile-web](Receipts/final-profile-web.json) |
| Extended independent messaging | Failed | Nine groups passed. Four groups had no valid outcome until a fresh-session recheck. | [messaging-qualified](Receipts/messaging-qualified.json) |
| Fresh-session concurrency and topic authorization | Passed | 4 groups passed | [messaging-late](Receipts/messaging-late.json) |
| Concurrent creation and read visibility | Passed | Two fresh independent groups | [messaging-visibility](Receipts/messaging-visibility.json) |
| Native migration rehearsal | Passed | Representative legacy rows after 29 migrations, then two forward migrations | [historical-reconstruction](Receipts/historical-reconstruction.json) |
| Mentorship | Passed | Independent calls including closure, blocks, cap and cooldown | [mentorship-regression](Receipts/mentorship-regression.json) |
| Project collaboration | Passed | Separate workspace, membership and protected file path | [project-regression](Receipts/project-regression.json) |
| Academic documents | Passed | Existing academic document handler and independent limits | [academic-regression](Receipts/academic-regression.json) |
| Rendered layout | Passed | 14 observed checkpoints | [browser-final-layout](Receipts/browser-final-layout.json) |
| Rendered outgoing | Passed | 2 observed checkpoints | [browser-final-outgoing](Receipts/browser-final-outgoing.json) |
| Rendered requests | Passed | 3 observed checkpoints | [browser-final-requests](Receipts/browser-final-requests.json) |
| Rendered empty | Passed | 2 observed checkpoints | [browser-final-empty-attempt-2](Receipts/browser-final-empty-attempt-2.json) |
| Rendered live | Passed | 6 observed checkpoints | [browser-final-live-attempt-2](Receipts/browser-final-live-attempt-2.json) |
| Rendered large | Passed | 10 observed checkpoints | [browser-final-large](Receipts/browser-final-large.json) |
| Rendered recovery | Passed | 6 observed checkpoints | [browser-fixed-recovery](Receipts/browser-fixed-recovery.json) |
| Rendered account | Passed | 4 observed checkpoints | [browser-fixed-account-attempt-2](Receipts/browser-fixed-account-attempt-2.json) |
| Rendered restart | Passed | 4 observed checkpoints | [browser-fixed-restart](Receipts/browser-fixed-restart.json) |
| Rendered evidence | Passed | 4 observed checkpoints | [browser-fixed-evidence](Receipts/browser-fixed-evidence.json) |
| Rendered pdf | Passed | 4 observed checkpoints | [browser-final-pdf](Receipts/browser-final-pdf.json) |
| Rendered interactions | Passed | 5 observed checkpoints | [browser-final-interactions](Receipts/browser-final-interactions.json) |
| Rendered files | Passed | 8 observed checkpoints | [browser-final-files-attempt-5](Receipts/browser-final-files-attempt-5.json) |
| Rendered expiry | Passed | 3 observed checkpoints | [browser-final-expiry](Receipts/browser-final-expiry.json) |
| Rendered denial | Passed | 1 observed checkpoints | [browser-final-denial](Receipts/browser-final-denial.json) |
| Rendered inbox-update | Passed | 4 observed checkpoints | [browser-final-inbox-update](Receipts/browser-final-inbox-update.json) |
| Rendered deletion | Passed | 6 observed checkpoints | [browser-final-deletion](Receipts/browser-final-deletion.json) |

## Independent groups

The initial live implementation returned HTTP 500 on recipient history after request authorization passed. Explicit JSON text casts corrected the PostgreSQL driver boundary. The next attempt passed six groups before a cold Realtime join missed the 15-second deadline. A subsequent expanded run reached the private PDF range and received HTTP 503 after five passing groups. The first successful range returned the correct HTTP 206 and bytes. Availability failures stay in the ledger. [Initial service run](Receipts/messaging-live.json) · [First range proof](Receipts/messaging-live-recheck.json) · [Expanded run](Receipts/final-messaging.json)

Across guarded runs, 15 independent groups reached their assertions. The four incomplete results from the extended run are retained in their original receipt, followed by the fresh-session recheck.

- request, participant roles and private session boundaries
- receipt recovery, notifications and recipient device acknowledgements
- protected typing expiry, block precedence, retained history and restored grant
- per-account hide, submitted evidence and 24-hour tombstones
- bounded history pages and concurrent submissions
- private file validation, byte integrity, range access and revocation
- JPEG, restricted Storage capabilities and abandoned staging
- immutable attachment associations, format checks and concurrent removal
- revoked Auth session and current participant positive control
- atomic sender cap, competing withdrawal and eligible Student-to-Student messaging
- rejection cooldown, withdrawal and eligible Alumni-to-Alumni conversation
- send versus block and monotonically visible deletion during read
- independent Realtime personal topic authorization
- concurrent introductions retain one canonical pair, introduction and request notification
- concurrent devices converge on read, unread and participant-specific preview

## Earlier failures and evidence reuse

Three legacy embedded expectations assumed the old data paths. Replacements assert the authorized command and denial of old protected reads. The first static check identified a type mismatch and other diagnostics. Later checks found a retained context lint and missing direct imports in the preview. Each attempt has a separate receipt. The accepted registration dropdown and earlier CMS, community and project visual baselines are reused for unchanged screens. The Phase 14 browser exercise covers the changed messaging surfaces. Profile contact now uses pair membership to resolve reconciled identifiers, so earlier visual evidence covers only the unchanged profile layout. The full Flutter and embedded suites exercise shared callers again. [Phase 13A qualification](../Phase13A/Verification.md)

## Executed commands

Receipts retain the actual argument list, start time, exit code and sanitized observations. Displayed commands omit ephemeral settings and credentials.

| Start (UTC) | Command | Exit | Receipt |
|---|---|---:|---|
| 2026-12-16T15:23:45 | `python3 tools/phase03.py stage-migrations campconnect-p03-c967016c8592db46` | 0 | [stage-migrations](Receipts/stage-migrations.json) |
| 2026-12-16T15:24:15 | `python3 tools/phase03.py migrate campconnect-p03-c967016c8592db46` | 0 | [migrate](Receipts/migrate.json) |
| 2026-12-16T15:24:19 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [stage-functions](Receipts/stage-functions.json) |
| 2026-12-16T15:24:22 | `python3 tools/phase03.py manifest campconnect-p03-c967016c8592db46` | 0 | [manifest](Receipts/manifest.json) |
| 2026-12-16T15:24:25 | `python3 tools/phase03.py shared-fixtures campconnect-p03-c967016c8592db46` | 0 | [fixtures](Receipts/fixtures.json) |
| 2026-12-16T15:24:26 | `npm --prefix supabase test` | 1 | [backend-initial](Receipts/backend-initial.json) |
| 2026-12-16T15:28:28 | `flutter analyze --no-pub` | 1 | [analyze-initial](Receipts/analyze-initial.json) |
| 2026-12-16T15:30:51 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [stage-final](Receipts/stage-final.json) |
| 2026-12-16T15:30:54 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [reload-stop](Receipts/reload-stop.json) |
| 2026-12-16T15:30:57 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [reload-start](Receipts/reload-start.json) |
| 2026-12-16T15:31:06 | `python3 tools/phase03.py health-review campconnect-p03-c967016c8592db46` | 0 | [health](Receipts/health.json) |
| 2026-12-16T15:32:54 | `python3 tools/phase03.py messaging campconnect-p03-c967016c8592db46` | 1 | [messaging-live](Receipts/messaging-live.json) |
| 2026-12-16T15:38:45 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [stage-receipt-fix](Receipts/stage-receipt-fix.json) |
| 2026-12-16T15:38:49 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [restart-fix-stop](Receipts/restart-fix-stop.json) |
| 2026-12-16T15:38:51 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [restart-fix-start](Receipts/restart-fix-start.json) |
| 2026-12-16T15:38:57 | `python3 tools/phase03.py messaging campconnect-p03-c967016c8592db46` | 1 | [messaging-live-recheck](Receipts/messaging-live-recheck.json) |
| 2026-12-16T15:41:49 | `python3 tools/phase03.py stage-migrations campconnect-p03-c967016c8592db46` | 0 | [stage-cleanup](Receipts/stage-cleanup.json) |
| 2026-12-16T15:41:54 | `python3 tools/phase03.py migrate campconnect-p03-c967016c8592db46` | 0 | [migrate-cleanup](Receipts/migrate-cleanup.json) |
| 2026-12-16T15:42:01 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [stage-release](Receipts/stage-release.json) |
| 2026-12-16T15:42:07 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [build-stop](Receipts/build-stop.json) |
| 2026-12-16T15:42:14 | `flutter analyze --no-pub` | 1 | [analyze](Receipts/analyze.json) |
| 2026-12-16T15:43:27 | `flutter analyze --no-pub` | 0 | [analyzer-final](Receipts/analyzer-final.json) |
| 2026-12-16T15:43:53 | `flutter build web --no-wasm-dry-run --no-web-resources-cdn --output=build/phase14-web --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [web](Receipts/web.json) |
| 2026-12-16T15:46:40 | `node supabase/integration/architecture-gates.mjs` | 0 | [architecture](Receipts/architecture.json) |
| 2026-12-16T15:46:50 | `npm --prefix supabase test` | 0 | [backend](Receipts/backend.json) |
| 2026-12-16T15:50:30 | `flutter test --no-pub --reporter expanded --concurrency=1` | 0 | [flutter](Receipts/flutter.json) |
| 2026-12-16T15:55:09 | `node tools/phase05_browser.mjs` | 0 | [sqlite](Receipts/sqlite.json) |
| 2026-12-16T15:55:38 | `flutter build apk --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [android](Receipts/android.json) |
| 2026-12-16T15:57:50 | `flutter build linux --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [linux](Receipts/linux.json) |
| 2026-12-16T15:58:59 | `flutter analyze --no-pub` | 1 | [preview-analysis](Receipts/preview-analysis.json) |
| 2026-12-16T16:00:08 | `flutter analyze --no-pub` | 0 | [preview-analysis-fixed](Receipts/preview-analysis-fixed.json) |
| 2026-12-16T16:00:33 | `flutter build web --no-wasm-dry-run --no-web-resources-cdn --output=build/phase14-web --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [web-final](Receipts/web-final.json) |
| 2026-12-16T16:03:25 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [live-start](Receipts/live-start.json) |
| 2026-12-16T16:03:30 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [live-update](Receipts/live-update.json) |
| 2026-12-16T16:03:32 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [live-reload-stop](Receipts/live-reload-stop.json) |
| 2026-12-16T16:03:34 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [live-reload-start](Receipts/live-reload-start.json) |
| 2026-12-16T16:03:39 | `python3 tools/phase03.py health-review campconnect-p03-c967016c8592db46` | 0 | [live-health](Receipts/live-health.json) |
| 2026-12-16T16:04:15 | `python3 tools/phase03.py messaging campconnect-p03-c967016c8592db46` | 1 | [final-messaging](Receipts/final-messaging.json) |
| 2026-12-16T17:47:28 | `python3 tools/phase03.py health-review campconnect-p03-c967016c8592db46` | 1 | [resumed-health](Receipts/resumed-health.json) |
| 2026-12-16T17:47:48 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [resume-start](Receipts/resume-start.json) |
| 2026-12-16T17:47:55 | `python3 tools/phase03.py health-review campconnect-p03-c967016c8592db46` | 0 | [resume-health](Receipts/resume-health.json) |
| 2026-12-16T17:48:33 | `python3 tools/phase03.py messaging-review campconnect-p03-c967016c8592db46` | 0 | [review-fixture](Receipts/review-fixture.json) |
| 2026-12-16T17:48:56 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-layout` | 1 | [browser-layout](Receipts/browser-layout.json) |
| 2026-12-16T17:50:03 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-outgoing` | 0 | [browser-outgoing](Receipts/browser-outgoing.json) |
| 2026-12-16T17:50:36 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-requests` | 0 | [browser-requests](Receipts/browser-requests.json) |
| 2026-12-16T17:51:29 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-empty` | 0 | [browser-empty](Receipts/browser-empty.json) |
| 2026-12-16T17:52:05 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-live` | 1 | [browser-live](Receipts/browser-live.json) |
| 2026-12-16T17:54:30 | `python3 tools/phase03.py stage-functions campconnect-p03-c967016c8592db46` | 0 | [preview-source-staged](Receipts/preview-source-staged.json) |
| 2026-12-16T17:54:33 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [preview-build-stop](Receipts/preview-build-stop.json) |
| 2026-12-16T17:54:36 | `flutter analyze --no-pub` | 0 | [semantics-analysis](Receipts/semantics-analysis.json) |
| 2026-12-16T17:55:12 | `flutter build web --no-wasm-dry-run --no-web-resources-cdn --output=build/phase14-web --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [semantics-web](Receipts/semantics-web.json) |
| 2026-12-16T17:57:47 | `python3 /tmp/camp14_poppler.py` | 0 | [linux-renderer](Receipts/linux-renderer.json) |
| 2026-12-16T17:58:14 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [qualified-start](Receipts/qualified-start.json) |
| 2026-12-16T17:58:20 | `python3 tools/phase03.py health-review campconnect-p03-c967016c8592db46` | 0 | [qualified-health](Receipts/qualified-health.json) |
| 2026-12-16T17:58:56 | `python3 tools/phase03.py messaging-review campconnect-p03-c967016c8592db46` | 0 | [qualified-fixtures](Receipts/qualified-fixtures.json) |
| 2026-12-16T17:59:19 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-pdf` | 0 | [browser-fixed-pdf](Receipts/browser-fixed-pdf.json) |
| 2026-12-16T18:01:08 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-live` | 1 | [browser-fixed-live](Receipts/browser-fixed-live.json) |
| 2026-12-16T18:01:52 | `python3 tools/phase03.py messaging campconnect-p03-c967016c8592db46` | 1 | [messaging-qualified](Receipts/messaging-qualified.json) |
| 2026-12-17T03:26:43 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-pdf` | 0 | [browser-fixed-pdf-attempt-2](Receipts/browser-fixed-pdf-attempt-2.json) |
| 2026-12-17T03:28:35 | `python3 tools/phase03.py messaging-review campconnect-p03-c967016c8592db46` | 0 | [qualified-fixtures-attempt-2](Receipts/qualified-fixtures-attempt-2.json) |
| 2026-12-17T03:28:55 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-layout` | 0 | [browser-fixed-layout](Receipts/browser-fixed-layout.json) |
| 2026-12-17T03:30:04 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-outgoing` | 0 | [browser-fixed-outgoing](Receipts/browser-fixed-outgoing.json) |
| 2026-12-17T03:30:36 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-live` | 1 | [browser-fixed-live-attempt-2](Receipts/browser-fixed-live-attempt-2.json) |
| 2026-12-17T03:31:45 | `python3 tools/phase03.py messaging-concurrency campconnect-p03-c967016c8592db46` | 0 | [messaging-late](Receipts/messaging-late.json) |
| 2026-12-17T03:32:49 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-requests` | 0 | [browser-fixed-requests](Receipts/browser-fixed-requests.json) |
| 2026-12-17T03:33:39 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-empty` | 0 | [browser-fixed-empty](Receipts/browser-fixed-empty.json) |
| 2026-12-17T03:34:09 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-large` | 0 | [browser-fixed-large](Receipts/browser-fixed-large.json) |
| 2026-12-17T03:34:56 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [review-build-stop](Receipts/review-build-stop.json) |
| 2026-12-17T03:35:10 | `flutter analyze --no-pub` | 0 | [final-profile-analysis](Receipts/final-profile-analysis.json) |
| 2026-12-17T03:35:57 | `flutter build web --no-wasm-dry-run --no-web-resources-cdn --output=build/phase14-web --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [final-profile-web](Receipts/final-profile-web.json) |
| 2026-12-17T03:38:43 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [review-build-start](Receipts/review-build-start.json) |
| 2026-12-17T03:38:49 | `python3 tools/phase03.py messaging-review campconnect-p03-c967016c8592db46` | 0 | [review-fixtures-final](Receipts/review-fixtures-final.json) |
| 2026-12-17T03:39:27 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-layout` | 0 | [browser-final-layout](Receipts/browser-final-layout.json) |
| 2026-12-17T03:40:42 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-outgoing` | 0 | [browser-final-outgoing](Receipts/browser-final-outgoing.json) |
| 2026-12-17T03:41:12 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-requests` | 0 | [browser-final-requests](Receipts/browser-final-requests.json) |
| 2026-12-17T03:42:00 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-empty` | 0 | [browser-final-empty](Receipts/browser-final-empty.json) |
| 2026-12-17T03:42:31 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-large` | 0 | [browser-final-large](Receipts/browser-final-large.json) |
| 2026-12-17T03:43:12 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-pdf` | 0 | [browser-final-pdf](Receipts/browser-final-pdf.json) |
| 2026-12-17T03:44:01 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-live` | 1 | [browser-final-live](Receipts/browser-final-live.json) |
| 2026-12-17T03:45:03 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-interactions` | 0 | [browser-final-interactions](Receipts/browser-final-interactions.json) |
| 2026-12-17T03:46:07 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-files` | 1 | [browser-final-files](Receipts/browser-final-files.json) |
| 2026-12-17T03:47:13 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-expiry` | 0 | [browser-final-expiry](Receipts/browser-final-expiry.json) |
| 2026-12-17T03:47:51 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-inbox-update` | 0 | [browser-final-inbox-update](Receipts/browser-final-inbox-update.json) |
| 2026-12-17T03:48:27 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-recovery` | 0 | [browser-fixed-recovery](Receipts/browser-fixed-recovery.json) |
| 2026-12-17T03:49:44 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-denial` | 0 | [browser-final-denial](Receipts/browser-final-denial.json) |
| 2026-12-17T03:50:11 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-live` | 0 | [browser-final-live-attempt-2](Receipts/browser-final-live-attempt-2.json) |
| 2026-12-17T03:50:57 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-account` | 1 | [browser-fixed-account](Receipts/browser-fixed-account.json) |
| 2026-12-17T03:52:12 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-restart` | 0 | [browser-fixed-restart](Receipts/browser-fixed-restart.json) |
| 2026-12-17T03:53:28 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-files` | 1 | [browser-final-files-attempt-2](Receipts/browser-final-files-attempt-2.json) |
| 2026-12-17T03:54:28 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-evidence` | 0 | [browser-fixed-evidence](Receipts/browser-fixed-evidence.json) |
| 2026-12-17T03:55:05 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-account` | 0 | [browser-fixed-account-attempt-2](Receipts/browser-fixed-account-attempt-2.json) |
| 2026-12-17T03:55:59 | `python3 tools/phase03.py messaging-visibility campconnect-p03-c967016c8592db46` | 0 | [messaging-visibility](Receipts/messaging-visibility.json) |
| 2026-12-17T03:56:18 | `python3 tools/phase03.py mentorship campconnect-p03-c967016c8592db46` | 0 | [mentorship-regression](Receipts/mentorship-regression.json) |
| 2026-12-17T03:57:53 | `python3 tools/phase03.py projects campconnect-p03-c967016c8592db46` | 0 | [project-regression](Receipts/project-regression.json) |
| 2026-12-17T04:02:07 | `python3 tools/phase03.py shared-fixtures campconnect-p03-c967016c8592db46` | 0 | [academic-fixture-base](Receipts/academic-fixture-base.json) |
| 2026-12-17T04:02:14 | `python3 tools/phase03.py academic-documents campconnect-p03-c967016c8592db46` | 0 | [academic-regression](Receipts/academic-regression.json) |
| 2026-12-17T04:03:30 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-files` | 1 | [browser-final-files-attempt-3](Receipts/browser-final-files-attempt-3.json) |
| 2026-12-17T04:04:32 | `python3 tools/phase03.py check campconnect-p03-c967016c8592db46` | 0 | [loopback](Receipts/loopback.json) |
| 2026-12-17T04:04:37 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [final-stop](Receipts/final-stop.json) |
| 2026-12-17T04:04:55 | `/usr/bin/python3 tools/phase03.py start-review campconnect-p03-aec9f9a6d97fe718` | 0 | [historical-start](Receipts/historical-start.json) |
| 2026-12-17T04:05:18 | `/usr/bin/python3 tools/phase03.py check campconnect-p03-aec9f9a6d97fe718` | 0 | [historical-check](Receipts/historical-check.json) |
| 2026-12-17T04:05:21 | `/usr/bin/python3 tools/phase03.py rehearse-messaging campconnect-p03-aec9f9a6d97fe718` | 0 | [historical-reconstruction](Receipts/historical-reconstruction.json) |
| 2026-12-17T04:05:31 | `/usr/bin/python3 tools/phase03.py stop campconnect-p03-aec9f9a6d97fe718` | 0 | [historical-stop](Receipts/historical-stop.json) |
| 2026-12-17T04:05:40 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [final-render-start](Receipts/final-render-start.json) |
| 2026-12-17T04:05:46 | `python3 tools/phase03.py check campconnect-p03-c967016c8592db46` | 0 | [final-render](Receipts/final-render.json) |
| 2026-12-17T04:05:49 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-deletion` | 0 | [browser-final-deletion](Receipts/browser-final-deletion.json) |
| 2026-12-17T04:06:49 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-files` | 1 | [browser-final-files-attempt-4](Receipts/browser-final-files-attempt-4.json) |
| 2026-12-17T04:08:16 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [final-render-stop](Receipts/final-render-stop.json) |
| 2026-12-17T04:08:30 | `flutter test --no-pub --reporter expanded --concurrency=1` | 0 | [flutter-final](Receipts/flutter-final.json) |
| 2026-12-17T04:13:43 | `node tools/phase05_browser.mjs` | 0 | [sqlite-final](Receipts/sqlite-final.json) |
| 2026-12-17T04:14:13 | `node supabase/integration/architecture-gates.mjs` | 0 | [architecture-final](Receipts/architecture-final.json) |
| 2026-12-17T04:14:23 | `npm --prefix supabase test` | 0 | [backend-final](Receipts/backend-final.json) |
| 2026-12-17T04:18:27 | `flutter build apk --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [android-final](Receipts/android-final.json) |
| 2026-12-17T04:20:33 | `flutter build linux --debug --no-pub --dart-define-from-file=.phase03/campconnect-p03-c967016c8592db46/test.json` | 0 | [linux-final](Receipts/linux-final.json) |
| 2026-12-17T04:21:04 | `python3 tools/phase03.py start-review campconnect-p03-c967016c8592db46` | 0 | [file-scope-start](Receipts/file-scope-start.json) |
| 2026-12-17T04:21:11 | `python3 tools/phase03.py check campconnect-p03-c967016c8592db46` | 0 | [file-scope](Receipts/file-scope.json) |
| 2026-12-17T04:21:14 | `python3 tools/phase03.py messaging-file-review campconnect-p03-c967016c8592db46` | 0 | [file-scope-actors](Receipts/file-scope-actors.json) |
| 2026-12-17T04:21:25 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-files` | 0 | [browser-final-files-attempt-5](Receipts/browser-final-files-attempt-5.json) |
| 2026-12-17T04:22:44 | `node tools/phase07_ui.cjs campconnect-p03-c967016c8592db46 p14-empty` | 0 | [browser-final-empty-attempt-2](Receipts/browser-final-empty-attempt-2.json) |
| 2026-12-17T04:24:46 | `python3 tools/phase03.py stop campconnect-p03-c967016c8592db46` | 0 | [file-scope-final-stop](Receipts/file-scope-final-stop.json) |

## Shutdown

Each shutdown check independently probes the recorded loopback ports, checks the owner lock, asks the CLI for its endpoints, and scans for verification processes belonging to that workspace. [loopback-shutdown](Receipts/loopback-shutdown.json) · [historical-check-shutdown](Receipts/historical-check-shutdown.json) · [final-render-shutdown](Receipts/final-render-shutdown.json) · [file-scope-shutdown](Receipts/file-scope-shutdown.json)

## Deferred and unverified boundaries

Hosted service qualification, in-flight revocation and release operations are Deferred. Physical accessibility, device export and hosted malware screening are Not Run. Security or lifecycle checks interrupted by a transport, service or rendering failure are Blocked for acceptance. See the messaging, file and Realtime matrices for the precise scope.

[Messaging](Messaging_Acceptance.md) · [Files](Message_File_Acceptance.md) · [Realtime](Realtime_Verification.md) · [Screenshot index](Screenshot_Index.md)


## Account-switch capture refresh

The account-switch run finished successfully and verified exclusion of a delayed private response. During a later repeat to refresh the mobile screenshot, the wrapper exited with signal 143. The capture had already been written. This repeat adds no passing test count. The review child subsequently exited. The named API, database and mail ports refused connections, the owner lock was available and no owned service processes were found. [Passing account check](Receipts/browser-fixed-account-attempt-2.json) · [Interrupted refresh](Receipts/final-render-interruption.json) · [Final shutdown](Receipts/file-scope-shutdown.json)

The two latest integrated browser workflows verified an authenticated image preview and both deletion scopes in a dedicated granted conversation, and both deletion scopes in an ordinary text conversation. The service groups separately asserted private object revocation and account-wide hides. [File workflow](Receipts/browser-final-files-attempt-5.json) · [Text deletion](Receipts/browser-final-deletion.json)
