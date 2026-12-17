# Risk register and release disposition

## Phase 14A · release qualifications

The original FR-116 screenshot assertion could match another message. New checks bind a rendered receipt to the server-confirmed message identifier. The final three local incoming-message trials took 3.18–6.29 seconds. NFR-001 remains unqualified. The isolated file-cleanup check needed the normal worker lifetime to finish after the response. Local worker capacity, PDF range availability, hosted authentication and Realtime, R2, malware scanning, staging cleanup, in-flight revocation, native export, physical-device accessibility and all preceding release obligations remain open. [Receipt verification](Phase14A/Receipt_Verification.md) · [Observed performance](Phase14A/Performance_Observations.md)


## Phase 12 production release blockers

The owner granted qualified local acceptance on 16 December 2026 and retained both of the following as **mandatory production release blockers**. All other open risks and release obligations in this register retain their existing disposition.

| Open blocker | Verified local behavior | Evidence required for production |
|---|---|---|
| Concurrent signup HTTP 500 | Two simultaneous first claims for a previously unused CMS ID can return HTTP 200 and HTTP 500. The database verified one owner and rolled back the losing registration. An already-committed claim returns HTTP 409. | Qualify controlled concurrent rejection through public signup while preserving atomic cross-role uniqueness, rollback and distinct reporting of genuine service failures. [Registration evidence](Phase12D/Verification.md#real-service-acceptance) |
| CMS enumeration protection | The duplicate response uses neutral feedback, discloses no owner details and the Auth hook is restricted to its trusted caller. A different signup outcome can still signal that a CMS ID is in use. | Qualify anti-enumeration controls and abuse limits on the public registration flow. Preserve the restriction on public CMS availability or ownership lookup. [Registration evidence](Phase12D/Verification.md#real-service-acceptance) |

## Phase 06B risk review

R1 remains a failed release gate for private and department-scoped community reads and objects. Home retains its existing overview contract. The new full-screen path for shared assets requires an explicitly public, campus-wide active community and membership. Unknown and restricted scopes keep the existing inline surface. Phase 09 must enforce and verify server eligibility across every path. R2 managed academic files, R3 identity/operator controls and R4 device privacy, retention and platform qualification remain open. [Verification evidence](CampConnect_Phase_06B_Completion_Report.md)


## Phase 06A.1 · qualification scope

Rendered Chrome and Linux reviews and synthetic widget checks add design evidence. R1, R2, R3 and outstanding R4 device, storage and retention obligations remain independent release gates. Screen-reader output, physical mobile input and institutional branding sign-off remain open. [Phase 06A.1 refinement report](CampConnect_Phase_06A_Refinement_Report.md)


## 11 December 2026 · Phase 06A design evidence

The fixtures demonstrate presentation only. R1 remains independently failing for unauthorized community reads, R2 still gates managed academic files and R3 still gates identity/operator qualification. R4 device qualification and retention risks remain in the Phase 05 disposition. Physical-device interaction, screen-reader output and user acceptance remain open design qualification items. [Phase 06A report](CampConnect_Phase_06A_Completion_Report.md)


## Phase 05 disposition

R4 has local implementation and Linux/Chrome qualification. Remaining risk includes browser eviction, secure device backups and retention policy, mobile runtime qualification and other selected operating systems. Keep R4 open for release until owner selection and device evidence are recorded. R1 continues to fail six independent community privacy denials. R2 remains blocked on Phase 11 managed academic files. The Phase 04 residual R3, identity assurance, Realtime and operator gates continue. [Phase 05 verification](CampConnect_Phase_05_Completion_Report.md)

## Current release disposition · Phase 04

| Risk | Local disposition | Release gate |
|---|---|---|
| R1 · P0 · community privacy | Phase 09 local row and object gate passed. The owner retained access and all six original denials passed. | Keep the separate Realtime delivery and hosted qualification gates open. [Phase 09 ledger](Phase09/Verification.md) |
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

## Phase 07 account workflows

R1 remains P0 for private community content. R2 remains P0 for academic resource storage and download enforcement. Phase 07 narrows R3 with real canonical registration, graduation, private file access and review checks. R3 remains P0 for the trusted OTP-attempt and Admin inactivity policies, operator procedures and device qualification. R4 remains P1 for outstanding persistence targets. Password recovery and private review now have additional positive and negative tests. Institutional evidence collection, production review-mail delivery and data removal await explicit policy and operating controls. [Risk disposition](CampConnect_Phase_07_Completion_Report.md#25-r1r4-risk-disposition)

## Phase 08 academic management

R1/FR-111 remains a P0 release blocker. Source-level join and publication checks require reviewed department authority; the independent direct row/Storage gate still fails. Missing approved catalog data blocks current Student registration in an institutional deployment. Unresolved legacy labels remain in private lineage, including historic Auth-only registrations requiring operator review. R2 managed resource delivery and institutional CMS ownership remain separate gates. The current local Realtime result cannot establish a permanent fix for earlier intermittent behavior. [Phase 08 completion report](CampConnect_Phase_08_Completion_Report.md)

## Phase 08.1 structured registration

OI-02 syntax is owner-approved. Invalid or absent institutional code mappings block affected registrations. Independent CMS ownership and the failed R1 private-community gate remain release blockers. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

R1 original row and image exposure is repaired and independently checked locally. Live sockets lost access after removal, transfer and suspension. The earlier missed committed checkpoint remains an open delivery reliability issue. R2 and hosted assurance remain open. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

A warm topic-join probe failed on the final schema. The evidence ledger retains the failed run and the separate timed repeat. This keeps Realtime reliability open.

Admin artwork rejected before publication remains private. The deployment operator must define a retention period and a cleanup job for abandoned or replaced objects.

## Phase 09B local reliability disposition

**P1 · Uncertain publication result.** The second disconnected submission returned HTTP 500 without a corresponding committed post or receipt in the synthetic group. The original fixture retained neither its second operation envelope nor a cross-service request ID. Two complete strict reruns passed. Engineering must classify a correlated recurrence or establish a reproducible cause and verify a correction before recommending local acceptance. The earlier delivery gap and join timeout remain separate historical observations. Hosted R1 qualification remains open. [Phase 09B closure report](CampConnect_Phase_09B_Realtime_Closure_Report.md)

## Owner decision · December 13, 2026

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.

Phase 09 is accepted for local development progression. Both release blockers require independent production qualification.

## Phase 10 · Home and discovery

Both owner-retained blockers remain mandatory for production: the historical submission HTTP 500 and reliability of the intended deployment runtime. Local search and feed timings are insufficient to qualify campus concurrency. Existing R1 hosted and R2 managed academic-file obligations retain their owners. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

R2 remains a release gate. The pre-existing member-visible external-link path was retired. Local file policy, original-size boundaries, session revocation, transfer isolation and the completeness of independent evidence determine the local disposition. The historical HTTP 500, deployment Realtime reliability, hosted access, scanning, migration ownership, retention, accessibility and physical-device obligations remain open. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

11B verified additional academic R2 controls. Local Auth and gateway availability still interrupted profile, CMS and community verification. Open items retain their separate owners and evidence. [Phase 11B verification](Phase11/Verification.md)

## Phase 11C · File contract and regressions

R2 remains a release gate. Local ordinary academic access, true competing replacements, parent and stage expiry checks passed. The authorized preview returned the whole file to a 16-byte range request. New whole-file reads after loss of access have denial evidence. Deployment transfer behavior and remaining file classes remain open. Three earlier regression scenarios now have successful local receipts. Their historical availability causes remain unresolved. [Final acceptance](Phase11/Final_Acceptance.md)

## Phase 11D · Academic file delivery

The local range and revocation checks supply academic A28 evidence. Global R2 and release risk remain open for other enabled file classes, hosted file delivery, historical grants, deployment buffering and in-flight response behavior, native managed storage and institutional file policy. Repeated range requests incur a whole-object upstream read and hash. Measure capacity and latency on the intended deployment. Historical 500/503/504 and Realtime availability investigations retain their own disposition. [Verification](Phase11/Range_Verification.md)

## Phase 12 mentorship

Phase 12 retains global R2, hosted buffering/revocation, upstream PDF range cost, historical 500/503/504 reliability, deployment Realtime, legacy bearer grants, malware and retention policy, catalog approval, CMS ownership, OTP attempts, Admin inactivity, Brevo, deletion, device/accessibility testing, monitoring, backup/restore and release approval. Production mentorship rate values and legacy lineage review require operational sign-off.

## Phase 12A acceptance disposition

Recommend Phase 12 local acceptance for project-owner approval. [Final report and per-check results](Phase12/Final_Acceptance.md#current-disposition)

## Phase 12B · 15 December 2026

The owner resolved the mentorship policy-value decision for CampConnect. Hosted behavior, institutional identity assurance, trusted OTP attempts, trusted Admin inactivity, file authorization, accessibility on devices and operational recovery still require qualification. [Phase gate and remaining release obligations](Phase12B/Completion_Report.md)

The local biography disclosure observation is closed for the tested projections. The fixture text appeared when its owner enabled visibility. Hiding it removed it from the unrelated viewer's mentor card and public profile. The owner retained the private value, and switching accounts removed the owner view. Physical screen-reader announcement of selectable profile text remains open. [Browser controls](Phase12B/Receipts/after-p12-biography-20261215T095358Z.json) · [Accessibility scope](Phase12B/Accessibility_Review.md)

## Phase 12B.1 · Local registration

The two selector loading states were reproduced against the earlier build. The local gateway was restored and an eight-second timeout now exposes Retry when a request stalls. The canonical signup trigger can still surface a generic provider HTTP 500 for a duplicate. The controlled authenticated registration conflict and the unchanged claim owner independently establish duplicate protection. Hosted behavior, registrar catalog approval and native accessibility remain open. [Verification](Phase12B/Owner_Correction/Verification.md)

## Registration email verification

OI-16 remains open for the hosted sender, institutional deliverability and trusted OTP attempt limits. Local Mailpit delivery and a client countdown do not qualify these hosted controls. [Delivery and UI evidence](Phase12B/Email_Verification/README.md)

## Phase 13 project collaboration

Project migration holds require institutional review before real records are moved. Private file checks use the local Storage broker. Hosted R2, prior bearer-link exposure, in-flight transfer revocation, malware handling, deployment Realtime reliability and physical device accessibility remain release gates. The local mentorship regression initially returned HTTP 503 under memory pressure and passed after isolated service recovery. The root cause and deployment behavior remain open. PDF and PNG support is limited to the parser subsets recorded in the Phase 13 matrix.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 12C registration dropdowns

The local selector review covers responsive browser layouts, touch emulation, keyboard operation, enlarged text and Flutter semantics. Physical-device assistive technology and institutional catalog sign-off remain open. [Local verification](Phase12C/Verification.md)

## Phase 12D · concurrent signup response

FR-007 / BR-001. A second simultaneous attempt on a previously free identifier can arrive after the Auth hook check and before the winner commits. The unique index rolls back the losing Auth transaction. The browser then reports a service failure, and a later normal submission returns HTTP 409. The owner retained the provider concurrency response as a mandatory production release blocker. [Evidence](Phase12D/Verification.md)

## Phase 13A · Local review boundaries

Project attachment validation still admits the documented PDF/PNG parser subsets, one PDF/JPEG/PNG per message and 5,000,000 bytes. Native export, hosted infrastructure, in-flight revocation and physical-device accessibility need separate qualification. Concurrent signup HTTP 500, CMS enumeration protection and earlier production gates stay open. [Current verification](Phase13A/Verification.md) · [Project boundaries](Phase13/Project_Acceptance.md)

## Phase 14 · Private messaging

Local messaging qualification depends on actual live Realtime delivery, ordered and duplicate-safe mutation, current-session authorization, participant-specific history and independent direct-file access checks. An initial recipient-history request returned HTTP 500. After correcting the array parameter, live receipt and file groups passed. A separate Realtime connection timed out. Keep native PDF preview, staged-file reclamation, validator compatibility, in-flight revocation, report evidence retention, physical accessibility and hosted Realtime under their existing release gates. [Verification ledger](Phase14/Verification.md)

## Private messaging qualification · 17 December 2026

The browser recorded live delivery, typing expiry, a missed change after disconnection, original-session recovery after service restart, a revoked open thread and a delayed response across account switching. Local file tests exercised private Storage and the authenticated PDF range route. An extended run also encountered an Edge worker CPU limit and a 503 response. Keep load qualification, hosted revocation, physical-device accessibility, platform PDF support, JPEG/PNG/PDF compatibility, malware scanning and scheduled idle-stage reclamation open for release. [Realtime](Phase14/Realtime_Verification.md) · [File evidence](Phase14/Message_File_Acceptance.md)
