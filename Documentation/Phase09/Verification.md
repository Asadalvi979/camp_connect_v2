# Phase 09 verification

## Owner disposition · December 13, 2026

The owner accepted Phase 09 for local progression to Phase 10. The historical submission HTTP 500 and deployment-runtime reliability remain mandatory production release blockers. Historical attempts and judgments below retain their original context. [Owner decision](../DECISIONS.md)

**Disposition: Phase 09 remains open.** The December 12–13, 2026 investigation used named disposable Supabase stacks, synthetic identities and the production Flutter entry.

## Passed

| Check | Evidence |
|---|---|
| Unchanged FR-111 gate following migration | Owner retained both reads. Alumni, outsider and moved member each lost both protected reads. |
| Corrected real-service drafts | 17 named checks passed, including concurrent photo submission, lost acknowledgement, reconciliation, conflict, stale epoch, removal and changed department. |
| New community integration | Eleven named groups passed, covering four publication forms, original and edited order, actual image bytes, failure recovery, duplicate and conflicting retries, REST, Storage, Home, Edge, one-level discussions, reactions, reporting, request and suggestion visibility. |
| Private topics, warm | Three successive independent positive and negative WebSocket join pairs passed. |
| Clean reconstruction | Twenty migrations applied. A separate historical stack rehearsed rollback, cutover and preserved mappings/holds. Both test stacks stopped. |
| Build evidence | Static analysis and Web, Linux and Android debug builds each exited 0. A build alone does not exercise native device behavior. |

## Failed attempts

The original receipt run on the previously staged Edge build returned HTTP 400 for a valid fixture. The same fixture passed after staging the bounded PNG decoder and restarting the owned services. The original cold private-topic attempt failed, followed by success on a warm service. A full widget run exposed an offscreen Back button in the mobile form test. The test now scrolls to the actual control.

## Blocked, deferred and not run

Hosting, production credentials, deployment, real identities and external delivery are outside the authorized workspace. Captures and native runtime evidence are credited individually below. Preserve prior institutional verification and release gates.

## Reproduction

Use python3 tools/phase03.py ACTION OWNED_STACK from the repository. The runner validates owner metadata before starting any service action. Never paste generated local configuration, database URLs, credentials, JWTs or fixture passwords into evidence. Fresh construction uses prepare then start and migrate. Historical reconciliation uses prepare-legacy then start and rehearse. Both stop their own stack.

[Phase 09 report](../CampConnect_Phase_09_Completion_Report.md)





## Final command ledger

Execution on December 12–13, 2026. The service command prefix `P03` expands to `python3 tools/phase03.py`. STACK is the guarded synthetic stack `campconnect-p03-3bc388814164176a`. MANIFEST and ANDROID_MANIFEST are its generated `test.json` and `test-android.json` files under `.phase03/STACK/`. The separate clean and historical workspaces are identified below. Each row reports the exit status of the actual process. A named check can contain multiple assertions. The first attempt after the eligibility migration printed eight passing live checks before the enclosing process terminated with exit 143. It had no recorded test exit and is excluded. The controlled repeat recorded both cold and warm exits.

| Run | Command | Exit | Result |
|---|---|---:|---|
| finish-analysis | `flutter analyze --no-pub` | 0 | No analyzer issues |
| art-tests | `flutter test --no-pub --concurrency=2 --reporter expanded` | 0 | 117 tests passed |
| finish-embedded | `npm --prefix supabase test` | 0 | 28 tests passed across 18 test files, including the previous 26 |
| finish-architecture | `node supabase/integration/architecture-gates.mjs` | 0 | 2 independent gates passed |
| art-web | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase09-web --dart-define-from-file=MANIFEST` | 0 | Web debug build |
| art-linux | `flutter build linux --debug --no-pub --dart-define-from-file=MANIFEST` | 0 | Linux debug build |
| art-android | `flutter build apk --debug --no-pub --dart-define-from-file=ANDROID_MANIFEST` | 0 | Android debug APK |
| art-sqlite | `node tools/phase05_browser.mjs` | 0 | 11 Chromium SQLite scenarios |
| reg-standard | `P03 integration STACK` | 0 | 14 named checks passed |
| reg-identity | `P03 identity STACK` | 0 | 9 named checks passed |
| reg-profiles | `P03 profiles STACK` | 0 | 7 named checks passed |
| reg-catalog | `P03 catalog STACK` | 0 | 5 named checks passed |
| reg-cms | `P03 cms STACK` | 0 | 4 named checks passed |
| previous-drafts | `P03 drafts STACK` | 1 | Saved Edge build rejected valid photo with HTTP 400 |
| corrected-drafts | `P03 drafts STACK` | 0 | 17 named checks passed |
| reg-drafts | `P03 drafts STACK` | 0 | 17 named checks passed |
| f07-community | `P03 community STACK` | 0 | 10 named checks passed |
| art-community | `P03 community STACK` | 1 | Admin could not stage artwork with the original policy |
| finish-community | `P03 community STACK` | 0 | 11 named checks passed |
| finish-fixture | `P03 community-fixture STACK` | 0 | 1 named checks passed |
| finish-fr111 | `P03 acceptance STACK` | 0 | 15 named checks passed |
| finish-topics | `P03 community-realtime STACK` | 1 | Failed during the first pair on an already-running service |
| finish-observed | `P03 community-realtime STACK` | 0 | 3 named checks passed |
| rt-warm | `P03 community-realtime STACK` | 0 | 3 named checks passed |
| rt-cold | `P03 community-realtime STACK` | 0 | 3 named checks passed |
| authority-topics | `P03 community-realtime STACK` | 0 | 3 named checks passed |
| events | `P03 community-events STACK` | 1 | Initial acknowledged subscription timed out waiting for a checkpoint |
| events-diagnosed | `P03 community-events STACK` | 1 | Wire payload contained a transport-generated message ID |
| events-wire | `P03 community-events STACK` | 1 | One committed checkpoint, zero broadcasts observed within the deadline |
| finish-migration | `P03 migrate STACK` | 0 | Applied the scoped artwork staging permission |
| final-shutdown | `P03 stop STACK` | 0 | Named local services stopped |
| events-ready | `P03 community-events STACK` | 0 | 7 named checks passed |
| art-cold | `P03 community-events STACK` | 0 | 8 named checks passed |
| art-warm | `P03 community-events STACK` | 0 | 8 named checks passed |
| art-clean-migrations | `P03 migrate CLEAN` | 0 | 20 ordered migrations applied |
| art-legacy-migrations | `P03 rehearse HISTORICAL` | 0 | 6 named checks passed |

The clean target was prepared with `P03 prepare`, started, migrated and stopped. The final historical target used `P03 prepare-legacy`, `start`, `rehearse` and `stop`. Each returned 0. Identifiers: CLEAN `campconnect-p03-d28b52795774e154` and HISTORICAL `campconnect-p03-b184616aa6048975`. The initial preserved-stack start, function staging, stop and restart returned 0. A final cold stop and start each returned 0. Final standard, identity, profiles, catalog, CMS and receipt regressions use the completed schema. Cold and warm WAL controls were run on the artwork schema before the isolated upload permission change. The six original Phase 08 / 08.1 negative cases were used with the owner's approval.

The final artwork upload initially failed against the private administrator predicate. A privilege query on the guarded database returned false for direct execution by the authenticated role. Migration 202612130004 exposes only the group-scoped staging decision, and the Storage upload acknowledgement policy checks the same decision. Afterward the Admin upload succeeded, invalid content was rejected, and removed artwork became unreadable. The first resumed full Flutter run exited 1 when the new form test tapped an unbuilt Back button. It now scrolls the form to that control before tapping. An illustrated community fixture run exited 1 when the test counted matching comment IDs across two different posts. Its replacement assertion counts the complete database target key (community, post, comment and actor). A corrected run completed seven initial groups. The expanded suite now also exercises invitation, archiving and own-content deletion. Its first invite fixture omitted the title field sent by the Flutter composer. The final run used the production payload.

## Realtime interpretation

An acknowledged subscription once received no copy of a checkpoint committed to PostgreSQL during the 15-second observation. The pinned Realtime v2.190.3 SQL function adds a random transport message ID to empty object payloads. The final test requires exactly that ID, verifies it against the stored event, and independently checks the protected row. It places a marker on the same personal topic before and after each new publication. A positive control and another after readmission prevent an idle socket from satisfying the denial assertions.

The final test observes the logical WAL sender in streaming state before beginning. Initial connections and refreshed sessions passed the full eight checks on both the freshly restarted service and the subsequently running service. The earlier missed event was genuine. The observations do not isolate a unique cause for that historical loss or the initial private-topic failure. A later warm topic-join run also failed during the first owner/outsider pair (exit 1). Its original log did not distinguish timeout from closure. The instrumented repeat reports each role and acknowledgement time below. Realtime reliability remains open across startup and already-running services. No production application's permissions depend on a WebSocket being promptly disconnected.

The last warm join failure was recorded at 06:09:17 UTC. The named service log records registry/metrics initialization at 06:09:21 and a replication connection plus slot startup at 06:09:25. These observations place service reinitialization near this failed acknowledgement. They do not establish why the process reinitialized or explain the earlier missing committed broadcast. The subsequent timed repeat returned three owner acknowledgements and three unrelated-member denials. The diagnostic logged only the reported role, protocol outcome and elapsed time. No private data was observed on an unauthorized socket.

The final eight-check test also held the same socket while the account returned to its former department. The member remained denied until a new reviewed private admission. A repaired assignment alone cannot resurrect a prior approval.

## PNG runtime diagnostic

The pinned binary was Edge Runtime v1.81.0-r0. A standalone loopback service using that binary received only a known PNG fixture. With 12 compressed IDAT bytes and four expected output bytes, `inflateSync(idat, {info:true, maxOutputLength:4})` returned a four-byte Buffer directly. Its engine and consumed-byte counter were absent. The diagnostic exited 0. The old validator expected a Node information object, causing the valid publication to return HTTP 400. The repaired run applied the original content, ownership, limits and receipt checks.

## Per-check observations

### finish-observed

- Observed owner join result ok after 39 ms
- Observed unrelated member join result error after 5034 ms
- private-topic fresh connection and authorization 1
- Observed owner join result ok after 38 ms
- Observed unrelated member join result error after 5028 ms
- private-topic fresh connection and authorization 2
- Observed owner join result ok after 40 ms
- Observed unrelated member join result error after 5029 ms
- private-topic fresh connection and authorization 3

### corrected-drafts

- project first receipt lookup
- project concurrent submission and lost acknowledgement
- project reconciliation after ignored response
- project rejects changed payload and stale epoch
- receipt rows denied through member REST
- another owner cannot reuse or inspect an operation
- removed project receipt denied
- managed photo upload and receipt permission
- post first receipt lookup
- post concurrent submission and lost acknowledgement
- post reconciliation after ignored response
- post rejects changed payload and stale epoch
- department changed before replay
- membership revoked before replay
- invalid project retains no server receipt
- Suspended blocks queued submission
- Deactivated blocks queued submission

### finish-community

- General Campus activation and admin-only catalog-backed creation
- Admin artwork staging, validated discovery images and removal from active metadata
- authorized text-only, image-only, captioned single image and ordered multi-image receipts
- optional post category, immutable receipts, retirement, author edits and clearing
- invalid bytes, foreign staging, missing upload and recovery under the same frozen operation
- existing post order edits, optimistic revision, trusted receipt and duplicate conflict
- one-level replies, reactions, report acknowledgement and reporter isolation
- membership loss fences row, object, signing, Home and discussion commands with existing session
- own pending request and suggestion remain independently reviewable
- reviewed suggestions, eligible invitation lookup, acceptance and private admission
- authors edit and remove their own comment and post; removed photos lose access

### finish-fr111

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

### art-cold

- Observed Realtime WAL sender streaming after 214 ms
- approved reader receives opaque event and can fetch new post
- Observed Realtime WAL sender streaming after 5 ms
- refreshed token reconnects and receives ordered delivery
- existing socket after membership removal
- reviewed readmission restores delivery
- existing socket after department transfer
- return to department keeps previous approval revoked
- fresh private approval after department return restores delivery
- existing socket after account suspension

### art-warm

- Observed Realtime WAL sender streaming after 5 ms
- approved reader receives opaque event and can fetch new post
- Observed Realtime WAL sender streaming after 3 ms
- refreshed token reconnects and receives ordered delivery
- existing socket after membership removal
- reviewed readmission restores delivery
- existing socket after department transfer
- return to department keeps previous approval revoked
- fresh private approval after department return restores delivery
- existing socket after account suspension

### art-legacy-migrations

- synthetic historical baseline, migration checks and pre-cutover rollback
- Phase 09 transactional rollback retains all twelve historic rows and removes the uncommitted projections
- CMS reconciliation: one canonical and two noncanonical owned claims; four unresolved historical records; no guessed origins
- catalog migration: seven original identifiers and labels retained; zero inferred assignments, fixtures or published records
- twelve historical community records including order, replies, reaction, report, frozen receipt and unresolved private membership
- committed cutover, three UUID mappings, four holds, restricted audience, nine relationship and audit records and acknowledged write retained across reconciliation

### art-sqlite

- schema upgrade and concurrent initialization
- same-owner conflicting edits preserve one revision
- concurrent bookmarks and single operation lease
- reload recovers ordered media and fields
- Chrome restart with persistent profile
- account switch fences old tab and retired session
- injected media quota rolls back SQLite revision
- unsupported shared worker fails closed
- denied IndexedDB initialization fails closed
- private contexts discard device bookmarks when closed
- clearing browser data removes local draft and file

## Production-entry screenshots

These are local Chromium captures using synthetic accounts. Mobile means a compact browser viewport. Android/Linux desktop binaries were built. Physical devices, assistive-technology sessions, iOS, macOS, Windows and hosted environments were not run. A state without a linked capture has no visual credit.

| State | Desktop | Mobile |
|---|---|---|
| admin communities | [1440 × 960](screenshots/admin-communities-desktop.png) | [390 × 844](screenshots/admin-communities-mobile.png) |
| admin community artwork | [1440 × 960](screenshots/admin-community-artwork-desktop.png) | [390 × 844](screenshots/admin-community-artwork-mobile.png) |
| admin create | [1440 × 960](screenshots/admin-create-desktop.png) | [390 × 844](screenshots/admin-create-mobile.png) |
| admin invitation | [1440 × 960](screenshots/admin-invitation-desktop.png) | [390 × 844](screenshots/admin-invitation-mobile.png) |
| admin membership review | [1440 × 960](screenshots/admin-membership-review-desktop.png) | [390 × 844](screenshots/admin-membership-review-mobile.png) |
| approved private community | [1440 × 960](screenshots/approved-private-community-desktop.png) | [390 × 844](screenshots/approved-private-community-mobile.png) |
| before community | [1440 × 960](screenshots/before-community-desktop.png) | [390 × 844](screenshots/before-community-mobile.png) |
| comments and replies | [1440 × 960](screenshots/comments-and-replies-desktop.png) | [390 × 844](screenshots/comments-and-replies-mobile.png) |
| discovery | [1440 × 960](screenshots/discovery-desktop.png) | [390 × 844](screenshots/discovery-mobile.png) |
| draft recovery | [1440 × 960](screenshots/draft-recovery-desktop.png) | [390 × 844](screenshots/draft-recovery-mobile.png) |
| empty search | [1440 × 960](screenshots/empty-search-desktop.png) | [390 × 844](screenshots/empty-search-mobile.png) |
| full screen viewer | [1440 × 960](screenshots/full-screen-viewer-desktop.png) | [390 × 844](screenshots/full-screen-viewer-mobile.png) |
| general community | [1440 × 960](screenshots/general-community-desktop.png) | [390 × 844](screenshots/general-community-mobile.png) |
| membership request | [1440 × 960](screenshots/membership-request-desktop.png) | [390 × 844](screenshots/membership-request-mobile.png) |
| multiple images | [1440 × 960](screenshots/multiple-images-desktop.png) | [390 × 844](screenshots/multiple-images-mobile.png) |
| my communities | [1440 × 960](screenshots/my-communities-desktop.png) | [390 × 844](screenshots/my-communities-mobile.png) |
| open community | [1440 × 960](screenshots/open-community-desktop.png) | [390 × 844](screenshots/open-community-mobile.png) |
| post category preview | [1440 × 960](screenshots/post-category-preview-desktop.png) | [390 × 844](screenshots/post-category-preview-mobile.png) |
| post composer | [1440 × 960](screenshots/post-composer-desktop.png) | [390 × 844](screenshots/post-composer-mobile.png) |
| publication feedback | [1440 × 960](screenshots/publication-feedback-desktop.png) | [390 × 844](screenshots/publication-feedback-mobile.png) |
| reactions | [1440 × 960](screenshots/reactions-desktop.png) | [390 × 844](screenshots/reactions-mobile.png) |
| report feedback | [1440 × 960](screenshots/report-feedback-desktop.png) | [390 × 844](screenshots/report-feedback-mobile.png) |
| report submission | [1440 × 960](screenshots/report-submission-desktop.png) | [390 × 844](screenshots/report-submission-mobile.png) |
| revoked membership | [1440 × 960](screenshots/revoked-membership-desktop.png) | [390 × 844](screenshots/revoked-membership-mobile.png) |
| selected community artwork | [1440 × 960](screenshots/selected-community-artwork-desktop.png) | [390 × 844](screenshots/selected-community-artwork-mobile.png) |
| suggest community | [1440 × 960](screenshots/suggest-community-desktop.png) | [390 × 844](screenshots/suggest-community-mobile.png) |

The category scenario selected, cleared and reselected a community category, recovered the title and category from a saved draft, previewed it and published with a visible acknowledgement. The Admin scenario and selected-artwork captures use the production form.
 
The capture command was `node tools/phase07_ui.cjs STACK p09-SCENARIO` with the locally installed Playwright package and Chrome. The test runner authenticated with synthetic credentials and blocked outgoing non-loopback browser traffic. The underlying surface remains the production Flutter app. The Admin artwork browser run selected two fixture PNGs through the real file chooser, displayed them together and cleared both controls. One earlier comments capture exited 1 before finding its fixture. The screenshot command receipts below list the last recorded exit for each scenario.

## Design and implementation references

[Community authorization diagram](Community_authorization.html) · [Community schema diagram](Community_schema.html). Archify finalized and browser-checked both working-tree contract diagrams locally. Each returned 0. The schemas describe uncommitted migrations.

| Boundary | Changed or added implementation and evidence |
|---|---|
| Authority | `supabase/migrations/202612120010_community_authority.sql`, `202612120011_community_discussions.sql`, `202612120012_community_events.sql`, `202612130001_community_eligibility_and_counts.sql`, `202612130002_optional_post_category.sql`, `202612130003_community_artwork.sql`, `202612130004_community_artwork_staging.sql` |
| Trusted writer | `supabase/functions/campus/{actions,database,community_governance,community_media,draft_submissions,accounts_communities_mentorship,home}.mjs`, `index.ts` |
| Flutter | `lib/features/{community_directory,community_discussion,community_editor,community_composer,community_photos,community_review,campus_workspace,member_home}.dart`, `lib/backend/campus_backend.dart`, `lib/local/draft_editor.dart`, shared post card and carousel |
| Local services | `tools/phase03.py`, `supabase/integration/{phase03,phase05,phase09,phase09-events,phase09-reviewed-fixture,rehearse,transport,architecture-gates}.mjs`, synthetic fixtures |
| UI evidence | `tools/{phase07_ui,phase09_ui}.cjs`, `test/community_editor_test.dart`, `supabase/tests/community_governance.test.mjs`, this directory |
| Project records | Architecture, Database, Security, Migration, SQLite, Design, Screens, Decisions, Traceability, Testing, Risks, Roadmap, Progress, Changelog and the Phase 09 report |

## Remaining gates

**Failed, historical.** One original topic check and the later committed-checkpoint timeout remain in the record. The original photo failure has a passing same-fixture replacement on the repaired validator.

**Blocked.** The missed committed event and the intermittent topic acknowledgement still lack an established failure cause. Confirm the effective supported runtime configuration and its readiness boundary before treating it as a release guarantee. The original row/object R1 check has passed independently.

**Deferred.** The institution must provide its production catalog and identity assurance. The hosted operator owns incident review and any outstanding bearer-link invalidation. R2 covers academic resource files and remains a separate P0.

**Not run.** Hosted testing, native device interaction, production backups and restore, and cross-device assistive-technology qualification. The local rollback exercise verifies database transactions, not disaster recovery for production.

## Render command receipts

| Scenario | Exit | Captured states |
|---|---:|---|
| `p09-admin` | 0 | admin-communities, admin-membership-review, admin-create, admin-community-artwork |
| `p09-album` | 0 | approved-private-community, multiple-images, full-screen-viewer |
| `p09-artwork` | 0 | selected-community-artwork |
| `p09-before` | 0 | before-community |
| `p09-comments` | 0 | comments-and-replies, reactions |
| `p09-composer` | 0 | post-composer, draft-recovery, post-category-preview, publication-feedback |
| `p09-directory` | 0 | my-communities, discovery, empty-search |
| `p09-general` | 0 | general-community |
| `p09-invite` | 0 | admin-invitation |
| `p09-open` | 0 | open-community |
| `p09-report` | 0 | report-submission, report-feedback |
| `p09-requests` | 0 | membership-request, suggest-community |
| `p09-revoked` | 0 | revoked-membership |

The artifact inventory and link check covered both HTML diagrams and all paired PNG dimensions. The final SRS checksum matched the resumption baseline. The optional community artwork bucket retains staged bytes privately if publication fails. Production retention and disposal need an operator policy.

## Phase 09B addendum · December 13, 2026

The preceding Phase 09 receipts and screenshot set retain their original scope. The 09B ledger records the completed 20-migration matrix, strict publication failure and reruns, independent FR-111 and receipt checks, Flutter and build exits, and the ten-checkpoint production-browser run with 16 new captures. The owned stack stopped with exit 0. Phase 09 remains open at the publication-failure gate. [Phase 09B verification](../Phase09B/Verification.md) · [Acceptance disposition](../CampConnect_Phase_09B_Realtime_Closure_Report.md#19-acceptance-disposition)
