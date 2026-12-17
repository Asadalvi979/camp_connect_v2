# Development roadmap and approval gates

## Phase 14A refinement

Phase 14A belongs to Phase 14. The accepted count is 14 of 20. The next decision is the owner’s review of private messaging and its verification evidence. Phase 15 requires separate authorization. [Completed local verification and owner decision](Phase14A/Completion_Report.md)


## Phase 13 acceptance and Phase 14 authorization · 16 December 2026

The owner approved local acceptance of Phase 13 and 13A and authorized Phase 14 private messaging. Main-roadmap acceptance stands at **14/20 (70%)**. Phase 17 refinements and existing release blockers remain open. [Owner checkpoint](Phase13/Final_Acceptance.md)

## Historical owner gate · 16 December 2026

| Main phases | Owner disposition |
|---|---|
| 00–12 | **13 of 20 accepted (65%).** Phase 12 has qualified local acceptance, including 12A, 12B, 12C and 12D. Refinements count within their parent phase. |
| 13 · Project collaboration | Implementation complete. Final owner review pending. |
| 14 · Private messaging | On hold pending explicit project-owner authorization. |

Production release remains held under the existing risk register, including concurrent signup HTTP 500 and CMS enumeration protection. [Final acceptance](Phase12/Final_Acceptance.md) · [Phase 13 review](Phase13/Project_Acceptance.md) · [Production blockers](RISKS.md#phase-12-production-release-blockers)

## Historical gate · 12 December 2026

The owner authorized Phase 06B integration of the refined Academic Journal system. [Current evidence](CampConnect_Phase_06B_Completion_Report.md). Phase 07 remains a separate owner decision.


Phases are authorization boundaries. Phase 00 was reviewed and the owner accepted Phase 01 for architecture planning. The owner accepted the [Phase 02 design](CampConnect_Phase_02_Completion_Report.md) for environment work. The [Phase 03 report](CampConnect_Phase_03_Completion_Report.md) records the current gates. The current Phase 06B gate is recorded above. Phases 07–19 remain pending. Each gate requires explicit owner approval before work advances. The primary delivery phases below retain their later integration and release checks. Essential Admin controls ship with their domains.

## 00. Existing project audit

| Review item | Phase contract |
| --- | --- |
| Prerequisites | Existing v1.3 DOCX and repository |
| Objective, boundary and deliverable | Inventory sources, tests, tools and differences across all FR/NFR/BR. Evidence only. |
| Requirements | All FR-001–120 and NFR-001–021 |
| Security obligation | Preserve user data; inspect without intrusive probes. |
| Required tests and acceptance evidence | Record actual diagnostics and limits. Deliver audit and R1–R12. |
| Approval and recovery | Owner reviewed audit; preserve original snapshot. |

## 01. Documentation and development contracts

| Review item | Phase contract |
| --- | --- |
| Prerequisites | Reviewed Phase 00 audit and baseline |
| Objective, boundary and deliverable | Deliver indexed traceability, phase gates, proposed models, risks and decisions. Documentation only; all FR/NFR are in scope for mapping. |
| Requirements | All FR-001–120 and NFR-001–021 |
| Security obligation | Separate client navigation from server enforcement; record evidence-only Admin boundary. |
| Required tests and acceptance evidence | Recount IDs, validate references and immutable inputs; deliver completion report. |
| Approval and recovery | Owner reviews documents before 02; correct documents through review, retain historical baseline. |

## 02. Architecture and relational database design

| Review item | Phase contract |
| --- | --- |
| Prerequisites | Owner approval of 01, baseline and risk register |
| Objective, boundary and deliverable | Deliver versioned relational model, constraints, access projections, transaction boundaries, data mappings and draft migration/rollback design. No production cutover. |
| Requirements | FR-001, 007, 023–025, 040, 055, 075, 103, 111, 118; NFR-003, 004, 009, 011, 012 |
| Security obligation | Prove design can express eligibility, file rights, private history and case evidence independently. |
| Required tests and acceptance evidence | Review schema/permission scenarios, data loss/visibility diffs, representative query/index plan, recovery checklist. |
| Approval and recovery | Owner and technical reviewers accept design or return affected domain to mapping review. |

## 03. Isolated development environment and testing infrastructure

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 02 design, owners and selected tooling |
| Objective, boundary and deliverable | Provide isolated local stack, synthetic fixtures, staging boundary, CI harness, test actors and baseline results. No production use. |
| Requirements | FR-002, 077; NFR-003, 005, 010, 013, 015 |
| Security obligation | Explicit environment selection, non-production keys, no live seed or default-host traffic. |
| Required tests and acceptance evidence | Verify local DB/Auth/Storage/Realtime, denied operations, environment guard and restore rehearsal. |
| Approval and recovery | Owner accepts isolation evidence before feature integration; discard/rebuild synthetic stack from known baseline. |

## 04. Identity, roles and security foundation

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 02 model, 03 harness, institutional identity decisions |
| Objective, boundary and deliverable | Implement canonical role/status, trusted provisioning, reservation/release, minimal Admin identity controls, audit and revocation. |
| Requirements | FR-001, FR-007, FR-009, FR-010, FR-074, FR-075, FR-087, FR-089, FR-090, FR-092, NFR-002–005, 011, 013, 014, 019–020 |
| Security obligation | No semester privileges; deny non-Active access, guard privileged changes and prevent duplicate claims. |
| Required tests and acceptance evidence | Concurrent CMS claim, invalid domain, forged role denied, status change revokes reads/files/events; verify A02/A06 controls. |
| Approval and recovery | Owner accepts identity policy tests; hold affected identities and revert compatibility reads on mapping failure. |

Phase 04 local implementation and acceptance evidence are recorded for owner review. R1, R2 and the open parts of R3 still gate release. [Phase 04 report](CampConnect_Phase_04_Completion_Report.md)

## 05. SQLite and application architecture

Local implementation is ready for owner review. [Phase 05 evidence](CampConnect_Phase_05_Completion_Report.md)

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 03 tooling, 04 UID and session boundaries, adapter spike |
| Objective, boundary and deliverable | Implement user-scoped drafts/bookmarks/inventory, repository/session boundaries and stable retries. No blanket routing rewrite. |
| Requirements | FR-078, FR-079, FR-080, FR-081, FR-082, FR-083, NFR-007, 009–011 |
| Security obligation | Clear private local state on logout/switch; shared writes require online authorization. |
| Required tests and acceptance evidence | Restart between send/ack, lost response, migration failure, missing file, multiple tabs, quota fallback. |
| Approval and recovery | Approve adapter/matrix and recovery evidence; keep prior local schema recoverable during upgrade. |

## 06. Professional UI/UX design system

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 01 design contract, 04 roles, 05 state vocabulary |
| Objective, boundary and deliverable | Review Home first, role navigation maps, wireframes, component variants, prototypes and responsive Flutter tokens. |
| Requirements | FR-019, 069, 077, 120; NFR-006, 016, 021 |
| Security obligation | Denied and private states convey no sensitive metadata. Same role access across layouts. |
| Required tests and acceptance evidence | 48-pixel targets, AA contrast, screen reader, keyboard, scaling, mobile/desktop navigation and reduced motion. |
| Approval and recovery | Product owner reviews Home and system before broad rollout; retain prior components for reversible adoption. |

## 07. Authentication and profiles

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 identity, 05 local cleanup, 06 UX; catalog integration with 08 |
| Objective, boundary and deliverable | Deliver OTP, recovery, consent, profile/directory/privacy, limited applicant flow and reviewer queue A07. Bind provisional catalog interfaces only to approved data. |
| Requirements | FR-002, FR-003, FR-004, FR-005, FR-006, FR-008, FR-011, FR-012, FR-013, FR-014, FR-015, FR-016, FR-017, FR-084, FR-085, FR-086, FR-088, FR-091, FR-093, FR-094, FR-100, FR-106, FR-109, NFR-002, 006, 013, 019, 020 |
| Security obligation | Validate privately supplied evidence; restrict CMS/email projection and rate-limit identity operations. |
| Required tests and acceptance evidence | Real staged Brevo, invalid/expired OTP, denied pending access, reviewed resubmit, field visibility and graduation transition. |
| Approval and recovery | Owner/reviewers accept identity journey; pause activations on mismatch and keep existing sign-in recoverable. |

## 08. Academic management

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 02 model, 04 Admin, 07 identity contracts, official catalog |
| Objective, boundary and deliverable | Deliver A08, managed references, dependent form selection and admin audit. Do not invent academic master data. |
| Requirements | FR-118, FR-011, 042, 050, 075, 120; BR-024 |
| Security obligation | Only trusted Admin mutate, preserve inactive references. |
| Required tests and acceptance evidence | Scoped duplicates rejected; bad parent denied; deactivate a referenced value and reopen historical record. |
| Approval and recovery | Academic steward approves dictionary and mappings; revert admission of new values without deleting history. |

## 09. Communities and permissions

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 role, 06 shell, 08 catalogs, 05 drafts |
| Objective, boundary and deliverable | Deliver General Campus, eligibility, private joins/invites, suggestions, posts, image galleries, replies/reactions and A03 membership/moderation controls. |
| Requirements | FR-022, FR-023, FR-024, FR-025, FR-026, FR-027, FR-028, FR-029, FR-030, FR-071, FR-095, FR-096, FR-111, FR-112, NFR-003, 012, 017–019 |
| Security obligation | Apply same eligibility to discovery, content, writes, files, events, reports and revocation. |
| Required tests and acceptance evidence | All privacy/audience combinations, leave/revoke, orphan cleanup, ordering, duplicate publish, nested reply bound. |
| Approval and recovery | P0 R1 requires evidence accepted by security reviewer; disable protected surfaces if policies diverge. |

## 10. Home and hybrid social feed

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 09 eligible community data; 15 audience contract and later integration |
| Objective, boundary and deliverable | Deliver latest-first paged feed and shortcuts on approved shell. Join announcements via defined audience interface; final integration follows 15. |
| Requirements | FR-018, FR-019, FR-020, FR-021, FR-110, NFR-001, 006, 008, 017 |
| Security obligation | Filter by current rights before merge/paging, including files and notifications. |
| Required tests and acceptance evidence | Tie timestamps, no duplication across pages, revoked membership/expired announcement disappears, both role layouts. |
| Approval and recovery | Owner accepts Home feed contract and final integrated result before release; retain only safe authorized projections. |

## 11. Academic resources

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 05 local inventory, 08 catalogs, 09 access and private-file infrastructure |
| Objective, boundary and deliverable | Deliver metadata, server-validated private upload, authorized PDF preview/download, four-state moderation and A05 resource controls. |
| Requirements | FR-039, FR-040, FR-041, FR-042, FR-043, FR-044, FR-045, FR-046, FR-047, FR-048, FR-099, FR-114, NFR-003, 011, 012, 018 |
| Security obligation | Exact byte/type validation and enforced revocation. Separate legacy links from validated files. |
| Required tests and acceptance evidence | Boundary 10,000,000/10,000,001, malformed files, ordinary access during review and denied after restriction, owner changes. |
| Approval and recovery | P0 R2 closes on real Storage evidence; quarantine invalid replacements, preserve prior metadata and evidence. |

## 12. Mentorship

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 roles, 07 approved Alumni profiles, 08 categories |
| Objective, boundary and deliverable | Deliver structured requests, availability, six states, either-party closure, retained authorization and notification events. |
| Requirements | FR-031, FR-032, FR-033, FR-034, FR-035, FR-036, FR-037, FR-038, FR-097, FR-098, FR-113, FR-059, 067; NFR-003, 011, 019 |
| Security obligation | Only Students request approved available Alumni; block supersedes communication grant. |
| Required tests and acceptance evidence | Concurrency, pending caps/cooldown, cancel, either participant ends/completes, chat survives closure until blocked. |
| Approval and recovery | Owner accepts lifecycle/actor matrix; preserve accepted grants and history on rollback. |

## 13. Project collaboration

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 identity, 05 drafts, 08 categories, 09 storage contract |
| Objective, boundary and deliverable | Deliver structured projects/applications, team, workspace files, five-state lifecycle and project report controls. |
| Requirements | FR-049, FR-050, FR-051, FR-052, FR-053, FR-054, FR-055, FR-056, FR-101, FR-102, FR-103, FR-115, NFR-003, 004, 011, 012 |
| Security obligation | Only team reads workspace; capacity includes creator and commits atomically. |
| Required tests and acceptance evidence | Simultaneous last-seat accept, withdrawn/removed users denied, terminal reopen rejected, private object denial. |
| Approval and recovery | Owner accepts team integrity; freeze conflicting memberships, reconcile and recover through ledger. |

## 14. Private messaging

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 role/revocation, 12 durable grants, private Storage boundary |
| Objective, boundary and deliverable | Deliver request limits, blocks, participant history, deletion, receipts, typing, scoped reporting and optional approved attachments. |
| Requirements | FR-057, FR-058, FR-059, FR-060, FR-061, FR-062, FR-063, FR-104, FR-116, FR-117, NFR-003, 004, 007, 012, 017, 019 |
| Security obligation | No Admin browse. Bound typing and delivery to current entitled participants; preserve submitted evidence separately. |
| Required tests and acceptance evidence | Two clients, unauthorized reader, block both ways, 24-hour edge, replay/receipt order and revoked file. |
| Approval and recovery | Owner accepts privacy evidence; disable affected communication/delivery path and retain audit/holds on rollback. |

## 15. Announcements and notifications

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 04 audience, 08 categories, module event contracts |
| Objective, boundary and deliverable | Deliver A04 management, lifecycle/fan-out, recipient inbox and feed integration. Optional push separately scoped. |
| Requirements | FR-064, FR-065, FR-066, FR-067, FR-068, FR-072, FR-105, FR-018–021; NFR-003, 014, 017 |
| Security obligation | Prevent delivery to unauthorized audience and disclosure of reporter/details on notifications. |
| Required tests and acceptance evidence | Scheduled/expired cases, duplicate events, identity-only inbox, stale targets, accepted audience mapping. |
| Approval and recovery | Owner accepts audience and integration evidence; pause fan-out, preserve read flags and replay only uncommitted events. |

## 16. Complete Admin panel

| Review item | Phase contract |
| --- | --- |
| Prerequisites | Module Admin slices 04/07–15 and shell 06 |
| Objective, boundary and deliverable | Unify A01–A08 across approved clients, finish queues/activity, reporter view and case resolutions. Keep module ownership for individual controls. |
| Requirements | FR-069, FR-070, FR-073, FR-076, FR-107, FR-108, FR-119, FR-029, 047, 064, 084, 087, 106, 118; NFR-003, 004, 014 |
| Security obligation | Evidence-only Admin, role/status boundary, audited reasoned decisions, no workspace or chat browser. |
| Required tests and acceptance evidence | Native/web routes, non-Admin operations denied, all case states, private evidence visibility, least privilege. |
| Approval and recovery | Owner/reviewer sign off Admin matrix; disable affected actions without granting general data access. |

## 17. Integration and quality assurance

| Review item | Phase contract |
| --- | --- |
| Prerequisites | Working approved slices 04–16, target matrix |
| Objective, boundary and deliverable | Deliver FR/NFR acceptance dossier, platform runs, accessible forms and cross-feature scenarios. |
| Requirements | FR-077, FR-120, All Must FRs and NFRs, all selected Should/Could |
| Security obligation | Use synthetic actors, direct service checks, isolate evaluator data. |
| Required tests and acceptance evidence | Offline/online, multiple identities, multi-client contention, all supported screens/forms, load and accessibility reports. |
| Approval and recovery | Owner accepts Must evidence and formally disposes Should/Could; return failing domain to its owner. |

## 18. Production security and optimization

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 17 integrated results, approved limits, staging parity |
| Objective, boundary and deliverable | Close security, privacy, scale and operability defects; rehearse backups, alerts and incident recovery. |
| Requirements | NFR-001–005, 008, 011–020 |
| Security obligation | Least privilege, rate limits, private objects and secret rotation; sanitized monitoring. |
| Required tests and acceptance evidence | Policy regression, revocation, load against agreed targets, restored DB + files and incident exercise. |
| Approval and recovery | Security/operations owner closes release blockers; roll back optimization with safe policy floor. |

## 19. Deployment and release

| Review item | Phase contract |
| --- | --- |
| Prerequisites | 17/18 acceptance, signing, hosting and operational ownership |
| Objective, boundary and deliverable | Controlled rollout of signed builds/site/installers for approved targets. Deliver operator and user guides and release record. |
| Requirements | FR-069, 077; NFR-005, 010, 015 plus full release matrix |
| Security obligation | Environment ID and secret separation, explicit release/migration approval and monitored access. |
| Required tests and acceptance evidence | Staging rehearsal, smoke test, canary indicators, recovery objectives and rollback drill. |
| Approval and recovery | Owner authorizes release after verified gates; stop rollout, isolate, reconcile accepted writes and recover last safe release. |

[Requirement-level assignments](TRACEABILITY.md) · [Progress](PROGRESS.md) · [Risk closure](RISKS.md)

## Phase 07 account workflows

Phase 07 has an implementation and local qualification record for owner review. The proposed next scope is a verified academic catalog and its department/program/semester relationships. Phase 08 requires separate owner authorization, catalog owners and reconciliation decisions for existing labels. [Phase 07 handoff](CampConnect_Phase_07_Completion_Report.md#27-recommended-phase-08-scope)

## Phase 08 academic management

Phase 08 engineering evidence is ready for owner review. Phase 09 remains a separately authorized phase. Its first acceptance boundary is FR-111 across direct row reads, participant/membership changes, object delivery and Realtime. Bind community audience and category IDs in that work. Preserve independent resource, mentorship and project ownership in Phases 11–13. [Phase 08 completion report](CampConnect_Phase_08_Completion_Report.md)

## Phase 09 community evidence

The owner authorized the current Phase 09 community work. The next phase awaits acceptance and separate authorization. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

## Phase 09B handoff

Keep Phase 09 open until the strict publication exception is resolved or isolated and the remaining mandatory gates have supporting evidence. Phase 10 Home and hybrid feed work awaits owner acceptance and separate authorization. [Phase 09B closure report](CampConnect_Phase_09B_Realtime_Closure_Report.md)

## Owner decision · December 13, 2026

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.

Phase 09 is accepted for local development progression. Both release blockers require independent production qualification.

## Phase 10 · Home and discovery

The owner approved Phase 09 for local progression. Phase 10 integrates Home and Explore. Phase 11 academic-resource work requires a separate owner decision and managed file delivery qualification. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

Phase 11 is authorized for local implementation and owner review. Its release decision requires the R2 evidence and platform qualification in the current report. No subsequent phase is authorized by this entry. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)

## Phase 11D · Owner acceptance gate

The owner selected authenticated PDF range delivery as the remaining Phase 11 academic file checkpoint. The next gate is explicit review of its local engineering evidence. Mentorship requires a separate authorization. [Phase 11 decision](Phase11/Final_Acceptance.md)

## Phase 12 mentorship

Phase 12 is authorized for engineering and local verification. Phase 13 project collaboration needs a separate owner decision after the local mentorship evidence is reviewed.

## Phase 12B · 15 December 2026

The Phase 12B owner-review gate covers mentorship policy and presentation, public authentication, identity status and accessibility. Phase 13 requires a separate decision. [Local disposition](Phase12B/Completion_Report.md)

## Phase 13 project collaboration

Phase 13 project collaboration has passed the local engineering gates and awaits the project owner’s review. The project module covers team discovery, F04/F09, private workspaces and managed discussion attachments. A new phase requires separate authorization after the owner considers the acceptance disposition and outstanding work.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 12C registration dropdowns

Phase 14 is explicitly held by the project owner. The next decision is the owner’s visual acceptance of the Phase 12C registration correction. [Owner review](Phase12C/Completion_Report.md)

## Phase 12D owner gate

Registration rejection and recovery have local evidence on the Phase 13-inclusive source. At handoff, the concurrent-provider response awaited owner disposition. The owner subsequently retained it as a mandatory production release blocker. Phase 14 awaits separate authorization. [Review package](Phase12D/Completion_Report.md)

## Phase 13A · Visual acceptance gate

The next project decision belongs to the owner after reviewing the current application captures. The Phase 12 qualified local acceptance and the hold on Phase 14 remain in force. [Review package](Phase13A/Completion_Report.md)

## Phase 14 owner-review gate · 17 December 2026

The Phase 14 private messaging implementation is under owner review. Local verification and remaining release obligations are documented in the completion report. The accepted phase count is 14/20 (70%). Phase 15 announcements and notifications require a separate owner decision. [Phase 14 review](CampConnect_Phase_14_Completion_Report.md)
