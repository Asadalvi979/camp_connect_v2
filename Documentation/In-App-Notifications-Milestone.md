# In-app notifications — 29 November 2026

Later in the same release, Administration-and-Announcements-Milestone.md adds
identity/account notices and audience announcements. Its own-account-only
exception supersedes the original active-only notification access below.

This increment implements FR-068 and the mentorship, messaging and project
portion of FR-067, plus the unread summary from FR-021. FCM (FR-105), identity
review outcomes, announcements and notification preferences are not included.

## Event coverage and navigation

| Event | Recipient | Destination |
| --- | --- | --- |
| Mentorship request | Mentor | Exact mentorship request |
| Mentorship accept/reject | Requester | Exact mentorship request |
| Mentorship cancel | Mentor | Exact mentorship request |
| Message request | Intended recipient | Conversation |
| Message acceptance/decline | Request sender | Conversation |
| Private message | Other participant | Conversation |
| Project application | Owner | Project details/applicants |
| Project accept/reject | Applicant | Project details |
| Project withdrawal / member leave | Owner | Project details |
| Owner removes member | Removed member | Public project details |
| Project discussion message | Other current members | Private discussion |

The member shell displays a bell and a capped 99+ badge. Notifications have
All/Unread filters, chronological pages, individual read buttons and a bulk
loaded-items read action. Read state is synced across sessions. Existing module
unread-message counts remain independent. Admin review notifications are not
part of this member-only inbox UI.

## Storage and authorization

`accounts/{recipient}/notifications/{id}` stores actor ID, type, destination ID,
generic title/body, createdAt, read and readAt. No private content is copied into
alerts. Firestore allows active recipients to read only their own subcollection;
all client writes are denied. markNotificationsRead accepts up to 100 IDs and
resolves them under the authenticated user's path, never a supplied user ID.
ReadAt is set only on the first read; missing IDs are silently ignored.

Notifications are written inside the originating action's transaction, after
all reads. Transaction retries discard abandoned writes; endpoint idempotency
and state checks prevent duplicate notifications from repeated calls. No
Firestore trigger or background worker is required. Legitimate reapplications
and new messages generate new alerts. New arrivals cannot be swept into a bulk
read because the request contains a fixed set of IDs. No past events are backfilled.

Links resolve to current records under existing authorization. Deleted projects,
revoked team memberships or unavailable requests show the destination's denied/
unavailable state. Reading an alert grants no access to its target.

## Verification and operational limits

The notification emulator suite checks event routing, retry deduplication,
self-alert suppression, private-content exclusion, own-inbox access, direct-write
denial, read timestamp idempotency and concurrent arrivals during bulk marking.
Existing project and account/resource/messaging regression suites are also run.
Flutter analysis, widget tests and web compilation passed. Chrome checks cover
live unread badges, exact mentorship-request decisions, conversation/project/
team-discussion links, unread filtering and bulk read controls. Mobile and
desktop notification screenshots were inspected.

This is in-app delivery only. The app uses local Firebase emulators; live
Functions deployment still requires Blaze. Native Android execution remains
unverified in this workspace. Notification history currently has no automatic
retention/deletion policy; a separate product decision is needed for that.
