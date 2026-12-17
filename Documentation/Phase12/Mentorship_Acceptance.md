# Mentorship acceptance

SRS v1.3 SHA-256 `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. Sections 3.5 and 6.2, Appendix F08, UC-06/07/08/22 and A13 govern this phase.

| Requirement | Screen or boundary | Required observation |
|---|---|---|
| FR-031, 032 | S09, S10 | Active Alumni only. Search permitted public fields and filter before cursor pagination. |
| FR-033, BR-006 | S15, F08 | Active Student selects available approved Alumni and a managed category. Subject, purpose and expected guidance are required. No optional field or numeric length appears in F08. |
| FR-034, 097 | S16, S17 | Receiving Alumni alone accepts/rejects Pending. Requesting Student alone cancels Pending. |
| FR-035, 113 | S16, S17 | Preserve six states and earlier requests. Either participant completes or ends Accepted. Compare revisions on each transition. |
| FR-036, 059, BR-007 | S30 authorization | Acceptance grants communication, including after completion/ending. Blocks and inactive accounts override both independent grant sources. |
| FR-037, 067 | Notification destination | Notify the other participant once per committed transition. Reauthorize destination, omit private text. |
| FR-038, 098 | S10, S15–S17 | Unavailable prevents new submissions. Maintain existing requests, unique active pair, configurable pending cap and rejection cooldown. |
| FR-019, 074, 118, 120 | Home, categories, access | Integrate counts and shortcuts, use managed categories and preserve isolation and receipt recovery. |

No extra capacity or scheduling requirement applies. Existing pending requests can be decided after availability changes. Existing block rules prohibit new requests/acceptance and communication. Participants retain their history and can decline, cancel, complete or end. Field bounds are technical input limits. Account-owned F08 drafts may retain the author's editable input. Other participants' details and relationship history stay server-side.

## Local permission and lifecycle evidence

| Actor or condition | Operation | Verified result | Evidence |
|---|---|---|---|
| Active Student, available Active Alumni | Submit F08 and replay the original receipt | One Pending row and one private notification. Replay returns the same relationship ID. | [Live suite](Receipts/service-1.log) |
| Anonymous, suspended or deactivated Student, pending Alumni, wrong role, self or supplied requester ID | Submit F08 | Auth, eligibility or validation denies each operation before creation. | [Live suite](Receipts/service-1.log) |
| Participant, outsider and Admin | Read private purpose and history | Both participants can read. Outsider and Admin get zero matching REST rows. Global discovery omits the private marker. | [Live suite](Receipts/service-1.log) |
| Participant and outsider | Change the projection through REST, or act for another pair | REST write returns 403 and the row stays Pending. The outsider receives a denial. | [Live suite](Receipts/service-1.log) |
| Two devices | Create twice, accept versus cancel, complete versus end, accept versus reject | Exactly one incompatible command commits. The other returns 409. Reusing an old revision also conflicts. | [Live suite](Receipts/service-1.log) |
| Participant with current access | Open a mentorship conversation before and after acceptance | Pending gives no grant. Accepted, Completed and Ended permit communication. A block overrides it. An independent accepted message request still permits its own conversation. | [Live suite](Receipts/service-1.log) |
| Revoked session | Read mentorship summary after logout | Live Auth rejects the request with 401 or 403. The test first reads successfully with a newly authenticated session. | [Live suite](Receipts/service-1.log) |

The verification ledger distinguishes isolated PostgreSQL tests, real local services and rendered browser checks. A timeout, service failure or recorded screenshot alone cannot establish an authorization result. [Verification ledger](Verification.md)

## Field and rate limits

The embedded tests reject whitespace-only subject, purpose and guidance, over-limit inputs, an unknown or retired category and an incorrect category domain. They also fill the current five pending slots with different mentors, reject a sixth request and then submit it after cancellation frees a slot. The cooldown test creates a new request after an earlier terminal relationship, rejects it and checks that immediate reapplication fails. The final boundary test accepted a 200-character subject and both 2,000-character narratives. It rejected reapplication one millisecond before the cooldown expired and accepted a new request at the expiry boundary. Both production values await owner approval. [Final focused receipt](Receipts/mentorship-embedded-20261215T033003Z.json)

## Current policy and participant actions

| Rule | Current enforcement | What the member sees |
|---|---|---|
| Subject | Flutter and Edge trim and require 1–200 characters. PostgreSQL also checks trimmed lengths on new rows. | Field counter and validation feedback. |
| Purpose and expected guidance | Required separately, each with a 2,000-character ceiling. These three text lengths are implementation bounds in the form, Edge validator and relational constraint. | Individual counters and a field-specific required message. |
| Pending cap | `MENTORSHIP_PENDING_LIMIT` in the Edge environment. Default 5, minimum 1. Counts every Pending row owned by the requesting Student across all mentors with no time window. Neither an Accepted relationship nor another Student uses one of these slots. | “Resolve a pending request before sending another.” Existing relationships still open from discovery. |
| Rejection cooldown | `MENTORSHIP_COOLDOWN_DAYS` in the Edge environment. Default 7, minimum 0. Starts at the latest Rejected transition for that same Student and mentor. The trusted server compares elapsed milliseconds. Reapplication becomes eligible at the boundary when other requirements are satisfied. | “Please wait before requesting this mentor again.” |
| Open pair | The unique partial index admits one Pending or Accepted relationship per Student and mentor. Eligibility, availability and blocks are rechecked on the trusted write. | “View my request” opens Pending. “View mentorship” opens Accepted, including when the mentor pauses new requests. |
| Terminal relationships | Cancelled, Completed and Ended release the open-pair constraint. Rejected also releases it and starts the pair cooldown. A subsequent valid request gets a new ID. | Terminal records remain in the participant workspace. Eligible viewers see “Request mentorship” again. |

The cap controls each Student's outstanding requests. The implementation imposes no five-mentee Alumni capacity. The SRS calls for configurable rate controls and gives no numerical defaults or F08 text lengths. The owner has not approved these technical values as institutional policy. Changing the form lengths would require a coordinated client, server and forward schema change. Flutter input counters, JavaScript UTF-16 string lengths and PostgreSQL character lengths can differ for some Unicode sequences. The backend remains authoritative on submission.

The private mentorship SELECT policy also checks live Auth-session membership after logout. Refreshing a formerly readable detail removed its protected fields, while a separately signed-in participant retained access. [Production-entry browser receipt](Receipts/p12-revoked-20261215T032425Z.json)

## Amendment · 15 December 2026, Phase 12B

The preceding evidence describes the Phase 12A build. The owner subsequently approved three simultaneous Pending requests per Student and a 72-hour same-pair rejection cooldown. See the [amendment](../Phase12B/Mentorship_Policy.md) and the [current local disposition](../Phase12B/Completion_Report.md).
