# Projects and collaboration — 29 November 2026

## Scope and requirements

Implements SRS FR-049–056 and FR-101–103: create/browse/search opportunities,
title/description/skills/roles/capacity, applications, owner acceptance/rejection,
accepted team membership, private discussion, editing/status, pending withdrawal,
member leave/removal, capacity enforcement and closure. Available in Explore on
mobile and desktop, using the shared card, avatar and teal action styles.
Project report moderation uses the existing admin area on both platforms.

## Data model

- `projects/{id}`: public campus listing, owner, bounded members/memberNames,
  capacity, status, visibility and timestamps. The ERD ProjectOpportunity and
  ProjectMember concepts are represented in this document. Skills and role
  requirements are text in this increment, not separate taxonomy collections.
- `projectApplications/{hash(projectId:applicantId)}`: applicant, owner, project
  reference/title snapshot, introduction, status and timestamps. Readable only
  by applicant/owner with active accounts. This maps the ERD ProjectApplication.
- `projects/{id}/messages/{hash(sender:operationId)}`: author, text, timestamp.
  Reads and writes require current membership and a published project; reads
  also require an active account. No general administrator access is granted.
- Existing reports and auditLog store public listing reports and admin decisions.

All writes run through callable Functions; client Firestore writes are denied.
Acceptance updates application and membership in one transaction, protecting
against concurrent acceptance beyond capacity. Message retries are idempotent.
Membership changes immediately affect authorization, not just button visibility.

## Development defaults for SRS OI-11

Team capacity includes the owner and is bounded to 2–20. One application per
member/project; Pending retries return the existing record. Withdrawn/Left can
reapply; Rejected/Removed cannot. No global request quota or waitlist is added.
Open accepts applications and approvals while capacity remains. Closed stops
both but leaves discussion open. Completed makes discussion read-only. Owner
editing can reopen the project; owner transfer is outside this increment.

Admin removal cannot be undone through owner editing. It hides the listing and
private discussion; application history remains available only to its owner and
applicant. A pending applicant may still withdraw after removal. My applications
uses a saved title and status; the detail page explains unavailable projects.

## Verification and limits

Emulator tests cover unauthorized/duplicate operations, concurrent last-seat
acceptance, lifecycle transitions, closure/completion, capacity reduction,
private-discussion access/revocation, direct-write denial, and report moderation.
Flutter analysis, existing widget tests and debug web compilation passed. Chrome
flows cover create, search, apply, owner acceptance, private discussion, leaving
the team, reporting and admin removal. Mobile listing, form and team discussion
screenshots were inspected, along with the desktop team-management screen.
Native Android device execution is not available in this workspace.

Search/filtering covers loaded pages, with explicit load-more controls. Private
attachments, task boards, owner transfer, discussion message reporting, offline
drafts and notifications are outside this increment. The existing emulator-only
Firebase setup remains; no production deployment is performed.
