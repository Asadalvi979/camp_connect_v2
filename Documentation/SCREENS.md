# Logical screens and structured forms

## Phase 14A · S28–S30 and S33

The directory retains its search, filter and scroll position while a member switches threads on wide screens. Compact entry opens a focused thread. Requests include the introduction, role, decision state and permitted actions. Private files support on-demand protected thumbnails, PDF preview and document download. [Current screen index](Phase14A/Screenshot_Index.md)


## Production adoption

The [Phase 06B matrix](Phase06B/Screen_adoption.md) identifies direct integration, inherited theme, remaining implementation and acceptance work across all 43 logical screens. Existing appendix mappings below retain their baseline IDs.


Use these logical destinations for navigation and test design. The SRS allows tabs, dialogs, sheets and panels. **Member variant** means bottom navigation on phones and a persistent sidebar on wide desktop/web, with focused detail on push or beside a list. **Admin variant** means its own adaptive management shell on every supported target. **Auth variant** means a scrollable single-task form on phones and constrained form with keyboard access on wide layouts. Every view needs applicable loading, empty, error, offline and denied feedback. The state column adds screen-specific cases. No screen was implemented in Phase 01. [Design contract](DESIGN.md) · [Register and acceptance cases](TRACEABILITY.md) · [Verification](TESTING.md)

## Access and member destinations

| ID | Purpose / eligible actor | Required behavior (Appendix D) | Forms / navigation | Variant and states | Existing implementation | Remaining work / acceptance |
| --- | --- | --- | --- | --- | --- | --- |
| S01 | Login · All members | Email and password, reset link, invalid, pending-review, and suspended-account feedback. Administrators sign in on all supported platforms. | — · S02, S05 → S04, S07 or A01 | Auth · Expired session, invalid password, pending or suspended | AccountFlow password form and restored session | Check role/status redirection on every target. Verify FR-004,005,089. |
| S02 | Register · New members | CMS ID, university email (Student) or personal email (Alumni), account fields, terms acceptance, duplicate feedback. | F01, F02 · S01 → S03 | Auth · Duplicate CMS, invalid domain, incomplete consent | AccountFlow groups F01/F02 and reads scoped IDs from the registration projection | Confirm institutional policies and official active catalog before public registration. |
| S03 | Email OTP · New members | Code entry, expiry, resend, attempt-limit feedback. | F01, F02 · S02 → S04 or S07 | Auth · Wrong, expired, resend cooldown, exhausted | OTP entry, verify and resend | Verify Brevo delivery and configured attempts. Verify FR-002,008. |
| S04 | Identity status · Applicants | Status, requested information, private evidence upload, resubmit and rejection reason. | F13 · S01 or S03 → resubmit or log out | Auth · Pending, Needs Information, rejected, resubmitting | Workspace restricted account view and graduation resubmission | Add requested fields, private evidence and decision email. Verify FR-003,084,085,089,109. |
| S05 | Forgot and reset password · All users | Recovery request and secure reset completion. | — · S01 → recovery code → S01 | Auth · Expired code, resend, invalid password, success | AccountFlow recovery and update password | Qualify mailbox and session completion. Verify FR-005. |
| S06 | Complete or edit profile · Members | Role-specific academic or professional fields; visibility of optional fields. | F03 · S08 → S08 | Member · Protected field, invalid field, saving | ProfileEditor and AcademicCorrection separate optional fields from reviewed academic assignment | Approved changes re-evaluate access and revoke the old identity epoch. |
| S07 | Home dashboard · Members | Hybrid Home feed, announcements, shortcuts and role-specific requests. | — · Login → S11, S09, S28, S08, S31, S32 | Member · Empty activity, partial failure, revoked group | MemberHome overview, separate announcement and activity areas | Unified eligible latest-first feed and wide sidebar. Verify FR-018–021,110–111. |
| S08 | My profile · Members | Own profile, edit and logout; optional follow features. | F03 · Member shell → S06 or S34 | Member · Incomplete profile, saving, logged out | Workspace own profile and logout | Privacy settings and account-switch cleanup. Verify FR-006,011–017. |
| S09 | Explore directory · Members | People discovery; student and alumni search with agreed filters. | — · Explore → S10 or S15 | Member · No matches, loading more, stale result | PeopleDirectory pages active accounts and filters loaded people | Server-side academic and Alumni professional filters. Verify FR-016,031,032,094. |
| S10 | Member profile · Members | Public profile, mentorship eligibility and message request. | F08, F14 · S09 → S15 or S29 | Member · Unavailable, hidden field, blocked | PublicMemberProfile and mentor detail | Complete privacy-aware projection and contact eligibility. Verify FR-016,033,057. |
| S11 | Community list · Members | Search or browse and membership state. | F10 · Shell → S12 or S35 | Member · Pending request, ineligible department, no matches | CommunityDirectory, browse and membership controls | Privacy-aware discovery, join decisions and General Campus. Verify FR-022–024. |
| S12 | Community feed · Members | Details, join or leave, posts; private/department access. | F07 · S11 or S07 → S13 or S14 | Member · Awaiting approval, left, archived, access revoked | CommunityDiscussion, membership and paged posts | Use full audience plus privacy policy. Verify FR-023–025. |
| S13 | Create post · Members | Community selection, text/multi-image composer, preview, draft and publish. | F07 · S12 → S12 after confirmation | Member · Local draft, uploading, failed, confirmed | Composer, ordered photo preview and in-session retry | SQLite restore, authorized group selection and durable operation ID. Verify FR-025,078,112,120. |
| S14 | Post discussion · Members | Comments, reactions, report action, edit or delete own content. | F07, F12, F15 · S07 or S12 → reply or S33 | Member · Removed parent, denied, empty thread, failed edit | Discussion, flat comments, Helpful and own edits | One reply level, comment reactions/reports and full-screen images. Verify FR-026–028,096. |
| S15 | Send mentorship request · Student | Purpose message, validation and submit. | F08 · S10 → S16 | Member · Unavailable, duplicate, cap, cooldown | Mentorship request dialog | Enforce approved-Alumni provider and F08 fields. Verify FR-033. |
| S16 | My mentorship requests · Student | Pending, accepted, rejected, cancelled, completed and ended; chat shortcut and history. | F08 · Explore or S32 → S30 | Member · Each of six states, blocked chat | Outgoing request list, cancel and chat access | Either-party complete/end and preserved history. Verify FR-035,036,097,113. |
| S17 | Received mentorship requests · Alumni | Availability, incoming requests, decisions and history. | F08 · Explore or S32 → S30 | Member · Unavailable, at capacity, already decided | Incoming requests, decision and availability controls | Alumni-only role and complete lifecycle. Verify FR-034–038,113. |
| S18 | Resource library · Members | Search and filter by agreed fields. | F05 · Explore → S19 or S20 | Member · No matches, offline, more results | Server-filtered resource library and bounded keyset pages | Check compact, tablet, desktop, empty results and catalog filters. |
| S19 | Resource detail · Members | Metadata, download, report, moderation state; edit or delete own upload. | F05, F12 · S18 or S21 → preview, download or S33 | Member · Under Review, Restricted, Removed, preview unsupported | Resource details, live entitlement, PDF preview, managed download and export | Check missing, restricted and replacement versions on each target. |
| S20 | Upload resource · Members | Structured academic metadata, permission confirmation, file picker, 10 MB limit and preview. | F05 · S18 → S19 | Member · Oversize, bad format, retry, confirmed | Dedicated F05 editor, private upload and durable SQLite operation | Verify catalog, byte limits, draft recovery and trusted receipt. |
| S21 | Saved and downloads · Members | Local bookmarks, download availability and missing file state. | — · Home or resources → S19 | Member · No files, missing file, revoked, persistence unavailable | Account bookmarks and per-device inventory with digest verification | Verify account switch, missing bytes, removal and live reauthorization. |
| S22 | Project opportunities · Members | Browse and search collaboration opportunities. | F04 · Explore → S23 or S24 | Member · No matches, closed, team full | ProjectsPage lists opportunities | Full lifecycle labels and approved discovery filters. Verify FR-051. |
| S23 | Project detail and apply · Members | Skills, team size, application form and result. | F09 · S22 → S25 or S27 | Member · Already applied, full, expired, terminal | Project detail and message-based application | Expected outcome, difficulty and structured application. Verify FR-050,052. |
| S24 | Create or edit project · Creator | Structured creation, draft, preview, lifecycle and capacity. | F04 · S22 or owner detail → S23 | Member · Draft restored, invalid deadline, save conflict | Project editor, capacity, links and preview | Required F04 fields, restart draft and transition rules. Verify FR-049,050,056,078,115,120. |
| S25 | My applications · Applicants | Application status, withdraw, and accepted team access. | F09 · Explore or S32 → S23 or S27 | Member · Pending, rejected, withdrawn, accepted | MyProjectApplications with status and withdrawal | Validate immediate loss of access and full application details. Verify FR-052–054,102. |
| S26 | Manage applicants · Project creator | Applicant detail and accept or reject. | F09 · Own S23 → S27 | Member · Last seat, stale decision, denied | Creator decisions and capacity checks | Show structured submissions and final-seat conflicts. Verify FR-053,054. |
| S27 | Private project workspace · Creator and accepted team | Team discussion and restricted attachments. | — · Accepted S23 or S25 → team discussion | Member · Removed member, closed team, unavailable file | ProjectDiscussion with member-guarded text | Private attachments and evidence boundaries. Verify FR-055,101. |
| S28 | Conversation list · Authorized members | Existing conversations and empty state. | F14 · Shell → S29 or S30 | Member · Empty, unread, blocked, offline | MessagesWorkspace inbox and filters | Verify pagination and revocation across devices. Verify FR-060. |
| S29 | Message requests · Members | Send, pending, received, accept and reject. | F14 · S10 or S28 → S30 on acceptance | Member · Pending, rejected, blocked, existing grant | NewMessageScreen and recipient decisions | Pending caps, rejection cooldown and Admin exclusion. Verify FR-057–059,104. |
| S30 | Chat conversation · Participants | History, sent/delivered/read, typing, block/unblock, delete, report evidence. | F12 · S28, S29 or mentorship → S33 or S34 | Member · Blocked history, tombstone, sending, failed, read | ConversationScreen, replies, sent/read, blocks and selected message report | Delivered, ephemeral typing, timed deletes and attachment access. Verify FR-059–063,116–117. |
| S31 | Announcements · Members | List and detail; reactions or comments only when enabled. | — · Home or shortcut → announcement detail | Member · Scheduled/expired excluded, empty, withdrawn | AnnouncementsPage list, detail and audience query | Migrate v1.3 audience; optional interactions require scope. Verify FR-065,066. |
| S32 | Notifications · Members | Event list, unread status and permitted destination links. | — · Notification bell → authorized target or S04 | Member · Unread, read, target removed, identity-only view | Notification list, counts and mark-read actions | Test revoked links and new v1.3 events. Verify FR-067,068. |
| S33 | Report content · Members | Reason and submit; dialog or sheet is acceptable. | F12 · S14, S19, S23 or S30 → originating view | Member · Already submitted, target inaccessible, confirmed | Report dialogs for posts, resources, projects and messages | Add comment target, voluntary evidence preview and retention. Verify FR-028,045,063. |
| S34 | Settings and privacy · Members | Optional field visibility, blocked users, password change, and account deletion request. | F03 · S08 or S30 → S06 or S01 | Member · No blocked users, pending deletion, restricted visibility | Some block and logout actions on other screens | Dedicated privacy, blocked users, password and deletion requests. Verify FR-062,091,093. |
| S35 | Community suggestion · Members | Structured proposal and decision. | F10 · S11 → decision in S32 | Member · Draft, submitted, approved, rejected | No proposal screen or action found | Build structured suggestion and Admin decision handoff. Verify FR-095,120. |

## Administration

| ID | Purpose / eligible actor | Required behavior (Appendix D) | Forms / navigation | Variant and states | Existing implementation | Remaining work / acceptance |
| --- | --- | --- | --- | --- | --- | --- |
| A01 | Admin dashboard · Admin | Responsive dashboard and queues. | — · Admin login → A02–A08 | Admin · Empty queue, denied, stale count | Web dashboard with counters and queues | Enable guarded adaptive native flows after role migration. Verify FR-069,076,108. |
| A02 | User management · Admin (all platforms) | User detail, suspend, deactivate or reactivate, release a CMS ID reservation. | F13 · A01 → account detail or A06 | Admin · Conflict, suspended, deactivated, restored | User/status controls and protected identifiers on web | CMS release, controlled graduation and decision audit. Verify FR-070,074,087. |
| A03 | Community management · Admin (all platforms) | Create, update, archive and remove communities; private-community approvals; community suggestions . | F06, F10 · A01 → private requests, suggestions or A06 | Admin · Pending decision, duplicate name, archived | Community creation wizard and list | Edit/archive/remove, approve private membership and suggestions. Verify FR-029,030,095. |
| A04 | Announcement management · Admin (all platforms) | Compose, audience, publish, update and remove. | F11 · A01 → draft/preview → S31 | Admin · Draft, scheduled, expiry invalid, withdrawn | Web announcement editor and schedules | Canonical role audiences and all-platform workflow. Verify FR-064,065. |
| A05 | Reports and moderation · Admin | Reporter, submitted evidence, decision and moderation status; no private chat browsing. | F12 · A01 → case evidence or A06 | Admin · Open, In Review, Actioned, Dismissed | Admin report snapshots and dismiss/remove actions | Reporter field, In Review, reasons, safe evidence and confirmations. Verify FR-047,073,107,119. |
| A06 | Audit activity · Admin (all platforms) | View of recorded administrative actions. | — · A01 or decision detail → audit event | Admin · Empty audit, paged, unauthorized | Audit collection rendered in web workspace | Cover every privileged transition with non-sensitive metadata. Verify FR-075. |
| A07 | Verification queue · Admin | Applicant details, evidence, approve/reject/request information. | F13 · A01 → applicant decision → S04 | Admin · Pending, awaiting response, resubmitted, rejected | Review queue, degree/year and reason | Private evidence, structured requests, submission age and SLA decision. Verify FR-084–086,106,109. |
| A08 | Academic management · Admin | Departments, programs, semesters, subjects and categories. | F16 · A01 → catalog edit or A06 | Admin · Duplicate, inactive, referenced, denied | AcademicManagement lists six record types; manages proposals, import and assignment reviews | FR-118 and BR-024 local evidence in Phase08/Verification.md. |

## Structured creation forms

All catalog selections must refer to active compatible values. Incomplete drafts may remain local. Publishing trims input and validates at both client and trusted service. Apply required indicators, field-specific errors, previews for posts/resources/projects/announcements, progress, retry identity, authorized edits and destructive confirmation. The F05 review step shows metadata before publication. The trusted file validator checks document structure separately.

| Form | Required | Optional | Validation and acceptance | Phase 00 evidence / gap |
| --- | --- | --- | --- | --- |
| F01 Student registration | Full name; CMS ID; university email; department; degree program; semester; password; confirmation; terms acceptance | Optional profile fields after activation | Exact domain; unique CMS ID; compatible program/semester; password policy; OTP. | Implemented locally using exact-domain email, generated CMS ID, compatible catalog IDs, consent, confirmation and numeric OTP. Institutional catalog approval remains open. |
| F02 Alumni registration | Full name; CMS ID; personal email; department; degree; graduation year; password; confirmation; terms | Professional link; evidence if requested | Unique CMS ID, valid email and graduation year; OTP and Admin approval. | Implemented locally with compatible active references or a historical Alumni declaration, personal email, requested corrections and approval. |
| F03 Profile | Role-specific identity/academic or professional fields | Avatar; biography; skills; interests; links; optional visibility | Protected identity/role cannot be self-assigned. | Grouped role-specific optional fields, reviewed academic correction, private defaults and projection-based visibility. |
| F04 Project | Title; category; description; expected outcome; skills; roles; maximum team size including creator; difficulty | Deadline; duration; supporting URLs | Positive capacity; difficulty Beginner/Intermediate/Advanced; future deadline if supplied; valid links. | Partial. Preview, capacity, roles/skills, category and optional links/deadline. Required outcome/difficulty and durable draft missing. |
| F05 Resource | Title; resource type; description; department; program; semester; subject/course; file; sharing permission confirmation | Academic year | PDF/DOCX/PPTX/XLSX, ≤10 MB per file; linked catalog values; upload validation. | Dedicated managed-resource editor with current catalog, permission confirmation and file selection. See the Phase 11 verification ledger for checked targets. |
| F06 Community | Name; description; category; audience; privacy; rules; department if department-specific | Image and cover | Admin only; valid audience/privacy combination; department required conditionally. | Partial. Name, description, category, department, rules and preview. Independent privacy/audience, required-rule enforcement and lifecycle missing. |
| F07 Post | Authorized community; text or one or more images | Post category | At least text or validated image; ordered multi-image gallery. | Partial. Community, text/photos, order, preview and upload progress. Durable draft, full-screen viewing and full eligibility absent. |
| F08 Mentorship request | Category; subject; purpose; expected guidance | None required | Student to available approved Alumni; no duplicate pending/active requests. | Implemented in the dedicated F08 editor and trusted relational command. See the Phase 12 acceptance matrix. |
| F09 Project application | Relevant skills; preferred role; experience; reason for joining | Portfolio links | Eligible applicant; open project and valid role; duplicate prevention. | Partial. A message is accepted. Required role, experience, skills and reason need separate validation. |
| F10 Community suggestion | Proposed name; category; purpose; justification | None required | Admin decides; approval does not grant member creation permission. | Missing. No structured proposal and review workflow. |
| F11 Announcement | Title; description; category; target audience | Expiry date; approved attachments if enabled | Admin only; expiry after publication; selected audience validated. | Partial. Strong editor, publication controls and expiry checks. Audience semantics need migration. |
| F12 Report | Target reference; reason | Description; voluntarily submitted evidence | Reporter and server timestamp automatic; target accessible to reporter; no auto-hide. | Partial. Target/reason/snapshot present for several types. Add comment targets, explicit evidence handling, access validation and decision consistency. |
| F13 Request information | Requested fields/information; reason; instructions | Evidence request | Admin only; applicant can respond only to own application. | Partial. Admin reason and degree/year resubmission. Missing requested fields, instructions, evidence request and protected upload. |
| F14 Message request | Recipient; introductory message | None | Active accounts; no block; single introduction before acceptance. | Substantial. Intro, recipient, pair deduplication and blocking exist. Add configured abuse limits and verify Admin exclusion. |
| F15 Comment / reply | Non-empty comment; authorized post/parent | None | One reply nesting level; parent access enforced. | Partial. Nonempty comments and authorized publishing. No parent-comment linkage or nesting limit. |
| F16 Academic catalog | Name; category/type; parent relation when applicable | Description | Admin only; unique normalized name within relevant scope; deactivate referenced values instead of destructive deletion. | Implemented in A08 with scoped uniqueness, typed relationships, revision checks, audit reasons and reversible deactivation. |

## Phase 07 account workflows

| Screen | Current production entry and boundary |
|---|---|
| S01–S03, S05 | `AccountFlow` covers password login, two academic registration forms, numeric verification, resend, recovery and an existing-code return path. |
| S04 | Authoritative status, decision, requested corrections, private development fixture, resubmission and history. |
| S06, S08 | `ProfileEditor` and `OwnProfile` provide role-specific editing, private owner preferences, portrait preview and account settings. |
| S10 | Reads the current protected member projection. The contact panel checks the participant relationship. Phase 10 owns directory filtering. |
| S34 | `AccountSettings` exposes optional visibility, password change, own blocks, logout and a reviewed deletion request. Active Students can request graduation review. |
| A07 | Claim a case, inspect its history and permitted evidence, select corrections, approve or reject using the current revision. Graduation review is a separate same-UUID request. |

The [Phase 07 report](CampConnect_Phase_07_Completion_Report.md) records platform and accessibility limits for each group.

## Phase 08 academic management

A08 is available from the trusted Admin shell with six record types, lifecycle reasons, import validation and assignment reviews. S02/F01/F02 use dependent catalog references or the Alumni historical review option. S06/F03 provides profile editing and a separate academic correction. Existing applicant status controls handle F13 when specific academic fields are requested. Reference availability and policy approval remain deployment dependencies. [Phase 08 completion report](CampConnect_Phase_08_Completion_Report.md)

## Phase 08.1 structured registration

S02/F01/F02 now use one degree picker and independent admission cohort and current-semester controls. A08 gains admission-session management and program CMS codes. S06 shows the private claim only for the profile owner. [CMS-01 requirements amendment](Phase08A/CMS_Amendment.md)

## Phase 09 community evidence

Added member request and suggestion status, structured suggestion submission, Admin reviews, and scoped discussion authoring and reporting. The report indexes production-entry captures. [Phase 09 report](CampConnect_Phase_09_Completion_Report.md)

F06 offers an optional image and cover for the directory and discussion header. F07 offers an optional community-category picker with a clear action. The preview and rendered post use the selected label.

## Phase 10 · Home and discovery

S07 uses the production CampusFeed route. Search campus opens a dedicated four-category search page. S09 opens server-filtered member results, the relational academic selectors and the existing S10 profile. S11–S14 retain community and authoring authority. The project shortcut opens the existing SQLite project draft editor. [Phase 10 report](CampConnect_Phase_10_Completion_Report.md)

## Phase 12 mentorship

S09/S10 open the privacy-aware Alumni directory and eligibility-specific profile action. S15 is the mentorship request form. S16 and S17 are the Student and Alumni workspaces. Both link to the participant detail and retained messaging entry when authorized. S07 and S32 open the relevant workspace or authorized relationship.

## Phase 12B · 15 December 2026

S01–S05 share the public entry or limited status flow. Student and Alumni choose a role inside S02 with the existing F01/F02 selectors and generated CMS identifier. S09/S10 share the current mentorship relationship action. S15 uses the F08 confirmed entity ID and S16/S17 retain private lifecycle details. [Screen contracts and audit](Phase12B/Authentication_UI_Audit.md)

## Phase 13 project collaboration

S22 opens the project opportunity directory. S23 presents the project and actor-specific actions. S24 owns the project form and publication preview. S25 covers applying and viewing application history. S26 provides creator decisions and team controls. S27 contains the private project discussion and protected file actions. The same project detail handles navigation from Home, profiles and campus search.

[Project acceptance matrix](Phase13/Project_Acceptance.md) · [Completion report](CampConnect_Phase_13_Completion_Report.md)

## Phase 12C registration dropdowns

S02 · Register uses anchored menus in F01 and F02 for session and degree, plus semester for Students. The selected program supplies the department. Changing programs clears the previous semester. The original session and managed program code update the read-only prefix alongside the four-digit suffix. [Registration review](Phase12C/Completion_Report.md)

## Phase 13A · Project screen evidence

S22 shows a responsive directory and server-backed filters. S23 contains recruitment state, team occupancy and permitted actions. S24 edits the F04 fields. S25 and S26 group authorized applications by decision status. S27 displays the current participant’s private project discussion and protected attachment actions. [Rendered screens](Phase13A/Screenshot_Index.md)

## Phase 14 · Private messaging

S28 exposes bounded directory pages and a member-name search. S29 shows one introduction, pending state and the appropriate recipient decision or sender withdrawal. S30 presents visible history, ordered file cards, contextual message actions, typing and read state. S10, S16, S17 and S32 link to the current member conversation. S33 accepts explicit evidence. S34 retains directional block management. [Screen verification](Phase14/Verification.md)
