# Decision register

## 12 December 2026 · Academic Journal approved for production integration

The project owner selected the refined Academic Journal system and authorized Phase 06B, including the ordered, manually navigated Instagram-style post carousel. Adopt the light palette, two font families, original-proportion crest, five mobile destinations, intermediate rail, wide sidebar, focused project page and responsive post editor. The decision supersedes the historical candidate reviews below. University crest authorization, release devices and formal institutional sign-off remain open. Existing state management, Navigator, Auth, Storage, SQLite and publication receipts continue to own their respective contracts. No new dependency or schema transition. [Integration and qualifications](CampConnect_Phase_06B_Completion_Report.md)


## Historical Phase 06A.1 candidate review

The owner requested an ordered inline carousel for community posts containing two or more images. The owner requested refinement before global integration. Proposed decisions are the existing university crest alongside CampConnect, automatic navigation breakpoints, direct mobile mentorship access, structured F04/F07 editors and community-scoped feed controls. The owner must approve the refined candidate and separately authorize 06B. [Phase 06A.1 refinement report](CampConnect_Phase_06A_Refinement_Report.md)


## Historical 11 December 2026 Home candidate review

The owner accepted Phases 00–05 for progression subject to their release gates. Academic Journal is the recommended Phase 06A candidate. The owner must choose a direction, approve or amend the responsive navigation and form/status language, and explicitly authorize any Phase 06B adoption. No new runtime dependency, production routing decision or database change accompanies the preview. [Phase 06A report](CampConnect_Phase_06A_Completion_Report.md)


## Phase 05 implementation decisions · owner review pending

Use the sqflite API with native mobile/Apple plugins, desktop FFI and an IndexedDB-backed shared worker on Web. Keep existing routing and state management. Choose a single active generation per installation and conservative cleanup on switching or revocation. Retain same-session drafts across restart. Use device-local bookmarks with opt-in legacy import. Use the existing server transaction and default-denied receipt collection for exactly-once logical creation. Receipt retention and cross-device behavior still require institutional decisions. OI-15 has a qualified local Linux/Chrome adapter choice. Other target claims require their own evidence. OI-17 remains open. [Phase 05 report](CampConnect_Phase_05_Completion_Report.md)

The [SRS](SRS/CampConnect_SRS_v1.3.docx) records confirmed stakeholder direction alongside open implementation and institutional matters. Named roles below are proposed accountable decision owners; individual appointments and formal sign-off remain pending. Record the decision, date, owner, evidence, scope and superseded entry when a question is settled. A suggested default has no approval status.

## Confirmed stakeholder decisions

| SRS ID | Appendix C decision |
| --- | --- |
| CD-01 | CMS ID and email OTP; exact Student domain @student.riphahsahiwal.edu.pk; no official CMS source. |
| CD-02 | Accepted mentorship authorizes messaging and persists after completion. |
| CD-03 | Active Students and Alumni may upload resources; max 10 MB per file. |
| CD-04 | Message request with introduction; block/unblock, history, deletion, read receipts and typing. |
| CD-05 | Reports go to Admin without automatic hiding; reporter visible to Admin only. |
| CD-06 | Flutter/Dart mobile, native desktop and web. |
| CD-07 | SQLite local storage. |
| CD-08 | Supabase BaaS, PostgreSQL, Auth, Storage, Realtime; Brevo SMTP. Firebase superseded. |
| CD-09 | Admin on all supported platforms; no private conversation browsing. |
| CD-10 | Alumni personal email OTP plus Admin approval; limited status access and information/evidence resubmission. |
| CD-11 | Admin-only communities; general/private and department audience, text/multiple images, reactions, comments and suggestions. |
| CD-12 | Single campus; Student and Senior merged. |
| CD-13 | Hybrid feed: default General Campus and authorized community posts/announcements. |
| CD-14 | Structured creation forms and centralized academic management. |
| CD-15 | Modern, classic, professional, minimal English UI; bottom navigation and desktop sidebar. |
| CD-16 | Delete for me and everyone (24-hour limit); only submitted report evidence visible to Admin. |

## Appendix B issue register

| Issue / SRS status | Recorded decision or remaining question (SRS) | Approved portion | Recommendation or disposition | Proposed owner | Affected requirements | Decision needed by phase | Blocking effect |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OI-01 · Closed | Alumni personal OTP plus Admin review. | Alumni identity route | Closed; use OTP plus trusted review | Product owner | FR-002–004, 084 | 07 | Settled |
| OI-02 · Partly closed | Domain confirmed; no official source. CMS-01 format is owner-approved; independent ownership verification remains open. | Student domain confirmed; no official CMS source | Implement CMS-01; registrar supplies authoritative mappings and disputed-claim process. | Registrar + product owner | FR-001, 003, 007, 087, 092 | 04 | Ownership assurance blocks release |
| OI-03 · Open | Official departments, programs, semesters and courses; Student/Senior merged. | Academic catalogs required and Student categories merged | Obtain official source list, parent relations, stable IDs and steward approval. | Academic office | FR-011, 014, 042, 118, 120 | 08; registration dependency in 07 | Blocks production catalog binding; release |
| OI-04 · Open | Exact Android, native desktop, web browser and iOS targets; cross-platform Admin confirmed. | Mobile, native desktop, web and all-platform Admin confirmed | Prioritize Android baseline; select supported versions/browsers, desktop OSes, iOS inclusion and packaging before claims. | Product owner + QA | FR-069, 077, 082, 108; NFR-010 | 03 for harness; final by 17 | Blocks qualification/release |
| OI-05 · Closed | Admin on mobile, desktop and web. | Admin on every supported target | Closed; carry into native acceptance | Product owner | FR-069, 077, 108 | 16 | Settled |
| OI-06 · Closed | Messaging persists after mentorship completion, subject to blocking. | Accepted mentorship gives enduring chat rights | Closed; preserve history and block checks | Product owner | FR-036, 059, 113 | 12/14 | Settled |
| OI-07 · Closed | Reports do not auto-hide; Admin decision required. | Reports do not auto-hide | Closed; retain visibility until authorized decision | Product owner | FR-028, 046, 107 | 09/11 | Settled |
| OI-08 · Partly closed | Resource PDF/DOCX/PPTX/XLSX and 10 MB limit approved; post image count, formats, other attachment/evidence limits and quotas to validate. | Approved academic types and 10,000,000 bytes | Approve per-class image/chat/project/evidence types, sizes, count and quotas. Treat current five/5 MiB as legacy only. | Product + security + storage owner | FR-040, 061, 106, 112; NFR-012 | 07 evidence; 09 images; before enabling each class | Blocks final upload policies; release for Must classes |
| OI-09 · Open | Retention, account deletion, report evidence retention, backups and file deletion policy. | Deletion request planned; retention unsettled | Set retention, holds, purge and restore objectives with institution. Preserve held evidence until approved disposition. | Institutional data owner + operations | FR-063, 091, 096, 117, 119; NFR-015 | 02 design; final before destructive work/18 | Blocks destructive changes and production |
| OI-10 · Open | In-app notifications required; optional push provider and delivery scope. | In-app notifications required; push optional | Deliver in-app first. Owner chooses push provider, privacy, scope and consent only if selected. | Product owner | FR-067, 068, 105 | 15 | Only optional push blocked |
| OI-11 · Partly closed | Capacity and lifecycle defined; application rate limits and waitlist policy open. | Creator counts toward capacity; lifecycle confirmed | Choose application rate limits and waitlist scope; do not infer a waitlist from team-full status. | Product owner + abuse-control owner | FR-052, 098, 103, 115; NFR-019 | 13 | Limits affect implementation; waitlist requires scope decision |
| OI-12 · Closed | Admin-only creation, community suggestions and hybrid feed. | Admin creates groups; suggestions and hybrid Home approved | Closed; enforce server-side membership/audience | Product owner | FR-018, 029, 095, 110, 111 | 09/10 | Settled |
| OI-13 · Open | Semester progression verification and procedure. | Semester is profile data | Identify evidence, responsible verifier and progression schedule; avoid automatic wall-clock promotion. | Academic office | FR-009, 011, 014, 094 | 07/08 | Blocks authoritative updates; release policy |
| OI-14 · Open | Supabase ownership, hosting, plan/budget, backup and campus-scale targets. | Supabase selected; scale is provisional | Assign service owner, plan/budget, quotas, backup operator, restore objectives and approved load target before staging/release. | Sponsor + operations owner | NFR-001, 008, 015, 017 | 03 environment; final by 18 | Blocks owned staging/production |
| OI-15 · Open | SQLite web/desktop adapters, persistence and multiple-tab behavior. | SQLite without Drift selected | Compare adapters and prove web persistence, competing tabs, migration and failure recovery per target. | Flutter lead + QA | FR-077–083; NFR-010 | 05 | Implementation selected in Phase 05; remaining target qualification blocks release |
| OI-16 · Partly closed | Supabase Auth + Brevo SMTP selected; sender domain, OTP expiry/resend/attempt limits and testing open. | Supabase Auth and Brevo selected | Approve verified sender, expiry/resend/attempt rules and recovery policy by testing institutional delivery. Current local settings are examples. | Identity owner + campus IT | FR-002, 005, 008; NFR-013, 019 | 04 design; 07 delivery | Blocks production OTP acceptance |
| OI-17 · Open | Exact cache retention and cross-device bookmark behavior; local bookmarks retained. | Local bookmarks approved | Set cache/file retention and cross-device behavior. Default proposal keeps saves device-local and explicitly offers owner-scoped import of legacy saves. | Product + privacy owner | FR-078–082 | 05 | Blocks migration/retention choices |
| OI-18 · Open | Acceptable alumni evidence, authorized reviewers, review target (proposed 3 working days), secure evidence retention. | Alumni OTP plus Admin review required | Define acceptable evidence, authorized reviewers, response target and retention. Three working days is proposed only. | Campus reviewer lead + data owner | FR-084–086, 106, 109 | 07 | Blocks trusted review operation and production |
| OI-19 · Open | Admin provisioning procedure, session timeout and whether a separate member account is allowed. | Trusted provisioning only | Choose operators, revocation, inactivity threshold and whether separate member identities are permitted. Proposed dedicated Admin personas have no messaging entitlement. | Campus IT + security owner | FR-057, 069, 090, 108; NFR-020 | 04 | Blocks Admin provisioning policy and release |
| OI-20 · Closed | English UI. | English UI | Closed; qualify labels/messages on supported clients | Product owner | NFR-021 | 06/17 | Settled |

There are **6 closed, 4 partly closed and 10 open** entries. Fourteen require a further decision. See the [roadmap](ROADMAP.md) for phase gates.

## Engineering proposals awaiting review

| Proposal | Rationale | Decision gate |
|---|---|---|
| Keep Flutter, Navigator and local widget state; introduce typed session/repository boundaries incrementally. | Limits churn while making role decisions and errors testable. | Phase 02 architecture review |
| Migrate high-integrity domains from document paths to constrained tables with compatible adapters. | Permits FK integrity, atomic seats/reservations and consistent rights. | Phase 02 schema and preservation review |
| Separate private file classes and retained case evidence. Prefer reauthorized download for revocation-sensitive content. | Protects submitted evidence without granting access to its source conversation. | Phase 02 security review; OI-08/09/18 |
| Explicit environment pairing and verified restore before operational cutovers. | The current client has a hosted fallback and the remote state is unknown. | Phase 03 isolation review |
| UID-owned SQLite drafts, inventory and operation replay with web capability checks. | Required restart recovery across heterogeneous clients. | Phase 05 spike; OI-15/17 |

## Phase 02 review gates

The owner accepted Phase 01 for architecture planning. All decisions in this section are proposals unless an Appendix C decision already settles the point. No formal institutional or supervisor signature is recorded. Decisions can span gates: approve the representation now, approve actual policy values or operators later.

| Gate / issues | Exact question, alternatives and proposed disposition | Decision owner |
|---|---|---|
| Before architecture approval · OI-02/09 | Can one UID hold exactly one live claim, with auditable release and protected original identifier? Alternative is multiple concurrent claims per person. Recommend single live claim plus immutable history, keeping normalization/version and dispute process configurable. Ratify hold-first deletion and stable pseudonymous identity vs destructive cascades. | Registrar and data owner |
| Before architecture approval · OI-03/13 | Is each program attached to one department and each semester to one program, with courses reusable through offerings? If programs are jointly owned or semesters shared, use association tables. Is a course label campus-unique, or is a scoped official code needed? Approve cardinalities before schema implementation; load no official labels without a steward. | Academic office |
| Before architecture approval · CD-11/13, OI-18/19 | May eligible nonmembers see a private group's minimal name/join entry or is private discovery invitation-only? Recommend minimal card without posts/media. Confirm assigned reviewers vs pooled case access and dedicated Admin management identity vs separate member persona. In either design, private source chat/workspace access remains participant-only. | Product, reviewer lead and security owner |
| Before architecture approval · OI-09/17 and CD-16 | Approve evidence copies independent of source, participant-specific hides, and strict before-24h cutoff vs inclusive exact equality. Recommend half-open server-time window, durable accepted chat and owner-only device persistence. Confirm grant preservation vs quarantine strategy for ambiguous legacy grants. | Product and privacy owner |
| Before architecture approval · OI-08/14 | Accept brokered reauthorization for sensitive bytes vs short-lived bearer URL with residual access; choose if any class may use URLs. Approve single-authority journal/replay and frozen narrow historical cohorts vs quarantine, subject to demonstrated equivalence. | Security, backend and data owners |
| Before implementation · OI-02/03/13 | Supply exact approved CMS normalization/syntax and dispute verification, official reference catalog and stable IDs, who verifies semester progression and evidence. Alternative is holding ambiguous cases for registrar; never infer approval from legacy regex/semester. | Registrar and academic steward |
| Before implementation · OI-04/15/17 | Choose spike candidates for mobile, each native desktop OS and browsers; select adapter only after restart/locking/quota results. Confirm local bookmark import opt-in vs no import, approved extra draft kinds and managed-cache disposal. | Product, Flutter and privacy owners |
| Before implementation · OI-08/11 | Choose per-class count, size, MIME, scanning, application/request limits and cooldowns. Decide waitlist vs rejecting additional admissions; recommend no implicit waitlist. Confirm legacy quotas and attachment classes explicitly. | Product and abuse controls owners |
| Before implementation · OI-16/18/19 | Select authorized reviewers, acceptable evidence and requested fields, OTP settings/resend/attempts, sender setup, privileged operators and inactivity settings. Decide source of reviewer capability grants and inactive-session tracking. Compare approved institutional service vs manually reviewed evidence; no external registry is confirmed. | Identity, campus IT and reviewers |
| Before implementation · OI-10 plus optional FRs | Decide whether follow, announcement interactions and optional push are in delivery scope; keep in-app notifications required. Enable optional attachment classes only after approval. | Product owner |
| Before release · OI-04/08/09/14/15/16/17/18/19 | Approve exact OS/browser versions, measured quotas, privacy/hold/purge policy, recovery objectives and backup ownership, staging/production budget, measured scale, vetted persistence matrix, sender/OTP delivery and Admin/session/reviewer runbooks. Verify restoration includes Storage bytes, Auth identity associations and acknowledged writes. Three working days and 3,000/300 remain provisional unless accepted. | Sponsor, institution, operations, privacy and QA |
| Existing closed decisions · OI-01/05/06/07/12/20 | Carry forward Alumni OTP + review, all-platform Admin, retained mentorship chat, no auto-hide on report, Admin-managed communities plus hybrid feed, and English UI. Runtime evidence is still required. | Product and QA |

Approval should record decision ID, selected alternative, owner, date, contract revisions and acceptance evidence. A design review may explicitly defer an implementation or release gate; no such deferral approves production operation.

## Phase 03 tooling decisions

The project owner accepted the Phase 02 deliverables for environment work. This advances the phase gate only. The 14 open or partly open Appendix B decisions, platform release matrix, production Auth/SMTP parameters and institutional approvals retain their prior status. The Phase 03 toolchain uses the project-pinned Supabase CLI and a separately identified, disposable native Linux stack. Flutter uses a public manifest per environment. Opaque publishable keys require approved URL/key provenance outside the Flutter binary. The local digest checks accidental configuration mixing. No production service or institutional policy was selected.

## Phase 04 provisional contracts · 11 December 2026

- Keep the Auth UUID, three canonical role labels and seven existing English status labels in one private authority. Require revision checks on decisions. Retirement or recovery of Admin privilege requires an operator. The trusted database login is the recorded operator identity.
- Trim outer ASCII spaces on CMS entry. Preserve spelling, punctuation and embedded characters. Hold ambiguous historical claims and prevent open claims differing only by ASCII case. The structured session/course/four-digit UI remains provisional. OTP confirms mailbox control. The registrar still owns the format, ownership and enrollment decisions.
- New local registrations require affirmative consent to server-selected `dev-terms-1` and `dev-guidelines-1`. The institution must publish and approve actual texts and a reacceptance rule for missing legacy records.
- Alumni review uses assignment, a reason, allowed corrections and an expected version. The institution must define accepted evidence, reviewer staffing and retention. Graduation finalization remains closed until verified personal-email rebinding and review can complete on the original UUID.
- Development Auth settings select six digits, 300-second expiry, a 60-second resend interval and minimum password length eight. Five attempts per challenge and a 15-minute Admin-only inactivity timeout require further trusted enforcement and approval. [Phase 04 report](CampConnect_Phase_04_Completion_Report.md)

## Phase 07 account workflows

| Engineering choice | Reason and approval boundary |
|---|---|
| Keep Supabase Auth, AccountFlow, the identity gate, SQLite and existing navigation | The current ownership and revocation contracts support Phase 07. |
| Accept the recorded CMS ID verbatim after trimming, retain case-collision reservation, require academic labels | F01/F02 require these fields. The institution has not approved a rigid CMS pattern or a program catalog. |
| Numeric Auth challenges through Mailpit and isolated reauthentication for a password change | Credentials remain with the existing Supabase Auth service. |
| Authorize each private file read through Edge and strip avatar metadata by creating a new PNG | Keeps viewer revocation and case reassignment effective for subsequent byte reads. |
| Support an exact synthetic case attachment, a 128-pixel square avatar canvas, and private-by-default professional links | Development engineering choices. Real evidence formats, size, retention, institutional consent and branding need owner decisions. |
| Queue review notifications transactionally and exercise the transport with local Mailpit | Staging SMTP, production outbox scheduling and delivery operations require separate authorization. |

The project owner retains release sign-off. [Phase 07 disposition](CampConnect_Phase_07_Completion_Report.md#26-remaining-decisions-and-blockers)

## Phase 08 academic management

Adopt one typed catalog relation with composite foreign keys for six record kinds. This shares lifecycle, audit, normalized uniqueness and import behavior while retaining relational constraints. Keep categories domain-scoped and courses reusable across offerings. Keep recorded labels and verified membership separate. Use the existing state management, shell and Supabase SDK. No new runtime dependency or SQLite replica is needed. The registrar must supply official records, approve the steward, correction/semester rules and enrollment evidence. The two provisional consent documents still require institutional approval. [Catalog stewardship and reconciliation](Phase08/Catalog_operations.md)

## Phase 08.1 structured registration

The owner approved CMS-01. Original admission session, authorized degree code and a four-digit text number resolve the syntax portion of OI-02. Keep prior adjudicated claims and historic spelling. No phase approval establishes institutional data or ownership evidence. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

The owner accepted the original Phase 08/08.1 pre-fix evidence. Active members retain automatic General Campus enrollment. Authorized clients retrieve protected image bytes using a current session. The Phase 02 lifecycle requires fresh private approval after department eligibility returns. The owner chose the existing community category domain for optional F07 post categorization. FR-118 remains the source of the managed entries. A new post can omit the category. An unchanged historical selection retains its label after retirement. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

## Phase 09B · community recovery

Use PostgreSQL as the authority for publication and reads. A confirmed draft receipt establishes success. The shared foreground 60-second read and 80-millisecond invalidation batch bound missed-event recovery while the same authorized session remains active. Keep socket delivery, protected read recovery and hosted runtime qualification as separately measured outcomes. [Phase 09B closure report](CampConnect_Phase_09B_Realtime_Closure_Report.md)

## Owner decision · December 13, 2026

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.

Phase 09 is accepted for local development progression. Both release blockers require independent production qualification.

## Phase 10 · Home and discovery

Use a provisional 20 visible items per page and one lookahead row, with a bounded three-page in-memory window. Advancing past three pages removes the first displayed page as the window advances to older records and offers return to newest. Alphabetical relevance ranking and external search infrastructure are unnecessary for this phase. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 11 · Managed academic resources

Phase 11 uses the existing decimal file limit of 10,000,000 bytes. One generated private object remains immutable from staging to publication. A trusted database association controls delivery. A new file replaces the pointer atomically. Office documents use download/export. Web PDF preview uses locally shipped Mozilla PDF.js 5.6.205. Structural validation uses pinned pdf-lib and saxes, native bounded ZIP inflation and an explicit conservative PDF subset. Institutional scanning, retention and hosted qualification remain owner decisions. [Phase 11 report](CampConnect_Phase_11_Completion_Report.md)
