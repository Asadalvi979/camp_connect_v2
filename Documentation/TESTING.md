# Testing and release acceptance

## Phase 06B

For the real browser regression, pass an owned disposable stack name, a production Web build compiled with that stack's test manifest, and the name of a joined synthetic fixture community to `node tools/phase06b_ui.cjs STACK BUILD COMMUNITY`. The standard integration fixture is `TEST private department`. The smoke test previews locally selected images and confirms a synthetic submission. It never reads a published private gallery. Use an installed Playwright runtime via `PLAYWRIGHT_MODULE` and an installed Chrome executable via `CHROME_EXECUTABLE`. The runner requires a temporary browser profile and loopback traffic. It verifies image-only post recovery from SQLite, keyboard return from the viewer and same-operation receipt reconciliation after a dropped response.

Run the full Flutter suite including [production widget regressions](../test/phase06b_production_test.dart), the isolated identity and receipt runners, embedded backend suites and browser storage checks. Build lib/main.dart with the named disposable test manifest when collecting rendered evidence. Use the [Phase 06B report](CampConnect_Phase_06B_Completion_Report.md) for actual results and device qualifications. Retain the two historical preview suites separately.


## Phase 05 persistence qualification

Run `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub` and `flutter test --no-pub`. The local persistence suite opens real temporary SQLite files. It checks schema upgrades, corrupt or newer files, rollback, media, owner switches and receipt recovery. `node tools/phase05_browser.mjs` uses Dart, Node 22 and Chrome. It serves the checked-in worker and WASM from a temporary loopback origin and restarts Chrome with the same temporary profile. Set `CHROME_EXECUTABLE` when Chrome is outside PATH.

Use the guarded Phase 03 tool to prepare, start and migrate a named disposable stack. Run its `integration`, `identity`, `drafts` and separate `acceptance` commands, then stop the stack. The drafts suite tests two synthetic owners, real Edge/Auth/Storage, concurrent submits, invisible receipt rows, membership loss, department changes, stale epochs and account restrictions. The Flutter suite injects transport interruptions. Real service replay ignores one successful response and looks up the committed result. A compiled Chrome form run also dropped a real successful response after commit and recovered through the receipt-only button after reload. [Results and limitations](CampConnect_Phase_05_Completion_Report.md)

## Actual evidence

Phase 00 ran 13 backend test files against **in-memory PGlite**, using production action handlers and portions of the SQL policy/trigger logic. Result **13 passed, 0 failed**, runner exit 0. Auth identity and Realtime transport are stand-ins. Storage policy fixtures do not exercise the hosted Storage service. The harness cannot certify independent multi-connection deployment behavior, Brevo delivery, hosted Auth, cron installation or production RLS configuration. [Harness](../supabase/tests/database.mjs) · [Runner](../supabase/tests/run.mjs) · [Audit](CampConnect_Phase_00_Project_Audit.md)

Backend inventory: [accounts.test.mjs](../supabase/tests/accounts.test.mjs), [administration.test.mjs](../supabase/tests/administration.test.mjs), [communities.test.mjs](../supabase/tests/communities.test.mjs), [demo.test.mjs](../supabase/tests/demo.test.mjs), [home.test.mjs](../supabase/tests/home.test.mjs), [mentorship.test.mjs](../supabase/tests/mentorship.test.mjs), [mentorship_sessions.test.mjs](../supabase/tests/mentorship_sessions.test.mjs), [messaging.test.mjs](../supabase/tests/messaging.test.mjs), [notifications.test.mjs](../supabase/tests/notifications.test.mjs), [post_photos.test.mjs](../supabase/tests/post_photos.test.mjs), [projects.test.mjs](../supabase/tests/projects.test.mjs), [recommendations.test.mjs](../supabase/tests/recommendations.test.mjs), [resources.test.mjs](../supabase/tests/resources.test.mjs).

Flutter inventory: [campus_links_test.dart](../test/campus_links_test.dart), [campus_snapshot_lifecycle_test.dart](../test/campus_snapshot_lifecycle_test.dart), [community_composer_test.dart](../test/community_composer_test.dart), [community_editor_test.dart](../test/community_editor_test.dart), [community_photos_test.dart](../test/community_photos_test.dart), [design_system_test.dart](../test/design_system_test.dart), [loading_performance_test.dart](../test/loading_performance_test.dart), [member_home_test.dart](../test/member_home_test.dart), [message_components_test.dart](../test/message_components_test.dart), [widget_test.dart](../test/widget_test.dart). Phase 00 found 27 test declarations. Analyzer and Flutter tests were not run. Phase 01 ran documentation checks only.

## Replace contradictory expectations in their approved delivery phases

- The [design-system test](../test/design_system_test.dart) expects native Admin denial. Replace that expectation with mobile/native desktop/web Admin access and denial for ordinary members, at the route and service boundaries.
- [Mentorship tests](../supabase/tests/mentorship.test.mjs) and legacy role fixtures permit Senior providers and expect participant completion to be denied for the Student. Replace with approved Alumni providers and either-participant completion/ending. Preserve duplicate, capacity, privacy and retained-chat coverage.
- [Project tests](../supabase/tests/projects.test.mjs) update a Completed project back to the prior Open payload. Assert terminal rejection, retaining concurrent-seat, membership and valid nonterminal transition tests.
- [Resource tests](../supabase/tests/resources.test.mjs) certify Drive listing behavior. Retain legacy migration cases but require real private content validation and restriction tests for new resources.

## Acceptance cases — planned, unexecuted

| ID | Requirements | Preconditions / level | Scenario | Required observable result |
| --- | --- | --- | --- | --- |
| T01 | FR-023–025, 110–112; NFR-003/012 | Local Supabase, two departments, private and general groups | Exercise active member, eligible nonmember, pending invite and wrong department across directory, join, feed, post/comment, object and event. | Only approved scope appears. Leave or department reassignment revokes row, photo and future event access, including open clients. |
| T02 | FR-039–047, 099, 114 | Real Storage with owned synthetic PDF/Office fixtures | Submit valid types at 10,000,000 bytes, 10,000,001 bytes, empty file and content/type mismatch. Open preview/download before and after reports and decisions. | Exact boundary upheld by server. Reports preserve visibility; restriction/removal revokes ordinary bytes. PDF previews correctly. |
| T03 | FR-002–009, 084–092, 100, 109 | Isolated Auth and approved staging Brevo sender, test mailboxes | Verify exact Student domain, expired/exhausted codes, recovery replay, pending Alumni sign-in, request-info corrections, private evidence and resubmit. | Only verified eligible Students or approved Alumni enter member views. Case evidence and permitted fields remain owner/reviewer scoped. No public Admin creation. |
| T04 | FR-001, 007, 075, 087 | Independent database connections, equivalent CMS forms, permitted reviewer | Submit simultaneous verified claims; rehearse release/reclaim and retry after acknowledgement loss. | Exactly one valid reservation, one account link, complete audit and consistent conflict result. |
| T05 | FR-009, 069, 077, 090, 108 | Synthetic migrated Junior/Senior and Admin accounts on each approved target | Change semester; open permitted and forbidden routes from normal navigation, deep link, restore and direct backend call. | One Student role. Native and web Admin reach only management operations. Non-Admins consistently denied. |
| T06 | FR-049–056, 101–103, 115 | Independent transactions, final seat, two pending applicants | Compete for last seat, withdraw, remove member, complete project and attempt new application/reopen. | Creator counts; one acceptance commits. Former member loses discussion/file/event access; terminal stays closed. |
| T07 | FR-036, 057–062, 104, 113 | Two members, unrelated member, inactive user, Admin | Send one intro, decide, complete/end mentorship, block each direction, reopen history, unblock and resume. | Grant required, both peers active to send. Authorized history persists and only established grants resume. |
| T08 | FR-063, 116–117, 119 | Two actual clients, controlled server timestamps, separate retained evidence | Acknowledge sent/delivered/read, expire typing, hide for me, sender deletion just inside/outside 24 hours, inspect viewer and reporter permissions. | Receiver cannot delete for everyone. Sender boundary uses server time. Tombstone and attachment revocation apply; retained evidence stays case-only. Record exact equality convention for review. |
| T09 | FR-028, 055, 063, 073, 075, 106–107, 119 | Reporter, author, Admin reviewer, unrelated member, private project/chat | Submit only selected evidence, review queue, resolve, try ordinary source access and inspect notifications/log fields. | Reporter visible only to authorized Admin outside own submission. No Admin source-chat/workspace search; no private bodies in audit. Report alone never hides. |
| T10 | FR-078–083, 120 | UID A/B and real SQLite candidates for each platform | Restart mid-draft and mid-ack, migrate prior schema, switch accounts, remove local file, exhaust browser storage and race two tabs. | One confirmed write; correct owner recovers draft. No cross-owner state. Missing file and failed persistence clearly shown. |
| T11 | FR-018–021, 064–068, 110 | Authorized and ineligible posts/announcements, equal timestamps, stale event | Page hybrid feed and change membership, audience and expiry; repeat notification fan-out and mark-read. | Stable latest-first order without duplicates or unauthorized metadata, preserved read state, guarded target links. |
| T12 | FR-011–017, 031–038, 093–094, 097–098, 113 | Student and reviewed Alumni with mixed privacy/availability | Search across pages and restrict optional fields, request/decline/cancel, enforce caps and cooldown, close from both ends. | No email/CMS in member projection. Only Student to available Alumni. Valid state and grant history retained. |
| T13 | FR-118, 120; BR-024 | Admin and member, referenced catalog values, F01–F16 | Create duplicate scoped name, invalid parents, deactivate referenced value; exercise required/optional fields client and server. | History resolves, new submissions reject inactive/incompatible values, whitespace fails; forms preserve input and accurately signal progress. |
| T14 | FR-019, 069, 077; NFR-006/010/016/021 | Mobile/tablet/wide, keyboard, screen reader, large text, reduced motion | Traverse auth, Home, creation, chat and every Admin queue. Check focus order, labels, invalid fields, 48-pixel targets and contrast. | No clipped control or page overflow; wide sidebar and mobile bottom nav, English UI and understandable states. |
| T15 | NFR-001, 008, 017–019 | Staging dataset at owner-confirmed workload; provisional 3,000 registered/300 concurrent | Measure p50/p95, payloads, page sizes, Home fan-out, event fan-out and failure/retry behavior on representative networks. | Common operations meet proposed 95% within 3s under SRS conditions; record exclusions, costs, plans and deviations. |
| T16 | NFR-005, 013–015, 019–020 | Authorized isolated restore, staged release artifact and test Admin | Restore DB, file objects and access configuration; exercise revocation, TLS, configurable throttles, backup integrity, Admin idle timeout and rollback. | Document elapsed recovery and loss window against approved objectives, monitoring results, sanitized logs and role-denial proof. |

## Qualification and evidence record

Unit tests cover normalization, typed state transitions, reference/date/byte validation, pagination keys and operation identity. Widget tests cover validation, semantics, responsive navigation and failure states. Database constraint and RLS suites run as ordinary scoped identities and compare row visibility and denials. Storage tests verify approved bytes and current rights on actual objects. Test Realtime delivery, disconnect/reconnect and revocation with separate clients. QA repeats member, applicant and Admin journeys on every approved platform and browser. Integration tests use the actual isolated stack; actual SMTP is exercised only with approved staging test mailboxes.

Each run records case ID, FR/NFR, revision, platform, environment, synthetic actor and preconditions, input, expected and actual result, pass/fail/blocked, and sanitized evidence. Keep privileged credentials and private evidence out of artifacts. A passing mock or screenshot alone cannot close a service-level requirement.

**Release gate:** all applicable Must criteria pass with traceable integration/negative evidence; platform, accessibility, recovery, migration reconciliation and operational acceptance are recorded; unresolved P0s prevent release. Record owner disposition of Should/Could and any quality deviations. [Risks](RISKS.md) · [Deployment](DEPLOYMENT.md)

## Phase 02 architecture verification plan

[Acceptance cases A01–A30](Phase02/ACCEPTANCE.md) give each fixture, test level, expected result and SRS mapping. Use the [table matrix](Phase02/PERMISSIONS.md) and [file matrix](Phase02/FILE_ACCESS.md) as parameter sets for A03 and A28. Capture actual service-grant and non-owner role results, direct-table denials, access after mid-session revocation, selected evidence isolation and transactional race outcomes. Compare PGlite fixture behavior to isolated real PostgreSQL, Storage, Auth, Realtime and Flutter platforms before closing risks. Phase 02 verified documents only. All runtime acceptance cases remain planned.

## Phase 03 test commands

| Command in the repository root | Evidence and interpretation |
|---|---|
| `flutter analyze --no-pub` and `flutter test --no-pub --reporter expanded` | Static checks, existing widget/unit regressions and the environment contract. No external backend needed. |
| `npm test --prefix supabase` | Existing 13 embedded PostgreSQL/action suites, including serializable writes, replay and policy fixtures. Auth and Realtime are simulated. |
| `python3 -B -m unittest discover -s tools -p 'test_phase03.py'` | Local target validation, workspace-name rejection and process environment scrubbing. |
| `node supabase/integration/architecture-gates.mjs` | Separate SRS assertions for R1 post privacy and R3 canonical Student assignment. A mismatch fails the suite. |
| `python3 tools/phase03.py health "$stack"` and `python3 tools/phase03.py integration "$stack"` | Owned local service health, catalog/migration checks, repeatable fixture creation, Auth/Mailpit, REST, Storage, Realtime and Edge. |
| `python3 tools/phase03.py acceptance "$stack"` | Compare an authorized author with a same-department nonmember, different-department outsider and member whose department changed. Check both post and private image. |
| `flutter build linux --debug --no-pub`, `flutter build web --debug --no-pub`, `flutter build apk --debug --no-pub` | Independent compilation targets. An unconfigured app shows its setup state. Use an owned stack manifest when exercising runtime behavior. |

For a real expiry check, run `python3 tools/phase03.py expiry "$stack"`. This requests a synthetic signup code in Mailpit, waits beyond the configured 300-second window and requires an expired-code response.

The integration fixtures use a synthetic project creator, accepted Alumni member, outsider, private conversation participants, pending/needs-information/rejected applicants, suspended/deactivated members, provisioned Admin and anonymous client. Auth account IDs are looked up by reserved test email. Domain rows use stable IDs and unique keys. Repeating setup compares actor IDs and counts. Fixtures represent legacy data, including Junior/Senior, until the identity phase.

R2 remains blocked: the current academic resource handler stores Drive metadata. The future uploader must accept valid PDF/DOCX/PPTX/XLSX at 9,999,999 and 10,000,000 bytes, reject 10,000,001, reject invalid/mislabeled bytes, and deny unauthorized downloads. The post-photo bucket has a different policy and size limit. R3 requires canonical roles and Admin access on every approved platform. The existing passing native-denial widget case documents the opposite current behavior. [SRS acceptance design](Phase02/ACCEPTANCE.md)

The [CI workflow](../.github/workflows/phase03.yml) separates Flutter, embedded and real service jobs, uses read-only repository access and pinned revisions, and contains no deployment steps. Known failing SRS gates keep their nonzero status. Remote job results require an actual authorized Actions run. [Phase 03 evidence](CampConnect_Phase_03_Completion_Report.md)

## Phase 04 verification on an owned local stack

Run `npm test --prefix supabase` for the embedded SQL and application suites. Run `node supabase/integration/architecture-gates.mjs` separately so the known R1 failure remains visible. The Flutter routing regression exercises member, Admin, unknown and restricted states and removes a pushed private page after suspension.

Prepare a new historical workspace with `python3 tools/phase03.py prepare-legacy`. Pass its generated name to `start`, `rehearse`, `integration`, then `identity`. The identity suite drives Auth, Mailpit, the Edge dispatcher, REST, Storage and Realtime with synthetic sessions, including the same session before suspension and after refresh. Use `acceptance` for the distinct R1 file/row gate. Use `backup` and a separate fresh target for `restore TARGET --source SOURCE`. Stop each owned stack after collecting evidence. [Service tests](../supabase/integration/phase04.mjs) · [Observed results](CampConnect_Phase_04_Completion_Report.md)

## Phase 07 account workflows

Run the locked Flutter suite, `node tools/phase05_browser.mjs`, and `npm test --prefix supabase`. From a fresh guarded stack run `integration`, `identity`, `drafts`, then `profiles` through `tools/phase03.py`. The profile suite requires the synthetic identities created by integration. `password-policy` exercises replacement codes and real recovery expiry. `review-mail` consumes queued notices into the stack's Mailpit inbox. `tools/phase07_ui.cjs` reads the owned fixture and local web artifact and supports public, status, member and admin captures. Run `node supabase/integration/architecture-gates.mjs` separately. [Observed results](CampConnect_Phase_07_Completion_Report.md#20-actual-flutter-and-backend-test-results)

## Phase 08 academic management

Use the named Phase 03 wrapper for fresh reconstruction, historical rehearsal, local sessions and Phase 08 catalog tests. The embedded suite covers role restrictions, typed foreign keys, stale revisions, import rollback and enrollment review. Flutter tests cover dependent choices, inactive values, retry, keyboard focus, responsive management, profile privacy and sidebar width. Chrome tests retain the existing SQLite and replay checks. [Verification ledger](Phase08/Verification.md)

## Phase 08.1 structured registration

Phase 08.1 adds structured CMS, snapshot, lifecycle, import, duplicate race, original ownership and responsive builder coverage. [Results and production screenshots](CampConnect_Phase_08A_CMS_Completion_Report.md)

## Phase 09 community evidence

The new guarded community suite exercises trusted publication, edit, ordered media, invalid bytes, concurrent retries, removal, reporting and member visibility. Use community-events for open-socket delivery, academic return and readmission. The verification ledger records service, Flutter and platform outcomes. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

F06 tests cover Admin staging, PNG validation, discovery eligibility and artwork removal. F07 checks cover optional selection, retirement and immutable receipts. The form and editor have independent SQLite and rendered evidence.

## Phase 09B qualification

Use the owned-stack `community-recovery` action for exact Broadcast-slot readiness, deliberate disconnection, idempotent receipt reconciliation and revoked access. Run `community-realtime`, `acceptance` and `drafts` independently. The Flutter lifecycle test exercises mounting, backgrounding, resuming and disposing a real subscription. Each exit, browser checkpoint and screenshot is listed in the ledger. [Final local evidence](Phase09B/Verification.md)

## Phase 10 · Home and discovery

The guarded feed-search command runs real Auth, REST, Edge, Storage and transaction-scoped account/academic controls. The new Flutter cases exercise window refresh, older pages, duplicate pagination calls, revocation and account switching. Use the ledger for actual exits, browser states and remaining test boundaries. The frozen build passed 126 Flutter tests, 28 embedded backend tests, 17 feed/search service groups, 15 independent FR-111 groups and 16 strict recovery groups. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

The Phase 11 verification ledger distinguishes service responses, parser tests, account-owned SQLite operations, browser checks, migrations and platform builds. A successful service denial requires the expected status with a previously successful positive control. Worker failures, timeouts and interrupted wrappers are recorded separately. Browser viewport changes and native builds have different coverage from device execution. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

The [Phase 11B ledger](Phase11/Verification.md) separates completed resource checks from Auth 503/504 responses, interrupted executions, source-frozen builds and actual rendered evidence.

## Phase 11D · Partial PDF delivery

The guarded academic-delivery-contract and academic-range-access commands exercise exact representation bytes, unsatisfiable ranges, revocation and immutable replacement. The p11-range browser workflow uses the real Flutter Web entry, a multi-page synthetic PDF and a second browser page without interception for CORS preflight. The ledger lists source identity, exact exits, network observations and rendered evidence. [Verification ledger](Phase11/Range_Verification.md)

## Phase 12 mentorship

The guarded mentorship command uses independent fixture accounts on loopback for directory privacy, availability, request receipts, concurrency, private reads, notifications, messaging and revocation. Embedded PostgreSQL and Flutter tests exercise complementary cases. Historical migration rehearsal uses a separate disposable database. [Executed checks](Phase12/Verification.md)

## Phase 12B · 15 December 2026

Phase 12B records exact clock boundaries, live cross-mentor contention, grandfathered Pending rows, owner/peer biography controls, role routing, keyboard and layout checks. Each browser artifact refers to its scenario, viewport and command exit. [Current ledger](Phase12B/Verification.md)

The Phase 12B.1 focused ledger covers the public catalog, the repaired registration UI, Student and Alumni submission, role routing, recovery and duplicate ownership. Use the named disposable workspace and the commands in the receipts. [Focused verification](Phase12B/Owner_Correction/Verification.md)

## Phase 13 project collaboration

Run the project-specific embedded tests with the full backend suite and run `python3 tools/phase03.py projects <owned-stack>` against a migrated disposable stack. The live test covers independent Auth sessions, a race for one remaining seat, protected bytes, membership removal and sign-out. The rendered driver runs against the normal Flutter entry point with the same guarded local configuration. The Phase 13 ledger lists the terminal outcomes, source manifest and browser capture scope.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 14 · Private messaging

The Phase 14 verification ledger records current-source Flutter and backend outcomes, startup failures, migration checks, independent synthetic actors, bounded retry, Realtime and private-file evidence. Historical service failures remain visible in earlier phase ledgers. [Phase 14 verification](Phase14/Verification.md)

## Phase 14 verification entry points

On the named disposable workspace, the messaging, messaging-concurrency and messaging-visibility actions in `tools/phase03.py` exercise ordinary authenticated endpoints and independent participants. The messaging-review action prepares synthetic UI actors. The Phase 14 browser modes use the production Flutter entry and real local services. The separate rehearse-messaging action requires a disposable pre-cutover workspace. The ledger records the command arguments and every completed attempt. [Verification ledger](Phase14/Verification.md)
