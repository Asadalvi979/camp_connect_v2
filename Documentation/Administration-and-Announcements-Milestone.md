# Administration and announcements — 29 November 2026

## Member experience

Home shows the latest three official announcements for the signed-in member's
category. View all opens a paginated noticeboard. Details show the complete text.
Withdrawn or out-of-audience links show an unavailable state; old notification
text never grants access. Identity-review and account-access outcomes generate
private account updates. Pending/rejected/suspended/deactivated members can read
only their own account-type notices, not general member notifications. Their
status screen explains the current reason and shows recent account updates.

## Admin experience

Overview links to Manage members and Announcements on both mobile and desktop,
without adding crowded bottom-navigation destinations. Members can be filtered
by status and searched within loaded results. A detail page shows identity and
academic data, current access and the latest access reason. Suspend, deactivate
and reactivate require a reason and explicit confirmation. They change campus
access, not Auth credentials or data retention. Reactivation cannot bypass OTP
or alumni review. Self-actions and accounts with admin claims are protected.
Account-status versions prevent stale decisions; operation IDs protect retries.
Admin provisioning remains a trusted out-of-band operation, not a member action.

Announcements support drafts, live preview, Junior/Senior/Alumni audience
selection, publication confirmation, editing and withdrawal. Audience is fixed
after publication. Published items cannot return to Draft, and withdrawn items
cannot be restored. Versions prevent overwriting another admin's edits. Draft
and publication retries do not duplicate audit events or delivery jobs. Editing
a published notice changes its content but does not send another broadcast.

## Backend and delivery

`announcements/{id}` stores content, audience, status, version, actor metadata
and timestamps. Only callable functions write it; rules enforce publication and
audience on every member read. Admins may read draft/withdrawn records.
`announcementDeliveries/{taskId}` is a server-only durable delivery queue.
The Firestore create trigger scans account IDs in pages of 100, writes alerts
only for active in-audience accounts, and atomically records completion and the
next page. Deterministic notification IDs and completed-page guards protect
against trigger retries and preserve already-read alerts. Withdrawal cancels
unfinished delivery. Eligibility is evaluated when each page is processed;
new accounts can view eligible published notices but are not promised historical
broadcast alerts. Delivery is asynchronous. Production deployment must include
the Firestore trigger, rules and indexes, not only callable functions.

Account decisions, publication/editing/withdrawal and identity reviews are
recorded in auditLog. No account deletion, CMS reservation release, community
archive/edit controls, SMTP email outcome delivery or FCM push is added here.
See SRS-Implementation-Audit.md for the complete requirement-level backlog.

## Verification

The administration emulator suite covers protected roles, status transitions,
stale operations, inactive own-account notices, denied member actions, targeted
announcement reads, more than one delivery page, duplicate delivery safety,
publication edits and withdrawal. Existing notifications/accounts/resources/
projects suites pass. Flutter analysis, widget tests and web compilation pass.
Chrome flows verify draft/publish, audience delivery, notification navigation,
suspension/reason/reactivation, withdrawal and unavailable old links. Mobile
editor/overview/account-status and desktop admin screens were visually reviewed.
The inactive shell hides member navigation and restores it live on reactivation.
Native Android, exact design matching, accessibility conformance and production
load/recovery still require dedicated release validation.
