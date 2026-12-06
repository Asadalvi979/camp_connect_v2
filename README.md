# CampConnect

Flutter Android and web account-flow development, using Firebase emulators with
project ID `demo-campconnect`. The current implementation includes login,
registration, password-reset requests, numeric OTP verification, account status,
alumni review on mobile and web, editable profiles, a live dashboard, public community creation/join/leave flows, community discussions with posts, comments, reactions and reports, mentorship requests, private messaging, Google Drive resource sharing, project collaboration, in-app notifications and campus announcements. The uploaded CampConnect PDF designs are
the visual reference.

## Review with demo data

With the local Auth, Firestore and Functions emulators running, run:

```bash
npm --prefix functions run seed:demo
```

Demo roles: `student`, `senior`, `alumni`, `pending`, `suspended` and `admin`, all
at `@campconnect.test`, initial password `Demo12345!`. These are emulator-only
fixtures. Re-running preserves your review changes. See the
[demo review guide](Documentation/Demo-Review-Guide.md) for setup, walkthrough and
export/import instructions. Sample resource cards need your own Drive link;
there are no invented downloadable files.

## Local development

Use Flutter 3.47.4, Node 22 and Java 21. In this cloud workspace the Flutter SDK
is at `/workspace/.camp-connect-sdk/flutter-3.47.4`. Set `PUB_CACHE` and
`XDG_CONFIG_HOME` to writable directories if the machine restricts home writes.

From the repository root:

```sh
flutter pub get
npm --prefix functions ci
npx firebase-tools@15.37.0 emulators:start --project demo-campconnect --only auth,firestore,functions
```

Keep the emulators running and start Flutter in another terminal:

```sh
flutter run -d chrome
```

Use debug mode for this emulator-only build. FlutterFire restores emulator sessions before Auth initialization in debug mode; production release configuration remains pending. The app connects only to local emulators. For the Android emulator use
`flutter run --dart-define=EMULATOR_HOST=10.0.2.2`.
If registration shows a network AuthError, keep the Firebase emulators running
in a separate terminal on the same computer. For Chrome, `127.0.0.1` is the
default. For the Android Studio emulator, set `EMULATOR_HOST=10.0.2.2` in its
Flutter run configuration or launch from the terminal with the command above.
On a physical phone, `10.0.2.2` does not work: use the computer's reachable
LAN IP as `EMULATOR_HOST` and expose the emulator ports to that network.
Real Firebase configuration and live service deployment are a later step.
The functions print numeric OTPs to the local emulator log. Password-reset links
are provided by the Auth emulator. No email is sent in this development mode.
The numeric OTP registration function refuses to run outside the emulator until
email delivery is implemented.

Student email domain is `student.riphahsahiwal.edu.pk`. Registration offers session
and course dropdowns and asks the user for only the four-digit CMS number. The
app assembles an ID such as `F24-BSSE-0044` and shows a preview before submission.
The session list covers spring/fall 2022 through the next calendar year; course
options are BSSE, BSCS, BSAI, BSIT, BBA, Pharm-D (`PHARMD`) and DPT. These
options can be adjusted when the official campus program list is supplied.
Semester 1–4 assigns Junior Student;
5–8 assigns Senior Student. Alumni stay Pending Admin Review after OTP verification.
OTP development defaults are five-minute expiry, five attempts and a one-minute
resend interval. These defaults need confirmation before production.

Accounts and CMS reservations are server-owned. Users can read their own account;
all client writes are denied. `reviewAlumni` requires an Auth `admin` custom claim
provisioned through a trusted administrative process and records an audit event.
Account status in Firestore is currently authoritative. Member category/status
custom claims and their synchronization are pending production identity work.

## Verification

With the emulators running:

```sh
node functions/test/accounts.cjs
flutter analyze
flutter test
flutter build web --debug
```

The backend test creates local test accounts and checks CMS uniqueness, resend
limits, OTP handling, activation, alumni approval, private account access,
post and comment creation, reaction, reporting and admin moderation.
The Flutter tests cover mobile/desktop layout and CMS validation. Web renderer
assets and Inter font are bundled locally.

## Administrator access — Flutter Web only

The user's 2 December 2026 design instruction restores the SRS v1.2 Web-only
administration requirement, superseding the earlier mobile-admin decision.
Native administrators see a direction to use the web administration area before
administrative data is requested. Member navigation remains Home, Communities,
Explore, Messages and Profile. Backend custom-claim checks remain authoritative.

With the emulators running, provision a local administrator from the project root.
In PowerShell, set these environment variables using your chosen local test credentials:

```powershell
$env:FIREBASE_AUTH_EMULATOR_HOST="127.0.0.1:9099"
$env:CAMP_ADMIN_EMAIL="your-local-admin@example.com"
$env:CAMP_ADMIN_PASSWORD="your-chosen-test-password"
node functions/scripts/create-emulator-admin.cjs
```

Sign in with that account on mobile or web to access Overview, Verification,
Communities and Audit activity. Public registration cannot grant admin access.
Approving, rejecting and requesting information record audit events. Rejected
applicants can resubmit only after an administrator requests information again.
Profile editing preserves verified semester, category and graduation details.
Communities are created by admins, with atomic name uniqueness and idempotent
creation IDs. Active members can join and leave communities. Joined members can
publish, edit and delete their own posts and comments. Active users can read
published discussions and report posts. Admins can review reports and remove
reported posts on mobile and web. Post and comment creation uses operation IDs
to prevent duplicate writes after retries. All discussion writes run through
Cloud Functions, and Firestore rules prevent direct client writes.

## Remaining work

Direct resource/project attachment uploads, resource moderation notifications,
SQLite drafts, avatar uploads, CMS reservation release and community lifecycle controls remain
for subsequent increments. Terms/privacy copy and live email delivery require
approved content/provider configuration. Live Functions and Storage require Blaze.
Native Android build/device testing remains pending because this cloud machine
has no Android SDK/emulator or KVM device. Mobile layouts are checked at 390 px in
Chromium. The emulator functions ran on the host's Node 24; Node 22 remains the
configured deployment runtime.

## Mentorship

Open **Explore** to browse active senior students and approved alumni. Mentor
profiles show department, skills, bio and availability. Directory search filters
loaded results; use Load more mentors to include more profiles. Students and
seniors can send a message with their request, see Sent requests, and cancel a
Pending request. Mentors can toggle availability and accept/reject Received
requests. Requests are private to their two participants; client writes are denied.

Defaults: five Pending requests per requester and a seven-day cooldown after
rejection. Configure `MENTORSHIP_PENDING_LIMIT` and `MENTORSHIP_COOLDOWN_DAYS`
on the backend before deployment if different limits are approved. Accepted
requests authorize a private conversation through Open conversation. In-app
notifications outside the Messages unread counts remain a later phase. A cancelled/rejected request
that is resubmitted replaces the current pair's record.

The approved development plan includes senior mentors as well as alumni, extending
SRS v1.2's alumni-only formal mentorship eligibility. Backend emulator tests cover
eligibility, duplicates, cancellation, acceptance/rejection, cooldown, pending
limits, availability, participant read privacy and direct-write denial.

## Private messaging and refreshed interface

Messages now provides conversations, unread counts, request and blocked filters,
and a New message member picker. Directory and inbox searches filter loaded
results; use Load more to include older or additional records. Introduce yourself
to request a conversation. Only its recipient can accept or reject it. Accepted
mentorships authorize a chat immediately via Explore → My mentorships → Open
conversation. Rejected message requests stay rejected unless an accepted
mentorship later authorizes the pair. No messages may be sent before acceptance.

Conversation participants can send text, load older messages, and block/unblock
one another from the chat menu. Either member's block prevents sending and opening
another request for the same pair. Blocking preserves existing history. A report
on an incoming message sends that message's content to the admin Reports panel;
admins can dismiss it or remove it. Admins do not receive general read access to
private conversations. Read markers only advance through incoming messages the
client has loaded, so a concurrent new message stays unread. Retrying the same
message draft uses its original operation ID to avoid duplicate messages.

The uploaded UI PDFs guided the updated white bordered cards, muted text, teal
highlights, initials avatars, responsive navigation, profile sections and focused
chat composer. Existing Home, Communities, discussion, Explore, Profile and admin
screens share these styles. This is a visual refinement of the implemented flows;
attachments, delivery/read receipt labels, typing indicators and push notifications
are not implemented. Native Android testing remains pending.

## Study resources (Google Drive links)

Open **Explore → Resources** on mobile or web. Active members can share a title,
description, course/program, semester (1–8) and HTTPS Google Drive **file** link.
Upload the file in Drive first and set General access to Anyone with the link,
Viewer, if it is intended for all campus members. The app stores metadata and the
link in Firestore, not the file; it does not verify or change Drive permissions.
No Drive API credentials or Firebase Storage bucket are needed.

Owners can edit/remove listings. Removal does not delete the file in Drive.
Search, course and semester filters apply to loaded results; use Load more for
older resources. Open in Google Drive launches the external link. Only
`drive.google.com/file/d/...` and `drive.google.com/open?id=...` file links are
supported; folder links and other providers are rejected. Drive resource keys
are preserved. Google Docs editor URLs must be shared as a supported Drive link.

Members can report broken or inappropriate resources. Admin Reports supports
resource dismissal/removal on mobile and web and records audit events. Callable
functions enforce active accounts, owner edits and admin moderation; Firestore
rules deny direct writes and hide removed listings. Restart local emulators
after pulling to load the functions and rules. Deploy the included resource
index when moving to a live Firebase environment. Live Cloud Functions still
require Blaze even though this module does not use Firebase Storage.

## Projects and collaboration

Open **Explore → Projects**. Active campus members can create a project with a
title, description, required skills, roles, desired team size and status. Team
size is 2–20 including the owner. Browse/search loaded projects, filter Open,
My team or Owned, and use Load more for older results.

Members apply with an introduction. My applications shows their statuses and
allows withdrawal of Pending requests. Owners can accept/reject requests and
remove members. Accepted members can leave. A withdrawn applicant or a member
who voluntarily left may reapply; rejected or owner-removed applicants cannot
reapply to the same project in this increment. One application record exists per
member/project. There is no waitlist or global pending-application quota yet.

Acceptance is transactional: concurrent requests cannot exceed capacity.
Closed projects stop new applications and acceptance; existing team discussion
continues. Completed projects also make discussion read-only. Owners may reopen
or edit a project, but cannot lower capacity below the current membership.
Owners cannot leave their own team; close the project instead.

Team discussion is private to the owner and accepted members. Leaving or being
removed revokes message reads and sends. Message retries use stable operation IDs.
Admins see reported public project snapshots, with dismissal/removal and audit
records; they have no blanket access to private team discussions. Project
removal hides the listing and workspace; existing application records remain
visible to their applicant/owner for status history and withdrawal, so a retained
Pending label is not a promise that the project is still available. Project file
attachments, owner transfer and private-message reporting are not in this phase.

Run `node functions/test/projects.cjs` with Auth, Firestore and Functions emulators
running, alongside the existing `node functions/test/accounts.cjs` regression
suite. Restart the emulators after pulling so the new rules/functions load, and
deploy the included indexes when moving to a live project. This implementation
continues to use local Firebase emulators; live Functions require Blaze.

## In-app notifications

The member workspace has a bell with a live unread badge (capped visually at
99+). Open it for All/Unread filters, individual read controls and Mark loaded
as read. Older notifications load 25 at a time. Opening an alert marks that alert
as read and navigates to the relevant conversation, exact mentorship request,
project or private team discussion. Notification read state is separate from
conversation unread-message counters. Marking alerts does not mark chats read.

Events covered: mentorship requests and accepted/rejected/cancelled decisions;
message requests, acceptance/decline and new private messages; project
applications, acceptance/rejection/withdrawal, member leave/removal and private
team messages. Senders do not receive their own alerts. Events and notifications
commit in the same transaction; existing action retry guards prevent duplicates.
Only events occurring after this update generate alerts; there is no backfill.

Notifications contain generic summaries and destination IDs, never private
message bodies, request introductions or project application text. Destination
screens enforce current permissions; old alerts may point to removed content
or a workspace the user can no longer access. Only the recipient can read or mark their notifications; general alerts require
Active status, while own account updates remain available during review or
suspension. Admins cannot browse another inbox.
All writes are trusted backend operations.

Bulk read operates on the IDs already loaded in the UI, in batches of at most
100. Notifications arriving during the operation remain unread. The list and
badge update from Firestore streams. No FCM/device push, sound, email alerts,
background delivery, preferences or retention cleanup is included. Identity review and announcement alerts are now included; see administration below.

Run `node functions/test/notifications.cjs` with the emulators running. Restart
emulators after pulling for new callable functions and Firestore rules; the
included notification index supports unread-only chronological queries in live
Firestore. This remains an emulator-based app; live Cloud Functions need Blaze.

## Administration and announcements

Admin **Overview → Manage members** opens account details and reasoned,
confirmed suspend/deactivate/reactivate actions. These pause/restore member access
without deleting data. OTP and alumni approval cannot be bypassed. Administrator
accounts and self-actions are protected. Decisions appear in Audit activity.

Admin **Overview → Announcements** supports drafts, live preview, selected
Junior/Senior/Alumni audiences, publish, edit and withdraw. Published audiences
are fixed; create a new notice to target a different audience. Withdrawal hides
the notice and makes old links unavailable. Publication creates asynchronous,
paginated notification delivery; edits do not send duplicate alerts. Members see
eligible announcements on Home and via the notification bell.

Account review/access updates are available to their owner even before approval
or while suspended. Other member content stays restricted to Active accounts.
These are in-app notices; the SRS requirement for real review-outcome emails is
still pending an approved email provider.

Run `node functions/test/administration.cjs` with the emulators running. Restart
emulators after pulling to load the new Firestore trigger and rules. If a local
proxy prevents emulator-to-emulator trigger registration, exclude localhost and
127.0.0.1 from that proxy (the cloud test CLI needed proxy environment variables
unset for its process). No repository-wide network setting is changed.

See [the requirement audit](Documentation/SRS-Implementation-Audit.md) for the
remaining SRS work and [this milestone](Documentation/Administration-and-Announcements-Milestone.md)
for permissions, delivery semantics and validation limits.

## Figma-based design system

The original `.fig` export was inspected for the 2 December redesign. See
[design audit](Documentation/design/UI-Redesign-Audit.md) and
[frame/token/prototype inventory](Documentation/design/figma-inventory.json).
Shared Flutter theme and responsive shell live in `lib/design/`; reusable
states, grids and components live in `lib/features/ui_components.dart`.
The directory reuses the existing protected public-member API. No backend models,
Firebase rules or production configuration are changed by this UI revision.

## Community creation

Web administrators create communities through Basic details → Department & rules → Preview.
Category, preset icon, department/course and optional rules are stored by the existing
admin-only `createCommunity` callable. Department is descriptive; all active campus
members retain open joining and existing posting permissions. Older communities and
clients default to General / All Departments / Groups, with no additional rules.
Members can read rules inside the discussion, including when entering from notifications.

With local Auth, Firestore and Functions emulators running, run
`node functions/test/communities.cjs` to check authorization, metadata validation,
persistence, retry safety, duplicate names and legacy defaults.

## Announcement timing and actions

Web administrators can choose an issuing office (or enter another sender), type and priority, optional HTTPS action button,
future publication time, expiry time, and audience while previewing the notice.
Scheduled announcements publish and deliver existing audience notifications through
`processAnnouncementTimers`; expired announcements leave member lists and become
unavailable in details. The timer checks every minute, so display and expiry can lag
by about a minute. Existing drafts and published announcements remain readable.

Production scheduled functions require Firebase Blaze and deployment of the updated
Functions code. On the current Spark plan, timed publication and expiry work in
backend tests but cannot run automatically in production. Immediate publication,
drafts, priority labels and action links remain usable with the existing backend.

## Project discovery and publishing

Projects include category, FYP/Semester/Personal type, optional HTTPS GitHub/Figma/demo
links and an application deadline. The editor previews the member-facing details
before publishing or saving. Cards display owner role, skill chips and available slots.
The backend enforces deadlines for new applications; owners can still review applications
received before the deadline. Legacy edits preserve new metadata when fields are omitted.
Run `node functions/test/projects.cjs` against local emulators for project validation,
deadline enforcement, permissions and team concurrency tests.

## Mentorship discovery and capacity

Mentors can set availability, maximum active mentees (1–20, default 5), guidance
areas, preferred times/time zone, languages and meeting mode. Discovery supports
role/department/availability filters and text search across the loaded page(s);
use **Load more mentors** to expand those results. Public mentor responses contain
only profile/preferences and aggregate capacity, never mentee identities or email/CMS IDs.

New requests include topic, goal, introduction and meeting preference. Older clients
remain supported. Duplicate pending/accepted requests, existing pending limits and
rejection cooldowns still apply. Capacity is enforced transactionally when requesting
and accepting. A mentor can complete an accepted mentorship to release a slot;
completed relationships retain conversation access. Sessions/calendar booking and
reminders are not part of this phase.

Run `node functions/test/mentorship.cjs` with Auth, Firestore and Functions emulators
running. Restart emulators after pulling backend changes. Production rollout also
requires the updated Functions and `firestore.indexes.json` mentor/status index.

## Mentorship sessions

Open **Sessions** on an accepted mentorship to propose an online or on-campus
session with a title, goals, date/time, duration and optional HTTPS meeting link.
Campus meetings require a location. Times are stored in UTC and shown in the
viewer’s local time zone (including offset). The other participant must confirm;
rescheduling replaces the old booking with a new proposal requiring confirmation.
Either participant can decline an incoming proposal or cancel a session. Only the
mentor can complete a confirmed session after its start time and add shared notes.

Upcoming includes unresolved proposals/bookings, with overdue times flagged;
History includes completed, declined and cancelled sessions. Outstanding sessions
must be resolved before completing the mentorship. Concurrent overlaps within the
same mentorship and stale revision updates are rejected by the backend. This is
not a calendar integration and does not check clashes across other mentorships.

Session changes send in-app notifications. Automatic timed reminders are not
included. Session data is private to the two participants; writes go through
callable functions. Deploy updated Functions and Firestore rules together for
production. Run `node functions/test/mentorship_sessions.cjs` against local emulators
for scheduling, privacy, concurrency and lifecycle tests.

## Resource library and bookmarks

Resources include subject, department, type, academic session and up to eight tags,
with uploader role and upload date. Library, My uploads and Saved resources have
search and filters for loaded results; program/department/subject/type/semester
filters collapse on small screens. Load more expands each tab independently.

The editor validates Google Drive file links and previews the listing before
publish/save. Drive permissions cannot be verified automatically: grant Viewer
access to the intended students. Resource details include the live uploader's
public profile, Drive access, bookmarks, reporting and owner edit/remove actions.
Saving creates a private account bookmark, not an offline download. Saved listings
resolve current resource data; removed resources show an unavailable placeholder
that can be unbookmarked. No removed title, description or link is returned.

Reports include broken links and access problems. Open duplicate reports remain
idempotent; a new report can reopen a resolved report when a problem recurs.
Legacy clients preserve new metadata on edit. Run `node functions/test/resources.cjs`
and `node functions/test/accounts.cjs` against local emulators. Production rollout
requires updated Functions, Firestore rules and the resources author/status/date
index; restart local emulators after pulling these changes.

## Member Home overview

Home shows a personal greeting, pending actions, upcoming mentorship sessions,
joined-community posts, team projects, project application updates, saved resources
and current role-targeted announcements (urgent first among the latest 20).
Desktop uses a primary column and side panel; compact layouts retain every section.
Search filters loaded Home items only, with explicit links to the full directories.
Personalized recommendations/interest tracking are not part of this step.

The read-only `getHomeOverview` callable derives the member from authentication,
never an input user ID. It reads bounded recent records: 30 conversations,
12 mentorships per role with up to 3 future sessions each, 12 memberships with
2 published posts each, 6 team projects, 4 incoming/outgoing applications and
6 bookmarks. Home returns up to 6 actions, 4 sessions and 6 community posts.
Removed/blocked items are filtered, and section failures are surfaced without
blocking the rest of the overview. Refresh, app resume and return from details
update the snapshot; Home is not an exhaustive or continuously polled inbox.

Run `node functions/test/home.cjs` with local emulators for caller isolation,
both mentorship roles, future-session filtering, community membership, unavailable
content and empty-account checks. Production rollout requires updated Functions
and the new Firestore composite indexes. Restart local emulators after pulling.

## Home recommendations and interests

“For you” combines resources, open projects, active communities and available
mentors. Members can optionally choose up to 12 interests (including custom topics)
and remove them at any time. Ranking uses normalized phrase matches against
selected interests and profile skills, exact department matches and resource
program/semester matches. Every card explains its strongest matching signal;
unmatched discovery cards are explicitly labelled as campus exploration.

The feed reads at most 40 candidates per content type, balances up to two of each
kind, and initially displays four cards. Own/saved resources, joined communities,
joined/applied projects, unavailable/full mentors, existing mentor requests and
blocked mentors are excluded. It is bounded discovery, not a complete search index.
“Not interested” persists up to the most recent 200 hidden IDs; Undo restores one.
“Show fewer” lowers type priority and caps that type at one card per feed. Reset
restores feedback defaults while retaining saved interests. Recommendations refresh
on return from a suggestion and via Refresh suggestions.

Interests and feedback are private account preferences, written only through
validated callables. No dwell-time, impression, click or external analytics tracking
is introduced. Saving resources, joining communities and applying to projects affect
eligibility; they are not silently turned into extra inferred interests. Existing
Home actions, sessions, announcements and activity remain available separately.

Run `node functions/test/recommendations.cjs` and `node functions/test/home.cjs`
against emulators. Deploy the updated Functions and Firestore rules together for
production; existing indexes cover these queries. Restart emulators after pulling.

## Loading and Home performance

Home overview and recommendations start together. A workspace-owned, memory-only
cache reuses results for 45 seconds across tab changes and coalesces in-flight
requests. Expired data stays visible while it refreshes; failed refreshes retain
that content with an error message. Manual refresh and returning from a Home
item or recommendation request fresh data. Other-tab changes may take up to the
cache interval to appear in Home; use Refresh for an immediate update. The cache
is discarded with the workspace at sign-out/account change, not stored on disk.

Mentor availability reads run in batches of at most eight rather than serially;
query limits, privacy filters and capacity checks remain unchanged. Initial list
loading uses shared subtle skeleton placeholders. Refresh/load-more retains
existing content with compact progress. Skeletons stop animating under reduced
motion or a disabled ticker, and can scroll inside short viewports.

Run `flutter test` for cache expiry, request coalescing, session separation,
failed-refresh recovery, compact loading layouts and reduced-motion coverage.
For speed comparisons, use `flutter run -d chrome --profile
--dart-define=EMULATOR_HOST=127.0.0.1` (one line), with emulators running.
Debug builds have additional overhead. Local emulator timings do not predict
production latency. Restart Functions emulation after pulling these changes.

## Messaging interaction improvements

The conversation list includes role badges, timestamps, unread counts, message
preview search and a Pending-only Requests filter. Its query stream stays stable
while search/filter text changes. Requests show the participant's public profile
(name, role, department, bio and skills); the same preview is available from the
chat header. Email, CMS ID and verification records are never returned.

Message options support Reply and Report. Replies store only a validated
same-conversation message ID, not a client-supplied quote or author. The quoted
original is read through participant-protected Firestore rules and updates when
moderation removes it. Removed/missing targets cannot receive new replies.

Sent means the server stored the message; Read uses the recipient's read position.
Reading older history or placing the app in the background does not acknowledge
new arrivals. Date/unread dividers and a Go to latest action help navigation.
Pagination remains 40 messages at a time. Sending feedback preserves the draft on
failure. Retry reuses the same operation ID and reply target, including when the
server saved a message but its response was lost. Ambiguous failures keep that
payload locked until Retry succeeds; definite validation/permission failures
unlock the draft for correction. Drafts are local to the open conversation screen.

Restart Functions emulation after pulling. Run `node functions/test/messaging.cjs`
with emulators for reply authorization, idempotency, moderation, read positions and
contact privacy; `flutter test` covers responsive message components and actions.
