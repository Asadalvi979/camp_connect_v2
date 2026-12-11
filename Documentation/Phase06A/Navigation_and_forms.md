# Navigation, permissions and form map

One member shell keeps the same destination order on Home and module pages. Phone uses five labelled bottom destinations, with Resources, Projects, Mentorship, Announcements and Settings in the drawer. Search and Notifications stay in the app bar. The intermediate rail adds named tooltips. The desktop sidebar adds the institution mark, labelled destinations, current profile and selected state. A 7:3 feed/support split appears only at sufficient reading width. The support column follows the posts in a single-column layout. The preview's other destinations expose sample content or a return path. Real entity links and permissions belong to the responsible product modules.

```mermaid
flowchart TD
  Entry[Production entry] --> Gate{Current trusted identity and status}
  Gate -->|Applicant| Status[S04 status and permitted response]
  Gate -->|Active Student or Alumni| Member[Member workspace]
  Gate -->|Authorized Admin| Admin[Administration A01–A08]
  Member --> Compact[Phone bottom bar and drawer]
  Member --> Rail[Intermediate rail]
  Member --> Wide[Wide labelled sidebar]
  Compact --> Home[S07 Home or same-shell destinations]
  Rail --> Home
  Wide --> Home
  Home --> Post[S12 community / S13 composer / S14 discussion]
  Home --> Request[S16 outgoing or S17 incoming mentorship]
  Home --> Work[S18 resources / S22 projects / S31 notices]
  Preview[Separate local preview entry] --> Sample[Synthetic member shell and form samples]
```

The diagram uses Archify's distinction between evidence and proposed flow. The production gate is existing identity architecture. Responsive shell convergence and visual integration are candidates. The preview has its own entry and has no edge into the identity subsystem.

## Screen-to-view map

The SRS inventory supplies the actor, purpose, journey and special states below. “Member” requires current authorization for the specific object. On wide screens, list/detail may be side by side. On a phone they push separate views with a predictable return path. Use a scrollable focused page for registration and complex editors. All screens require applicable loading, empty, failure, offline and denied treatment. A01–A08 are a separate adaptive operator shell. On narrow devices it uses a list of management destinations and drill-down; on wide devices it uses labelled sidebar destinations and split list/detail. Private chat remains participant-only. Moderation shows voluntarily submitted evidence within an authorized case. [Canonical inventory](../SCREENS.md) · [Security contract](../SECURITY.md)

| Screen | Eligible actor and destination | Interaction | Entry / related form | Special states |
|---|---|---|---|---|
| S01 | Login · All members | Email and password, reset link, invalid, pending-review, and suspended-account feedback. Administrators sign in on all supported platforms. | — · S02, S05 → S04, S07 or A01 | Auth · Expired session, invalid password, pending or suspended |
| S02 | Register · New members | CMS ID, university email (Student) or personal email (Alumni), account fields, terms acceptance, duplicate feedback. | F01, F02 · S01 → S03 | Auth · Duplicate CMS, invalid domain, incomplete consent |
| S03 | Email OTP · New members | Code entry, expiry, resend, attempt-limit feedback. | F01, F02 · S02 → S04 or S07 | Auth · Wrong, expired, resend cooldown, exhausted |
| S04 | Identity status · Applicants | Status, requested information, private evidence upload, resubmit and rejection reason. | F13 · S01 or S03 → resubmit or log out | Auth · Pending, Needs Information, rejected, resubmitting |
| S05 | Forgot and reset password · All users | Recovery request and secure reset completion. | — · S01 → recovery code → S01 | Auth · Expired code, resend, invalid password, success |
| S06 | Complete or edit profile · Members | Role-specific academic or professional fields; visibility of optional fields. | F03 · S08 → S08 | Member · Protected field, invalid field, saving |
| S07 | Home dashboard · Members | Hybrid Home feed, announcements, shortcuts and role-specific requests. | — · Login → S11, S09, S28, S08, S31, S32 | Member · Empty activity, partial failure, revoked group |
| S08 | My profile · Members | Own profile, edit and logout; optional follow features. | F03 · Member shell → S06 or S34 | Member · Incomplete profile, saving, logged out |
| S09 | Explore directory · Members | People discovery; student and alumni search with agreed filters. | — · Explore → S10 or S15 | Member · No matches, loading more, stale result |
| S10 | Member profile · Members | Public profile, mentorship eligibility and message request. | F08, F14 · S09 → S15 or S29 | Member · Unavailable, hidden field, blocked |
| S11 | Community list · Members | Search or browse and membership state. | F10 · Shell → S12 or S35 | Member · Pending request, ineligible department, no matches |
| S12 | Community feed · Members | Details, join or leave, posts; private/department access. | F07 · S11 or S07 → S13 or S14 | Member · Awaiting approval, left, archived, access revoked |
| S13 | Create post · Members | Community selection, text/multi-image composer, preview, draft and publish. | F07 · S12 → S12 after confirmation | Member · Local draft, uploading, failed, confirmed |
| S14 | Post discussion · Members | Comments, reactions, report action, edit or delete own content. | F07, F12, F15 · S07 or S12 → reply or S33 | Member · Removed parent, denied, empty thread, failed edit |
| S15 | Send mentorship request · Student | Purpose message, validation and submit. | F08 · S10 → S16 | Member · Unavailable, duplicate, cap, cooldown |
| S16 | My mentorship requests · Student | Pending, accepted, rejected, cancelled, completed and ended; chat shortcut and history. | F08 · Explore or S32 → S30 | Member · Each of six states, blocked chat |
| S17 | Received mentorship requests · Alumni | Availability, incoming requests, decisions and history. | F08 · Explore or S32 → S30 | Member · Unavailable, at capacity, already decided |
| S18 | Resource library · Members | Search and filter by agreed fields. | F05 · Explore → S19 or S20 | Member · No matches, offline, more results |
| S19 | Resource detail · Members | Metadata, download, report, moderation state; edit or delete own upload. | F05, F12 · S18 or S21 → preview, download or S33 | Member · Under Review, Restricted, Removed, preview unsupported |
| S20 | Upload resource · Members | Structured academic metadata, permission confirmation, file picker, 10 MB limit and preview. | F05 · S18 → S19 | Member · Oversize, bad format, retry, confirmed |
| S21 | Saved and downloads · Members | Local bookmarks, download availability and missing file state. | — · Home or resources → S19 | Member · No files, missing file, revoked, persistence unavailable |
| S22 | Project opportunities · Members | Browse and search collaboration opportunities. | F04 · Explore → S23 or S24 | Member · No matches, closed, team full |
| S23 | Project detail and apply · Members | Skills, team size, application form and result. | F09 · S22 → S25 or S27 | Member · Already applied, full, expired, terminal |
| S24 | Create or edit project · Creator | Structured creation, draft, preview, lifecycle and capacity. | F04 · S22 or owner detail → S23 | Member · Draft restored, invalid deadline, save conflict |
| S25 | My applications · Applicants | Application status, withdraw, and accepted team access. | F09 · Explore or S32 → S23 or S27 | Member · Pending, rejected, withdrawn, accepted |
| S26 | Manage applicants · Project creator | Applicant detail and accept or reject. | F09 · Own S23 → S27 | Member · Last seat, stale decision, denied |
| S27 | Private project workspace · Creator and accepted team | Team discussion and restricted attachments. | — · Accepted S23 or S25 → team discussion | Member · Removed member, closed team, unavailable file |
| S28 | Conversation list · Authorized members | Existing conversations and empty state. | F14 · Shell → S29 or S30 | Member · Empty, unread, blocked, offline |
| S29 | Message requests · Members | Send, pending, received, accept and reject. | F14 · S10 or S28 → S30 on acceptance | Member · Pending, rejected, blocked, existing grant |
| S30 | Chat conversation · Participants | History, sent/delivered/read, typing, block/unblock, delete, report evidence. | F12 · S28, S29 or mentorship → S33 or S34 | Member · Blocked history, tombstone, sending, failed, read |
| S31 | Announcements · Members | List and detail; reactions or comments only when enabled. | — · Home or shortcut → announcement detail | Member · Scheduled/expired excluded, empty, withdrawn |
| S32 | Notifications · Members | Event list, unread status and permitted destination links. | — · Notification bell → authorized target or S04 | Member · Unread, read, target removed, identity-only view |
| S33 | Report content · Members | Reason and submit; dialog or sheet is acceptable. | F12 · S14, S19, S23 or S30 → originating view | Member · Already submitted, target inaccessible, confirmed |
| S34 | Settings and privacy · Members | Optional field visibility, blocked users, password change, and account deletion request. | F03 · S08 or S30 → S06 or S01 | Member · No blocked users, pending deletion, restricted visibility |
| S35 | Community suggestion · Members | Structured proposal and decision. | F10 · S11 → decision in S32 | Member · Draft, submitted, approved, rejected |
| A01 | Admin dashboard · Admin | Responsive dashboard and queues. | — · Admin login → A02–A08 | Admin · Empty queue, denied, stale count |
| A02 | User management · Admin (all platforms) | User detail, suspend, deactivate or reactivate, release a CMS ID reservation. | F13 · A01 → account detail or A06 | Admin · Conflict, suspended, deactivated, restored |
| A03 | Community management · Admin (all platforms) | Create, update, archive and remove communities; private-community approvals; community suggestions . | F06, F10 · A01 → private requests, suggestions or A06 | Admin · Pending decision, duplicate name, archived |
| A04 | Announcement management · Admin (all platforms) | Compose, audience, publish, update and remove. | F11 · A01 → draft/preview → S31 | Admin · Draft, scheduled, expiry invalid, withdrawn |
| A05 | Reports and moderation · Admin | Reporter, submitted evidence, decision and moderation status; no private chat browsing. | F12 · A01 → case evidence or A06 | Admin · Open, In Review, Actioned, Dismissed |
| A06 | Audit activity · Admin (all platforms) | View of recorded administrative actions. | — · A01 or decision detail → audit event | Admin · Empty audit, paged, unauthorized |
| A07 | Verification queue · Admin | Applicant details, evidence, approve/reject/request information. | F13 · A01 → applicant decision → S04 | Admin · Pending, awaiting response, resubmitted, rejected |
| A08 | Academic management · Admin | Departments, programs, semesters, subjects and categories. | F16 · A01 → catalog edit or A06 | Admin · Duplicate, inactive, referenced, denied |

## Appendix F field and presentation map

The first three columns carry the approved fields, including optional and conditional values. The final column gives the proposed control groups, eligible actor, validation, review and success cues. “Review” means a chance to inspect a proposed change; a server-authorized response determines its shared status. Every failure retains safe editable values, labels the affected field or reason, and offers retry where permitted. Apply the separate sensitive-data rules for credentials and evidence. [Appendix F domain binding](../Phase02/FORMS.md) · [Acceptance case A30](../Phase02/ACCEPTANCE.md)

| Form | Required fields | Optional fields | Control groups, guards and feedback |
|---|---|---|---|
| F01 Student registration | Full name; CMS ID; university email; department; degree program; semester; password; confirmation; terms acceptance | Optional profile fields after activation | New Student. Group identity, cascading academic selectors, password/confirmation and consent. Check exact campus domain, compatible semester, CMS claim and password policy. OTP is a distinct screen. Surface a field error or verification request. |
| F02 Alumni registration | Full name; CMS ID; personal email; department; degree; graduation year; password; confirmation; terms | Professional link; evidence if requested | Alumni applicant. Separate identity, education, professional context and consent. Validate graduation year, email and CMS claim. Confirm verification and pending review. Needs Information opens only requested fields. |
| F03 Profile | Role-specific identity/academic or professional fields | Avatar; biography; skills; interests; links; optional visibility | Current member. Group contact, academic/professional and visibility controls. Preview profile visibility. Guard protected identity changes via review. Show saved state only on confirmation. |
| F04 Project | Title; category; description; expected outcome; skills; roles; maximum team size including creator; difficulty | Deadline; duration; supporting URLs | Active member/creator. Group project summary and outcome, team skills/roles/capacity, difficulty and optional timing/links. Capacity includes creator. Check future date and links. Preview, save owner-bound draft and use receipt before showing published. |
| F05 Resource | Title; resource type; description; department; program; semester; subject/course; file; sharing permission confirmation | Academic year | Active member. Group catalog selectors, description, file and rights confirmation. Enforce linked academic values, permitted format and byte limit. Preview metadata and file selection; show upload progress and distinguish server rejection from transfer failure. R2 blocks managed delivery. |
| F06 Community | Name; description; category; audience; privacy; rules; department if department-specific | Image and cover | Admin only. Group audience and privacy first, then description/rules and optional cover. Department becomes required for department scope. Review resulting visibility and show confirmed creation. |
| F07 Post | Authorized community; text or one or more images | Post category | Active member with posting rights. Select permitted community. Enter text or add ordered images, optional category. Show remove/reorder and preview. Save owner-bound draft. Verify target, media and receipt before confirmation. |
| F08 Mentorship request | Category; subject; purpose; expected guidance | None required | Student to available approved Alumni. Select category, then subject, purpose and guidance. Review recipient and duplicate/availability failures. Show pending request only after acceptance. |
| F09 Project application | Relevant skills; preferred role; experience; reason for joining | Portfolio links | Eligible member applying to open project. Select an advertised role, enter relevant skills, experience and reason, and optional links. Review application. Show pending, closed or duplicate status. |
| F10 Community suggestion | Proposed name; category; purpose; justification | None required | Active member. Group proposed name/category, purpose and justification. Review suggestion and confirm submission for Admin decision. Approval creates no member management permission. |
| F11 Announcement | Title; description; category; target audience | Expiry date; approved attachments if enabled | Admin only. Group audience/category and notice text, then expiry and optional enabled attachments. Preview eligible audience. Guard invalid expiry and confirm server publication. |
| F12 Report | Target reference; reason | Description; voluntarily submitted evidence | Member with access to target. Show target summary, reason selector and optional voluntary evidence. Review privacy of submitted material. Confirm case receipt; a report alone does not hide content. |
| F13 Request information | Requested fields/information; reason; instructions | Evidence request | Authorized reviewer. Select requested fields, reason, instructions and optional evidence. Review the request before sending. Applicant sees only their own request and allowed corrections. Confirm resubmission against latest review. |
| F14 Message request | Recipient; introductory message | None | Eligible member. Show recipient, introductory message and request preview. Reject a block or duplicate outstanding pair. Confirm pending request independently of conversation access. |
| F15 Comment / reply | Non-empty comment; authorized post/parent | None | Authorized member on accessible post/parent. Show reply context, text area and inline blank-content error. Preserve non-secret input in the current editor on failure. Confirm visible reply only after acceptance. |
| F16 Academic catalog | Name; category/type; parent relation when applicable | Description | Authorized Admin. Choose type and compatible parent, then name and description. Review affected hierarchy and duplicate/inactive references. Confirm catalog change before exposing it to pickers. |

## Lengths, storage and recovery

- The SRS sets academic files at 10,000,000 bytes per file and permits PDF, DOCX, PPTX and XLSX. Other media and attachment quotas require operator decisions. The existing community implementation caps post photos at five and each at 5 MiB. The review sample uses two in-memory images to demonstrate ordering. The demo is not a file validator.
- Examples of current interface limits are 120 characters for a project title, 2,000 for its description, 300 for skills/roles, 3,000 for post text and 1,500 for comment text. The SRS recommends a password minimum of eight characters. Do not infer an approved limit for every field from these examples. Display each real backend limit where a user enters the value. [Project editor](../../lib/features/projects.dart) · [Community editor](../../lib/features/community_composer.dart) · [Image checks](../../lib/features/community_photos.dart)
- Only F04 and F07 have the Phase 05 durable, account-bound draft/receipt contract. Other forms take in-session edits unless their responsible domain specifies additional persistence. Keep passwords, OTPs, review evidence and private messages out of the draft store. Cold offline launch cannot open a protected workspace. The preview simulates feedback in memory.
- Save failures keep edits present. Broken media asks for reselection or removal. A submission timeout keeps the operation ID and immutable payload available for receipt reconciliation. After the documented attempt limit, resolve the receipt only. A changed account or permission requires a new authorized decision. Inventory and progress are insufficient evidence for a completed download. [SQLite contract](../SQLITE.md)
