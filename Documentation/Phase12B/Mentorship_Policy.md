# Mentorship policy amendment · 15 December 2026

> Complete a focused mentorship UI and accessibility refinement before Phase 13. Mentorship policy: 3 pending requests per Student; 3-day rejection cooldown for the same mentor. Preserve current structured field limits.

The project owner approved these values for CampConnect. SRS v1.3 FR-098 requires configurable controls. FR-033–038, FR-097, FR-113, BR-006/007, S09/S10/S15–S17 and F08 govern eligibility, decisions, history and messaging. The historical SRS SHA-256 is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. Institutional endorsement is a separate decision.

| Condition | Trusted behavior |
|---|---|
| Student has 0, 1 or 2 Pending | An otherwise eligible request can occupy the next slot. The third succeeds. |
| Student has 3 or more Pending | A fourth request to another mentor returns HTTP 429. Existing requests stay intact. A Student already above the cap must reach two Pending before sending another. |
| Accept, reject or cancel | Each decision releases a Pending slot. Acceptance retains the unique open pair. Another Student's requests and Accepted mentorships do not consume this Student's slots. Alumni have no maximum active mentee count. |
| Rejected pair | The most recent authoritative rejection time starts a rolling 259,200,000-millisecond wait for that pair. At exactly 72 hours the time restriction expires. Other independent eligibility checks still apply. |
| Cancelled, Completed or Ended | No additional wait. A later valid submission gets its own ID and retains the earlier history. Accepted, Completed and Ended continue to grant eligible participants communication, subject to blocks. |
| F08 | Active Alumni, managed category, required subject up to 200, purpose and expected guidance each up to 2,000. Existing validation and database constraints apply. Character counters can differ for complex Unicode sequences across Flutter, JavaScript and PostgreSQL. |

The Edge handler reads `MENTORSHIP_PENDING_LIMIT` and `MENTORSHIP_COOLDOWN_DAYS` with defaults of 3 each. It calculates the restriction for both discovery and submission. Pair uniqueness, account eligibility, availability, blocks and revision checks also apply during the transaction. Receipt reconciliation returns the same entity on retry. The form returns this confirmed ID to its caller. A fresh eligibility read precedes opening another editor from a card. The database migration chain stays at 25 files. No existing rejection timestamp or relationship requires conversion. [Implementation](../../supabase/functions/campus/mentorship.mjs) · [Execution evidence](Verification.md)
