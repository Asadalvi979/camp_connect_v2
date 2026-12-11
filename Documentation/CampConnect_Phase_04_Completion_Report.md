# CampConnect Phase 04 completion report

11 December 2026 · Riphah International University, Sahiwal · Local engineering qualification

## 1. Executive summary

**The identity foundation is implemented and locally exercised. Production release remains on hold.** PostgreSQL now owns role, lifecycle state, CMS ownership and session revocation. A legitimate Active Admin reached the existing dashboard in Linux and Chrome. A participant who was suspended lost protected API and file access using the session issued before suspension.

| Disposition | Evidence or outstanding gate |
|---|---|
| Passed | Canonical registration, atomic CMS reservation, applicant isolation, assigned Alumni review, versioned decisions, operator provisioning, revocation, legacy-data rehearsal and Flutter routing. |
| Failed | The independent R1 release gate still permits six prohibited community row/object reads. |
| Blocked | R2 managed academic-file acceptance, institutional CMS assurance, evidence policy, approved consent texts and production operator/session policy. |
| Deferred | Graduation finalization, private evidence upload, full structured forms, persistent device cleanup and unrelated domain changes. |
| Not run | Hosted Supabase, Brevo delivery, remote CI, signed releases, Android device UI, iOS, macOS and Windows. |

## 2. Starting baseline and Git status

The project owner accepted Phases 00–03 for this work. The designated SRS v1.3 SHA-256 matched `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. Phase 03 recorded 30 Flutter tests, 13 embedded suites, real local services, recovery and three debug builds. Its R3 identity gate and six R1 denials failed. [SRS](SRS/CampConnect_SRS_v1.3.docx) · [Phase 03 report](CampConnect_Phase_03_Completion_Report.md)

At entry, `main...origin/main` pointed to `3f635c6`. The index was empty. Seven previously modified tracked files included README, ignore rules, the Flutter backend and entry point, and the Supabase demo and package files. Earlier phase reports, the SRS, project guidance, CI, configuration, tooling, integration fixtures and tests were untracked. During verification the shared repository advanced independently to `fcdd03d`, whose parent is the starting revision. The newer commit includes work that was previously untracked. This task issued no commit, push, stash, reset, checkout or deployment. The three historical migration files match the starting revision byte-for-byte.

## 3. Implemented identity architecture

Auth verifies credentials and mailbox ownership. A private account row keyed by Auth UUID supplies current role, status, lifecycle revision and authorization epoch. Auth metadata may supply untrusted registration input. Sensitive fields are validated and derived by the database. The Edge dispatcher validates the bearer with Auth and holds the account lock across the authorized command transaction. Existing feature handlers and Flutter readers use the guarded compatibility projection. [Architecture](ARCHITECTURE.md) · [Dispatcher](../supabase/functions/campus/database.mjs)

## 4. Database tables, constraints and migrations

`202612110001_identity.sql` adds five private relations. Client roles receive no direct table grants. All five tables have RLS enabled.

| Relation | Purpose and enforced constraint |
|---|---|
| `accounts` | Auth UUID primary/foreign key, checked role and state, verified address, reviewer FK, timestamps, revision, authorization epoch and revocation cutoff. |
| `cms_claims` | Owner FK, one open claim per owner and identifier, case-collision prevention, release actor/time/reason and retained history. |
| `consents` | Unique account and version pair for Terms and Guidelines, with database acceptance time. |
| `identity_events` | Actor, subject, action, previous/resulting state, revision, time and reason. |
| `identity_lineage` | Original record, mapping disposition and hold reason keyed by legacy collection and ID. |

Reviewer assignment and requested fields share the account row so revision checks and transitions commit together. Existing domain records keep their keys. Dedicated evidence, graduation, academic and outbox entities remain proposed. Client-readable session access returns a bounded decision. Private privileged functions use a fixed search path and restricted execution privileges. [Migration](../supabase/migrations/202612110001_identity.sql) · [Data dictionary update](DATABASE.md)

## 5. Canonical role migration

Student, Alumni and Admin are the authoritative roles. Junior and Senior historical Student accounts map to Student while retaining semester. Restricted original cohort data preserves the scope of old announcements for both reads and delivery. Registration, directory filters, messaging, mentorship, recommendations, audience selection, routing and fixtures were updated. Current mentorship eligibility requires an eligible Alumni provider. Existing relationship IDs and accepted chat grants survive migration. Unknown roles, conflicting claims and unsupported Alumni approvals enter review. Privileged historical metadata alone cannot create an Active Admin.

## 6. Account status transitions

| Current state | Actor and permitted next action |
|---|---|
| Pending Email Verification | Auth confirms the bound mailbox. A Student with a held claim and consent activates. Alumni enters Pending Admin Review. |
| Pending Admin Review | Active assigned reviewer requests named corrections, rejects with a reason, or approves with a review reference. |
| Needs Information | The applicant supplies the requested degree/year fields. The transaction returns the application to review. |
| Rejected | An authorized assigned reviewer can reopen review with a reason. The CMS claim stays held until a separate authorized release. |
| Active | An eligible Admin can suspend or deactivate a member. An operator controls Admin state. |
| Suspended / Deactivated | Reactivation checks prior active status, the current claim and the confirmed bound address. Login alone cannot restore access. |

Interactive decisions require the expected revision. Competing or repeated stale decisions fail. Changes to the private authority, compatibility projection, review history and recipient-safe status updates share a transaction. Auth-created transitions use the authoritative mailbox event. A changed bound email suspends access for reconciliation. An existing Student keeps the same UUID. Graduation privileges remain unavailable until personal-email verification and approved graduation review can be completed together.

## 7. CMS reservation and concurrency results

Two independent authenticated requests contended for the same identifier with different outer spacing. One received HTTP 200 and the other HTTP 409. The winner retried successfully, and the ledger contained one open owner. Database constraints also reject an open ASCII-case variant. Existing spelling, punctuation and internal characters are retained.

Rejection, suspension and deactivation preserve the claim. Reassignment requires a distinct audited release. A rejected applicant could not release their own identifier. An Admin released it, a new owner obtained it, and the original ownership and release actor remained visible to the trusted verifier. For a suspended account the test denied release without a fraud-review reference, then verified the recorded actor and reference after authorized release. The registrar still needs to approve the actual CMS format and independent ownership procedure. [Service assertions](../supabase/integration/phase04.mjs)

## 8. Alumni approval and applicant isolation

A confirmed Alumni applicant received Pending Admin Review. Their own status was readable, while directories, communities, resources, projects, conversations and another user's notifications were inaccessible. Other Admins saw the minimal queue entry and could not inspect the private applicant row until assignment. The assigned reviewer requested a specific field. Additional fields, protected inputs, self-approval and stale decisions were rejected. An authorized resubmission and approval activated the applicant. Phase 07 must implement private evidence submission, reviewer evidence access and retention once institutional policy is available. The approval reference in the test represents synthetic review.

## 9. Trusted Admin provisioning

The restricted database procedure `campus_private.operator_admin` takes a verified Auth UUID, proposed state, expected version and reason. It checks existing identity, records the database login as actor, and creates an internally consistent role and state. Public registration and ordinary client roles lack the operator grant. The tests provisioned only disposable synthetic users. Deployment still requires individually attributable operators, database privilege review, recovery procedures and sign-off on privileged session settings. [Security contract](SECURITY.md)

## 10. Cross-platform Admin routing

Flutter no longer derives Admin authority from the operating system or Auth metadata. The identity gate routes an Active Admin to the existing Admin workspace. Student and Alumni route to member workflows. Unknown, missing and restricted identities have limited or denied destinations. A widget test pushed a private page, suspended the account and observed that the page disappeared. Linux and Chrome restored a real synthetic Admin session to the dashboard. A runtime inspection exposed an undercount of unassigned reviews. The dashboard now reads the restricted queue and counts only Student and Alumni members. [Flutter gate](../lib/features/identity_gate.dart) · [Linux dashboard capture](Phase04/linux-admin.png)

## 11. RLS and trusted-function authorization

The client can read its own identity and a current-state decision. General member cards use an allowlist that suppresses unsafe profile shapes. Unassigned reviewers cannot fetch private applicant records. Status/version, role, reviewer, claim ownership and authoritative timestamps are outside ordinary update permissions. Public role manipulation, raw writes and direct privileged execution were denied. Direct queries under the Admin session returned no messages or project discussions for the unrelated synthetic participant fixtures. Member commands still require their domain-specific permissions. R1 community entitlement within the Active member population remains open.

## 12. Session and status revocation

Using the pre-suspension token, real REST reads returned no protected rows, Edge reads and writes were denied, new private-object requests failed and the members Realtime topic rejected a new subscription. After authorized reactivation, the old token and a refreshed token for the same Auth session still failed. A new sign-in restored eligible access. A deactivated member and a suspended Admin also failed protected commands.

The database checks current status and the Auth session creation time against the revocation cutoff. Flutter cancels or replaces the workspace when its account stream changes, and invalidates protected routes. A missed broadcast waits for the next successful authorized read or periodic refetch. Existing sockets may still receive empty change signals. Removal of already delivered bytes, exported files and unexpired bearer links is outside that mechanism. Immediate transport disconnection of an already open socket and persistent SQLite cleanup remain unverified. [Realtime authorization](https://supabase.com/docs/guides/realtime/authorization)

## 13. Legacy-data preservation and reconciliation

On a separately named historical stack, seven synthetic legacy member accounts were present before migration. Two Student cohorts and one Alumni with attributable historical approval mapped to their original UUIDs and CMS claims. Four accounts were held, covering an unknown role, both sides of an ambiguous claim, and an Alumni record without approval evidence. Nine relationship, announcement and audit records compared equal. The fixture covered chat participants, a message, block and read state, project team, membership, accepted mentorship/chat grant, report evidence, historical announcement and audit records.

An intentional pre-commit rollback removed the new schema and restored the original cohort spelling. A subsequent CLI migration committed successfully. Reconciliation reran without duplicate identities, claims or import events and retained an acknowledged profile edit. After a real cutover with new writes, freeze writes and reconcile/replay or forward-repair before restoring service. The local rehearsal gives no authority to rewind a live system. [Rehearsal](../supabase/integration/rehearse.mjs) · [Recovery procedure](MIGRATION.md)

## 14. Authentication policy enforcement

| Provisional development setting | Evidence |
|---|---|
| Six numeric digits and 300-second validity | Mailpit delivered a numeric OTP. Correct and invalid codes exercised. Verification after the configured window returned the Auth expiry error. |
| 60 seconds between sends | Configured for local Auth. Immediate resend returned 429. The exact boundary at second 60 was not timed. |
| Eight-character minimum | Auth rejected a seven-character password. Compliant test passwords succeeded. |
| Five attempts per challenge | **Blocked.** General Auth rate limits and wrong-code rejection do not demonstrate this challenge-scoped limit. |
| 15-minute Admin inactivity | **Blocked.** Current-status fencing handles suspension. The application lacks a verified trusted, role-specific inactivity cutoff across REST, Edge and file access. |

Mailpit received all test mail locally. Production Brevo, final policy texts, historical reconsent and deployed Auth settings require separate approval. [Local configuration](../supabase/config.toml) · [Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits) · [Auth sessions](https://supabase.com/docs/guides/auth/sessions)

## 15. Flutter analyzer and tests

Locked offline dependency validation succeeded with the installed Flutter 3.47.4 / Dart 3.13.3 toolchain. Final `flutter analyze --no-pub` returned 0 with no issues. Final `flutter test --no-pub --reporter expanded` returned 0 with **30 passing tests**. FR-108 supersedes the obsolete native-Admin denial. Its replacement exercises valid Admin, Student, Alumni, unknown identity, a pushed private destination, suspension and a missing identity. [Regression test](../test/design_system_test.dart)

## 16. Embedded backend results

`npm test --prefix supabase` returned 0 with **14 passing suites**. PGlite supplies the embedded PostgreSQL environment and test stand-ins provide Auth and Realtime. Coverage includes canonical roles, protected fields, profile privacy, command grants, current state, claim conflicts, legacy cohorts, account notifications, domain regressions and demo replay. The separate SRS gate returned 1. Its canonical Student assertion passed and its community post denial failed. [Embedded identity suite](../supabase/tests/identity.test.mjs) · [Independent SRS gates](../supabase/integration/architecture-gates.mjs)

## 17. Real local Supabase integration results

All administrative calls, fixtures and service probes used the guarded Phase 03 tooling with a named disposable stack, loopback endpoints and local credentials. The final baseline returned 0 on all 14 reported checks, including real OTP/password/recovery, current REST access, concurrent Edge operations, Storage bytes and Realtime subscriptions. A preceding run failed the Realtime join probe. A repeat on the same target passed, including positive and negative topic membership. The final Phase 04 suite returned 0 across nine reported checks. The Phase 04 suite added canonical registration, domain/metadata negatives, reviewer assignment, reservation races, audited release, revocation, fresh login after suspension, and unrelated Admin private-content denial.

The independent R1 gate passed the authorized control and failed the six expected denials. Same-department nonmember, different-department outsider and stale member could each read the protected row and its photo. R2 still lacks the managed academic file endpoint needed to run its acceptance suite.

**Separate-target recovery.** The snapshot includes the Auth UUID reference, four application records, the private identity row, held CMS claim, consent, audit history and a private PNG. The first identity-aware restore reproduced all four application rows and the private file, but comparison identified sub-millisecond loss in the CMS reservation time and both audit event times. The restore now passes timestamp fields through PostgreSQL JSON record conversion, preserving the source precision. A fresh target (`campconnect-p03-a349c4c3eb7928bf`) restored the snapshot from `campconnect-p03-fefba4e267293431`. UUID, all four application records, canonical identity, CMS reservation, consent, both audit events, policy and the downloaded PNG compared equal. Restore and target shutdown returned 0. PNG SHA-256 was `4da6fa56e392f463d81ea7bdb666a454ebd78c228fcb3e3a3ca617d62788bea9`. [Recovery verifier](../supabase/integration/recovery.mjs)

## 18. Platform build and runtime evidence

| Target | Debug build | Runtime |
|---|---|---|
| Linux x64 | Passed | Actual GTK application, isolated local profile, restored synthetic Admin dashboard. The screenshot shows the review queue and member metrics. |
| Web | Passed | Headless Chrome loaded the locally built client and observed the protected Campus administration destination after session restoration. |
| Android | APK passed | Native routing has widget coverage. Device/emulator UI and signed build were not run. |
| iOS, macOS, Windows | Not run | Native build hosts and signed qualification were outside the Linux test environment. |

The owner still needs to select release OS/browser versions and qualify accessibility and lifecycle behavior on those targets.

## 19. Updated requirement statuses

| Requirement area | Current qualified result |
|---|---|
| FR-007, FR-009, FR-089, FR-090 | Local evidence for unique CMS ownership, canonical roles, seven-state gating and operator-only Admin. |
| FR-001–006, FR-008, FR-074–075, FR-084–085, FR-087, FR-092–093, FR-100, FR-108–109 | Partial overall. Verified identity slices and remaining institutional, client, evidence or platform obligations are recorded individually in traceability. |
| FR-088 | Partial foundation. Existing UUID and role cannot be changed by applicant edits. Graduation review and verified personal-email finalization are deferred. |
| FR-010 | Withdrawn in the SRS, with status-management coverage under FR-074. |
| FR-111 and academic file acceptance | R1 remains failed. R2 remains blocked. |

[Detailed requirements register](TRACEABILITY.md)

## 20. P0/P1 risk disposition

| Risk | Disposition and action |
|---|---|
| P0 R1, community confidentiality | Open. Remediate domain membership and department predicates and rerun the six row/object denials in the authorized phase. Hosted exposure was not assessed. |
| P0 R2, academic file access | Blocked. Implement the managed private path and prove authorization, size and format boundaries. |
| P0 R3, roles and Admin | Partly resolved. Canonical roles and Admin routing have real local evidence. Operator policy, role-specific inactivity, sensitive evidence and remaining platform/module qualification still gate release. |
| P1, identity migration | Unknown identities and unreliable historical authority go to review. Reconcile any actual dataset under separate authorization before cutover. |
| P1, institutional assurance and privacy | Registrar CMS rules, approved proof, reviewer scope, consent versions, retention and challenge limits require decisions and verification. |

[Risk register](RISKS.md) · [Decision owners](DECISIONS.md)

## 21. Changed files and commands executed

| Area | Changes |
|---|---|
| Database/Auth | Additive identity migration and local Auth resend configuration. Historical SQL preserved. |
| Flutter | Typed session identity and access decisions, live identity gate and protected navigation, canonical registration, limited corrections, Admin queue and metrics, mentorship, directory and announcement compatibility. |
| Trusted backend | Dispatcher, record adapter, registration/review procedures, member status, role consumers and synthetic demo fixtures. |
| Verification | Embedded fixtures and regression suites, isolated launcher, real identity/recovery/rehearsal harnesses, CI, Linux screenshot and project documentation. |

Commands below group repeated local invocations. `NAME` denotes the corresponding generated workspace name. Direct credential-bearing tool output was excluded from evidence.

| Commands / inspection | Actual outcome |
|---|---|
| `git status --short --branch`, `git rev-parse HEAD`, `git diff --check`, local source searches, SRS extraction and SHA-256 comparison | Baseline and later independent commit documented above. Checksum and historical migration comparison passed. |
| `flutter pub get --offline --enforce-lockfile`, targeted `dart format`, `flutter analyze --no-pub`, `flutter test --no-pub --reporter expanded` | Final exits 0. An intermediate analyzer run returned 1 for two lint issues in the reviewer control. Both were corrected. |
| `npm test --prefix supabase`, `node supabase/tests/identity.test.mjs`, `node --check` on edited helpers | Final exits 0. Early runs exposed obsolete fixture writes and role expectations. The tests now use protected fixtures and canonical expectations. |
| `node supabase/integration/architecture-gates.mjs` | Exit 1. R3 Student passed and R1 privacy failed. |
| `python3 -m unittest discover -s tools -p 'test_phase03.py'`, workflow YAML parse, pinned action verification and `bash -n` on steps | Exit 0. Three tooling tests passed. Remote CI was not run. |
| `python3 tools/phase03.py prepare` / `prepare-legacy`, `start NAME`, `check NAME`, `migrate NAME`, `manifest NAME`, `rehearse NAME` | Clean reconstruction and historical rehearsal passed. Main historical-data target was `campconnect-p03-584ef7b2e03bc4e2`. Commands checked ownership and local endpoints. |
| `integration NAME`, `identity NAME`, `expiry NAME`, `demo NAME` twice | Real service checks and five-minute expiry passed. The demo retry preserved the first run. An initial fixture JSON encoding mismatch and an ambiguous photo test selector were corrected before rerunning. |
| `acceptance NAME` | Exit 1. Six R1 cases failed and the positive row/object control passed. |
| `backup NAME`, `restore TARGET --source SOURCE` and `stop NAME` | The initial restore returned 1 on timestamp comparison. The precision-preserving retry on a fresh target returned 0. The last historical and clean restore targets both stopped with exit 0. Section 17 records the compared data. |
| `flutter build linux`, `flutter build web`, `flutter build apk` with `--debug --no-pub --dart-define-from-file=…` | All three returned 0. Separate isolated Linux/Chrome runtime checks returned 0. |

## 22. Pending decisions and blockers

The institution must approve CMS format/ownership checks, legitimate historical exceptions, individual operators, reviewers, acceptable graduation evidence, retention, publishable terms and reconsent policy. Decide and verify the per-challenge OTP attempt limit, privileged inactivity rule and supported release platforms. The structured CMS picker remains a provisional client form. Existing signed links, downloaded bytes, immediate socket disconnect, hosted operations, point-in-time recovery and full disaster recovery have separate acceptance boundaries. No institutional records or real application traffic were used.

## 23. Recommended Phase 05 scope

After owner review, scope Phase 05 to SQLite without Drift, UID- and epoch-scoped device storage, logout/switch purging, and offline replay that rechecks current authorization. Include tests for failed or delayed writes, restored sessions and two different users sharing a device. Keep R1, R2 and the outstanding R3 obligations visible as independent release gates. Phase 05 requires separate authorization.
