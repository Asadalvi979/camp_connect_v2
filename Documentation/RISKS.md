# Risk register and release disposition

## Phase 06A.1 · qualification scope

Rendered Chrome and Linux reviews and synthetic widget checks add design evidence. R1, R2, R3 and outstanding R4 device, storage and retention obligations remain independent release gates. Screen-reader output, physical mobile input and institutional branding sign-off remain open. [Phase 06A.1 refinement report](CampConnect_Phase_06A_Refinement_Report.md)


## 11 December 2026 · Phase 06A design evidence

The fixtures demonstrate presentation only. R1 remains independently failing for unauthorized community reads, R2 still gates managed academic files and R3 still gates identity/operator qualification. R4 device qualification and retention risks remain in the Phase 05 disposition. Physical-device interaction, screen-reader output and user acceptance remain open design qualification items. [Phase 06A report](CampConnect_Phase_06A_Completion_Report.md)


## Phase 05 disposition

R4 has local implementation and Linux/Chrome qualification. Remaining risk includes browser eviction, secure device backups and retention policy, mobile runtime qualification and other selected operating systems. Keep R4 open for release until owner selection and device evidence are recorded. R1 continues to fail six independent community privacy denials. R2 remains blocked on Phase 11 managed academic files. The Phase 04 residual R3, identity assurance, Realtime and operator gates continue. [Phase 05 verification](CampConnect_Phase_05_Completion_Report.md)

## Current release disposition · Phase 04

| Risk | Local disposition | Release gate |
|---|---|---|
| R1 · P0 · community privacy | Open. Eligible-member identity checks work, but community membership and department restrictions still fail for protected posts and photos. | Require all six existing real-service denials to pass. |
| R2 · P0 · academic files | Blocked. Academic uploads have no managed private file path. | Implement the approved file boundary, 10 MB limit and authorized download tests in its own phase. |
| R3 · P0 · identity and Admin | Partly resolved. Canonical roles, transactional claims, assigned review, live revocation and unified Admin routing have local evidence. | Resolve institutional identity assurance, evidence, operator accountability, policy enforcement and outstanding platform/module qualification. |

The risk table below records the discovery and design history. [Phase 04 report](CampConnect_Phase_04_Completion_Report.md)


Phase 00 identifiers and severities are retained. **R1, R2 and R3 are open P0 release blockers.** Documentation gives a closure plan; it does not change runtime risk. Proposed responsible roles require owner assignment. Each closure needs dated evidence, affected revision and reviewer. [Audit](CampConnect_Phase_00_Project_Audit.md) · [Acceptance cases](TESTING.md)

| ID / severity | Evidence / location | Impact | Affected requirements | Planned resolution | Phases / proposed owner | Required verification | Disposition |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R1 · **P0** | `can_read`, `post_photo_access`, `setCommunityMembership`, and community handlers use different access predicates. Published content reads lack required audience/membership. | Member-only or department content and photos lack the specified confidentiality guarantee. | FR-023–030, 055, 110–112; NFR-003, 004, 012 | Define a shared eligibility model. Apply it to joins, reads, writes, reports, feed, attachments and revocation. Require negative policy tests. | 02 design; 09 enforcement; 10/17 integration · Security + communities leads | T01, T09, T11. Database, Storage and events agree after revocation. | Open — release blocker |
| R2 · **P0** | `resources.mjs` and Flutter resource screens accept Google Drive URLs. Only the photo bucket is defined. | Mandatory resource validation, controlled downloads and moderation revocation cannot be delivered through this path. | FR-039–048, 099, 114; NFR-012 | Design private resource storage, byte validation, access-controlled preview/download, and explicit legacy-link migration. | 02/03 design/harness; 11 delivery · Resources + Storage leads | T02 at both byte boundaries; show access denied to restricted underlying object. | Open — release blocker |
| R3 · **P0** | `registration.mjs`, mentorship and announcement handlers, `main.dart:657`, `campus_workspace.dart:923`, native-denial test. | Wrong role eligibility and loss of required Admin access across platforms. | FR-009, 033, 038, 064–065, 069, 077, 108 | Define and migrate role/audience values, authorize roles server-side, and replace obsolete acceptance expectations before enabling native workflows. | 04 identity; 07/12/15 audiences; 16/17 qualification · Identity + client leads | T03, T05, T12. Verify migrated role/audience sets and native Admin journeys. | Open — release blocker |
| R4 · **P1** | Phase 00 found memory-only drafts and cloud bookmarks. Phase 05 adds SQLite, shared-file references, and receipt-backed submission. Remaining targets await runtime qualification. | Draft loss on restart, misleading offline expectations, and unproven private local-state isolation. | FR-078–083, 120; NFR-010 | Specify owner-keyed local records, files, migrations, cleanup, truthful fallback and replay semantics. | 05 local store; 17 qualification · Flutter data lead | T10 each platform; retained draft, single write and UID isolation. | Open for release; Linux and Chrome locally exercised |
| R5 · **P1** | Auth/review handlers, config, forms and registry. Missing private evidence, CMS release, graduation, policy acceptance and effective abuse settings. | Applicants can be stranded and institutional verification cannot be demonstrated. | FR-001–009, 084–092, 100, 106, 109; NFR-013, 020 | Approve identity evidence and institutional rules, then prove the full applicant/reviewer lifecycle. | 04 identity; 07 workflow · Identity lead + campus reviewers | T03, T04, T05 with policy-approved sender and documents. | Open — planned |
| R6 · **P1** | `messaging.mjs`, `projects.mjs`, report queue and photo cleanup. Missing deletion windows, evidence isolation, workspace files and several lifecycle transitions. | Required privacy, retention, moderation and collaboration guarantees remain incomplete. | FR-055, 059–063, 101, 107, 113, 115–117, 119 | Separate ordinary content, private visibility, authorized attachments and retained evidence. Formalize state transitions. | 12–14 lifecycle; 16 case controls · Collaboration + privacy leads | T06–T09; prove evidence survives ordinary content revocation. | Open — planned |
| R7 · **P1** | Hosted client default, no tracked CI, Android debug release signing, no restore/monitoring evidence. | A routine run can address a hosted environment. Reproducible releases, recovery and incident detection are unproven. | FR-069, 077; NFR-005, 010, 015 | Require explicit environment selection for release workflows, isolated staging, proper signing, gates, monitoring and restore evidence. Android release signing is itself a release gate. | 03 isolation; 18/19 operations · Release + operations owners | T05, T16; prove isolation, signing, alert and restore. | Open — planned |
| R8 · **P2** | `campus_shell.dart`, Home, Admin moderation, photo carousel, partial accessibility tests. | Navigation inconsistency, destructive actions with insufficient confirmation, and uncertain keyboard/touch/reduced-motion behavior. | FR-019, 069, 077, 120; NFR-006, 016 | Audit the rendered supported matrix and unify the shell and feedback patterns against the SRS. | 06 system; 17 qualification · Design + accessibility leads | T14, keyboard/screen reader and confirmation on destructive actions. | Open — planned |
| R9 · **P1** | JSONB collection model, raw statuses and arrays, duplicated validators/catalogs, missing academic tables. | Inconsistent records and costly role, audience and historical-data migrations. | FR-001, 007, 075, 103, 111, 118; NFR-009, 011 | Introduce constrained domain tables for high-risk data, compatibility reads, validation reports and rollback checkpoints. | 02 model; 04/08 then each domain · Database + migration lead | T04, T06, T13 and source-to-target reconciliation without widened access. | Open — planned |
| R10 · **P2** | `getHomeOverview`, directory search over loaded pages, growing query windows, periodic rereads. | Campus-scale latency and search completeness are unverified. | FR-018, 032, 042, 051, 094; NFR-001, 008, 017–018 | Add stable cursor paging and indexed filters where measured. Load-test representative datasets. | 09/10 paging; 17/18 measurement · Backend + performance leads | T11, T12, T15; measure complete search and agreed p95. | Open — planned |
| R11 · **P2** | Untracked v1.3 SRS alongside tracked v1.2 and older guides. | Other developers can implement or test against the wrong baseline. | All requirements; especially FR-009, 069, 077 | Establish an approved, versioned requirements reference through the team’s normal review process. | 01 index; owner baseline distribution decision · Product owner | Independent authorized checkout reproduces pinned baseline hash and index. | Open — baseline indexed; distribution pending |
| R12 · **P3** | Template app descriptions/identifiers, old Firebase test wording, possible unused icon package. | Confusing maintenance and release metadata. | NFR-009, 010; FR-077 | Reconcile during release preparation after behavioral work is covered. | 03 metadata inventory; 19 release packaging · Release + Flutter leads | Verify identifiers, labels, obsolete wording and dependency usage in release artifacts. | Open — planned |

P1 findings R4, R5, R6, R7 and R9 need implementation, institutional decisions or operational evidence. Android production signing is an independent release gate within R7. R8/R10/R11 remain P2; R12 remains P3. No risk was closed in Phase 01.

## Phase 02 disposition and closure evidence

All twelve findings remain open at their recorded severities. This review supplies design and planned evidence.

| Risk | Design response | Evidence needed before closure |
|---|---|---|
| R1 · P0 | Central actor/audience/privacy/join/child predicate for rows, bytes, search, events and reports. | A06–A08, A20 and A28 under real service policies, including revocation on an already-open stream. |
| R2 · P0 | Private validated bytes, atomic current version, four moderation states and explicit rights-holder migration. | A09–A11 and A28 on real Storage; exact boundary, Office/PDF parsing, staging cleanup, restricted read and stale grant behavior. |
| R3 · P0 | Canonical role separate from lifecycle, active all-platform Admin routes and scoped backend commands. | A01–A04 and A30, real target matrix, no Senior-only privileges or Admin direct private access. |
| R4 · P1 | UID-scoped SQLite and generation-fenced retries with checked file inventory. | A23/A24 and per-platform restore/switch spike. |
| R5 · P1 | Trusted review/consent/OTP, release history and disputed-claim isolation. | A01/A04/A05 with approved OI-02/16/18 settings and deployed nonproduction delivery. |
| R6 · P1 | Separate case evidence, durable chat, blocks, deletion windows and typed workspace files. | A13–A20, A28 incl. selected snapshot survival, privacy and terminal states. |
| R7 · P1 | Explicit environment pairing and fenced single-writer cutover with verified restore. | Separate staging ownership, release signing, CI, recovery and monitoring exercise; A22. |
| R8 · P2 | Role-based shell, typed field errors, responsive navigation and scoped accessible states. | A30 plus rendered, keyboard, scaling and assistive-technology results, across approved clients. |
| R9 · P1 | Typed PK/FK/checks, actor/version-guarded transitions, additive mapping and quarantine. | A03/A05/A12–A14/A22/A26 with concurrency and relational reconciliation. |
| R10 · P2 | Authorized keyset reads, bounded joins and scoped refetch. | A25 quantitative plans, payload and latency distributions with approved scale. |
| R11 · P2 | Hash-pinned baseline and project documentation index. | Authorized distribution approval and independent checkout reproducing the baseline. |
| R12 · P3 | Preserve current app identifiers until platform/release ownership is agreed. | Later metadata review and signed-build inspection with confirmed owners. |

The client can fall back to a hosted endpoint, and local policies show unresolved P0 conditions. Hosted configuration and actual user exposure are unknown. If real users may be present, seek separate owner authorization to isolate the affected community reads/files and Drive-resource publishing, restrict evaluation to synthetic participants, and disable affected access paths until containment is verified. Do not recover availability by granting broad Admin or public bucket access. No hosted inspection or containment occurred here.

## Phase 03 evidence and status

R1 and R3 have executable, failing embedded SRS assertions. Controlled synthetic data demonstrated a restricted post visible to the wrong department/nonmember, and a new Student persisted as Junior Student. The legacy Flutter native Admin denial regression passes. R2 still has no managed academic upload boundary. All three P0 releases remain blocked. R7 now has a fail-closed Flutter startup, guarded local tooling and a read-only-permissions CI definition; remote CI, production signing and recovery qualification remain outstanding. The [Phase 03 report](CampConnect_Phase_03_Completion_Report.md) distinguishes isolated service results from embedded regression and tracks the remaining R4/R5/R6/R9 gates.
