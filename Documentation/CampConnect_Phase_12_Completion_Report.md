# CampConnect Phase 12 — Student and Alumni mentorship

## Final owner acceptance · 16 December 2026

The project owner granted qualified local acceptance of Phase 12, including refinements 12A–12D. The concurrent signup HTTP 500, CMS enumeration protection and all prior production release blockers remain open. [Final acceptance record](Phase12/Final_Acceptance.md)

## 1. Executive summary

Student and Alumni now have a shared mentorship domain backed by PostgreSQL. The local service acceptance run used separate live accounts and exercised the transition and communication boundaries. The [verification ledger](Phase12/Verification.md) records checks, failures, reruns and qualifications.

## 2. Starting repository and baseline

The starting branch was main at `0d6581bf202c48b133408c46c778139a3187617f`. The index was empty. All 366 entries in the prior academic-file manifest matched. The earlier baseline included 131 Flutter tests, 38 embedded backend tests, 23 migrations and three debug builds. Phase 12 added the relational mentorship migration and upgraded SQLite to v4. Phase 12A added a forward policy migration for private mentorship reads.

## 3. Phase 11 owner decision

"Approve local academic-file acceptance and proceed with Phase 12. Preserve global R2, upstream range efficiency, hosted reliability, native-device qualification and all existing production release blockers."

A09, A10, A11 and the academic class of A28 have local owner acceptance. The historical whole-file response to the first range check remains in Phase 11C. Phase 11D supplied the later passing authenticated GET evidence. [Decision register](DECISIONS.md)

## 4. Requirements

SRS v1.3 section 3.5, BR-006/007, UC-06/07/08/22 and Appendix F08 cover discovery, requests and retained communication permission. FR-113 explicitly covers both kinds of closure. FR-059, 067, 118 and 120 connect messaging, notifications, categories and durable forms. [Requirement and acceptance matrix](Phase12/Mentorship_Acceptance.md)

## 5. Existing implementation audit

The old handler queried private account documents for directory fields, filtered only already-loaded rows in Flutter and enforced a default five-mentee capacity. Its message/topic/goal input differed from F08. A deterministic pair ID replaced the original record on reapplication. Complete was restricted to Alumni, Ended was missing and communication checked two hash-derived document paths. Existing private notification delivery, relational identity, managed categories, block checks, session-fenced refresh and operation receipts were reusable.

## 6. Relational schema

Migration 202612140001 adds private mentorship, history, topic membership and restricted lineage tables. New IDs are UUID strings. Historical identifiers can be longer. Account and category foreign keys, state constraints, a partial unique index for open pairs and indexed participant queries support integrity and pagination. Trusted writes emit the existing participant-only JSON read model in the same transaction.

## 7. Historical reconciliation

The regular synthetic stack contained zero pre-cutover mentorship rows. The separate historical rehearsal covers unproven approvals, malformed ownership, a duplicate open pair and all six observable states. Exact JSON, retained identities and historical times have their own assertions. Empty F08 fields remain unknown on old records. A previously accepted, independently authorized message-request conversation has a separate grant source.

## 8. Discovery and availability

The server queries the public profile projection and canonical Active Alumni identities. The directory supports name, skills, industry, company/title and graduation-year search, academic and mentorship category filters, availability and cursor paging. Alumni can pause requests and select managed topics. The prospective mentor's availability is rechecked on submit. Switching it off preserves pending requests, active relationships and history.

## 9. Structured requests

F08 uses a selected mentor, catalog picker, subject, purpose and expected guidance. The server derives the Student from live Auth. Each field is trimmed and checked. The SRS gives no numeric lengths. The implementation uses technical limits of 200 characters for the subject and 2,000 per narrative. A device-owned draft and its frozen receipt survive uncertain acknowledgements.

## 10. Lifecycle and concurrency

Alumni accept or reject Pending. The Student may cancel Pending. Either participant can complete or end Accepted. Commands validate the observed revision and lock the relationship. The outer serializable transaction covers participant status, current blocks, creation caps, active-pair checks, history, notification and receipt. Terminal records retain their own IDs across reapplication. [Lifecycle diagram](Phase12/Mentorship_Lifecycle.html)

## 11. Student workspace

S16 groups Pending, Active, Completed and remaining History. A Student opens the mentor profile, reviews the structured request and timeline, cancels Pending or closes Accepted. Completed and Ended retain a messaging entry when the contact check succeeds.

## 12. Alumni workspace

S17 shows current availability and topics, incoming/active counts and the same relationship history. A mentor can review the Student profile and both guidance fields before deciding. The detail view confirms consequential actions.

## 13. Communication

The trusted messaging handler derives the grant from the accepted pair, including either terminal closure. Current account state and blocks govern sends. Independent accepted introductions retain their existing permission. The detail view rechecks eligibility before offering the existing conversation.

## 14. Notifications

Creation and each committed transition add one notification to the other participant's existing inbox. Its preview identifies the event. Private request text stays in the participant read model. Opening the alert reads that model under current RLS.

## 15. Home, Explore and profile integration

Home shows role-specific pending and active summaries. Explore opens the directory and workspaces. Alumni profiles retrieve current availability and Student eligibility for the request action. The prior recommendations path now consumes the permitted mentor projection. Global search reads public profile fields.

## 16. Independent security acceptance

The live local suite passed normal Student and Alumni actions, outsider and Admin isolation, anonymous and ineligible-account denials, direct-write protection, conflicting submissions, retained communication, independent grants and session revocation. HTTP service errors do not qualify as authorization denials. [Service observations](Phase12/Receipts/service-1.log)

## 17. Realtime and recovery

The module uses the existing personal invalidation channel and foreground reconciliation. Directory and status windows use CampusPages. Protected reads check the originating session. SQLite schema v4 isolates F08 and lifecycle operations by owner, generation and epoch. Receipt recovery uses the original operation and frozen input.

## 18. Flutter and backend results

Passing results include 138 Flutter tests, 39 embedded backend tests, two architecture checks, 12 Chromium SQLite scenarios, and debug builds for Android, Linux and Web. Flutter analysis reported zero issues. All 12 mentorship browser workflows and all 10 affected cross-module regressions passed. [Verification ledger](Phase12/Verification.md)

## 19. Migration verification

All 23 inherited migrations and Phase 12 migration 202612140001 retain their original hashes. Phase 12A adds 202612150001 for private mentorship reads following logout. The current chain contains 25 migrations.

| Check | Result | Command receipt |
|---|---|---|
| migrate | Passed | [Exit 0](Phase12/Receipts/migrate-20261215T032328Z.json) |
| clean-migrate | Passed | [Exit 0](Phase12/Receipts/clean-migrate-20261215T033212Z.json) |
| clean-health | Passed | [Exit 0](Phase12/Receipts/clean-health-20261215T033213Z.json) |
| rehearse | Passed | [Exit 0](Phase12/Receipts/rehearse-20261215T033248Z.json) |

## 20. Platform builds and runtime

| Check | Disposition | Evidence |
|---|---|---|
| web | Passed | [Exit 0](Phase12/Receipts/web-20261214T133824Z.json) |
| android | Passed | [Exit 0](Phase12/Receipts/android-20261214T133959Z.json) |
| linux | Passed | [Exit 0](Phase12/Receipts/linux-20261214T134039Z.json) |

The production Flutter entry runs in Chromium against local Auth, PostgREST, Edge and Realtime. CSS viewport sizes represent responsive browser layouts. Android and Linux build results establish compilation. Native-device execution, platform screen readers and hosted delivery require separate qualification.

## 21. Screenshot inventory

42 verified captures cover the documented scenarios. [Screenshot index](Phase12/Screenshot_Index.md)

| Check | Result | Command receipt |
|---|---|---|
| p12-directory | Passed | [Exit 0](Phase12/Receipts/p12-directory-20261214T093023Z.json) |
| p12-form | Passed | [Exit 0](Phase12/Receipts/p12-form-20261214T140423Z.json) |
| p12-lifecycle | Passed | [Exit 0](Phase12/Receipts/p12-lifecycle-20261214T140130Z.json) |
| p12-history | Passed | [Exit 0](Phase12/Receipts/p12-history-20261214T140152Z.json) |
| p12-reject | Passed | [Exit 0](Phase12/Receipts/p12-reject-20261215T032300Z.json) |
| p12-access | Passed | [Exit 0](Phase12/Receipts/p12-access-20261215T032317Z.json) |
| p12-unavailable | Passed | [Exit 0](Phase12/Receipts/p12-unavailable-20261214T140528Z.json) |
| p12-revoked | Passed | [Exit 0](Phase12/Receipts/p12-revoked-20261215T032425Z.json) |
| p12-notification | Passed | [Exit 0](Phase12/Receipts/p12-notification-20261214T140509Z.json) |
| p12-denied | Passed | [Exit 0](Phase12/Receipts/p12-denied-20261214T140501Z.json) |
| p12-recovery | Passed | [Exit 0](Phase12/Receipts/p12-recovery-20261215T032231Z.json) |
| p12-retry | Passed | [Exit 0](Phase12/Receipts/p12-retry-20261214T140518Z.json) |

## 22. Source and commands

The manifest hashes the working-tree inputs including uncommitted changes. The change list compares those bytes with the Phase 11D baseline. The ledger includes commands against the named disposable workspaces, the Flutter and Node checks, and rendered runs. [Source manifest](Phase12/Source.sha256) · [Changed source](Phase12/Changed_Source.md) · [Command ledger](Phase12/Verification.md)

## 23. Risk disposition

Local checks cover participant-only mentorship data, duplicate and competing commands, independent messaging grants, session revocation and frozen operation replay. A historical 503 interrupted a lifecycle browser run. Memory pressure and timeout messages were observed. Root cause and deployment-runtime reliability remain open. [Risk register](RISKS.md#phase-12-mentorship) · [Runtime diagnostics](Phase12/Receipts/lifecycle-diagnostics.json)

## 24. Remaining blockers

Production requires global R2 and remaining file-class acceptance, upstream PDF range efficiency, hosted file access and in-flight revocation, historical HTTP 500/503/504 investigation, deployment Realtime, legacy bearer-grant incident review and malware policy. Institutional catalog and CMS ownership assurance, OTP rate limits, trusted Admin inactivity, real Brevo delivery, evidence retention and deletion policy remain open. Physical devices, accessibility qualification, monitoring, backup/restore and release approval remain open. The five-request cap and seven-day cooldown are local defaults awaiting approval of production values.

## 25. Recommended local acceptance

**Recommend Phase 12 local acceptance for project-owner approval.** [Final acceptance](Phase12/Final_Acceptance.md)

## 26. Recommended Phase 13 scope

After an explicit owner decision, scope Phase 13 to the approved project collaboration requirements: project discovery, structured proposals and applications, membership decisions, and participant-only workspaces. Reuse current catalog, receipt and access controls. Phase 12 is the last implementation covered by this report.

## Amendment · 15 December 2026, Phase 12B

The preceding evidence describes the Phase 12A build. The owner subsequently approved three simultaneous Pending requests per Student and a 72-hour same-pair rejection cooldown. See the [amendment](Phase12B/Mentorship_Policy.md) and the [current local disposition](Phase12B/Completion_Report.md).

## Phase 12D registration acceptance · 16 December 2026

A committed CMS ID now receives HTTP 409 on public signup. A simultaneous first claim can still receive a provider HTTP 500 on the losing request. Independent database checks found one owner and no account or reservation for that applicant. The owner review is qualified by this response-code limitation. [Completion report](Phase12D/Completion_Report.md) · [Verification](Phase12D/Verification.md)
