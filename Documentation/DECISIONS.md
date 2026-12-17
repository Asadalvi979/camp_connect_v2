# Decision register

## Phase 14A · owner authorization and engineering decisions

The owner authorized a focused refinement before final local acceptance. Phase 14 request, attachment and deletion policies apply. Member search accepts an optional bounded term on the existing authorized endpoint. Receipt labels are suppressed while the server withholds their visibility. The application uses existing navigation, themes and data contracts with no new migration or package dependency. [Verification](Phase14A/Verification.md)

Review tooling can start the owner-checked disposable service with a single-request Edge worker. Each request uses the real authenticated handler and releases its worker on completion. Stopping the service removes the local-only setting. The verifier restarts between suites to bound memory on the review workstation.


## Phase 13 acceptance and Phase 14 authorization · 16 December 2026

The owner approved local acceptance of Phase 13 and 13A and authorized Phase 14 private messaging. Main-roadmap acceptance stands at **14/20 (70%)**. Phase 17 refinements and existing release blockers remain open. [Owner checkpoint](Phase13/Final_Acceptance.md)

## 16 December 2026 · Project-owner decision on Phase 12

> Approve qualified local acceptance of Phase 12. Preserve concurrent signup HTTP 500, CMS enumeration protection and all existing production release blockers. Keep Phase 14 on hold pending explicit authorization.

The project owner accepted Phase 12 and refinements 12A, 12B (including 12B.1), 12C and 12D for local use. This brings main roadmap progression to **13 of 20 phases accepted (65%)**, counting phases 00–12 once each. The complete Phase 13 implementation awaits final owner review. [Final acceptance](Phase12/Final_Acceptance.md) · [Mandatory production blockers](RISKS.md#phase-12-production-release-blockers)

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

## Phase 11C · Owner decision pending

Recommendation only. Accept the three verified local regressions and the academic whole-file flows as a bounded engineering result. Keep authorized PDF ranges, other file classes and production release open. The owner has not approved a range-contract exception, full Phase 11 acceptance or Phase 12. [Final acceptance](Phase11/Final_Acceptance.md)

## Phase 11D · Owner-selected local PDF transport

The owner chose authenticated PDF range delivery before Mentorship. This adds a dedicated GET to the existing campus broker, binds the viewer to one immutable version, and preserves the existing SHA-256 verification using bounded upstream reads. The existing relational model and dependency locks suffice. Full-file cost per range remains a deployment qualification item. Owner sign-off on the final local evidence is pending. [Transport rationale](Phase11/Range_Delivery.md)

## Phase 12 owner authorization

"Approve local academic-file acceptance and proceed with Phase 12. Preserve global R2, upstream range efficiency, hosted reliability, native-device qualification and all existing production release blockers."

The owner accepted Phase 11D local academic A09, A10, A11 and A28. The historical range failure and all deployment qualifications remain recorded.

Phase 12A keeps one participant-only relationship detail as the destination for both directory and profile actions. A viewer's existing Pending or Accepted pair determines the action even while the Alumni pauses new requests. The existing configurable Student pending cap and pair rejection cooldown remain local qualification values. Production policy sign-off is outstanding. [Mentorship contract](Phase12/Mentorship_Acceptance.md#current-policy-and-participant-actions)

Phase 12A uses a forward restrictive policy on private mentorship SELECTs to require a live Auth session as well as participant authorization. [Phase 12A evidence](Phase12/Final_Acceptance.md)

## Phase 12B · 15 December 2026

The owner approved FR-098 at three simultaneous Pending per Student and a duration-based three-day rejection cooldown per pair. Only a rejection starts this cooldown. Keep 200/2,000/2,000 and unlimited Accepted capacity. SRS FR-004 and S01 specify the existing email/password entry for registered members including provisioned Admin. FR-002 requires numeric email OTP for registration. [Controlled amendment](Phase12B/Mentorship_Policy.md)

## Phase 12B.1 · Owner presentation amendment

The owner rejected the stock photograph and the earlier Login and Registration presentation. The owner approved session, degree and one prefixed CMS entry control for S02/F01/F02. The degree supplies the required managed department. FR-004 email/password sign-in, email verification, the registrar’s catalog and PostgreSQL claim ownership continue to govern. [CMS-01a and authority](Phase12B/Owner_Correction/CMS_Presentation_Amendment.md)

## Registration email verification

S03 follows the owner’s six-box reference with one editable, pasteable numeric code and a masked destination. The app shows a countdown when it knows the send time. FR-002 selects Supabase Auth and Brevo SMTP for real email. Local verification uses the disposable Mailpit inbox. [Delivery and UI evidence](Phase12B/Email_Verification/README.md)

## Phase 13 workspace attachments

On 15 December 2026 the owner approved one PDF, JPEG or PNG per private project message, with a maximum file size of 5 MB (5,000,000 bytes). This settles those OI-08 values for this class. File validation, current participant access and R2 qualification remain acceptance obligations. [Project acceptance](Phase13/Project_Acceptance.md)

The project cutover retains legacy project identifiers as text so that existing links and case evidence remain resolvable. New creation uses the operation UUID. Membership, application and file relationships use checked foreign keys and current-session commands. The public document projection serves approved listing fields to existing consumers. This choice preserves the original identifiers without inferring access from a historical roster. [Reconciliation evidence](Phase13/Project_Acceptance.md)

## Phase 12C registration dropdowns

The owner requires S02 catalog options to open directly beneath their own field with the registration form visible. F01 and F02 retain the three-control CMS presentation and trusted registration rules. Selecting a degree supplies its parent department. [Presentation and verification](Phase12C/Completion_Report.md)

## Phase 12D · CMS rejection at signup

Engineering disposition at handoff, subsequently accepted for local use on 16 December. Use the Supabase before-user-created hook for a neutral signup rejection. PostgreSQL remains responsible for committing the claim and Auth identity together. A public availability endpoint would disclose registration state, and a separate pre-signup reservation could hold a CMS ID after a failed signup. [Decision and remaining race](Phase12D/Completion_Report.md)

## Phase 13A · Presentation and pending owner decision

Reuse the approved anchored managed selector for project category and preserve the canonical F04/F09 values when editing chips. The guarded workspace projects the authorized title and a viewer-relative authorship flag to support the new header and message layout. This records the engineering implementation. Final project-owner visual approval is pending. [Visual review](Phase13A/Visual_Review.md)

## Private messaging policy · 16 December 2026

The owner approved ten outgoing pending requests, one pending introduction per canonical pair, voluntary withdrawal without cooldown, and a 72-hour cooldown for the rejecting recipient and original sender. Accepted, rejected and withdrawn requests leave the pending count. The server denies global sender deletion at exactly 24 hours. FR-104 and FR-117 apply independently of mentorship limits.

For FR-061/OI-08 the owner approved up to five JPG/JPEG, PNG, PDF, DOCX, PPTX or XLSX attachments, 2,000,000 bytes each, 25,000,000 bytes combined and 24-hour staging. Five maximum-size files total 10,000,000 bytes. Attachment-only messages require a granted, unblocked conversation. Images and PDFs permit authenticated preview. Office documents permit download. Introductory requests are text only. Malware scanning, R2 and hosted qualification remain release gates.


Direct PDF preview reuses the existing authenticated Web viewer. Android uses the platform PdfRenderer. The Linux desktop renderer calls the installed Poppler pdfinfo and pdftoppm executables with fixed arguments, private bytes on standard input and bounded raster dimensions. Linux packaging must include those utilities for preview. Native page changes check current entitlement and digest again. Other native targets retain authorized export pending platform qualification.

## Phase 14 implementation decisions

Private messages use the existing trusted command, personal Broadcast and SQLite draft mechanisms. The normalized direct-message tables preserve historical identifiers and hold ambiguous source pairs for operator review. The strict global-deletion deadline uses one server-side predicate for the action and its UI entitlement. The sender can still hide a message from their own history after the deadline. The optional report excerpt defaults to excluded. The owner’s approved limits apply only to direct messaging. [Messaging contract](Phase14/Messaging_Acceptance.md) · [Files](Phase14/Message_File_Acceptance.md)
