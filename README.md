# CampConnect

CampConnect serves Students and verified Alumni at Riphah International University, Sahiwal. Flutter clients use Supabase Auth, PostgreSQL, Storage, Realtime and a trusted `campus` Edge Function. The current database schedules announcement publication and expiry with pg_cron. Phase 01 establishes development contracts. Production release is on hold. [Progress](Documentation/PROGRESS.md) · [Release blockers](Documentation/RISKS.md)

## Development baseline

Use [SRS v1.3](Documentation/SRS/CampConnect_SRS_v1.3.docx), the [Phase 00 audit](Documentation/CampConnect_Phase_00_Project_Audit.md) and [agent instructions](AGENTS.md). Formal sign-off remains pending. The [product brief](Documentation/PRODUCT.md) distinguishes current direction from historical artifacts.

Phase 04 implements database-backed roles and session revocation on disposable local infrastructure. The completion report records test evidence and open release decisions. [Phase 04 report](Documentation/CampConnect_Phase_04_Completion_Report.md)

Phase 05 adds SQLite draft recovery, local bookmarks, a managed download inventory and receipt-backed creation of posts and projects. See the [device contract](Documentation/SQLITE.md) and [Phase 05 evidence](Documentation/CampConnect_Phase_05_Completion_Report.md).

## Documentation index

| Document | Use it for |
| --- | --- |
| [PRODUCT](Documentation/PRODUCT.md) | Scope, source hierarchy and historical material |
| [TRACEABILITY](Documentation/TRACEABILITY.md) | Functional and quality requirements, business rules and use cases |
| [SCREENS](Documentation/SCREENS.md) | Logical screens, navigation and creation forms |
| [DESIGN](Documentation/DESIGN.md) | Preliminary Flutter design contract |
| [ARCHITECTURE](Documentation/ARCHITECTURE.md) | Client, trusted service and local persistence boundaries |
| [DATABASE](Documentation/DATABASE.md) | Proposed domain entities, relationships and integrity rules |
| [MIGRATION](Documentation/MIGRATION.md) | Preservation, compatibility, reconciliation and rollback |
| [SECURITY](Documentation/SECURITY.md) | Role/status matrix, private files, evidence and revocation |
| [SQLITE](Documentation/SQLITE.md) | Local schema, retry protocol and platform spike |
| [TESTING](Documentation/TESTING.md) | Acceptance cases, test boundaries and verification evidence |
| [DEPLOYMENT](Documentation/DEPLOYMENT.md) | Environments, operations, release and recovery |
| [ROADMAP](Documentation/ROADMAP.md) | Phases 00–19, entry conditions and approval gates |
| [DECISIONS](Documentation/DECISIONS.md) | Confirmed stakeholder decisions and all Appendix B issues |
| [RISKS](Documentation/RISKS.md) | Twelve open audit findings and closure evidence |
| [PROGRESS](Documentation/PROGRESS.md) | Current phase, latest test evidence and next authorization |
| [CHANGELOG](Documentation/CHANGELOG.md) | Record of documentation and approved baseline changes |
| [CampConnect_Phase_01_Completion_Report](Documentation/CampConnect_Phase_01_Completion_Report.md) | Phase 01 handoff and validation results |
| [Phase 03 environment report](Documentation/CampConnect_Phase_03_Completion_Report.md) | Executed checks, build results, known failures and remaining gates |
| [Phase 02 architecture review](Documentation/CampConnect_Phase_02_Completion_Report.md) | Current design handoff, limitations and owner decisions |
| [Data dictionary](Documentation/Phase02/DICTIONARY.md) and [ERDs](Documentation/Phase02/DIAGRAMS.md) | Proposed relational tables, integrity constraints and trust boundaries |
| [Permissions](Documentation/Phase02/PERMISSIONS.md), [transitions](Documentation/Phase02/LIFECYCLES.md) and [acceptance cases](Documentation/Phase02/ACCEPTANCE.md) | Row, file and command security and future evidence |

## Local development reference

Use the [Phase 03 runbook](Documentation/DEPLOYMENT.md#phase-03-local-runbook) to install locked dependencies, prepare a fresh unlinked workdir, start the local Supabase stack and generate the Flutter environment file. Compile with `--dart-define-from-file` pointing to that environment. Development and test accept only the explicit loopback API or Android emulator host alias. Missing or mismatched configuration displays a setup message before any backend request.

The local regression suite, Mailpit OTP checks, fixture provisioning, migration verification and database/object restore rehearsal use the generated disposable stack name. The [test commands](Documentation/TESTING.md#phase-03-test-commands) distinguish embedded tests, real integrations and SRS release gates. The legacy membership and file rules are still subject to the three P0 findings.

The current photo composer accepts up to five JPEG, PNG or WebP images at 5 MiB each. These are legacy implementation settings. Deployments that introduce the existing photo feature must pair its migration with the compatible Edge revision. Community authorization remains an open release blocker. Academic resources have a separate **10,000,000-byte** limit and require private file storage.

## Verification reference

The existing commands are `flutter analyze`, `flutter test` and `npm test --prefix supabase` after dependencies are prepared. Embedded PostgreSQL tests exercise application handlers and selected policies, using stand-ins for Auth and Realtime. See [testing](Documentation/TESTING.md) for results, contradictions and acceptance gates. Hosted setup, deployment and privileged provisioning require the environment owner's approval.

Production visual and responsive navigation decisions are in the [Phase 06B report](Documentation/CampConnect_Phase_06B_Completion_Report.md). The two design previews remain available through `lib/main_preview06a.dart` and `lib/main_preview06a1.dart`.

The [Phase 07 account and privacy report](Documentation/CampConnect_Phase_07_Completion_Report.md) includes the guarded local verification commands, screenshots and remaining release gates.

For academic catalog setup and A08 verification, see the [Phase 08 report](Documentation/CampConnect_Phase_08_Completion_Report.md) and [stewardship guide](Documentation/Phase08/Catalog_operations.md).
