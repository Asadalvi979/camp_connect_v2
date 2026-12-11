# CampConnect Phase 02 completion report

11 December 2026 · Riphah International University, Sahiwal · Architecture submitted for project-owner review

## 1. Executive summary

The design replaces the shared JSONB record store incrementally, starting with the boundaries that determine who may read a row, retrieve a file or change a role. PostgreSQL owns shared rights and content. SQLite owns per-device drafts, bookmarks, operation records and download inventory. The proposal covers 45 application tables, 16 structured forms and 30 future acceptance cases.

Phase 01 was accepted for architecture planning. Formal institutional and supervisor sign-off is pending. **Production release remains blocked by R1, R2 and R3.** The design gives each a verification gate. This handoff contains documentation and diagrams only. [Progress](PROGRESS.md) · [Risk register](RISKS.md)

## 2. Current versus target architecture

| Boundary | Repository evidence today | Proposed design |
|---|---|---|
| Client | AccountFlow and CampusWorkspace select routes; native Admin denial in both; dynamic map access via CampusStore. | Keep Flutter, local presentation state and Navigator. Use typed session, repository and result objects. All supported platforms use the same active role gate. |
| Data | campus_records uses (collection,id) and JSONB, a SELECT policy, trusted transactional writes, scheduled announcements and event invalidations. | Constrained domain tables, authorized projections with stable pagination, versioned commands, outbox and explicit transaction ownership. |
| Privacy | Current community row/photo checks differ. Academic resources store external Drive links. | One community decision for rows/files/events; private verified resource objects; independent report evidence with no original private-thread access for Admin. |
| Recovery | Home/draft caches are in memory and cloud saves are per account. | UID-scoped SQLite and file inventory, frozen operation inputs and server receipts with explicit replay. |

[Architecture and source paths](ARCHITECTURE.md) · [Current database diagram](Phase02/diagrams/current.mmd) · [System diagram](Phase02/diagrams/system.mmd)

## 3. Retain, refactor and replace decisions

Retain Auth, the named Edge dispatcher, serializable PostgreSQL transactions, working replay patterns, chronological message ordering, scheduled publication and the backend regression harness. Refactor session routing, native Admin gates, query windows, error contracts, event scope, retry classification, upload authorization and recovery handling. Replace the JSONB authority one domain at a time after parity. Replace Drive publication with private verified files. Preserve historic records and non-SRS legacy features behind restricted compatibility or reviewed quarantine. [Component decisions with evidence](ARCHITECTURE.md#phase-02-design-for-review)

## 4. Relational schema inventory

| Domain | Tables | Authority |
|---|---:|---|
| identity | 9 | accounts, cms_claims, profiles, student_academics, alumni_details, consents, reviews, review_events, follows |
| catalog | 6 | departments, programs, semesters, courses, offerings, categories |
| community | 6 | communities, memberships, suggestions, posts, comments, reactions |
| resources | 1 | resources |
| mentorship | 2 | mentorships, mentorship_history |
| project | 4 | projects, applications, team_members, project_messages |
| messaging | 6 | conversations, participants, message_requests, messages, message_hides, blocks |
| broadcast | 5 | announcements, announcement_cohort, announcement_interactions, events, notifications |
| moderation | 3 | reports, case_evidence, audit_entries |
| files | 1 | files |
| operations | 2 | operations, migration_items |

Supabase auth.users is an external identity dependency. One authoritative table represents a mentorship request and its resulting relationship; a separate history and durable conversation grant preserve the acceptance fact. Typed file parents share one version/validation lifecycle. Academic offerings bind resource classification to a valid course, semester, program and department. Member roles, visibility and private-file entitlement remain independent concepts. [Database contract](DATABASE.md)

## 5. ERD and data dictionary locations

[Column-level data dictionary](Phase02/DICTIONARY.md) · [Complete relational ERD](Phase02/diagrams/target.mmd) · [Diagram index and 11 domain views](Phase02/DIAGRAMS.md) · [Interactive academic catalog ERD](Phase02/diagrams/academic.html) · [Appendix F field crosswalk](Phase02/FORMS.md)

The full ERD emphasizes FK structure. Domain views identify the child columns. The dictionary supplies PostgreSQL types, defaults, nullability, PKs, FKs, checks, uniqueness, indexes, retention, authority and migration sources. Conditional cardinality and cross-row invariants are stated alongside each table.

## 6. Identity and authorization model

Use Student, Alumni and Admin only. Check current role, account status and revocation epoch after identifying the Auth UID. Validate Student addresses against the exact approved domain, reserve the normalized CMS ID atomically and require verified mailbox access. OTP cannot independently prove CMS ownership or enrollment. Restrict unapproved Alumni to their own status, requested corrections and private evidence. A graduation case requires personal-email OTP and reviewer approval. Only trusted provisioning grants Admin, and no platform-specific member route can confer Admin access. [Identity and enforcement](SECURITY.md) · [State transitions](Phase02/LIFECYCLES.md)

## 7. RLS and private-file design

Deny raw client table mutations and grant only named, row- and column-limited reads or commands. Scope each privileged function's owner, execution rights, actor validation and search path. Evaluate community audience separately from privacy and require joined membership for content. A report gives an assigned reviewer access to its submitted evidence and case metadata only. Each object has an owner, verified version and typed parent. Judge type by parsed content and measured byte count. For academic files accept PDF, DOCX, PPTX or XLSX up to **10,000,000 bytes inclusive**. Recheck entitlement for preview/download; an already-issued bearer URL or exported file has residual exposure. [Table matrix](Phase02/PERMISSIONS.md) · [File policies](Phase02/FILE_ACCESS.md)

## 8. Lifecycle and transaction design

Version-guarded commands commit domain state, deduplication receipt, applicable audit entry and notification event atomically. Creator occupancy and final-seat admission share one project lock. Single-introduction requests and directional blocks serialize on the canonical pair. Closing mentorship retains its chat grant; blocking suspends new contact while permitted history remains. Device acknowledgements establish delivery and read progress. A server-timed global tombstone revokes ordinary files, and a separately held report copy survives. [Transition and messaging specification](Phase02/LIFECYCLES.md)

## 9. Query and indexing plan

Filter eligible posts and announcements before merging Home and ordering on time, item kind and ID. Use scoped keyset reads for directories, resources, projects, conversations, messages, notifications and review queues. Limit eager joins to returned parents. The proposed 3,000-member/300-concurrent scale, index candidates and NFR-001 latency criterion require measurement under the defined workload. [Query and measurement plan](Phase02/QUERIES.md)

## 10. SQLite design

A UID-scoped store contains draft revisions and ordered media, bookmarks, versioned download inventory, one-time operation IDs and migration state. File bytes reside in owner-specific app storage. Persist draft and submission before sending; recover an uncertain operation by matching the server receipt. On account change fence workers and purge outgoing managed state. Android, each candidate desktop OS and each proposed browser need separate persistence and failure evidence, with iOS subject to target selection. Adapter selection remains open. [Local schema and spike](SQLITE.md)

## 11. Migration ordering and rollback strategy

Verify database, identity and object restore; inventory and hash sources; map identity/catalogs first, then memberships, content, teams, grants, ordered messages, files, cases and recipient state. Keep an explicit disposition for unknown fields and rows. Narrow historical Student audiences must not expand. Preserve Drive metadata for rights-holder re-upload and cloud saves for a reviewed same-owner import. Fence a single writer, reconcile the snapshot and all acknowledged deltas, test actor-level parity and obtain sign-off before cutover. Rollback fences again and replays acknowledged changes once to a compatible safe path. [Field map, ordering and recovery gates](MIGRATION.md)

## 12. P0 and P1 remediation designs

| Risk | Proposed remedy and closure gate |
|---|---|
| R1 · P0 | Authoritative community predicates on rows, photos, feed and events; A06–A08/A20/A28 including live revocation. |
| R2 · P0 | Staged, validated private academic files and visibility-preserving review; A09–A11/A28 on real Storage. |
| R3 · P0 | Canonical trusted identity and all-platform Admin; A01–A04/A30 with native and web clients. |
| R4/R5 · P1 | Local recovery plus trusted identity/evidence; A01/A04/A05/A23/A24 with approved policies. |
| R6/R9 · P1 | Scoped retained evidence, private workspaces, FK integrity and concurrency; A12–A22/A26. |
| R7 · P1 | Isolated environments, recovery, signing and operational ownership; staging restore and acknowledged-write reconciliation. |

All twelve risks retain their audit severities. If a hosted environment serves real users, separately authorize containment of the affected surfaces. Hosted state is unknown. [Risk register and closure evidence](RISKS.md)

## 13. Acceptance test coverage

A01–A30 specify test level, SRS IDs, setup and required outcome. They cover direct database denials, field privacy, OTP and CMS contention, audience × privacy, file boundaries and invalid content, account revocation, participant-only history, block/unblock, deletion-window boundaries, receipt ordering, reporter anonymity from ordinary users, atomic seat contention, migration replay and SQLite recovery on switch/restart. These cases are planned. The latest runtime evidence remains the Phase 00 embedded backend result: 13 test files passed. Flutter and real service behavior remain unverified here. [Acceptance matrix](Phase02/ACCEPTANCE.md) · [Traceability](TRACEABILITY.md)

## 14. Decisions requiring owner approval

Before architecture sign-off, decide academic catalog cardinality, private group discovery metadata, reviewer capability/assignment, claim and evidence retention boundaries, exact 24-hour equality and handling narrow historical cohorts. Before affected implementation, settle CMS normalization/verification, evidence and reviewers, rate/OTP settings, file limits outside academic resources, local persistence choice and platform spike scope. Before release, approve retention/purging, operating targets, exact supported platforms, load, funding, operational ownership and backup/restore objectives. These are recorded as alternatives or proposed defaults, with owners and gates. [All Appendix B decisions](DECISIONS.md)

## 15. Documentation validation results

The final local structural checks on 11 December 2026 cross-reference **45 tables, 386 columns, 103 foreign keys, 45 permission rows, 16 Appendix F forms and 30 planned acceptance cases**. Each domain ERD agrees with the full graph for its child tables. The academic catalog's Archify source and rendered HTML passed the renderer's artifact checks. Mermaid files were checked structurally; their rendered layouts have not been visually reviewed. Required report headings, local links, SRS IDs and historic file digests were checked. No runtime, security-policy, latency or restore result follows from these document checks.

## 16. Commands executed and actual results

| Local command or inspection | Actual result |
|---|---|
| `pwd`, `ls`, `rg --files`, targeted `rg -n`, `cat`, `head`, `tail`, `sed -n`, `wc -l` | Located the brief, baseline reports, skills, SRS, legacy ERD, frontend, Edge code, migrations and test harness; read design context and scoped source excerpts. |
| `git status --short --branch`, `git rev-parse HEAD`, Git diff/stat/index queries | main at 3f635c607f5235803fb1e2ea0d2b34160430926f. README was the only tracked modification at entry. Phase 01 docs were already untracked. No staged files. |
| Local comparison of `git show HEAD:README.md` with workspace README, extracting headings and setup-command presence | Identified missing package preparation, isolated stack startup and optional database-connection guidance. Restored those local references. Sensitive historical values excluded from output. |
| Read-only Python ZIP/XML and SHA-256 inspection; `sha256sum` on SRS, audit and Phase 01 report | SRS digest matches recorded baseline, 35 document tables inspected. Phase 00 and Phase 01 artifacts retained byte-for-byte. Hashes below. |
| Local tool discovery with `command -v` and a search of the installed Archify tree | Node available; no dot or mmdc on PATH. One candidate Archify guide path did not exist. Located and inspected the installed renderer README, native example and renderer entry point. |
| Documentation patches and local Python document edits | Updated existing Markdown, created design specifications, diagram sources and this handoff. No operational commands from the README were executed. |
| `node …/archify/renderers/erd/render-erd.mjs Documentation/Phase02/diagrams/academic.erd.json Documentation/Phase02/diagrams/academic.html` | Local renderer completed and wrote the self-contained academic ERD. |
| `node …/archify/scripts/check-render-output.mjs Documentation/Phase02/diagrams/academic.html` | Returned ok=true, including single SVG, finite geometry, routing and readability checks. |
| Local Python documentation validator, `git diff --check`, `git diff --cached --name-only` | The first scope pass flagged an untracked editor lock. After identifying it separately, schema/edge/ACL/form/case/link and scope checks passed. Git reported no whitespace errors in tracked changes and no staged paths. |

Baseline SHA-256 digests:

- SRS v1.3: `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`
- Phase 00 report: `af588a6ab30334fd0a711e32e345575238ec05c0299cd52a13669c1ec5feee85`
- Phase 01 report: `8f0b684d84ac2f98693275f6f8f31f893d1b0893a30f70f617515eb6f086af6c`

## 17. Changed files and Git status

Updated README and the existing ARCHITECTURE, DATABASE, SECURITY, MIGRATION, SQLITE, TESTING, TRACEABILITY, DECISIONS, RISKS, ROADMAP, PROGRESS and CHANGELOG documents. Added this report and Phase02/ containing eight design documents, 18 Mermaid sources, the editable Archify catalog source and its local HTML rendering. Git shows the tracked README modification and untracked documentation, including earlier Phase 01 work. Application code, dependencies, migrations, platform files and Git index have no changes from this phase. During final validation Git also listed an untracked editor lock for DESIGN.md. It was left in place. DESIGN.md still matches its entry checksum. No commit or push. [Documentation index](../README.md)

## 18. Remaining blockers

Formal sign-off, institutional identity and academic rules, privacy/retention settings, reviewer and infrastructure ownership, exact platform/adapter evidence and hosted configuration remain outstanding. Production row counts, actual object integrity and historical cohort reconstruction require a separately authorized inventory. A missing historical fact stays quarantined. All P0 issues remain release blockers pending implemented controls and evidence. [Decision register](DECISIONS.md) · [Risk register](RISKS.md)

## 19. Recommended Phase 03 scope

After owner review and separate authorization, establish an isolated local environment with explicit endpoint/key pairing, synthetic roles and fixtures, a reproducible CI harness and baseline checks for Auth, PostgreSQL/RLS, Storage and Realtime. Prove a test account cannot reach hosted services via defaults and rehearse restore with object bytes. Record exact environment and supported test targets. The next gate is owner acceptance of isolation and baseline evidence. Phase 03 has not started. [Roadmap](ROADMAP.md)
