# Academic catalog stewardship

## Authority and initial state

FR-118, BR-024 and Appendix F16 of SRS v1.3 govern this catalog. A new installation has zero academic entries. The university has supplied no approved catalog. Keep registration that requires current academic IDs closed until the institution approves enough data to complete a valid selection. A historical Alumni declaration enters the existing applicant review process.

| Source | Storage and reader behavior |
|---|---|
| Approved | An Active Admin activates a reviewed proposal in the institutional environment. Registration lists effectively active departments, programs and semesters. |
| Proposal | A08 creation or import stages inactive rows. Only authorized management reads expose proposals. |
| Historical label | Preserve its source collection, ID and original text in private lineage. A matching name alone confers no membership. |
| Synthetic | The guarded test loader explicitly enables fixture mode and inserts synthetic rows. Its approvals retain synthetic provenance. Ordinary app roles cannot enable fixture mode. |

## Import and review

1. Obtain the registrar-authorized list and its version or approval reference. Identify the office responsible for each category domain. Retain the approval evidence in its authorized institutional system.
2. Copy the [JSON template](catalog-import-template.json). Replace **every** placeholder name, code, sample identifier and ordinal. Assign each distinct entity a stable UUID. Reuse the same course UUID for every authorized offering. The sample records illustrate syntax only.
3. Order rows by dependency. A program references a department. A semester references a program and has a positive ordinal unique within that program. An offering references a semester and a course. Courses and departments have no parent. Each category uses exactly one of `resource`, `project`, `community` or `mentorship`. Names are required except for offerings, whose display name comes from the course. Code, description and display order are optional.
4. From A08 choose **Import records**, paste up to 500 records and enter a review reference. Validate the exact batch. Validation exercises PostgreSQL checks and rolls back the rows and events it created. Fix duplicate names or codes, out-of-order dependencies, invalid types and duplicate offerings at source. A changed batch requires fresh validation.
5. Stage the validated batch. The transaction commits all proposals together. A repeated import with the same UUID fails. Use the existing record's edit operation for corrections.
6. Review staged proposals in A08. Compare each reference, name, code and semester with the signed source. Activate parent records and courses before children and offerings. Each confirmation requires a reason. Successful activation in a production-configured database makes an approved record available for its permitted workflow.
7. To retire a record, deactivate it with a reason. Children keep their IDs and individual state. An inactive ancestor or course suppresses its descendants or offerings from new selections. Restore in dependency order. Confirm the original selection becomes available again.

A rename keeps the same UUID. Previously recorded display labels remain readable. The owner's correction form also reads the current catalog names and effective availability for the assignment. A changed parent relationship is a new relationship, requiring a reviewed proposal and any necessary individual reconciliation.

## Reconciliation and eligibility

The migration snapshots exact historical values, including case and punctuation, and does not infer academic UUIDs. It preserves the canonical Auth UUID, existing CMS reservation and historical announcement audience. Intake metadata from a historical Auth identity without a canonical account requires operator review. Resolve its identity and CMS holds before assigning a current academic chain. Preserve source evidence and use the same UUID.

For an active member, open **Profile → Edit profile → Request academic correction**. Choose a current department and program, and a compatible semester for a Student. Supply a reason. A08 **Assignment reviews** lets an Active Admin compare the recorded and requested details. Verify the evidence under the institution's approved procedure before accepting. The database checks the account version and active relationships at decision time, records the previous assignment and decision, and changes the account epoch. A stale request must be declined and submitted again. Declarations alone never verify enrollment, CMS ownership, or eligibility.

For Alumni who studied in a retired or unmapped program, select the historical option at registration and provide the recorded labels. Applicant corrections are limited to requested fields. An authorized registrar must decide policy for transfers, disputed credentials, semester progression and authority to approve future catalog changes.

## Publication and offline boundaries

Community, resource, mentorship and project command contracts still own their persisted payloads. Their legacy text fields, draft payloads, receipts and operation IDs keep their existing representation. The catalog offers typed lookups now. Relational publication requires the owning phase's trusted writer and migration. A listing or chip does not persist a category. SQL provides a domain-aware category check for those writers.

The catalog is read online. A failed request offers Retry and preserves the in-progress form. Staged or local choices cannot authorize a submission. A previously recorded inactive value remains readable and requires correction for new assignment. R1 still holds release of private community surfaces.

## Legacy source inventory

| Source | Treatment and owner |
|---|---|
| Accounts, profiles, pending applicants and Auth registration metadata | Preserve original academic fields. The registrar reconciles identities before reviewed assignment. |
| Department/community audience and categories | Existing labels stay readable. A department-bound command requires an explicit UUID and reviewed assignment. Phase 09 owns the complete reader and object policy. |
| Resources | The legacy writer still validates a text course and a 1–8 semester range. Phase 11 must replace that publication contract before using relational courses or terms outside its range. |
| Projects | Current category and project type remain legacy text with backend allowlists. Phase 13 owns publication and migration. |
| Mentorship | Existing requests use the legacy `topic` field. The original remains in its source record. The intake query reports it as unresolved. Phase 12 owns the binding. |
| Account SQLite drafts and frozen operations | Preserve local owner, epoch, operation ID and submitted payload. Never infer catalog identities by reading across accounts. |

An authorized operator can use the [read-only reconciliation query](Reconciliation.sql) to list exact labels from original snapshots and preserved source records. Keep output inside the authorized environment. A matching name is insufficient to approve a mapping.

## Review evidence

A new selection waits for an in-progress lifecycle change to finish. The validator then reads the committed catalog state. The real database test retires a synthetic semester while a second connection is selecting it, observes that connection waiting, and verifies rejection after the retirement commits. Referenced historical data stays readable.

Before opening institutional registration, verify that the fixture-mode table is empty, that public lookups return only approved records, and that an authorized source supports a complete Student selection. Keep a disposable database outside institutional backup and restore inputs. The reconciliation query enumerates distinct values found in baseline snapshots and surviving records. Use the private lineage row and catalog audit event to establish chronology before approving an individual mapping.
