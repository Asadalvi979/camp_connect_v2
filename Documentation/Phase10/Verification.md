# CampConnect Phase 10 verification

Local evidence for the production Flutter entry, PostgreSQL projections and unchanged independent community controls. The service actors, posts and media shown here are synthetic. [Completion report](../CampConnect_Phase_10_Completion_Report.md)

## Environment and commands

`P03` expands to `python3 tools/phase03.py`. `STACK` is `campconnect-p03-3bc388814164176a`. `MANIFEST` and `ANDROID_MANIFEST` refer to the guarded local test and emulator manifests under that workspace. Each numbered build uses the repository lockfile. Local Chromium used the preinstalled Playwright module. Individual nonzero attempts remain below. The initial local status check returned exit 1 for the stopped stack. Read-only inspections used Git branch/status/diff, file inventories, direct OOXML text/table extraction, SHA-256, source searches and local image inspection.

## Service, migration and engineering receipts

| Attempt | Command | Exit | Status and result |
|---|---|---:|---|
| start | `P03 start STACK` | 0 | **Passed** · Guarded startup. |
| baseline-fr111 | `P03 acceptance STACK` | 0 | **Passed** · 15 named group(s) passed. |
| stage | `P03 stage-migrations STACK` | 0 | **Passed** · Terminal exit recorded. |
| migrate | `P03 migrate STACK` | 0 | **Passed** · Guard verified 21 local migrations through 202612130005. |
| format | `dart format (Phase 10 Dart sources)` | 0 | **Passed** · Formatted 7 files (6 changed) in 0.39 seconds. |
| analysis | `flutter analyze --no-pub` | 1 | **Failed** · Three missing-brace lint findings. |
| final-format | `dart format (Phase 10 Dart sources)` | 0 | **Passed** · Formatted 7 files (0 changed) in 1.12 seconds. |
| final-analysis | `flutter analyze --no-pub` | 0 | **Passed** · No issues found. |
| final-web | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase10-web --dart-define-from-file=MANIFEST` | 0 | **Passed** · Debug artifact built. |
| final-linux | `flutter build linux --debug --no-pub --dart-define-from-file=MANIFEST` | 0 | **Passed** · Debug artifact built. |
| final-android | `flutter build apk --debug --no-pub --dart-define-from-file=ANDROID_MANIFEST` | 0 | **Passed** · Debug artifact built. |
| integration | `P03 integration STACK` | 0 | **Passed** · 14 named group(s) passed. |
| identity | `P03 identity STACK` | 0 | **Passed** · 9 named group(s) passed. |
| profiles | `P03 profiles STACK` | 0 | **Passed** · 7 named group(s) passed. |
| catalog | `P03 catalog STACK` | 0 | **Passed** · 5 named group(s) passed. |
| cms | `P03 cms STACK` | 0 | **Passed** · 4 named group(s) passed. |
| community-fixture | `P03 community-fixture STACK` | 0 | **Passed** · 1 named group(s) passed. |
| community | `P03 community STACK` | 1 | **Failed** · 1 groups passed first. Artwork checkpoint timed out. |
| suite-tests | `flutter test --no-pub --concurrency=2 --reporter expanded` | 0 | **Passed** · 124 passed. |
| backend | `npm --prefix supabase test` | 0 | **Passed** · 28 passed across 18 test file(s). |
| architecture | `node supabase/integration/architecture-gates.mjs` | 0 | **Passed** · Two independent R1 and R3 architecture gates passed. |
| feed-first | `P03 feed-search STACK` | 1 | **Failed** · 12 groups passed first. Deletion fixture omitted the required content field and received HTTP 400. |
| sqlite | `node tools/phase05_browser.mjs` | 0 | **Passed** · 11 named group(s) passed. |
| feed | `P03 feed-search STACK` | 0 | **Passed** · 14 named group(s) passed. |
| community-repeat | `P03 community STACK` | 0 | **Passed** · 11 named group(s) passed. |
| drafts | `P03 drafts STACK` | 0 | **Passed** · 17 named group(s) passed. |
| acceptance | `P03 acceptance STACK` | 0 | **Passed** · 15 named group(s) passed. |
| recovery | `P03 community-recovery STACK` | 1 | **Failed** · Initial personal-topic event timed out before publication. |
| updated-functions | `P03 stage-functions STACK` | 0 | **Passed** · Terminal exit recorded. |
| restart-stop | `P03 stop STACK` | 0 | **Passed** · Guarded shutdown. |
| restart-start | `P03 start STACK` | 0 | **Passed** · Guarded startup. |
| recovery-repeat | `P03 community-recovery STACK` | 0 | **Passed** · 16 named group(s) passed. |
| overview-final | `P03 integration STACK` | 0 | **Passed** · 14 named group(s) passed. |
| fixture-final | `P03 feed-search STACK` | 0 | **Passed** · 14 named group(s) passed. |
| verified-web | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase10-web --dart-define-from-file=MANIFEST` | 0 | **Passed** · Debug artifact built. |
| verified-analysis | `flutter analyze --no-pub` | 1 | **Failed** · Two missing-brace lint findings in the compact overview. |
| release-analysis | `flutter analyze --no-pub` | 0 | **Passed** · No issues found. |
| backend-final | `npm --prefix supabase test` | 0 | **Passed** · 28 passed across 18 test file(s). |
| complete-tests | `flutter test --no-pub --concurrency=4 --reporter expanded` | 1 | **Failed** · The run overlapped a source edit and compiled with inconsistent versions of the paging API. A full run on frozen sources follows. |
| candidate-analysis | `flutter analyze --no-pub` | 0 | **Passed** · No issues found. |
| context-test | `P03 feed-search STACK` | 0 | **Passed** · 16 named group(s) passed. |
| platform-linux | `flutter build linux --debug --no-pub --dart-define-from-file=MANIFEST` | 0 | **Passed** · Debug artifact built. |
| platform-android | `flutter build apk --debug --no-pub --dart-define-from-file=ANDROID_MANIFEST` | 0 | **Passed** · Debug artifact built. |
| accept-tests | `flutter test --no-pub --concurrency=4 --reporter expanded` | 0 | **Passed** · 125 passed. |
| accepted-web | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=/tmp/camp10/accepted-web --dart-define-from-file=MANIFEST` | 0 | **Passed** · Debug artifact built. |
| listings-final | `P03 feed-search STACK` | 0 | **Passed** · 17 named group(s) passed. |
| clean-prepare | `P03 prepare` | 0 | **Passed** · New owned workspace campconnect-p03-393c613dbae4a155. |
| historical-prepare | `P03 prepare-legacy` | 0 | **Passed** · New owned workspace campconnect-p03-dd7748cda0508fff. |
| source-review | `git diff --check` | 0 | **Passed** · Terminal exit recorded. |
| srs-final | `sha256sum Documentation/SRS/CampConnect_SRS_v1.3.docx` | 0 | **Passed** · Terminal exit recorded. |
| syntax-feed | `node --check supabase/integration/phase10.mjs` | 0 | **Passed** · Terminal exit recorded. |
| syntax-ui | `node --check tools/phase10_ui.cjs` | 0 | **Passed** · Terminal exit recorded. |
| syntax-overview | `node --check supabase/functions/campus/home.mjs` | 0 | **Passed** · Terminal exit recorded. |
| syntax-entry | `node --check tools/phase07_ui.cjs` | 0 | **Passed** · Terminal exit recorded. |
| final-stop | `P03 stop STACK` | 0 | **Passed** · Guarded shutdown. |
| clean-start | `P03 start CLEAN` | 0 | **Passed** · Guarded startup. |
| clean-migrate | `P03 migrate CLEAN` | 0 | **Passed** · Guard verified 21 local migrations through 202612130005. |
| clean-stop | `P03 stop CLEAN` | 0 | **Passed** · Guarded shutdown. |
| historical-start | `P03 start HISTORICAL` | 0 | **Passed** · Guarded startup. |
| historical-rehearse | `P03 rehearse HISTORICAL` | 0 | **Passed** · 6 groups passed, including historical rows, rollback, reconciliation and committed cutover. |
| historical-stop | `P03 stop HISTORICAL` | 0 | **Passed** · Guarded shutdown. |
| closure-analysis | `flutter analyze --no-pub` | 0 | **Passed** · No issues found. |
| closure-tests | `flutter test --no-pub --concurrency=4 --reporter expanded` | 0 | **Passed** · 126 passed. |
| crosslinks | `verify report and ledger links` | 0 | **Passed** · 26 report sections, all report and ledger paths, and 32 PNG files verified. |

## Historical evidence

The clean workspace was `campconnect-p03-393c613dbae4a155` and the historical workspace was `campconnect-p03-dd7748cda0508fff`. The guarded receipts below apply only to those disposable identities. The historical runner reported the following groups.

- synthetic historical baseline, migration checks and pre-cutover rollback
- Phase 09 transactional rollback retains all twelve historic rows and removes the uncommitted projections
- CMS reconciliation: one canonical and two noncanonical owned claims; four unresolved historical records; no guessed origins
- catalog migration: seven original identifiers and labels retained; zero inferred assignments, fixtures or published records
- twelve historical community records including order, replies, reaction, report, frozen receipt and unresolved private membership
- committed cutover, three UUID mappings, four holds, restricted audience, nine relationship and audit records and acknowledged write retained across reconciliation

## Interrupted wrapper receipts

One full Flutter runner printed 125 passes before its wrapper exited 143 without an inner terminal receipt. A Web runner also printed its successful artifact path before its wrapper exited 143. Counted suite/build passes below use separate terminal receipts.

## Production-browser receipts

| Attempt | Command | Exit | Status and result |
|---|---|---:|---|
| ui-sizes | `node tools/phase07_ui.cjs STACK p10-sizes` | 1 | **Failed** · Expected an exact notice label at a compact viewport. |
| ui-alumni | `node tools/phase07_ui.cjs STACK p10-alumni` | 0 | **Passed** · alumni-390x844, alumni-1440x900. Finished. |
| ui-large | `node tools/phase07_ui.cjs STACK p10-large` | 1 | **Failed** · Expected an exact notice label at a compact viewport. |
| ui-states | `node tools/phase07_ui.cjs STACK p10-states` | 1 | **Failed** · feed-loading. Phase 10 browser stopped states feed-loading TimeoutError phase10_ui.cjs:86. |
| ui-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 1 | **Failed** · member-results, academic-filters, search-communities. Phase 10 browser stopped discovery search-communities TimeoutError phase10_ui.cjs:106. |
| ui-composer | `node tools/phase07_ui.cjs STACK p10-composer` | 1 | **Failed** · Phase 10 browser stopped composer open Write a community post TimeoutError phase10_ui.cjs:128. |
| ui-feed | `node tools/phase07_ui.cjs STACK p10-feed` | 1 | **Failed** · notices. Phase 10 browser stopped feed my-communities TimeoutError phase10_ui.cjs:13. |
| ui-reconnect | `node tools/phase07_ui.cjs STACK p10-reconnect` | 1 | **Failed** · Phase 10 browser stopped reconnect open Home TimeoutError phase10_ui.cjs:37. |
| ui-revocation | `node tools/phase07_ui.cjs STACK p10-revocation` | 1 | **Failed** · Phase 10 browser stopped revocation open Home TimeoutError phase10_ui.cjs:60. |
| ui-final-sizes | `node tools/phase07_ui.cjs STACK p10-sizes` | 0 | **Passed** · sizes-360x800, sizes-390x844, sizes-768x1024, sizes-1024x768, sizes-1440x900, sizes-1920x1080. Finished. |
| ui-final-alumni | `node tools/phase07_ui.cjs STACK p10-alumni` | 0 | **Passed** · alumni-390x844, alumni-1440x900. Finished. |
| ui-final-large | `node tools/phase07_ui.cjs STACK p10-large` | 0 | **Passed** · large-390x844, large-1440x900. Finished. |
| ui-final-states | `node tools/phase07_ui.cjs STACK p10-states` | 0 | **Passed** · feed-loading. Finished. |
| ui-final-composer | `node tools/phase07_ui.cjs STACK p10-composer` | 0 | **Passed** · post-composer. Finished. |
| ui-final-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 1 | **Failed** · member-results, academic-filters. Phase 10 browser stopped discovery open Clear filters TimeoutError phase10_ui.cjs:130. |
| ui-final-feed | `node tools/phase07_ui.cjs STACK p10-feed` | 1 | **Failed** · notices, my-communities. Phase 10 browser stopped feed open All posts Error phase10_ui.cjs:25. |
| ui-final-reconnect | `node tools/phase07_ui.cjs STACK p10-reconnect` | 0 | **Passed** · reconnecting. Finished. |
| ui-final-revocation | `node tools/phase07_ui.cjs STACK p10-revocation` | 0 | **Passed** · membership-revoked, switched-account. Finished. |
| ui-final-search-race | `node tools/phase07_ui.cjs STACK p10-search-race` | 0 | **Passed** · older real member response discarded after debounced replacement. Finished. |
| ui-refined-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 1 | **Failed** · member-results, academic-filters. Phase 10 browser stopped discovery query Communities length 32 TimeoutError phase10_ui.cjs:139. |
| ui-refined-feed | `node tools/phase07_ui.cjs STACK p10-feed` | 1 | **Failed** · notices, my-communities, single-image, multiple-images, fullscreen-gallery, text-only. Phase 10 browser stopped feed text-only Error phase10_ui.cjs:32. |
| ui-explore | `node tools/phase07_ui.cjs STACK p10-explore` | 0 | **Passed** · explore-people. Finished. |
| ui-resource-entry | `node tools/phase07_ui.cjs STACK p10-resource-entry` | 0 | **Passed** · real library entry rendered. Finished. |
| ui-accept-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 1 | **Failed** · member-results, academic-filters. Phase 10 browser stopped discovery open Member filters TimeoutError phase10_ui.cjs:12. |
| ui-accept-pagination | `node tools/phase07_ui.cjs STACK p10-pagination` | 1 | **Failed** · Phase 10 browser stopped pagination locate older result Error phase10_ui.cjs:76. |
| ui-accept-isolation | `node tools/phase07_ui.cjs STACK p10-isolation` | 1 | **Failed** · Phase 10 browser stopped isolation open Log out TimeoutError phase10_ui.cjs:456. |
| ui-resumed-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 0 | **Passed** · member-results, academic-filters, search-communities, search-resources, search-projects, no-search-results. Finished. |
| ui-resumed-pagination | `node tools/phase07_ui.cjs STACK p10-pagination` | 0 | **Passed** · feed-pagination, older page rendered after cursor read. Finished. |
| ui-resumed-isolation | `node tools/phase07_ui.cjs STACK p10-isolation` | 0 | **Passed** · account-switch-pending-search, held authorized result cannot populate the second account. Finished. |
| ui-retry | `node tools/phase07_ui.cjs STACK p10-retry` | 0 | **Passed** · feed-connection-error, retry restored the authorized feed. Finished. |
| ui-empty | `node tools/phase07_ui.cjs STACK p10-empty` | 0 | **Passed** · empty-joined-feed. Finished. |
| ui-listings-discovery | `node tools/phase07_ui.cjs STACK p10-discovery` | 0 | **Passed** · member-results, academic-filters, search-communities, search-resources, search-projects, no-search-results. Finished. |
| ui-listings-sizes | `node tools/phase07_ui.cjs STACK p10-sizes` | 0 | **Passed** · sizes-360x800, sizes-390x844, sizes-768x1024, sizes-1024x768, sizes-1440x900, sizes-1920x1080. Finished. |
| ui-combined-feed | `node tools/phase07_ui.cjs STACK p10-feed` | 0 | **Passed** · notices, my-communities, single-image, multiple-images, fullscreen-gallery, text-only, feed-pagination, older page rendered after cursor read. Finished. |

## Real-service acceptance observations

### Feed and search

- default, joined open, approved private and verified department inclusion
- unjoined communities and mismatched department absent
- direct RPC denies pending, admin and unauthenticated actors
- invalid cursors and unbounded pages rejected
- member directory filters and public fields, confidential snippets and private post search isolation
- search pages repeat deterministically and role filters exclude other roles
- published resource and project are discoverable through safe member search projections
- production overview reuses role-aware work and excludes the duplicate timeline
- stable repeated cursor and concurrent newer publication
- report retains publication and author-scoped reactions and counts reconcile
- leave, fresh approval and removal fenced across current and older feed pages
- ordered private carousel and current Storage membership controls
- timestamp ties use stable community and post identifiers
- unverified and changed academic assignments remove department feed while campus control stays visible
- suspended synthetic actor gets explicit authorization error on feed and directory
- community archive and author deletion removed from current and cursor reads
- role-addressed published notices follow Home permissions
- Local authenticated feed HTTP ms 186
- Feed eligibility and ordering plan Limit execution ms 21.613
- Directory candidate plan Limit execution ms 1.961
- Authenticated RPC plan feed Function Scan rows 21 shared hits 2002 ms 117.158
- Authenticated RPC plan people Function Scan rows 21 shared hits 1493 ms 51.07

### Strict Realtime recovery

- approved reader receives opaque event and can fetch new post
- refreshed token reconnects and receives ordered delivery
- disconnected commit and protected reconciliation 1
- disconnected commit and protected reconciliation 2
- disconnected commit and protected reconciliation 3
- voluntary leave denies delivery and recovery reads
- review after leave restores both paths
- existing socket after membership removal
- reviewed readmission restores delivery
- existing socket after department transfer
- return to department keeps previous approval revoked
- fresh private approval after department return restores delivery
- pending account on its own topic cannot receive community content or recover rows
- switch back to approved account restores protected reads and delivery
- archive invalidates the open view, denies publication and denies recovery reads
- existing socket after account suspension

### Independent FR-111

- migration, policy, trigger and private bucket catalog
- synthetic actor matrix and idempotent replay
- local Auth password login student
- local Auth password login alumni
- local Auth password login outsider
- local Auth password login moved
- local Auth password login pending
- local Auth password login admin
- R1 positive control: owner can read the private post and file
- R1 row denial for alumni
- R1 file denial for alumni
- R1 row denial for outsider
- R1 file denial for outsider
- R1 row denial for moved
- R1 file denial for moved

## Browser boundaries

The search driver observes real RPC responses. The final positive listings came from a synthetic resource saved through the supported metadata action and a project confirmed by the trusted draft receipt. A held, successful private community-picker response was released after another synthetic member signed in, and the second account retained the empty authorized result. Gallery captures include keyboard advancement to image two and dismissal by Escape. The retry capture uses a browser-local interruption of the feed request. The empty joined-feed capture had a successful RPC returning zero rows.

## Rendered evidence

Each link opens the locally rendered PNG. The viewport dimensions below are read from the artifact. The large-text cases request a 32 px browser root and use the production app’s text scaler.

| Capture | Dimensions |
|---|---:|
| [academic-filters](screenshots/academic-filters.png) | 1440 × 960 |
| [account-switch-pending-search](screenshots/account-switch-pending-search.png) | 1440 × 960 |
| [alumni-1440x900](screenshots/alumni-1440x900.png) | 1440 × 900 |
| [alumni-390x844](screenshots/alumni-390x844.png) | 390 × 844 |
| [empty-joined-feed](screenshots/empty-joined-feed.png) | 1440 × 960 |
| [explore-people](screenshots/explore-people.png) | 1440 × 960 |
| [feed-connection-error](screenshots/feed-connection-error.png) | 1440 × 960 |
| [feed-loading](screenshots/feed-loading.png) | 1440 × 960 |
| [feed-pagination](screenshots/feed-pagination.png) | 1440 × 960 |
| [fullscreen-gallery](screenshots/fullscreen-gallery.png) | 1440 × 960 |
| [large-1440x900](screenshots/large-1440x900.png) | 1440 × 900 |
| [large-390x844](screenshots/large-390x844.png) | 390 × 844 |
| [member-results](screenshots/member-results.png) | 1440 × 960 |
| [membership-revoked](screenshots/membership-revoked.png) | 1440 × 960 |
| [multiple-images](screenshots/multiple-images.png) | 1440 × 960 |
| [my-communities](screenshots/my-communities.png) | 1440 × 960 |
| [no-search-results](screenshots/no-search-results.png) | 1440 × 960 |
| [notices](screenshots/notices.png) | 1440 × 960 |
| [post-composer](screenshots/post-composer.png) | 1440 × 960 |
| [reconnecting](screenshots/reconnecting.png) | 1440 × 960 |
| [search-communities](screenshots/search-communities.png) | 1440 × 960 |
| [search-projects](screenshots/search-projects.png) | 1440 × 960 |
| [search-resources](screenshots/search-resources.png) | 1440 × 960 |
| [single-image](screenshots/single-image.png) | 1440 × 960 |
| [sizes-1024x768](screenshots/sizes-1024x768.png) | 1024 × 768 |
| [sizes-1440x900](screenshots/sizes-1440x900.png) | 1440 × 900 |
| [sizes-1920x1080](screenshots/sizes-1920x1080.png) | 1920 × 1080 |
| [sizes-360x800](screenshots/sizes-360x800.png) | 360 × 800 |
| [sizes-390x844](screenshots/sizes-390x844.png) | 390 × 844 |
| [sizes-768x1024](screenshots/sizes-768x1024.png) | 768 × 1024 |
| [switched-account](screenshots/switched-account.png) | 1440 × 960 |
| [text-only](screenshots/text-only.png) | 1440 × 960 |

## Outstanding qualification

**Local evidence boundaries.** Initial feed failure and retry were exercised in Chromium. A failure confined to a later cursor request, every individual Home shortcut on each operating system, and all native input combinations were not independently rendered. The separate Flutter paging test covers a second-page timeout, changed authorizations, and a successful retry that omits the removed record.

**Blocked for production.** Publication HTTP 500 root cause, intended deployment-runtime reliability, hosted FR-111 security/incident review, bearer links, R2, registrar and CMS assurance, OTP attempt enforcement, Admin inactivity, Brevo delivery, identity retention, deletion policy, backup/restore and release approval remain open.

**Deferred.** Realistic campus concurrency/p95 measurement, independent WCAG and assistive-technology review, hardware input and device coverage, and later domain lifecycles require their own qualification.

**Not Run.** Production or hosted service tests, physical Android/iOS runtime, iOS/macOS/Windows builds and deployment. Earlier Phase 09B cold/warm evidence remains available in its original ledger.
