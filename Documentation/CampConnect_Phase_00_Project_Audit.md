# CampConnect Phase 00 — Project audit

**Audit date:** 10 December 2026 · **Branch:** `main` · **Commit:** `3f635c607f5235803fb1e2ea0d2b34160430926f` · **Release decision:** **Hold**

## 1. Executive Summary

CampConnect has a working foundation worth retaining. Flutter calls Supabase Auth, reads PostgreSQL through row-level security, submits writes through an authenticated Edge Function, and receives private Realtime notifications. The repository contains substantive implementations of community posting, mentorship, project applications, messaging, announcements, and moderation. **All 13 existing backend test files passed locally** against embedded PostgreSQL.

Four findings determine the production decision.

| Priority | Finding | Why it matters |
|---|---|---|
| **P0** | Community content and published photo reads lack the department, privacy, and membership checks required by v1.3. | An active account can qualify under the checked-in policies without establishing eligibility for that community. A private bucket alone does not establish private-community access. |
| **P0** | Academic resources are Google Drive links. | CampConnect cannot enforce the required file formats, 10,000,000-byte limit, content validation, or revocation of access to the underlying file. |
| **P0** | Registration and authorization still use Junior/Senior Student categories. Native Admin access is explicitly blocked. | These behaviors contradict confirmed decisions. One existing Flutter test actually expects native Admin access to be denied. |
| **P1** | There is no application SQLite implementation. | Restart-safe drafts, owner-scoped bookmarks, download inventory, browser fallback, and recovery after failed submissions are missing. |

The safest next step is to establish the identity, access-policy, data-migration, and test contracts before redesigning Home or adding more screens. The current backend tests provide a starting point for that work. Several test fixtures and assertions need new v1.3 expectations.

The audit preserved the working tree. Its sole reported change at both the beginning and end was the user’s **untracked v1.3 SRS**. No live service was contacted. The report is returned here in Markdown under the read-only restriction.

## 2. SRS Understanding and Scope

I read the v1.3 DOCX from its Office Open XML package, including paragraphs, tables, header, footer, use cases, acceptance criteria, and Appendices A–F. The archive passed its CRC check. The main document contains **35 tables, 436 table rows, and 1,424 paragraphs**. Its SHA-256 is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. [CampConnect SRS v1.3](SRS/CampConnect_SRS_v1.3.docx)

| Baseline inventory | Count |
|---|---:|
| Functional requirements | 120 — 107 Must, 7 Should, 3 Could, 3 withdrawn |
| Non-functional requirements | 21 — 14 Must, 7 Should |
| Business rules | 24 |
| Distinct use cases | 24 |
| Logical member/applicant screens | 35 |
| Logical Admin screens | 8 |
| Structured creation forms | 16 |
| Confirmed decisions / open-issue register entries | 16 / 20 |

The requester’s product summary agrees with v1.3. Three qualifications matter for planning.

- **Platform scope:** Android is the initial mobile test baseline. Native desktop and web are required product categories. The desktop operating systems, browser versions, iOS inclusion, installers, and SQLite adapters remain open. Admin access is required on *every platform ultimately supported*.
- **Identity assurance:** Student email OTP verifies access to a mailbox on the exact university domain. It does not prove that the applicant owns the claimed CMS ID. CMS normalization and atomic reservation are required. Official format and independent ownership assurance remain open.
- **Approval:** v1.3 is the development baseline specified for this audit. The document records formal team, supervisor, and institutional sign-off as pending. No evidence supports describing that sign-off as complete.

Shared data and permissions belong to PostgreSQL. SQLite stores device-local drafts, bookmarks, and download metadata, with file bytes stored separately. Shared writes require server confirmation. Mandatory private-content boundaries apply to database reads, writes, attachments, Realtime, and report evidence.

Scheduled mentorship sessions already exist in the implementation although the SRS places scheduled sessions among future enhancements. The existing recommendation feature also consumes development and Home screen space. Neither feature satisfies the required hybrid feed.

## 3. Repository and Project Structure

| Area | Observed contents |
|---|---|
| Git | 263 tracked files. `main` matched the **locally recorded** `origin/main`, 0 ahead and 0 behind. Network freshness was not checked. No staged or tracked unstaged changes. |
| `lib/` | 31 Dart files. App entry and account flow in `main.dart`, Supabase access in `backend/`, theme and shell in `design/`, feature screens and presentation helpers in `features/`. |
| `supabase/` | Local configuration, two Auth email templates, three SQL migrations, one Edge Function with feature handlers, local demo tooling, Node package lock, and PostgreSQL-backed tests. |
| `test/` | 10 Dart test files containing 27 test declarations. |
| Platform runners | Android, iOS, Linux, macOS, Windows, and web are present. Their presence establishes project scaffolding only. |
| `assets/` | Two application images, Inter and Liberation Serif fonts, and two font licence files. |
| `Documentation/`, `Design/` | v1.2 and v1.3 SRS, v1.2 ERD, use-case and sequence diagrams. The older materials retain historical assumptions. |
| `output/` | Historical mobile/desktop screenshots and a five-page Roman Urdu Home UX guide. These are useful design history. They do not certify the current build or replace English member/Admin guides. |
| Local and ignored artifacts | Existing build caches, old Firebase build products and log, a legacy `functions/` dependency tree, Supabase link metadata, and an ignored demo-login file. |
| Delivery automation | No tracked GitHub Actions directory, GitLab CI configuration, Flutter `integration_test/` directory, or root `AGENTS.md` found. |

The recent Git sequence includes the Firebase-to-Supabase change, post-composer work, a UI iteration, and a deletion commit. The v1.3 document is outside the indexed snapshot, so checking out the audited commit alone will not reproduce the requirements baseline. [Repository README](../README.md)

## 4. Development Environment

| Component | Actual evidence | Audit outcome |
|---|---|---|
| Host | Linux x86-64 | Native Linux toolchain inspection was possible. |
| Flutter | Installed SDK metadata reports **3.47.4 stable**, revision `9584c6713b` | The installed Flutter launcher invokes a script that writes an engine stamp. Under the explicit no-write rule I used the SDK metadata. `flutter --version`, `flutter doctor -v`, `flutter analyze`, and `flutter test` were not run. |
| Dart | Direct SDK binary reported **3.13.3 stable**, `linux_x64` | Matches `pubspec.yaml` constraint `^3.13.3`. Existing package configuration contains 92 packages and names generator 3.13.3. |
| Git / Node / Python | **2.53.0 / 22.22.1 / 3.14.4** | Available. Existing Node dependencies supported the offline backend test run. |
| Supabase CLI | `supabase --version` returned **command not found** | Local linked-project metadata is present. Installed CLI and hosted configuration were not verified. |
| Android | SDK platform directories 34, 35, 36, and 37.0, plus `adb`, emulator, build tools and NDK directories | No device, signed build, or Android runtime result was verified. |
| Linux desktop / web | CMake, Ninja, Clang++, GTK **3.24.52**, and Google Chrome present | Builds and browser sessions require writes. The app also has a hosted default. |
| Other tools | Docker, Deno, Xcode, and Swift were not found on the inspected `PATH` | Full local Supabase integration and Apple builds were unavailable in the audited setup. |

Application version is `1.0.0+1`. Locked dependencies include `supabase_flutter 2.18.3`, `file_selector 1.1.0`, `file_selector_web 0.9.5`, `url_launcher 6.3.3`, `crypto 3.0.8`, and `flutter_lints 6.0.0`. The project includes standard Flutter lints. The lockfile contains `shared_preferences` transitively. Neither `sqflite` nor `sqlite3` appears. [Manifest](../pubspec.yaml) · [Lockfile](../pubspec.lock) · [Analyzer configuration](../analysis_options.yaml)

## 5. Installed Skills Assessment

The five collections are available in the current Codex environment. I inspected local skill manifests, version declarations, supporting references, and the Flutter-specific rules. The table gives directories relative to the [installed skills folder](/home/asadullahsadiqalvi/.codex/skills). No installer, hook, browser checker, design generator, or repository updater ran.

| Installed name and directory | Installed version and dependencies | CampConnect responsibility, compatibility, and limits |
|---|---|---|
| `ui-ux-pro-max` in `ui-ux-pro-max/` | No semantic skill version found. Markdown/CSV references work directly. Its search and design-system scripts use Python. | **Primary UI/UX reference.** Contains a Flutter stack dataset, native rules, accessibility, navigation, form, and feedback guidance. Use Flutter-specific recommendations and SRS decisions when generic web guidance differs. [Manifest](/home/asadullahsadiqalvi/.codex/skills/ui-ux-pro-max/SKILL.md) |
| `impeccable` in `impeccable/` | Manifest **4.13.1**. Bundled script-version file **0.1.35** is a different version field. Source-only native auditing needs the references. The expected user engine-cache directory was absent. | **Design auditing.** The native audit explicitly covers Flutter, assistive technology, focus, motion, and adaptivity. Browser DOM checks cannot establish Flutter semantics or native accessibility. Its design-generation directions yield to the approved design system. [Native audit](/home/asadullahsadiqalvi/.codex/skills/impeccable/reference/audit.native.md) |
| `design-taste-frontend` in `taste-skill/` | **2.5.1**. Full website workflow uses Node 22+ and Chrome/Chromium/Edge. Some image work uses optional FFmpeg. | **Visual principles.** Apply aligned edges, readable typography, plain copy, and restrained imagery. Its fixed-screen sections, HTML/CSS templates, browser gates, and marketing heroes are inappropriate implementation defaults for a Flutter feed or dense Admin queue. [Manifest](/home/asadullahsadiqalvi/.codex/skills/taste-skill/SKILL.md) |
| `archify` in `archify/` | Release/package **3.3.5**, manifest metadata **3.3**. Node ≥18. Browser required for some exports. | **Architecture visualization.** Suitable for permission boundaries, entity relationships, and lifecycle diagrams. The installed code-analysis documentation lists several languages but provides no Dart parser evidence. Trace Flutter relationships from source. [Release metadata](/home/asadullahsadiqalvi/.codex/skills/archify/skill-release.json) |
| `archify-pr` in `archify-pr/` | Manifest **3.3**. Depends on Archify core, Node, and a Git diff for its normal workflow. | Visual explanation of future material PR changes. No PR was requested or published. Use the SRS as the source for intended architecture and Git for actual changes. [Manifest](/home/asadullahsadiqalvi/.codex/skills/archify-pr/SKILL.md) |
| Emil Kowalski collection, individual sibling directories listed below | Individual manifests had no semantic version declarations. Most references can be read directly. Implementation dependencies differ by skill. | **Interaction quality.** Apply principles to Flutter widgets, focus, gestures, and reduced motion. Web, Expo, Sonner, and Swift examples have platform-specific dependencies. [Installed collection guide](/home/asadullahsadiqalvi/.codex/skills/ask-emil/SKILL.md) |

For the Emil collection, each name below is also its directory name under the installed skills folder.

| Actual installed names | Purpose and Flutter applicability |
|---|---|
| `ask-emil`, `emil-design-eng`, `animation-vocabulary` | Select a skill, review interaction decisions, and name motion accurately. Directly useful as reference material. |
| `animate`, `choreograph`, `gestures`, `interrupt-ui` | Design transitions, coordinate elements, build finger-tracked gestures, and handle rapid interruption. Translate timings and behavior into Flutter APIs. |
| `review-animations`, `improve-animations`, `find-animation-opportunities`, `remove-animations`, `animation-performance` | Review existing motion, plan improvements, identify useful additions, remove distractions, and diagnose frame drops. Use Flutter profiling for Flutter frame evidence. |
| `break-ui`, `fix-layout-shift`, `mobile-native`, `apple-design` | Exercise extreme content, check layout stability, and review mobile/Apple interaction conventions. Browser viewport, CSS, and capture recipes apply only where the rendering technology supports them. |
| `prototype`, `pick-ui-library`, `learn-taste` | Compare alternatives, evaluate component libraries, and preserve accepted design decisions. A visual comparison is transferable. Web package selections and documentation writes are outside this audit. |
| `animate-expo`, `ask-sonner`, `write-swift` | Expo/React Native animation, React Sonner toasts, and Swift engineering respectively. The first two have no direct Flutter runtime role. `write-swift` is relevant only to deliberate native Apple integration. |

No install lock or Git checkout was found at the inspected skill locations to establish upstream commit provenance. Availability and locally declared versions are verified independently of upstream freshness.

## 6. Current Architecture

| Layer | Current design | Consequence |
|---|---|---|
| Startup and identity | `main()` initializes Supabase. `AccountFlow` manages registration, OTP, reset, login, restored sessions, and account routing using widget state. | Substantive working paths, with authentication, navigation, form state, and policy decisions concentrated in one file. [Entry point](../lib/main.dart#L14) |
| Navigation | `MaterialApp(home: AccountFlow)`, string page states, selected tab indices, `Navigator.push`, and `MaterialPageRoute`. `CampusWorkspace` selects member/Admin bodies. | Logical screens exist as tabs, dialogs, sheets, and pushed views. No central route, deep-link, and authorization contract was found. [Workspace](../lib/features/campus_workspace.dart#L22) |
| State | Primarily `StatefulWidget`, `setState`, stream/future builders, controllers, and a workspace-owned `HomeDataCache`. | Local interaction state is reasonable. Session-wide and cross-feature policy is harder to test independently. [Home cache](../lib/features/home_data_cache.dart#L2) |
| Client data | `CampusStore`, `CampusRef`, `CampusQuery`, snapshots, and `campusAction` wrap Supabase. Records contain dynamic maps. | Provides a real migration seam. Paths, field names, status strings, and timestamp decoding remain implicit contracts. [Client adapter](../lib/backend/campus_backend.dart) |
| Server | One `campus` Edge endpoint authenticates the bearer token with Supabase Auth, derives the Admin claim from app metadata, and dispatches named actions. | Central authentication is valuable. Its trusted SQL connection makes each action’s authorization checks security-critical. [Edge entry](../supabase/functions/campus/index.ts) · [Action registry](../supabase/functions/campus/actions.mjs) |
| Persistence | A PostgreSQL JSONB record store preserves Firestore-style collection and document paths. The production driver uses serializable transactions. | Existing workflows and retries are reusable. Referential integrity and much business validation depend on handler code. [Database adapter](../supabase/functions/campus/database.mjs) · [Postgres driver](../supabase/functions/campus/postgres.mjs) |
| Live updates | Private broadcasts invalidate cached reads. Clients reread through RLS, debounce changes, and periodically refresh listeners. | Useful revocation behavior. Broad invalidation and polling need load measurements. |
| Design | Material 3, shared theme, shell, notices, loading components, profile pieces, and a separate Home style vocabulary. | Good foundation for a consistent Flutter UI. Home’s wide-screen navigation is a material exception. |

The architecture is suitable for incremental correction. Retain the Flutter app, Supabase integration, and tested action boundaries. The present access model, implicit data contracts, and local persistence are insufficient for release.

## 7. Requirements Traceability Assessment

The status codes below correspond to the requested statuses.

| Code | Status |
|---|---|
| V | Implemented and verified, within the stated local test boundary |
| U | Implemented but unverified end to end |
| P | Partially implemented |
| N | Not implemented in the inspected application |
| B | Blocked from assessment or acceptance by an external dependency |
| W | Withdrawn or not applicable |

**Evidence and test key.** Each row identifies a module through the following key. The named backend files are under `supabase/tests/` and passed in this audit. A suite reference identifies relevant coverage. It does not imply that every condition in that row was tested. `—` means no applicable implementation test was identified. Screen numbers use Appendix D. Risks referenced by module are expanded in §15.

| Key | Implementation evidence | Relevant test evidence | Principal risk |
|---|---|---|---|
| ID | `main.dart`, `registration.mjs`, review/resubmission in `accounts_communities_mentorship.mjs`, Auth templates | `accounts`, `administration`, Flutter `widget_test` | R3, R5 |
| PF | `saveProfile`, `people_directory.dart`, `profile_components.dart`, public member projections | `accounts`, `messaging` | R3, R9 |
| HM | `home.mjs`, `member_home.dart`, `campus_shell.dart` | `home`, Flutter `member_home`, `loading_performance` | R1, R8 |
| CO | `community_directory`, `community_editor`, `community_discussion`, `community_composer`, `community_photos`, community handlers and Storage SQL | `accounts`, `communities`, `post_photos`, Flutter composer/editor/photo tests | R1, R8 |
| MT | `mentorship.dart`, mentorship handlers and conversation authorization | `mentorship`, `accounts`, `mentorship_sessions` | R3, R9 |
| RS | `resources.dart`, `resource_presentation.dart`, `resources.mjs` | `resources`, `accounts` | R2 |
| PJ | `projects.dart`, `project_presentation.dart`, `projects.mjs` | `projects`, `notifications` | R6, R9 |
| DM | `messaging.dart`, `message_components.dart`, `messaging.mjs`, conversation RLS | `messaging`, `accounts`, Flutter message-component tests | R6 |
| AN | `administration.dart`, `notifications.dart`, `administration.mjs`, `notifications.mjs`, announcement SQL triggers | `administration`, `notifications` | R3, R7 |
| AD | Admin workspace, review queue, moderation handlers, audit collection and RLS | `administration`, `accounts`, feature moderation tests | R3, R5, R6 |
| LC | `home_data_cache.dart`, composer draft object, backend retry adapter, cloud saved-resource actions | Flutter lifecycle/cache/photo tests, backend replay tests | R4 |
| XP | Platform runners, shared design, configuration, release and test infrastructure | Flutter source tests and local backend suites as specified | R7, R8, R10 |

**Functional requirements.** Priority defaults to **Must**. Other priorities are written explicitly. The last column gives the implementation evidence, remaining work, or verification needed for that specific requirement.

| FR | Requirement | Module / screens | Status | Evidence, gap, or acceptance risk |
|---|---|---|---|---|
| 001 | Atomic normalized CMS registration linked to Auth | ID · S02 | P | UID-linked account and transactional reservation exist. Required v1.3 registration fields and approved CMS format remain incomplete. |
| 002 | Numeric OTP by Brevo to the correct mailbox | ID · S02–03 | P | Six-digit configuration and token templates exist. Provider, sender, delivery, and Alumni personal-email handling need verification. |
| 003 | Activate Students after verification and Alumni after review | ID · S03–04 | P | Server checks confirmed email, Student domain, and reservation. Legacy Student categories and unresolved CMS format remain. |
| 004 | Password login and restricted applicant access | ID · S01, S04 | U | Password login, status UI, restricted reads, and backend denials exist. Auth/session E2E outstanding. |
| 005 | Password recovery | ID · S01, S05 | U | Request, recovery OTP, and password update paths exist. Actual recovery delivery and completion unverified. |
| 006 | Logout | ID · S08 | U | Auth sign-out and form reset exist. Cross-device revocation and cache cleanup unverified. |
| 007 | Prevent duplicate CMS registration | ID · S02 | V | Embedded test rejected a duplicate CMS claim. Composite key and trusted transaction support the invariant. Hosted concurrency remains a deployment check. |
| 008 | OTP expiry and attempt limits | ID · S03 | P | Local expiry configured at 300 seconds. Effective verification attempts and resend policy unverified. |
| 009 | Student, Alumni, Admin roles | ID · S02, A01 | P | Public Admin provisioning is excluded. Student/Senior selection and server-derived Junior/Senior categories contradict v1.3. |
| 010 | Former suspension requirement | AD · A02 | W | Withdrawn into FR-074. |
| 011 | Structured, protected role-specific profiles | PF · S06, S08 | P | Server whitelists writable fields. Incomplete academic/professional schema, catalog validation, and identity-change review. |
| 012 | Profile picture **Should** | PF · S06, S08 | N | Initial-based avatars exist. No profile-image upload/change workflow found. |
| 013 | Bio, skills, interests, links **Should** | PF · S06, S08 | P | Bio and skills editable. Recommendation preferences do not complete public profile interests and links. |
| 014 | Show Student department and semester | PF · S06, S08–10 | P | Own profile displays both where populated. Registration and public projections do not consistently supply them. |
| 015 | Alumni professional data | PF · S06, S08 | P | Degree/year and company/title present in different flows. Industry and complete maintenance absent. |
| 016 | View profiles subject to visibility | PF · S09–10 | P | Active-member projection and profile page exist. Optional visibility controls absent. |
| 017 | Follow/unfollow **Could** | PF · S08, S10 | N | No follow relationship or action found. |
| 018 | Latest-first authorized hybrid Home feed | HM · S07 | P | Joined-community activity has timestamps. Default enrollment, full eligibility, and one combined announcement/post feed are absent. |
| 019 | Dashboard shortcuts | HM · S07 | U | Shell destinations and Explore shortcuts cover the main features. Verify reachability on the agreed platform matrix. |
| 020 | Eligible announcements and community activity | HM, AN · S07 | P | Audience-filtered announcements and joined activity exist. Community department/privacy checks and merged roles are incomplete. |
| 021 | Role-appropriate requests and notification summaries | HM, AN · S07, S32 | P | Action summaries and notification bell exist. Role assumptions and platform behavior need correction. |
| 022 | Browse available communities | CO · S11 | U | Active-group directory and browse/search UI exist. Private discovery boundaries are addressed under FR-024/111. |
| 023 | Join/leave eligible groups and auto-enroll General Campus | CO · S11–12 | P | Join/leave exists. No default enrollment or department eligibility enforcement. |
| 024 | Private approval/invite and department eligibility | CO · S11–12, A03 | N | Current join operation checks active user and active group. Approval, invitation, and independent eligibility are absent. |
| 025 | Joined-community text or multi-image posts | CO · S12–13 | P | Joined-user publishing, photo-only posts, ordered images, and empty rejection have tests. Required private/department access is incomplete. |
| 026 | Comments and one-level replies | CO · S14 | P | Flat comments have author, time, and own edit/remove. No parent-comment model or one-level reply enforcement. |
| 027 | Add/remove reactions on posts and comments | CO · S14 | P | Helpful reaction on posts exists. Comment reactions absent. |
| 028 | Report posts, comments, projects without auto-hide | CO, PJ · S14, S23, S33 | P | Post/project reporting exists. Comment target and full target-access validation are missing. |
| 029 | Admin community create, update, archive, remove | CO, AD · A03 | P | Creation, name reservation, and audit exist. Full management lifecycle absent. |
| 030 | Admin-only management and private membership decisions | CO, AD · A03 | P | Creation is server-guarded. No private membership decision flow. |
| 031 | Directory of approved, active Alumni | PF, MT · S09 | P | Active members can be filtered by category. Mentor discovery also includes Senior Students. Dedicated complete Alumni projection unverified. |
| 032 | Alumni search by professional attributes | PF, MT · S09 | P | Loaded-list name/department and some mentor company matching. Industry/year filters and complete server search absent. |
| 033 | Structured Student-to-Alumni mentorship request | MT · S10, S15 | P | Topic, message, goal, and availability checks exist. Senior Students can be mentors. Form differs from F08. |
| 034 | Alumni accept/reject requests | MT · S17 | U | Recipient decision handlers and UI exist, with tested transitions. Full approved-Alumni client journey unverified. |
| 035 | Six mentorship states | MT · S16–17 | P | Pending, Accepted, Rejected, Cancelled, Completed exist. Ended absent. |
| 036 | Accepted mentorship authorizes conversation | MT, DM · S16–17, S30 | U | Backend acceptance-to-chat behavior is tested. Client E2E outstanding. |
| 037 | Notify on request and state changes | MT, AN · S16–17, S32 | P | Transactional notifications exist for implemented transitions. Ended event absent. |
| 038 | Alumni availability prevents new requests | MT · S17 | P | Availability/capacity enforced and tested. Eligibility still includes Senior Students. |
| 039 | Verified members upload academic files | RS · S20 | N | Current action publishes external link metadata. |
| 040 | Validate permitted file content and ≤10 MB server-side | RS · S20 | N | No resource-byte upload or validator. Photo limits apply to a different feature. |
| 041 | Publish valid resources without mandatory preapproval | RS · S19–20 | P | Link records publish directly. Validated academic files have no equivalent path. |
| 042 | Search/filter full academic metadata | RS · S18 | P | Loaded-record filters include title/course, type, department, semester, and other text. Full catalog/program filtering absent. |
| 043 | Authorized download of Published/Under Review only | RS · S19, S21 | P | Listing visibility is enforced. External Drive permissions govern the bytes. Under Review is unsupported. |
| 044 | Show metadata, uploader, date, file type and bytes | RS · S19 | P | Listing metadata/author/date exist. Academic category is not verified MIME or file size. |
| 045 | Report resources | RS · S19, S33 | U | Published resource report action, UI, and backend tests exist. Integrated workflow unverified. |
| 046 | Four moderation states, report alone preserves visibility | RS, AD · S19, A05 | P | Report alone leaves listing available. Published/Removed present. Under Review/Restricted absent. |
| 047 | Admin approve, restrict, remove reported resources | RS, AD · A05 | P | Dismiss/remove implemented. Restrict/restore and controlled file access absent. |
| 048 | Notify uploader on restriction/removal **Should** | RS, AN · S32 | N | Reviewed resource moderation writes status and audit. No uploader notification found in this handler. |
| 049 | Create project opportunity | PJ · S24 | U | Active-member creation, owner membership, and UI exist. End-to-end verification outstanding. |
| 050 | Required project fields | PJ · S23–24 | P | Title, category, description, skills, roles, capacity, links/deadline exist. Expected outcome and required difficulty absent. |
| 051 | Browse/search projects | PJ · S22 | U | List and search UI exist. Verify discovery beyond the loaded window. |
| 052 | Structured project application | PJ · S23, S25 | P | Server stores an application message. Skills, preferred role, experience, and reason lack the required structure. |
| 053 | Creator accepts/rejects applications | PJ · S25–26 | U | Owner check, state transition, and backend tests exist. Client E2E outstanding. |
| 054 | Accepted applicants become members | PJ · S25–27 | V | Local backend tests exercise membership updates and workspace access after acceptance. |
| 055 | Private workspace and attachments, evidence-only Admin | PJ · S27, A05 | P | Member-only discussion reads/writes and negative tests exist. Private workspace attachments/evidence flow absent. |
| 056 | Owner edits, closes/reopens, transitions project | PJ · S24, S26 | P | Owner updates and basic statuses exist. Terminal lifecycle is incomplete. Tests permit reopening a completed project. |
| 057 | One introductory request between active non-Admin members | DM · S10, S29 | P | Deterministic pair, intro, active-account and block checks exist. Explicit Admin exclusion at every member action needs a defined provisioning invariant. |
| 058 | Recipient accepts/rejects message request | DM · S29 | U | Recipient-only transition is tested. UI-to-service E2E outstanding. |
| 059 | Accepted message/mentorship access persists unless revoked | DM, MT · S30 | P | Accepted/Completed mentorship and block checks exist. Ended relationship is missing. |
| 060 | Participant-only conversation history | DM · S28, S30 | U | Participant RLS and accepted-message reads exist. Real Auth, Realtime, and revocation E2E outstanding. |
| 061 | Controlled chat file attachments **Should** | DM · S30 | N | Text and message replies exist. No private chat attachment service. |
| 062 | Block/unblock, preserve history and prior permission | DM · S30, S34 | U | Directional block flags, send checks, participant history, and unblock actions exist. Device-pair verification outstanding. |
| 063 | Report selected messages, evidence-only Admin review | DM, AD · S30, S33, A05 | P | Selected-message snapshots and report-only Admin UI exist. Evidence lifecycle and retention remain incomplete. |
| 064 | Admin announcement lifecycle and structured audience | AN · A04 | P | Draft, schedule, publish, edit, withdraw, expiry and auditing exist. Audience still uses split Student categories. |
| 065 | Show announcements to intended audience | AN · S07, S31 | P | Read policy and delivery trigger check audience. Must migrate old audiences to v1.3 semantics. |
| 066 | Optional announcement reactions/comments **Could** | AN · S31 | N | No per-announcement enablement or interactions found. |
| 067 | Create in-app event notifications | AN · S32, S04 | P | Multiple transaction-linked events and announcement delivery exist. Coverage follows the old lifecycle and event set. |
| 068 | Notification list and mark-read | AN · S32 | U | Recipient-scoped notifications and bounded mark-read action are tested locally. Platform E2E outstanding. |
| 069 | Admin on supported mobile, desktop, web | AD, XP · A01–08 | P | Web administration exists. Two explicit native blockers prevent mobile/native desktop access. |
| 070 | Admin manages user accounts | AD · A02 | P | Account list, detail and status controls exist. CMS release, graduation review and full platform access absent. |
| 071 | Former community management requirement | AD · A03 | W | Withdrawn into FR-029. |
| 072 | Former announcement management requirement | AD · A04 | W | Withdrawn into FR-064. |
| 073 | Moderate supported content including comments | AD · A05 | P | Post, resource, project, and message cases exist. Comment moderation and full decisions missing. |
| 074 | Suspend/deactivate/reactivate | AD · A02 | U | Trusted versioned, reasoned status transition and audit are tested. Verify active sessions and every access surface after revocation. |
| 075 | Complete, privacy-preserving audit records | AD · A06 | P | Several actions record actor/action/target/time. Missing catalog, CMS-release, and parts of identity/community lifecycle. |
| 076 | Admin activity and moderation queues | AD · A01, A05–07 | P | Metrics, review, report, and audit views exist. Native access, queue states, and review details incomplete. |
| 077 | Adaptive member/Admin workflows across supported clients | XP · S01–35, A01–08 | P | Six runners and adaptive elements exist. Native Admin blocked and acceptance matrix incomplete. |
| 078 | SQLite post/project drafts restored after restart | LC · S13, S24 | N | Composer state survives certain in-session failures. No SQLite schema or restart restore. |
| 079 | Local bookmarks/download inventory and availability | LC, RS · S21 | P | Cloud saved-resource references exist. Owner-scoped local inventory and file availability absent. |
| 080 | Offline/pending/failed/confirmed states | LC · creation and Admin screens | P | Busy, retry, error, and confirmed operations exist in several features. No consistent offline contract. |
| 081 | UID-isolated SQLite/cache and cleanup on switch | LC · S08, S21, S34 | P | Workspace cache and listener cleanup exist. Persistent private state and disposal contract unimplemented. |
| 082 | Web SQLite fallback and truthful save failure | LC, XP · S13, S21, S24 | N | No SQLite capability detection or persistence fallback. |
| 083 | Stable operation ID for explicitly queued retries | LC · write screens | P | Several online writes reuse IDs. Durable retry identity after restart and a consistent queue contract absent. |
| 084 | Alumni pending review, approve/reject/request information | ID, AD · S04, A07 | U | Trusted transitions, limited status access, and reason handling exist. Real OTP-to-review E2E outstanding. |
| 085 | Inform applicant by status and email | ID, AN · S04, S32 | P | Status/reason and in-app events exist. Review-decision email delivery not evidenced. |
| 086 | Review submission date/wait time **Should** | AD · A07 | P | Account has creation time. Verification queue shows identity/status/reason, without a demonstrated waiting-time calculation. |
| 087 | Audited release of CMS reservation | ID, AD · A02, A06 | N | Reservation exists. No release action found in registry. |
| 088 | Student-to-Alumni graduation review and personal OTP | ID, AD · S03–04, A07 | N | No transition workflow found. |
| 089 | Seven account states and Active-only membership | ID · S01, S04 | P | Most states handled. Pending Email Verification is largely an Auth/UI condition before app account creation. |
| 090 | Trusted-only Admin provisioning | ID, AD · A01 | U | Server uses trusted app metadata, rejects Admin registration, and README documents manual provisioning. Operational procedure unverified. |
| 091 | Request personal-data deletion **Should** | ID, LC · S34 | N | No request workflow. OI-09 retention decision outstanding. |
| 092 | Exact Student email domain and agreed CMS format | ID · S02 | P | Server domain and format checks exist. The implemented format remains an assumption pending OI-02. |
| 093 | Optional visibility and protected identifiers **Should** | PF · S06, S10, S34 | P | Member projections omit email/CMS ID. Optional per-field visibility absent. Identifier protection is mandatory within this row. |
| 094 | Student search by name, department, program, semester | PF · S09 | P | Name/department and category matching over loaded members. Program/semester search absent. |
| 095 | Structured community suggestion and decision | CO, AD · S35, A03 | N | No proposal model, submission, or decision action. |
| 096 | Own post/comment edit and delete | CO · S14 | P | Authorship/status checks and soft removal exist. Align post-membership access and retention with v1.3. |
| 097 | Student cancels pending mentorship | MT · S16 | U | Participant/state-checked cancellation exists with tests. Client journey unverified. |
| 098 | Duplicate/limit/cooldown for mentorship | MT · S15–17 | V | Existing backend tests exercise duplicate and limit behavior. Server exposes environment-configurable pending limit and rejection cooldown. Production settings unverified. |
| 099 | Resource owner edits/removes own upload | RS · S19 | P | Ownership guard covers link records. File replacement, deletion, and retention unsupported. |
| 100 | Accept Terms and Community Guidelines | ID · S02 | P | Client checkbox says Terms and Privacy Policy. No server-validated, versioned Guidelines acceptance found. |
| 101 | Private team discussion | PJ · S27 | U | Membership-protected message UI/actions, RLS, and local negative tests exist. Hosted E2E outstanding. |
| 102 | Withdraw/leave/remove project member | PJ · S25–27 | U | Separate applicant, member, and owner operations with tests. Platform and immediate revocation checks outstanding. |
| 103 | Atomic team capacity includes creator | PJ · S24, S26 | V | Creation includes owner. Existing competing-accept test passed. Production driver specifies serializable transactions. Repeat with independent PostgreSQL connections before release. |
| 104 | Pending DM limit and rejection cooldown | DM · S29 | P | One pair record prevents duplicate introductions. Configurable sender limit and timed re-request policy absent. |
| 105 | Optional push notifications **Could** | AN · S32 | N | No push integration found. OI-10 remains open. |
| 106 | Alumni review details and private evidence | ID, AD · A07, S04 | P | Degree/year and reason visible to reviewers. Private evidence storage, structured requests, and reviewer access contract absent. |
| 107 | Open/In Review/Actioned/Dismissed reports | AD · A05 | P | Open, Actioned, Dismissed and some resolution metadata exist. In Review and consistent resolution fields absent. |
| 108 | Direct Admin to protected interface on every client | AD, XP · A01 | P | Trusted Admin routing exists on web. Native client displays an exclusion notice. |
| 109 | Needs Information corrections, private evidence, resubmit | ID, AD · S04, A07 | P | Own degree/year resubmission returns to Pending Admin Review. Requested-field editing, private evidence, and complete auditing absent. |
| 110 | Default General Campus and latest-first authorized hybrid feed | HM, CO · S07, S12–13 | P | Posts belong to communities. No authoritative default group/enrollment or unified chronological feed. |
| 111 | Audience independently enforced from privacy | CO, HM · S07, S11–14 | N | Department metadata exists, but the required combined policy is missing from join/read/file paths. |
| 112 | Ordered previews, full-screen viewing, configurable image checks | CO · S13–14 | P | Ordered gallery, decoding, upload limits and metadata checks exist. Full-screen viewer absent. Limits are hardcoded across layers. |
| 113 | Either mentorship participant completes/ends, retains chat/history | MT, DM · S16–17, S30 | P | Mentor can complete, and completed authorization is recognized. Ended and either-party closure absent. |
| 114 | PDF preview and verified file metadata before download | RS · S19 | N | Resource-authoring preview exists. No service-controlled PDF preview, verified bytes, or MIME detail. |
| 115 | Defined project/application state machines | PJ · S23–27 | P | Application decisions largely exist. Project uses Open/Closed/Completed and allows terminal reversal. |
| 116 | Sent/delivered/read and ephemeral authorized typing | DM · S30 | P | Sent/read UI and bounded read counters exist. No independently confirmed delivered state or ephemeral typing protocol. |
| 117 | Delete for me / sender delete for everyone within 24 hours | DM · S30 | N | Moderator removal exists. Participant visibility rows, timed sender deletion, and attachment revocation absent. |
| 118 | Admin-managed academic master data | AD · A08 | N | No catalog CRUD, scoped uniqueness, parent integrity, or non-destructive deactivation. |
| 119 | Admin sees submitted evidence/reporter, ordinary users cannot | AD · A05 | P | Report rows are Admin-only and contain reporter ID. Reviewed queue renders snapshot/reason without a reporter identity field. Photo evidence retention/access needs its own policy. |
| 120 | Structured forms, validation, previews, drafts, retry, confirmation | All · F01–F16 | P | Several strong individual forms. Shared catalog, complete fields, persistent drafts, and consistent destructive confirmations are missing. |

**Non-functional requirements.** These rows use the same evidence and status definitions.

| NFR | Priority | Requirement and applicable screens | Status | Evidence, tests, and missing verification |
|---|---|---|---|---|
| 001 | Should | 95% of common operations within 3 s · all | B | No representative latency dataset. Cache/loading tests do not measure the campus network or p95. |
| 002 | Must | Supabase manages passwords · S01–05 | U | Auth SDK handles passwords. No application password column or duplicate hash found in app schema. Hosted configuration unverified. |
| 003 | Must | RLS, Storage, trusted authorization · all protected views | P | Real SQL/handler tests exist. Community and resource controls fail required coverage. |
| 004 | Must | Private chat/workspace, evidence-only Admin · S27–30, A05 | P | Participant/member read policies and negative tests present. Attachment/evidence lifecycle incomplete. |
| 005 | Must | HTTPS deployed traffic · all | U | Hosted default uses HTTPS. Debug/local HTTP configuration exists. Release endpoint, redirects and deployment unverified. |
| 006 | Should | Consistent navigation and validation · all | P | Shared shell, form validators and notices. Home exception, legacy roles, and incomplete form feedback. |
| 007 | Must | Graceful network/server errors · all | P | Domain errors, retries and Home partial failure exist. Startup and all offline/permission paths lack acceptance evidence. |
| 008 | Should | Campus-scale capacity · lists, Home, messages | B | 3,000 registered/300 concurrent is a working target. No load test, query-plan or saturation evidence. |
| 009 | Must | Modular, documented interfaces · all | P | Feature separation and action registry exist. Dynamic maps, string contracts and large widgets lack durable interface documentation. |
| 010 | Must | Documented/tested platform and SQLite support · all | P | Runners and some layout tests exist. OS/browser matrix, adapters and native Admin unverified or absent. |
| 011 | Must | Validation and integrity constraints · write screens | P | Composite PK, checks, transactions and deduplication exist. Most domain relationships lack FK/unique/check constraints. |
| 012 | Must | Validated private file access · S04, S13, S19–20, S27, S30 | P | Private photo bucket exists. Community audience checks, academic files and evidence access incomplete. |
| 013 | Must | Configurable OTP/login/abuse limits · S01–05 and writes | P | OTP lifetime and selected feature limits exist. Provider limits, attempts and comprehensive abuse policy unverified. |
| 014 | Must | Administrative auditability · A02–08 | P | SQL/actions record multiple decisions. Missing workflows have no corresponding audit trail. |
| 015 | Should | Backup and recovery · operations | N | No project recovery procedure or restore result found. Hosted plan and backups unknown. |
| 016 | Must | WCAG 2.1 AA, text scaling, labels, keyboard · all | P | Selected contrast calculations, semantics, text-scale tests and focus styling exist. Full platform accessibility audit outstanding. |
| 017 | Should | Pagination/batching · directories, resources, feeds, chat | P | Query adapter batches and screens use limits. Some filters operate on loaded subsets, and growing windows can refetch earlier records. |
| 018 | Should | Bandwidth efficiency · S07, S13, S18–21 | P | Bounded photos and lists. Client uploads original validated image bytes. Academic download-size enforcement absent. |
| 019 | Must | Server rate limits and abuse controls · Auth and writes | P | Mentorship limits and some deterministic IDs exist. No general write throttling or verified Auth abuse configuration. |
| 020 | Should | ≥8-character passwords and Admin idle timeout · S01–05, A01–08 | P | Local Auth minimum is eight. No verified Admin inactivity expiry. |
| 021 | Must | English interface · all | U | Inspected app labels and feedback are English. No exhaustive rendered screen pass. Historical Roman Urdu UX documentation is separate. |

**Business-rule traceability.** The corresponding FR rows above supply the module, screens, tests, risks, and remediation.

| Business rule | Status | Related requirements and evidence |
|---|---|---|
| BR-001 CMS uniqueness/release | P | FR-001, 007, 087. Reservation exists, audited release absent. |
| BR-002 mailbox OTP | P | FR-002, 092. Student domain enforced, delivery and Alumni policy unverified. |
| BR-003 identity assurance | P | FR-003, 084, 106. Review exists, acceptable evidence unresolved. |
| BR-004 three roles | P | FR-009. Split Student categories affect permissions. |
| BR-005 graduation transition | N | FR-088. No trusted transition and OTP workflow. |
| BR-006 mentorship eligibility | P | FR-033, 038. Senior Students still eligible as providers. |
| BR-007 persistent mentorship chat | P | FR-036, 059, 113. Completed recognized, Ended absent. |
| BR-008 one introduction | U | FR-057–059. Pair record and state checks present and locally tested. |
| BR-009 active members upload resources | N | FR-039–041. Only link publication exists. |
| BR-010 publication and resource moderation | P | FR-041, 045–047. No auto-hide on report, incomplete file/state workflow. |
| BR-011 moderation authority | P | FR-047, 073. Trusted Admin checks, incomplete decisions. |
| BR-012 community posting/default membership | P | FR-023, 025, 110. Joined publishing exists, auto-enrollment absent. |
| BR-013 private projects | P | FR-055, 101. Team discussion protected, attachments/evidence incomplete. |
| BR-014 Admin on all platforms | P | FR-069, 108. Native block. |
| BR-015 file restrictions | P | FR-040, 112. Photo limits exist, academic-file validation absent. |
| BR-016 blocking and restored permission | U | FR-062. Server block flags and preserved history, device-pair verification outstanding. |
| BR-017 identity and optional-field visibility | P | FR-016, 093. Protected projections, no optional-field controls. |
| BR-018 Admin community creation and eligibility | P | FR-024, 029–030, 095, 111. Creation exists, suggestions/eligibility missing. |
| BR-019 Alumni activation/reapplication | P | FR-084, 087, 089, 109. Review and restricted resubmission exist, reservation/reset lifecycle incomplete. |
| BR-020 single-campus membership | P | FR-002–003, 092, 106. Domain enforced. Alumni evidence/assurance unresolved. |
| BR-021 report, reason and reporter privacy | P | FR-028, 075, 107, 119. Report separation exists, full decisions and evidence handling incomplete. |
| BR-022 structured creation | P | FR-118, 120. Catalog and several required form fields absent. |
| BR-023 atomic team capacity | V | FR-103. Local competing-accept test passed with owner counted. Independent-connection acceptance still due. |
| BR-024 preserve inactive references | N | FR-118. No academic catalog implementation. |

## 8. Module-by-Module Assessment

| Module | Current state | Dependency, security consideration, and next step |
|---|---|---|
| 1. Authentication/account management | Partial. Password/OTP/recovery UI, reservation, review, and status actions exist. | Establish role/status contracts, consent, graduation and reservation-release policy. Verify actual Auth delivery in an authorized environment. |
| 2. Student/Alumni profiles | Partial. Own/public views, name, department, bio, skills, and some Alumni fields. | Add catalog-backed fields and separate owner, reviewer, and member projections. |
| 3. Home | Partial. Requests, sessions, activity, bookmarks, projects, announcements. | Build the authorized hybrid feed contract before changing visual hierarchy. |
| 4. Explore/member discovery | Partial. Paginated member retrieval, loaded-list search, category filters. | Provide server-side, privacy-aware search over the complete eligible directory. |
| 5. Communities | Partial. Admin create, browse, join/leave, metadata and rules. | Add default group, separate privacy/audience, membership decisions, suggestions and lifecycle management. |
| 6. Posts/images/comments/reactions | Partial. Ordered images, previews, text posts, comments, Helpful reactions, own edits. | Align read/write/file permissions. Add one-level replies, comment reactions/reporting, full-screen image view and policy-controlled limits. |
| 7. Hybrid social feed | Partial. Recent joined-community summaries and announcements rendered separately. | Define one paged latest-first query, stable tie-breaker, default membership and consistent filtering. |
| 8. Alumni directory | Partial. Active member and mentor lists can expose Alumni entries. | Provide approved-Alumni projections and complete professional filters. |
| 9. Mentorship | Partial. Requests, availability, decisions, cancellation, notifications and sessions. | Restrict providers to approved Alumni. Add either-participant completion/ending and durable authorization history. |
| 10. Academic resources | Material replacement required. Existing unit is a Drive listing. | Add authorized private storage, trusted content/size validation, academic catalog and four moderation states. |
| 11. Bookmarks/downloads | Partial. Server bookmarks resolve current visibility. | Implement UID-scoped SQLite bookmarks and file inventory, missing-file detection and offline behavior. Decide migration of existing saves. |
| 12. Project collaboration | Partial. Create, browse, owner edit, capacity, links and preview. | Add F04 fields and enforce terminal transitions on the server. |
| 13. Project applications/workspace | Partial. Apply, owner decision, team membership, withdrawal/leave/removal, private text discussion. | Add structured applications and authorized attachments. Preserve atomic capacity and revoke workspace access on team changes. |
| 14. Private messaging | Partial. Participant-only text, request/acceptance, replies, history and report snapshots. | Retain participant checks. Specify attachment access, authorization history and explicit exclusion of Admin identities. |
| 15. Requests/blocking/deletion | Partial. Pair deduplication, recipient decisions, directional blocking. | Add configured limits/cooldown, Delete for me and timed Delete for everyone. |
| 16. Receipts/typing | Partial. Sent/read indications and recipient read counters exist. | Define delivered acknowledgement and ephemeral, conversation-authorized typing with block/revocation handling. |
| 17. Announcements | Partial. Editor, audience, schedule/expiry, publish/withdraw and notification fan-out. | Preserve atomic delivery. Migrate audience categories and verify scheduled execution outside the embedded harness. |
| 18. Notifications | Partial. Recipient list, unread counts, mark-read, guarded destinations and transactional events. | Define v1.3 event coverage, applicant events, role changes, and destination behavior after content removal. |
| 19. Reporting/moderation | Partial. Report records, snapshots, queues, dismiss/remove, audit. | Add comment reporting, In Review, explicit reasons, reporter display for Admin, independent evidence retention and resource restriction. |
| 20. Admin panel | Partial. Web dashboard, verification, users, communities, announcements, reports and audit. | Deliver the same backend-enforced capabilities across approved clients. Revisit the native-denial regression test. |
| 21. Academic management | Missing. Catalog-like values are embedded in client/server code. | Define relationships, normalized uniqueness, inactive-value preservation and audited Admin management. |
| 22. Settings/privacy | Fragmented. Logout, some member preferences and conversation block actions exist. | Add a coherent settings surface, visibility policy, blocked accounts, password change and deletion-request workflow. |
| 23. Local/offline data | Missing as an SRS subsystem. In-memory Home cache and composer retries exist. | Select supported SQLite adapters, migrations, file ownership, account-switch cleanup and honest web fallback. |

## 9. Backend and Database Assessment

**Supabase is configured in source.** The repo has Auth templates/configuration, SQL migrations, a Flutter SDK integration, private Storage policy, Realtime authorization, Edge handlers, and locally cached linked-project metadata. The default client configuration selects a hosted project. Actual hosted migrations, policies, SMTP settings, backups, deployed function revision, and available data were outside this audit. [Client configuration](../lib/backend/campus_backend.dart) · [Supabase configuration](../supabase/config.toml)

| Database area | Finding |
|---|---|
| Physical application schema | The base migration creates `public.campus_records(collection, id, data jsonb)`. Primary key is `(collection,id)`. Checks constrain IDs and require object-shaped JSON. Auth, Storage, and Realtime also use platform-owned tables. |
| Logical relationships | Accounts, profiles, CMS reservations, groups, memberships, posts, comments, reactions, mentorship requests, projects, applications, conversations, messages, reports, notifications and audit records are represented using paths, JSON identifiers, arrays or deterministic IDs. |
| Foreign keys and uniqueness | No domain foreign keys from these records to `auth.users`, catalogs, communities, or parents. Some uniqueness is achieved through reservation documents, deterministic IDs and the composite PK. Orphans, stale memberships, and inconsistent status values require application-level controls. |
| Indexes | Explicit indexes cover recent creation, updates, status, GIN JSON membership fields, and message order. Actual production query plans and index effectiveness were not measured. |
| Functions and triggers | Private helpers resolve records/Admin identity, decide reads and Realtime subscriptions, broadcast invalidations, deliver announcements, and advance scheduled announcements. There are record-change and announcement-publication triggers. `pg_cron` is configured to run the scheduler every minute. |
| RLS | Direct ordinary-client writes to `campus_records` are revoked. Authenticated selects pass through `can_read`. Private messages and project discussions have participant/member predicates. Community post/comment/reaction reads lack the v1.3 audience and membership predicates. |
| Storage | One private application bucket is defined, `community-post-photos`. Insert/read/delete policies exist. Five images, 5 MiB each, JPEG/PNG/WebP are implementation choices. Published reads do not enforce membership or department. No equivalent academic, identity-evidence, conversation, or workspace bucket found. |
| Realtime | Private user/Admin/member channels carry invalidation messages, followed by RLS reads. No per-conversation ephemeral typing protocol found. |
| Transactions/retries | Production driver specifies serializable isolation. Adapter retries selected serialization, deadlock and uniqueness errors up to five attempts. Several operations use stable IDs. A closed composer or app restart can lose the client operation ID. |
| SQLite/synchronization | No local application database or migration table. No `drafts`, `bookmarks`, `downloads`, or `local_schema` equivalent. Current saved resources are server records. Periodic rereads and in-memory cache are the current refresh mechanism. |
| Firebase | No Firebase Flutter dependency in the current manifest/lockfile or active Flutter backend. A test name, older documentation, ignored log, build outputs and local dependency remnants remain. The data adapter deliberately retains Firestore-like semantics. |

[Base schema and RLS](../supabase/migrations/202612070001_campus.sql#L6) · [Announcement schedule](../supabase/migrations/202612070002_schedule.sql) · [Photo Storage policies](../supabase/migrations/202612080001_community_photos.sql#L6)

**Migration implication:** preserve Auth UUIDs, reservation ownership, message/report evidence, chronological ordering, accepted relationships, read states, and team membership. Map old Student categories and announcement audiences explicitly. Assess historical records before adopting new constraints. Existing Drive links cannot establish ownership of their underlying files or be silently converted into verified private uploads.

## 10. Authentication and Security Assessment

| Control | Client evidence | Backend evidence and outstanding issue |
|---|---|---|
| Student affiliation and CMS ID | Assembled CMS ID, domain validation, semester selector | Handler requires confirmed email, exact domain suffix for Students, normalized ID and transactional reservation. Format needs institutional confirmation. |
| Alumni signup and limited access | OTP and status screen, decision reason, degree/year resubmit | Pending review, Admin decisions, Active checks, restricted account notifications exist. Personal-email policy, private evidence, requested-field restrictions and decision email incomplete. |
| Login, recovery, sessions | SDK password login, session restoration, OTP recovery, update-password, logout | Supabase Auth is authoritative. Actual provider settings, expiry, resend, attempt limits, session revocation, and idle Admin timeout unverified. |
| Admin provisioning | Client reads authenticated user app metadata | Edge obtains the user from Auth and derives Admin from trusted app metadata. SQL also checks Auth app metadata. `verify_jwt=false` at the gateway is paired with an explicit Auth lookup inside this handler. Reviewed source does not expose an unauthenticated action dispatcher. |
| Suspension/deactivation | Limited-status UI and reason | Trusted status changes are version-checked and audited. Verify revocation for pre-existing listeners, open workspaces, cached images and active sessions. |
| Community access | Join buttons and membership-aware composers | Publish checks membership. SQL reads and published photo reads are broader. Some ownership-based edit/report actions also need a consistent current-access rule. |
| Direct messages | Participant UI, requests, blocks, selected-message reporting | Participant RLS, accepted/active-peer checks on sends, and block checks exist. An Admin-wide message-browsing allowance was not found. Sender deletion, typing and attachment policy missing. |
| Project workspaces | Team discussion visible through project access | Membership checks and RLS are present and exercised. File authorization and voluntarily submitted workspace evidence are incomplete. |
| Report privacy | Admin sees reason and selected snapshot | Reports are Admin-only in the SQL read policy. Message moderation accepts a report ID and operates on the reported item. No general Admin conversation browser was found. Define retained evidence independently of originals and ordinary file cleanup. |
| Input validation | Varied local field validators, URL checks, busy states | Many actions validate input, ownership, versions and length. Server-valid academic references, all required fields, consent, full abuse limits and some lifecycle rules are absent. |
| Duplicate prevention | Stable IDs during selected submissions | CMS reservation, pair IDs, deterministic posts/messages/applications and selected version checks are valuable. Durable cross-restart retry coverage absent. |
| Credentials | Hosted URL and a **publishable** key are embedded defaults | No recognized privileged Supabase key, Brevo key, or private-key block found by the scoped scan. A committed connection-string match is a loopback demo default. An ignored, mode-`0600` demo-login file contains a password field. Values were not emitted. |
| Audit and local privacy | Sign-out clears form state, listeners have cleanup | Audit covers many privileged operations. Local private-file cleanup, cache retention, evidence retention, account deletion, and backup governance remain open. |

**Release boundary:** the current source demonstrates real backend enforcement for several operations. A hidden button, absent Admin chat tab, private bucket flag, or successful request from the rightful user cannot certify a policy. Negative authorization checks in an isolated, authorized environment remain release criteria.

## 11. UI/UX Assessment

**Visually inspected evidence:** existing mobile and desktop Home, mobile community discussion, and desktop inbox screenshots. The Home images show strong hierarchy, readable serif headings, restrained navy/gold accents, and five labelled mobile destinations. The desktop Home screenshot uses a top masthead; the inbox screenshot uses a sidebar. Older screenshots also show purple styling. These are historical captures from different iterations. They establish what was rendered then. [Mobile Home](../output/flutter-home/mobile.png) · [Desktop Home](../output/flutter-home/desktop.png) · [Community discussion](../output/phase-1/after-mobile-discussion.png) · [Desktop inbox](../output/phase-2/after-desktop-inbox.png)

**Current source findings:**

| Area | Evidence and assessment |
|---|---|
| Visual system, color, type | Material 3, Inter body type, Liberation Serif headings, shared Home-derived colors and semantic status colors. Calculated opaque token-pair contrast is **5.54:1** muted-on-paper, **12.88:1** ink-on-paper and **7.93:1** navy/gold. These measurements cover only those pairs. |
| Spacing, controls and icons | Shared theme and Material icons give a usable base. Filled/outlined theme buttons request 48 logical pixels of minimum height. The Admin remove action requests 44. Actual interactive hit regions, spacing, label wrapping and focus need rendered checks. |
| Navigation | Member shell provides Home, Communities, Explore, Messages, Profile. General shell uses a rail from 700 logical pixels and sidebar from 1100. Home takes a separate masthead branch and hides the desktop primary destinations in a menu. Native Admin is intercepted before its adaptive shell is useful. |
| Information hierarchy | Current Home prioritizes upcoming sessions, pending requests, and grouped activity. v1.3 elevates the authorized latest-first hybrid feed. Resolve that hierarchy in the information architecture before polishing cards. |
| Forms | Community wizard, post composer, project preview, resource listing preview and announcement confirmation provide reusable patterns. Registration has per-field checks, but consent wording, confirmation, catalog relationships, and server validation are incomplete. |
| Feedback/states | Shared loading, empty and notice components exist. Message retries and photo upload progress are substantive. There is no consistent offline/durable-draft state, persistence failure fallback, or unified permission-denied experience. |
| Accessibility | Logo semantics, labelled controls, focused input styling, large-text test cases, and reduced-motion handling in loading/Home are positives. Gallery images are identified by position. Gallery navigation uses a fixed 220 ms animation. Keyboard traversal, screen readers, all focus returns, reduced motion and large-text overflow remain unverified. |
| Destructive actions | Some project/resource workflows ask for confirmation. The Admin report queue’s Remove button directly invokes the moderation action. Review confirmation and reason capture before shipping. |
| Rendering evidence | No new screenshot or runtime UI claim. A normal startup selects the hosted backend. Under the restrictions, no fresh build, browser profile, configuration override, or live login was used. |

[Theme](../lib/design/campus_theme.dart) · [Home navigation exception](../lib/design/campus_shell.dart#L186) · [Photo gallery](../lib/features/community_photos.dart#L234) · [Admin report queue](../lib/features/campus_workspace.dart#L674)

**Appendix F form audit**

| Form | Current result and missing behavior |
|---|---|
| F01 Student registration | Partial. Name, generated CMS ID, email, semester, password, and checkbox. Missing complete catalog relations, password confirmation and recorded Guidelines acceptance. |
| F02 Alumni registration | Partial. Personal contact input, graduation fields and review. Required academic data, confirmation, evidence path and server policy incomplete. |
| F03 Profile | Partial. Structured owner edit and protected field whitelist. Avatar, industry, optional visibility, links and catalog checks missing. |
| F04 Project | Partial. Preview, capacity, roles/skills, category and optional links/deadline. Required outcome/difficulty and durable draft missing. |
| F05 Resource | Partial listing form. Required private file, byte/content checks, academic relationships and explicit sharing confirmation missing. |
| F06 Community | Partial. Name, description, category, department, rules and preview. Independent privacy/audience, required-rule enforcement and lifecycle missing. |
| F07 Post | Partial. Community, text/photos, order, preview and upload progress. Durable draft, full-screen viewing and full eligibility absent. |
| F08 Mentorship | Partial. Topic, goal, mode and message exist. Apply the approved fields and Alumni-only eligibility. |
| F09 Project application | Partial. A message is accepted. Required role, experience, skills and reason need separate validation. |
| F10 Community suggestion | Missing. No structured proposal and review workflow. |
| F11 Announcement | Partial. Strong editor, publication controls and expiry checks. Audience semantics need migration. |
| F12 Report | Partial. Target/reason/snapshot present for several types. Add comment targets, explicit evidence handling, access validation and decision consistency. |
| F13 Request information | Partial. Admin reason and degree/year resubmission. Missing requested fields, instructions, evidence request and protected upload. |
| F14 Message request | Substantial. Intro, recipient, pair deduplication and blocking exist. Add configured abuse limits and verify Admin exclusion. |
| F15 Comment/reply | Partial. Nonempty comments and authorized publishing. No parent-comment linkage or nesting limit. |
| F16 Academic catalog | Missing. No Admin catalog form, scoped uniqueness or inactive-reference behavior. |

## 12. Cross-Platform Compatibility

| Platform | Product status | Source/tool evidence | Blocker before claiming support |
|---|---|---|---|
| Android | Initial mobile test baseline | Runner, SDK/ADB, internet permission, debug-only cleartext allowance | Native Admin blocked. Release uses debug signing and `com.example` identifier. Device, OTP, file picker, SQLite, accessibility and signed-release tests outstanding. |
| iOS | Inclusion open under OI-04 | Runner and iOS 15.0 deployment target | No Xcode/Apple verification. Native Admin blocked. Signing, storage, accessibility and device qualification outstanding. |
| Windows | Candidate native desktop OS | Runner and CMake project | Linux audit host cannot verify Windows build, installer, file behavior or assistive technology. Native Admin blocked. |
| Linux | Candidate native desktop OS | Runner, GTK, CMake, Ninja, Clang++ | No release build/runtime evidence. Native Admin blocked. SQLite and distribution qualification absent. |
| macOS | Candidate native desktop OS | Runner, macOS 12.0 target, network-client and user-selected read-only file entitlements | Apple build/signing/notarization, downloads, SQLite and accessibility unverified. Native Admin blocked. |
| Web | Responsive web required | Web shell, manifest, bootstrap, Chrome, conditional browser file picker; Admin implementation reachable in source | Browser/version matrix, deep links, narrow/wide navigation, SQLite persistence/multiple tabs and secure deployment unverified. |

[Android release configuration](../android/app/build.gradle.kts#L34) · [Native Admin account gate](../lib/main.dart#L657) · [Second native Admin gate](../lib/features/campus_workspace.dart#L923)

## 13. Testing and Code Quality

**Executed:** 13 backend test files, **13 passed, 0 failed**, runner exit `0`. Each file contains a top-level Node test with multiple assertions. Coverage includes accounts, administration, communities, demos, Home, mentorship, mentorship sessions, messaging, notifications, post photos, projects, recommendations, and resources. [Runner](../supabase/tests/run.mjs) · [Database harness](../supabase/tests/database.mjs)

**What the pass establishes:** the existing handlers, base schema, selected RLS decisions, announcement logic, programmatic access denials, replay behavior, photo-policy fixtures, and application-capacity checks operate under their test assumptions. The harness supplies stand-ins for Auth identity and Realtime transport. It does not verify actual email delivery, hosted Auth/session configuration, deployed Edge/WAF behavior, real Storage service behavior, cron registration, device behavior, or multi-client production contention.

**Flutter tests inspected, not executed:** 27 declarations across 10 files cover login layout, registration controls, shell/layout, contrast, Home, loading/cache behavior, listener lifecycle, post composer/editor/photos, HTTPS links and message components. No clean analyzer or Flutter test result is claimed. [Contradictory Admin regression test](../test/design_system_test.dart#L31)

| Code-quality issue | Evidence and consequence |
|---|---|
| Large feature units | `administration.dart` 1,494 lines, `messaging.dart` 1,290, `mentorship.dart` 1,146, `projects.dart` 1,103, `resources.dart` 1,088, `campus_workspace.dart` 1,024. Several combine network orchestration, policy presentation and layout. |
| Duplicated logic | Multiple handlers separately implement active-account checks, ID/text validation and category lists. Flutter and server repeat program/category/limit definitions. Proven drift includes role taxonomy and attachment limits. |
| Weakly typed data | Dynamic maps, collection-path strings, date-key conventions, and raw status strings span layers. Missing or renamed fields can surface at runtime. |
| Hardcoded/mock data | Demo fixtures are explicit and separate. Production code also hardcodes academic choices, roles, audience labels, image limits and a hosted default. Historical screenshots use demo content. |
| Unused candidates | `cupertino_icons` is direct with no production Dart import found. The web photo picker initially appears unreferenced in a simple import scan but **is used through a conditional import**. No deletion recommendation follows from that scan. |
| TODO/FIXME | Two release-related TODOs in Android Gradle and one TODO in each generated Linux/Windows Flutter CMake file. No application-feature TODO/FIXME in the inspected tracked source sweep. Missing functionality is predominantly unmarked. |
| Documentation/tests drift | Old ERD/sequence material, an obsolete Firebase test name, expected native Admin denial, and a project test reopening Completed all require baseline reconciliation. |
| Logging | Edge logs unexpected error class, Home logs partial section failures, and some cleanup paths warn/defer. No correlated operational telemetry, alerts or incident evidence found. |

## 14. Production Readiness Assessment

| Dimension | Current status | Major deficiency and recommended action |
|---|---|---|
| Architecture | Partial | Introduce explicit identity, policy, repository and local-store contracts around existing seams. |
| Code quality | Partial | Decompose high-change widgets and centralize validated types and rules. Establish a clean analyzer baseline. |
| Functional completeness | Release blocked | Multiple Must requirements are missing or contradict implemented behavior. Use §7 as the acceptance backlog. |
| Database design | Partial | Add enforceable relationships and invariants for security-sensitive domains with a reversible migration plan. |
| Authentication | Partial | Prove Auth/Brevo identity, recovery, throttling and session lifecycle end to end. |
| Authorization | Release blocked | Align RLS, Storage and trusted handlers for communities, roles, private files and account revocation. |
| Security | Release blocked | Close access-control gaps, govern evidence, and establish isolated environments and operational credential handling. |
| UI/UX | Partial | Retain reusable components. Resolve Home/navigation, legacy roles and missing workflow states. |
| Cross-platform | Release blocked | Native Admin is intentionally blocked. Approve exact targets and execute the platform matrix. |
| Performance | Unverified | Measure p95 latency, query plans, Home fan-out, polling, images and pagination against approved load. |
| Accessibility | Partial | Selected token pairs and source tests are encouraging. Complete screen-reader, keyboard, scaling, focus and touch-target verification. |
| Error handling | Partial | Standardize offline, denied, retryable, validation and confirmed outcomes. Handle startup failure explicitly. |
| Automated testing | Partial | Backend suite passes. Add v1.3 policy, Auth/Storage, SQLite migration, integration and platform coverage. |
| Documentation | Partial | Preserve v1.3 as an identifiable team baseline, reconcile historical docs, and produce member/Admin/operations guides. |
| CI/CD | Missing in tracked repository | Add gated analysis, tests, migration validation and per-target builds once authorized. |
| Deployment | Unverified | Resolve Android signing/ID, web hosting, environment selection, and desktop distribution. |
| Monitoring | Insufficient evidence | Define sanitized error reporting, operational metrics, Auth delivery monitoring and alerts. |
| Backup/recovery | Insufficient evidence | Assign owners, set retention/recovery objectives, cover database and private objects, and record a restore drill. |
| Maintainability | Partial | Preserve tested behavior while migrating away from repeated strings, implicit relations, and oversized orchestration widgets. |

## 15. Prioritized Risk Register

| ID | Priority | Location and evidence | Impact | Recommended resolution |
|---|---|---|---|---|
| R1 | **P0** | `can_read`, `post_photo_access`, `setCommunityMembership`, and community handlers use different access predicates. Published content reads lack required audience/membership. | Member-only or department content and photos lack the specified confidentiality guarantee. | Define a shared eligibility model. Apply it to joins, reads, writes, reports, feed, attachments and revocation. Require negative policy tests. |
| R2 | **P0** | `resources.mjs` and Flutter resource screens accept Google Drive URLs. Only the photo bucket is defined. | Mandatory resource validation, controlled downloads and moderation revocation cannot be delivered through this path. | Design private resource storage, byte validation, access-controlled preview/download, and explicit legacy-link migration. |
| R3 | **P0** | `registration.mjs`, mentorship and announcement handlers, `main.dart:657`, `campus_workspace.dart:923`, native-denial test. | Wrong role eligibility and loss of required Admin access across platforms. | Define and migrate role/audience values, authorize roles server-side, and replace obsolete acceptance expectations before enabling native workflows. |
| R4 | **P1** | No SQLite package/schema. `HomeDataCache` and `CommunityPostDraft` live in memory. Cloud bookmarks represent a different contract. | Draft loss on restart, misleading offline expectations, and unproven private local-state isolation. | Specify owner-keyed local records, files, migrations, cleanup, truthful fallback and replay semantics. |
| R5 | **P1** | Auth/review handlers, config, forms and registry. Missing private evidence, CMS release, graduation, policy acceptance and effective abuse settings. | Applicants can be stranded and institutional verification cannot be demonstrated. | Approve identity evidence and institutional rules, then prove the full applicant/reviewer lifecycle. |
| R6 | **P1** | `messaging.mjs`, `projects.mjs`, report queue and photo cleanup. Missing deletion windows, evidence isolation, workspace files and several lifecycle transitions. | Required privacy, retention, moderation and collaboration guarantees remain incomplete. | Separate ordinary content, private visibility, authorized attachments and retained evidence. Formalize state transitions. |
| R7 | **P1** | Hosted client default, no tracked CI, Android debug release signing, no restore/monitoring evidence. | A routine run can address a hosted environment. Reproducible releases, recovery and incident detection are unproven. | Require explicit environment selection for release workflows, isolated staging, proper signing, gates, monitoring and restore evidence. Android release signing is itself a release gate. |
| R8 | **P2** | `campus_shell.dart`, Home, Admin moderation, photo carousel, partial accessibility tests. | Navigation inconsistency, destructive actions with insufficient confirmation, and uncertain keyboard/touch/reduced-motion behavior. | Audit the rendered supported matrix and unify the shell and feedback patterns against the SRS. |
| R9 | **P1** | JSONB collection model, raw statuses and arrays, duplicated validators/catalogs, missing academic tables. | Inconsistent records and costly role, audience and historical-data migrations. | Introduce constrained domain tables for high-risk data, compatibility reads, validation reports and rollback checkpoints. |
| R10 | **P2** | `getHomeOverview`, directory search over loaded pages, growing query windows, periodic rereads. | Campus-scale latency and search completeness are unverified. | Add stable cursor paging and indexed filters where measured. Load-test representative datasets. |
| R11 | **P2** | Untracked v1.3 SRS alongside tracked v1.2 and older guides. | Other developers can implement or test against the wrong baseline. | Establish an approved, versioned requirements reference through the team’s normal review process. |
| R12 | **P3** | Template app descriptions/identifiers, old Firebase test wording, possible unused icon package. | Confusing maintenance and release metadata. | Reconcile during release preparation after behavioral work is covered. |

## 16. Reusable Code and Refactoring Recommendations

| Decision | Recommendation |
|---|---|
| **Retain** | Flutter/Dart, Supabase Auth, authenticated Edge dispatcher, serializable transaction driver, deterministic operation IDs, tested participant checks, account status versioning, announcement fan-out, photo ordering/previews, and existing backend test harness. |
| **Refactor** | Extract session/access policy from `AccountFlow` and `CampusWorkspace`. Give active account, review state, audience, project state and membership explicit Dart/server representations. Migrate one domain at a time behind existing interfaces. |
| **Replace** | External Drive links as the academic-file mechanism, split Student authorization categories, the web-only Admin gate, and fixed catalog arrays once managed catalog data exists. |
| **State management** | Keep `setState` for local controls. Introduce a session-scoped controller and injected feature repositories for shared state and testing. There is insufficient evidence to justify an app-wide state-library rewrite. |
| **Routing** | Define a typed destination and role/status guard contract, including restoration, browser back, deep links and denied destinations. Preserve simple pushed detail views. Adopt a routing package only if these needs justify the dependency. |
| **PostgreSQL** | Begin with accounts/reservations, catalogs, community eligibility, memberships and protected files. Use Auth UUID FKs, scoped uniqueness, explicit checks and transactional transitions. Preserve compatibility with existing records during migration. |
| **SQLite** | Use SQLite without Drift. Select adapters only after a platform spike. Design UID-keyed drafts, bookmarks, download references and schema versioning. Keep downloaded bytes outside SQLite. Preserve a draft until confirmed publication. |
| **Design system** | Keep the current typography, colors, semantic notices and adaptive components where they pass checks. Establish one member shell and one adaptive Admin shell. Define focus, 48-pixel targets, reduced motion and form states in Flutter. |
| **Tests** | Keep embedded tests fast. Add actual local Supabase integration for Auth, RLS, Storage and Realtime, plus two-client concurrency, Flutter integration, accessibility, SQLite restart/migration and backup restoration tests. |
| **Environments** | Use separate local development, staging and production projects/data. Keep demo identities local, provision Admin through a trusted procedure, and use environment-specific URLs, public keys, SMTP configuration and secrets. |

## 17. Missing Requirements and Open Decisions

Appendix B distinguishes product decisions from institutional and operational details. The following disposition preserves those distinctions.

| SRS issue | Status | Required decision or effect |
|---|---|---|
| OI-01, 05, 06, 07, 12, 20 | Closed | Alumni OTP plus Admin review, cross-platform Admin, retained post-mentorship chat, reports without automatic hiding, Admin-created communities/hybrid feed, and English UI are settled. |
| OI-02 | Partly closed | Confirm CMS syntax and recovery/ownership process. Exact Student domain is settled. |
| OI-03, 13 | Open | Obtain official departments/programs/semesters/courses and the semester-progression process. |
| OI-04 | Open | Approve Android versions, native desktop OSes, browser matrix, and whether iOS ships. |
| OI-08 | Partly closed | Academic file formats and decimal 10 MB limit are fixed. Decide other image/evidence/attachment limits, formats and quotas. |
| OI-09 | Open | Approve account/data deletion, evidence retention, backups, exported-file implications and file cleanup. |
| OI-10 | Open | In-app notifications are mandatory. Decide whether optional push enters a later release. |
| OI-11 | Partly closed | Team capacity/lifecycle settled. Application rate limits and waitlist policy remain open. |
| OI-14 | Open | Confirm project ownership, hosting, budget, backup tier and load targets. |
| OI-15, 17 | Open | Validate SQLite adapters, browser persistence/multiple tabs, local cache retention and cross-device bookmark behavior. |
| OI-16 | Partly closed | Supabase Auth plus Brevo selected. Sender, verification/resend/attempt limits and delivery tests remain open. |
| OI-18 | Open | Approve Alumni evidence, authorized reviewers, secure retention and review target. Three working days is proposed. |
| OI-19 | Open | Approve Admin provisioning, inactivity timeout and rules for separate Admin/member identities. |

**Clarifications with implementation consequences:**

- FR-040 defines **10,000,000 bytes**. Use that exact boundary for academic resources. The existing photo code enforces **5,242,880 bytes** per image.
- Resource *Under Review* preserves visibility. A report can change review bookkeeping without removing ordinary access. Current resource records cannot express all four states.
- Membership audience and privacy are independent. A department field used for display or filtering cannot establish authorization.
- Appendix D’s logical screens may be tabs or dialogs. Missing capabilities such as S35 and A08 still require real underlying workflows.
- FR-093 assigns Should priority to optional-field visibility but states that other members must never see CMS IDs and emails. Treat identifier confidentiality as a release condition.
- The SRS gives a logical data model and leaves physical schema design open. The JSONB choice is assessed against its demonstrated integrity and policy gaps. There is no requirement to replace every existing table at once.

## 18. Recommended Development Sequence

1. **Baseline and decisions.** Preserve the SRS baseline, assign institutional decision owners, define supported clients and approve the access matrix.
2. **Identity and authorization.** Specify canonical roles, account states, CMS reservation/release, applicant restrictions, Admin provisioning, consent and revocation.
3. **Data and migration safety.** Define constrained authoritative entities, catalog relationships, migration mappings, backup/restore and rollback checks.
4. **Private content and file access.** Align community membership, audience/privacy, private attachments, report evidence and academic resource access across all layers.
5. **Local persistence and retries.** Validate SQLite adapters and browser behavior, establish owner isolation, draft retention, inventory and idempotent submission.
6. **Complete vertical workflows.** Deliver registration/review, default community/feed, resources, projects, mentorship, messaging, moderation and academic management in dependency order.
7. **Cross-platform UI acceptance.** Verify member/Admin navigation, structured forms, accessibility, error states and responsive behavior on each approved platform.
8. **Release qualification.** Require clean analysis, automated acceptance results, environment isolation, signing, performance evidence, monitoring, and a successful restore drill.

## 19. Commands Executed and Actual Results

The ledger groups repeated read-only invocations by purpose. For inline Python commands, the entry identifies the interpreter, inputs and operation performed. Their bodies were supplied on standard input. No script was saved to the repository. Tool-level inspection of previously returned text involved no additional shell commands.

| Commands or invocation | Actual result |
|---|---|
| `pwd`; `GIT_OPTIONAL_LOCKS=0 git status --short --branch`; `git branch --show-current`; `git log -5 --format='%h %cs %s'` | Confirmed project directory, `main`, untracked v1.3 SRS, and five recent commits. |
| `rg --files --hidden` with `.git`, build, tool, dependency and ephemeral exclusions; `ls -la` | Inventoried source, docs, platform runners, tests, assets, local caches and ignored artifacts. |
| `rg --files --hidden --no-ignore /home/asadullahsadiqalvi` filtered to SRS DOCX filenames | Located the project v1.3 file and historical v1.0–v1.2 copies. Used the project v1.3 file. |
| `cat` on the advertised Documents skill path; `rg --files` over the plugin cache filtered by the Documents skill path; `cat` on the discovered path | Advertised `26.1208.11412` path returned **No such file**. Found and read installed `26.1130.10127`. Workspace runtime locator independently reported that bundle. |
| `command -v` for Flutter, Dart, Git, Supabase, browsers, document tools, CMake, Ninja, Clang, pkg-config, Node, Python, Docker, Deno, Xcode, Swift, ADB and Poppler tools | Resolved the available binaries listed in §4 and §12. No Supabase, Docker, Deno, Xcode or Swift found on the inspected PATH. |
| `python3 -B` with `zipfile`, XML parsing and SHA-256 over v1.3; second XML inventory/count pass | CRC passed, all document sections/tables extracted, SHA and inventory recorded in §2. Four use-case flow rows supplement the 24 distinct cases. |
| `rg --files --hidden --no-ignore functions supabase` excluding dependency contents; `cat pubspec.yaml analysis_options.yaml supabase/package.json supabase/tests/run.mjs` | Identified active backend, local metadata, manifests, lints and test runner. |
| `wc -l` over Flutter sources, Edge handlers, SQL migrations, Flutter and Node tests; `ls -la` on Flutter cache; `ls -d` on Android SDK entries | Counted source/test sizes, found cached Flutter SDK/tooling and installed Android directories. |
| `git --version`; `node --version`; `python3 --version`; direct SDK `dart --version`; `cat` on `flutter.version.json` | Git 2.53.0, Node 22.22.1, Python 3.14.4, Dart 3.13.3, Flutter metadata 3.47.4 stable. |
| `supabase --version`; `pkg-config --modversion gtk+-3.0`; `uname -sm`; `ls` on Android platforms and Supabase dependencies | CLI command not found. GTK 3.24.52, Linux x86_64, four Android platform directories, existing PGlite/Postgres packages. |
| `rg -n` over Flutter `shared.sh` and `update_engine_version.sh` for engine stamp and lock behavior | Confirmed that normal Flutter wrapper startup invokes an SDK cache write. |
| `git rev-list --left-right --count HEAD...origin/main`; `git ls-files \| wc -l`; `git check-ignore` on local demo login, pooler metadata and Firestore log | `0 0`, 263 tracked files, all three local paths ignored. |
| `python3 -B` redacted source reads over all `lib/**/*.dart`, Edge handlers, migrations, Supabase config, README, backend test harness and selected platform manifests/configs | Read client, backend, and platform implementation. Credential-bearing values were suppressed. |
| `python3 -B` over installed `*/SKILL.md`, skill metadata/manifests, `skill-release.json`, support-file inventories and relevant local references | Established actual skill names, dependencies, version declarations, Flutter applicability and limitations in §5. |
| `rg -n` over test declarations, imports and I/O; `python3 -B` inventory of called actions, test titles, SQL visibility checks and concurrency markers | Identified in-memory test setup and present coverage. One inventory script emitted two Python regex-string syntax warnings and completed successfully. |
| `NODE_DISABLE_COMPILE_CACHE=1 node supabase/tests/run.mjs` | **Exit 0. All 13 test files passed.** No hosted backend, external email, demo seeding command, or live migration used. |
| `python3 -B` over tracked paths, Dart imports, `pubspec.lock`, markers and local directories, invoking read-only `git ls-files` and `git check-ignore` | Generated dependency and hygiene inventory. Confirmed 10 Flutter test files, 13 backend test files, no SQLite dependency and four source/config TODOs in scope. |
| `python3 -B` invoking `git rev-list --objects --all` and `git cat-file -p` on selected text-file types, plus filename/mode and ignored-file checks | Scanned 343 historical text objects. Recognized a publishable key and a loopback demo database URL. No recognized privileged provider-token/private-key match. Results are pattern-limited. |
| `python3 -B` XML inventory of Draw.io diagrams and v1.2 terminology | Identified historical use-case, ERD and sequence artifacts and explicit Firebase/web-only material in v1.2. |
| `rg -n --no-heading` over app entry, workspace, shell, backend functions, migrations, policies and transactions | Identified implementation anchors, including both native Admin blockers and SQL policy definitions. |
| `python3 -B` over supplementary skill references, demo scripts, Auth templates, conditional imports, retries, package configuration and platform TODO markers | Confirmed Auth token templates, five-attempt transaction retry, conditional web picker, 92 configured packages, and loopback demo default. |
| `git log -1 --format='%h %cs' -- output/flutter-home/mobile.png`; `git diff --stat`; `git diff --cached --stat`; `git branch -vv` | Historical Home image last touched by `c0072e9`. Both tracked diff stats empty. Branch tracking confirmed. |
| `rg -n -i 'firebase\|firestore'` over active client/tests/handlers/migrations/manifest/lock; `rg` count of test declarations; `rg` on web bootstrap | Only matching active-source/test reference in that sweep was an obsolete test name. Count 27. Final bootstrap search had no match and that command group ended with exit 1. |
| `pdfinfo` and `pdftotext -layout` on the historical UX guide, including scoped text search and word count | Five-page, unencrypted, untagged PDF, 979 extracted words. Its scope is the earlier Home UX iteration. |
| `python3 -B` on fixture/test evidence, asset sizes, DSN host classification, skill lock locations, selected theme colors, helper definitions and project concurrency test | Confirmed demo Admin skipped from ordinary fixture accounts, local concurrency assertion, six tracked asset files, missing inspected skill locks, and the three contrast values in §11. |
| `git log -1 --format='%H'`; `git ls-files` for CI, integration tests and `AGENTS.md`; `rg` for platform guards/deployment targets; `ls` on Impeccable version/engine paths | Confirmed full commit, no matching tracked automation paths, iOS 15/macOS 12 project targets, and missing user-level Impeccable engine directory. Final `ls` in that group exited 2. |
| `cat` on Impeccable script `VERSION`; `rg` over Archify PR and Swift references; `git ls-files --stage -- Documentation/SRS/CampConnect_SRS_v1.3.docx` | Script version `0.1.35`. Node/Git PR and Swift-specific guidance confirmed. No index entry for the SRS. |
| Final `GIT_OPTIONAL_LOCKS=0 git status --short`; `git branch --show-current` | Sole output from status was `?? Documentation/SRS/CampConnect_SRS_v1.3.docx`. Branch remained `main`. |

The image viewer opened four existing PNGs. The workspace dependency locator was used read-only. Neither action launched the application.

## 20. Audit Limitations and Blockers

- **Flutter runtime verification:** the installed wrapper writes SDK state; tests/builds also normally write artifacts. The user explicitly excluded operations requiring writes. Analyzer results, Flutter test results, fresh screenshots, and per-platform runtime behavior remain unverified.
- **Hosted services:** configuration in Git is evidence of intent and implementation. It cannot prove deployed RLS, database revision, Storage policy, SMTP provider, quotas, service health, or backups. No live project, accounts, email, or credentials were used.
- **Local integration:** Supabase CLI and Docker were unavailable on the inspected PATH. The embedded test suite does not replace the actual Auth, Storage, Realtime, Edge and cron services.
- **Security assurance:** the audit used static review, scoped secret-pattern checks and existing local defensive tests. It did not perform intrusive tests, inspect external secret stores, or establish the absence of every possible credential format.
- **Visual assurance:** historical screenshots were inspected directly. The current source was reviewed separately. Current screen-reader behavior, focus, hit regions, interactions and cross-platform rendering require a permitted runtime pass.
- **Institutional assurance:** release platforms, CMS format, academic catalogs, review evidence, retention, budget, backup ownership and Admin procedures require decisions from their owners.
- **Baseline distribution:** v1.3 was fully accessible here but remains untracked. A collaborator with only the current Git commit would receive v1.2 as the latest tracked SRS.

## 21. Recommended Scope for Phase 01

**Phase 01 should establish the production foundation and acceptance contracts.** Its deliverables should be small enough for review before feature work begins.

1. **A signed-off baseline and decision register** covering the supported platform matrix, role model, CMS rules, academic-data owner, Alumni reviewers, evidence retention and Admin provisioning.
2. **One permission matrix** covering Student, Alumni, applicant states, suspended/deactivated accounts, Admin, membership, department, blocking, team membership, file access, and voluntarily submitted evidence.
3. **A migration design** for old role/audience values, CMS reservations, legacy records, Drive links, project/mentorship states, and account-scoped local data. Include backup, validation, reconciliation, and rollback conditions.
4. **A cross-platform storage decision** for PostgreSQL, private buckets and SQLite without Drift, including browser fallback, multiple tabs, file ownership, logout cleanup and durable operation IDs.
5. **An SRS-linked acceptance plan** beginning with the P0 risks. Include direct policy denials, private file access, the exact resource byte boundary, competing project accepts, retained message history, native Admin access and restart-safe drafts.
6. **A controlled validation environment** with synthetic data and explicitly selected endpoints. This enables the currently blocked Flutter, Auth/Brevo, Storage, Realtime, accessibility and platform checks without touching production.

**Phase 00 is complete as a read-only audit. Phase 01 has not started.**
