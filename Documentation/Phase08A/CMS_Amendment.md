# CMS-01 · Controlled registration amendment

**Approved by the project owner for Phase 08.1.** This amendment resolves CMS syntax for S02/F01/F02 under FR-001, FR-003, FR-007 and FR-092. FR-087 and the existing claim-release rules still govern reassignment. The historical SRS v1.3 checksum is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`.

| Component | Approved meaning | Source of authority |
|---|---|---|
| Session | Original admission cohort, encoded as F or S followed by two year digits | Admin-managed admission session, stable ID, full admission year and code |
| Course | Original degree program's uppercase CMS code | Explicit protected catalog field on the selected degree program |
| Number | Exactly four ASCII digits, including leading zeros and 0000 | User-entered text checked by PostgreSQL |
| Complete claim | SESSION-COURSE-NUMBER | Reconstructed in the reservation transaction; unique across roles |

F24-BSSE-0044 and S25-BSCS-0123 are examples of the approved grammar. Deployment requires an independently approved session and program list. The examples supply no institutional curriculum or degree duration.

The registrar can stage a session with kind `session`, `name`, `code` and numeric `admissionYear`. The code and year suffix must agree. Use the existing A08 review, reason and activation workflow. A degree has a distinct `cmsCode` containing uppercase letters/digits. Its descriptive catalog code may have different punctuation or no value. Verify the mapping explicitly. A degree with no assigned CMS code cannot be used for a new claim. Admission sessions retain their identity when the display label changes. Retire an incorrect cohort and create a reviewed replacement.

Student registration uses available catalog values. Alumni select their original cohort and degree. Historical mode also exposes previously approved retired records and collects the original labels for review. When the original program code has never been approved, catalog stewardship must resolve it before a canonical reservation can be made. Public registration cannot invent a university code.

Changing semester, program, email, account category or profile never recalculates an existing claim. The private origin records the original session/program identifiers, code spellings and four digits. Existing claims retain their original owners, text and release history. Authorized operators may inspect the private reconciliation view. Only syntactic classification is inferred from old claims; registration origin IDs are never guessed from labels or strings.

**Open institutional gate.** The owner approved format. The registrar must supply institutional data and an independent means to resolve ownership disputes. Neither successful formatting nor mailbox verification proves enrollment or ownership.

## Existing records and correction

Use the original private claim and canonical Auth UUID during reconciliation. Held records in identity lineage may lack a usable CMS reservation. Use the [operator reconciliation query](Reconciliation.sql) to inspect those holds alongside the CMS reconciliation view and resolve them through the existing operator process. Do not materialize a new claim from a guessed program, year or number.

In historical Alumni registration the recorded degree and department text may differ from the approved code's current display labels. That discrepancy is retained for applicant review. The structured claim always uses the explicitly selected degree's code and the original admission session.

## Registrar intake example

In an authorized import batch, put a session row and a degree row under separate stable UUIDs. Use the Phase 08 import procedure, validate the batch, inspect its staged proposals, then activate with an approval reference. The following example is illustrative and cannot establish approved university data.

```json
[
  {"id":"00000000-0000-4000-9100-000000000001","kind":"session","name":"Example fall cohort","code":"F24","admissionYear":2024},
  {"id":"00000000-0000-4000-9100-000000000002","kind":"department","name":"Example department"},
  {"id":"00000000-0000-4000-9100-000000000003","kind":"program","parentId":"00000000-0000-4000-9100-000000000002","name":"Example program","cmsCode":"EXAMPLE"}
]
```
