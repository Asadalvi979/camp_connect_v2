# CampConnect Phase 13 · Project collaboration

## 1. Executive summary

CampConnect now has server-backed project discovery, structured project and application forms, creator decisions, transactional seat allocation and participant-only discussions with managed files. All 147 Flutter tests, 41 embedded backend tests and 11 production-entry browser groups passed locally. The independent service checks covered the final-seat race, revocation and delivery of the three approved file types. The review package includes 51 captures from the same final Web build.

## 2. Starting workspace and baseline

Work resumed on `main` at `0d6581bf202c48b133408c46c778139a3187617f`, one commit ahead of its tracking branch. Prior-phase work was present in the working tree. The project began with 25 migrations. The SRS v1.3 checksum matches the owner-specified SHA-256. The [verification ledger](Phase13/Verification.md) gives the preflight and environment.

## 3. Phase 12B carry-forward

Phase 12B recorded 140 Flutter tests, seven authentication groups, 14 mentorship browser groups and three debug builds. The later CMS and OTP corrections have their own focused evidence. Registration retains two catalog choices followed by the combined immutable CMS prefix and four editable digits. Students register with a university address and password, then verify a numeric email code. The mentorship policy retains the three-pending limit across mentors, same-mentor three-day cooldown, one open pair and 200/2,000/2,000-character limits. Physical assistive technology, hosted Brevo and external visual sign-off remain outstanding. [CMS evidence](Phase12B/Owner_Correction/Verification.md) · [OTP evidence](Phase12B/Email_Verification/README.md)

## 4. Requirement mapping

FR-049–056, FR-101–103 and FR-115 map to S22–S27, F04/F09 and the project lifecycle. BR-013 and NFR-004 govern protected content. FR-019, FR-028, FR-067, FR-073, FR-078, FR-118 and FR-120 cover connected surfaces, moderation, notifications, catalog and creation behavior. The [acceptance matrix](Phase13/Project_Acceptance.md) identifies the evidence boundary for each group.

## 5. Existing implementation

The inherited project UI and commands accepted document-shaped projects and member arrays. They provided a starting point for presentation, navigation and notifications. Direct roster-based access, free-text categories and unstructured applications could not establish current private entitlement. The cutover retains compatible public IDs and exposes approved listing fields to existing consumers.

## 6. Relational domain

PostgreSQL stores the project, owner and category references, roles and skills, versioned applications, active and ended memberships, project revision events, discussion messages, upload claims and immutable attachments. Each current member and each pending applicant/project pair has a uniqueness constraint. Memberships created by admission reference the matching application, actor and project. [Migration](../supabase/migrations/202612150002_project_collaboration.sql)

## 7. Historical reconciliation

The migration preserves original documents in private lineage. A missing owner, duplicate roster, excess team size or uncorroborated admission holds a project for review. Imported projects retain IDs, timestamps and provable participants. Historical gaps in optional or required metadata remain visible for correction. Unsupported historical file associations receive no new byte entitlement. The representative test distinguishes a legitimate project, an accepted applicant, one safe text message and five held records. [Historical fixture](../supabase/tests/project-history-fixture.mjs)

## 8. Structured creation and applications

F04 collects title, managed category, description, expected outcome, skills, roles, total seats and difficulty. Deadline, duration and supporting HTTPS links are optional. The creator previews the project before publishing. F09 collects an advertised preferred role, skills, experience and motivation, with optional portfolio links. The server derives the actor from the session and checks category availability and recruitment. The SQLite draft uses a stable operation ID and frozen payload.

## 9. Discovery and detail

The directory supports server-side search across title, description, skills and roles, managed category/difficulty/state filters and a bounded ID cursor. Details show outcome, creator, links, seats, deadline and actor-specific actions. Directory responses exclude member lists and private narratives. The creator and current team can view the protected roster. A public listing requires a visible canonical project and an eligible session.

## 10. Application lifecycle

An eligible nonmember applies to an open project. The applicant may withdraw a pending request. The creator may accept or reject it using its revision. An incompatible state or stale revision returns a conflict. The command prevents a second pending application. The implementation permits a fresh application after withdrawal or voluntary departure and guards rejected or removed cases. Previous decisions remain in the database.

## 11. Capacity and concurrency

The creator occupies the first seat. Acceptance locks the project, rechecks current occupancy and applicant eligibility, creates the membership, updates the application, records the event and enqueues the notification within one transaction. An independent pair of simultaneous decisions for one remaining seat returned one success and one conflict. The final roster held exactly two members including the creator. A second live race on the same application admitted exactly one decision, and competing start/cancel operations on one revision also produced a single success.

## 12. Project lifecycle

A project can be Open, Team Full, In Progress, Completed or Cancelled. Starting closes admissions. A free seat after a full team returns the state to Open with admissions closed until an explicit eligible reopen. Completed and Cancelled retain history. The creator cannot remove their own seat or reduce capacity below occupancy. [Phase 02 contract](Phase02/LIFECYCLES.md)

## 13. Private workspace and files

Active participants with a current session read and write through trusted commands. Historical terminal discussions are read-only. One PDF, JPG/JPEG or PNG of up to 5,000,000 bytes may bind to a message. The server checks stage ownership, project, age, digest, byte size and parser result. Retrieval checks current membership and returns private no-store bytes. The owner-approved file class uses a private Storage bucket. The validated PDF subset uses classic cross-reference tables. PNG parsing supports constrained non-interlaced images. JPEG validation checks structure. The guarded broker returned a byte-identical 5,000,000-byte PDF and rejected a declared size of 5,000,001. Hosted R2, in-flight revocation, malicious-document screening and previously exported copies have separate boundaries.

## 14. My Projects and Applications

The directory has Created, Joined, Recruiting and History scopes. My Applications shows each application with role, state, date and eligible actions. Creator applicant review has its own access check. The existing saved academic-resource workflow remains the bookmark authority.

## 15. Notifications, Home and integration

Project publication, application and membership activity use the existing command, projection and notification layers. Applicants and creators receive applicable decision alerts. Team members receive lifecycle/discussion events. Messages use neutral previews. Opening a notification rechecks the destination. Home, profile project summaries, Explore and campus search consume allowed project data. Project co-membership adds no private-chat permission.

## 16. Independent security acceptance

The guarded live test used separate synthetic Students, Alumni, a pending applicant, suspended and deactivated accounts and an Admin. It checked forged identity fields, access by nonparticipants, direct reads and writes, membership removal, revoked sessions, private-file entitlement, search isolation and positive controls. The [service receipt](Phase13/Receipts/project-final-20261216T044811Z.json) records the passing run and the ledger preserves its failed predecessor.

## 17. Recovery and Realtime

Creation, applications and lifecycle decisions use account-owned submission receipts. Replaying an accepted request returns the original result. Private streams use the existing authorization refresh coordinator to clear protected content during reauthorization and recover on foreground refresh. SQLite stores form drafts and submission recovery metadata. It does not store a new private discussion cache.

## 18. Flutter and backend verification

See the terminal results below. Earlier failures include a stale SQLite schema expectation, an invalid progress-bar accessibility value, an outdated synthetic demo session and a PDF fixture using an unsupported encoding. Failed attempts retain their own receipts.

## 19. Migration qualification

There are three new forward migrations after the inherited 25. The disposable migration command validates staged bytes against repository bytes. A separate historical fixture verifies current seats, held history and legacy file isolation. A new instance applied all 28 migrations and passed all seven local service health probes. A second instance ran the previous 25 migrations, loaded the historical fixture, then applied the three project migrations. It preserved the corroborated team, retained five ambiguous records for review and imported no legacy attachment entitlement.

## 20. Platform builds and runtime

Qualification targeted Android APK, Linux debug and Flutter Web debug, plus a profile Web build for Chromium. The tests use synthetic accounts and localhost endpoints. Physical Android, Apple and Windows execution and native screen-reader qualification require separate evidence.

## 21. Rendered evidence

The [screenshot index](Phase13/Screenshot_Index.md) names the role, viewport and content of successful captures. Browser emulation covers responsive layouts. Only completed runs are eligible for the owner archive.

## 22. Changed files and reproducibility

Core implementation lives in Flutter project presentation and views, local drafts, the Edge project and file commands, the migrations, and the guarded project tests. Relevant Home, profile, search and notification consumers were updated. The [source manifest](Phase13/Source.sha256) covers repository-relative executable inputs. The [ledger](Phase13/Verification.md) links exact command arrays, UTC start times, exits and observations.

The principal Phase 13 source changes are grouped below. Repository-relative filenames match the source manifest.

| Area | Changed files |
|---|---|
| Flutter presentation and navigation | `lib/features/projects.dart`, `project_views.dart`, `project_presentation.dart`, `campus_feed.dart`, `people_directory.dart` and `notifications.dart`. |
| Draft persistence | `lib/local/draft_editor.dart`, `draft_repository.dart`, `offline_drafts.dart` and `schema.dart`. |
| Shared backend | `supabase/functions/campus/projects.mjs`, `project_files.mjs`, `draft_submissions.mjs`, `home.mjs`, `recommendations.mjs`, `actions.mjs` and `index.ts`. |
| PostgreSQL | `202612150002_project_collaboration.sql`, `202612160001_project_search.sql` and `202612160002_project_projection_guards.sql` in `supabase/migrations/`. |
| Verification | `test/project_collaboration_test.dart`, `test/local_persistence_test.dart`, `supabase/tests/projects.test.mjs`, `project_reconciliation.test.mjs`, project fixtures, `supabase/integration/phase13.mjs`, `project-history.mjs`, `tools/phase13_ui.cjs`, `tools/phase03.py` and the affected Home, search, receipt and browser SQLite checks. |

## 23. Remaining release risks

Institutional catalog and CMS ownership approval, hosted Brevo, OTP throttling, Admin inactivity, evidence retention and account deletion remain open. File release gates include global R2, hosted authorization and in-flight revocation, historical bearer exposure, upstream PDF range efficiency and malware policy. Deployment Realtime reliability, prior HTTP 500/503/504 investigations, monitoring, backup restoration, physical devices, platform accessibility and final release sign-off also remain open.

## 24. Local acceptance

The engineering recommendation is local acceptance for owner review. All three Phase 13 disposable workspaces were stopped. The final checks found no owned processes or listening gateway, database or mail ports, and the CLI owner locks were available. The separate emulator service remained available. [Shutdown verification](Phase13/Receipts/service-boundaries.json)

## 25. Recommended Phase 14 scope

After owner review and separate authorization, scope private messaging around participant eligibility, message requests, blocking, deletion, receipts and typing indicators. Keep project membership, mentorship relationships, moderation evidence and private conversations under their respective authorization rules.

## Terminal results and disposition

| Check | Latest result |
|---|---|
| Flutter static analysis | Passed · [exit 0](Phase13/Receipts/analyze-qualified-20261216T050027Z.json) |
| Full Flutter suite | Passed · [exit 0](Phase13/Receipts/flutter-qualified-20261216T050040Z.json) |
| Embedded backend suite | Passed · [exit 0](Phase13/Receipts/backend-qualified-20261216T044324Z.json) |
| Architecture gates | Passed · [exit 0](Phase13/Receipts/architecture-20261216T041106Z.json) |
| Live account and session regression | Passed · [exit 0](Phase13/Receipts/regression-identity-20261216T050357Z.json) |
| Legacy conversations and canonical project workspaces | Passed · [exit 0](Phase13/Receipts/regression-workspaces-20261216T050344Z.json) |
| Private community photo controls | Passed · [exit 0](Phase13/Receipts/clean-private-photo-20261216T050341Z.json) |
| Clean service health | Passed · [exit 0](Phase13/Receipts/clean-health-20261216T050315Z.json) |
| Academic resource broker regression | Passed · [exit 0](Phase13/Receipts/regression-academic-files-20261216T045708Z.json) |
| Real project service, capacity, revocation and file delivery | Passed · [exit 0](Phase13/Receipts/project-final-20261216T044811Z.json) |
| Browser SQLite | Passed · [exit 0](Phase13/Receipts/browser-sqlite-20261216T044606Z.json) |
| Community confidentiality | Passed · [exit 0](Phase13/Receipts/regression-community-author-20261216T042636Z.json) |
| Trusted submissions | Passed · [exit 0](Phase13/Receipts/regression-drafts-20261216T042548Z.json) |
| Mentorship | Passed · [exit 0](Phase13/Receipts/regression-mentorship-20261216T044616Z.json) |
| Structured CMS | Passed · [exit 0](Phase13/Receipts/regression-cms-20261216T042654Z.json) |
| Academic catalog | Passed · [exit 0](Phase13/Receipts/regression-catalog-20261216T050543Z.json) |
| Home, feed and campus search | Passed · [exit 0](Phase13/Receipts/regression-feed-search-20261216T042602Z.json) |
| Android APK | Passed · [exit 0](Phase13/Receipts/android-qualified-20261216T044448Z.json) |
| Linux debug | Passed · [exit 0](Phase13/Receipts/linux-qualified-20261216T044512Z.json) |
| Web debug | Passed · [exit 0](Phase13/Receipts/web-qualified-20261216T044522Z.json) |
| Web profile render build | Passed · [exit 0](Phase13/Receipts/render-build-20261216T044653Z.json) |
| Clean reconstruction | Passed · [exit 0](Phase13/Receipts/clean-migrate-20261216T050313Z.json) |
| Historical PostgreSQL cutover | Passed · [exit 0](Phase13/Receipts/history-rehearse-20261216T050445Z.json) |
| Lifecycle diagram | Passed · [exit 0](Phase13/Receipts/diagram-final-20261216T042954Z.json) |
| Rendered member | Passed · [exit 0](Phase13/Receipts/render-member-20261216T044856Z.json) |
| Rendered out | Passed · [exit 0](Phase13/Receipts/render-out-20261216T044933Z.json) |
| Rendered owner | Passed · [exit 0](Phase13/Receipts/render-owner-20261216T045035Z.json) |
| Rendered create | Passed · [exit 0](Phase13/Receipts/render-create-20261216T045533Z.json) |
| Rendered removal | Passed · [exit 0](Phase13/Receipts/render-removal-20261216T045254Z.json) |
| Rendered history | Passed · [exit 0](Phase13/Receipts/render-history-20261216T045402Z.json) |
| Rendered states | Passed · [exit 0](Phase13/Receipts/render-states-20261216T045424Z.json) |
| Rendered home | Passed · [exit 0](Phase13/Receipts/render-home-20261216T045454Z.json) |
| Rendered large | Passed · [exit 0](Phase13/Receipts/render-large-20261216T045523Z.json) |
| Rendered recovery | Passed · [exit 0](Phase13/Receipts/render-recovery-20261216T045610Z.json) |
| Rendered mine | Passed · [exit 0](Phase13/Receipts/render-mine-20261216T045644Z.json) |

Successful screenshots indexed: 51. Verified source inputs: 394. flutter-qualified 147, backend-qualified 41, architecture 2, browser-sqlite 12.

**Acceptance disposition.** Recommend local engineering acceptance of Phase 13 for project-owner review. All mandatory local project security and lifecycle checks passed. Representative historical data and the three approved file formats were verified on the disposable stack. Hosted storage, external visual sign-off and production release qualification remain open.

**Passed** — 35 latest command groups in the table exited successfully.

**Failed** — Every listed local check with a terminal result passed on its latest run. Earlier failed attempts remain in the ledger.

**Blocked** — External production qualification requires institutional access, hosted environments and physical platforms.

**Deferred** — Hosted services, production deployment, physical-device and native assistive-technology qualification, historical incident review and institutional approvals. **Not run** — Phase 14 and production verification.
