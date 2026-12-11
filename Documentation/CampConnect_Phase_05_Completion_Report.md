# CampConnect Phase 05 completion report

11 December 2026 · Local development evidence · Owner review pending

## 1. Executive summary

New community posts and projects now recover their locally saved fields from SQLite. Post images retain their order. Explicit publication uses a durable operation ID and a trusted receipt. The receipt and entity commit together. Local bookmarks and a managed-download inventory use the same account boundary. Production release remains held.

| Disposition | Evidence |
|---|---|
| Passed | Flutter analysis, full Flutter regression suite, local database and fault-injection tests, embedded backend baseline, isolated service and identity suites, new real-service receipt tests, desktop Chrome storage tests and Android/Linux/Web debug builds. |
| Failed | R1. The real local service still allows six unauthorized community row/file reads. The separate embedded gate fails its protected-post assertion. |
| Blocked | Managed academic resource delivery (R2), residual identity/operator controls (R3), and Android runtime qualification on this host. |
| Deferred | Approval of supported release targets, retention, cross-device bookmark policy and the remaining structured-form requirements. |
| Not Run | Hosted Supabase, real Brevo delivery, remote CI, release deployment and Apple/Windows builds. |

## 2. Starting repository and Git state

Branch `main` tracked `origin/main`. HEAD was `fcdd03dc824ca306ced6ad59b511d6d6fd5ab503`. The index was empty. Existing tracked edits were in `Documentation/ARCHITECTURE.md`, `Documentation/TRACEABILITY.md` and `supabase/integration/recovery.mjs`. The Phase 04 completion report was untracked. The documentation changes here are additive or targeted to Phase 05 rows. The existing recovery script edits and Phase 04 report remain the owner's work. SRS v1.3 SHA-256 verified as `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. [Baseline](SRS/CampConnect_SRS_v1.3.docx)

## 3. SQLite adapter comparison

| Candidate | Evaluation and decision |
|---|---|
| sqflite platform plugin | Offers the existing engine's transaction, constraint and migration API on Android, iOS and macOS. Used on those platforms. |
| sqflite common FFI | Provides the same Dart database contract on Linux/Windows. Two independent Dart processes opened the same Linux file and counted one then two rows. Selected for desktop FFI. |
| SQLite WASM, IndexedDB and shared worker | Chrome wrote a row, restarted with the same profile, then wrote through another tab. Counts advanced 1 → 2 → 3. The shared worker serializes database access across tabs. Selected on Web with a secure-context and worker-construction check. |
| Dedicated worker or OPFS alternative | The basic worker cannot coordinate independent tabs. The package documents one active tab at a time for its OPFS database, which uses separate storage. Neither fallback meets the selected shared-tab behavior. |
| Direct sqlite3 Dart API | Provides native/WASM access. Adopting it directly would require separate platform initialization, browser coordination and migration handling already supplied by the tested adapters. |

Adapter selection preceded application integration. The preselection spike used a temporary project outside the repository. The checked-in qualification harness exercises the application's real store and worker. [sqflite documentation](https://pub.dev/packages/sqflite) · [FFI documentation](https://pub.dev/packages/sqflite_common_ffi) · [Web adapter documentation](https://pub.dev/packages/sqflite_common_ffi_web) · [sqlite3 documentation](https://pub.dev/packages/sqlite3)

## 4. Selected packages and versions

The resolved database stack is sqflite 2.4.6, sqflite_common 2.5.17, sqflite_common_ffi 2.4.7, sqflite_common_ffi_web 1.3.2 and sqlite3 3.9.3. The native vault uses path_provider 2.1.6. Web cache access uses web 1.1.2. UUID generation uses uuid 4.7.0. Dependencies were resolved against the project's Flutter 3.47.4 and Dart 3.13.3. The enforced offline lockfile check passed. The resolver changed transitive `meta` from 1.18.3 to 1.19.0. [Manifest](../pubspec.yaml) · [Lockfile](../pubspec.lock)

| Checked-in Web asset | Bytes | SHA-256 |
|---|---:|---|
| sqflite_sw.js | 289,527 | `533c0c444b2459a2a944a30a59cb3d91bf6c0651c386bdcc590c1659a7c80107` |
| sqlite3.wasm | 758,836 | `e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9` |

The generated worker and released WASM add 1,048,363 uncompressed bytes. The adapter uses BSD-2-Clause terms, the sqlite3 Dart package uses MIT, and SQLite is public domain. Serve both assets beside the application from the same secure origin, with JavaScript and WASM MIME types. [Redistribution notices](../web/sqlite-licenses.txt)

## 5. Implemented local schema and migrations

Schema v1 creates the version ledger, active owner, retired sessions, pending file cleanup, drafts, ordered media references and bookmarks. V2 adds the role marker, managed downloads, durable operations and indexes. The schema version, migration and ledger entries commit transactionally. Foreign keys enforce generation ownership and cascade from the active owner. Draft revisions are compare-and-set. Unknown future versions are rejected explicitly. Tests reopen a populated v1 file and force a mid-upgrade error, then inspect the preserved prior version and draft. A corrupt file also remains byte-for-byte intact in the test. [Schema](../lib/local/schema.dart) · [Recovery procedure](MIGRATION.md)

## 6. Account isolation and epoch enforcement

Every feature repository is attached to one device generation. Each operation checks the Auth UID, epoch and generation in SQLite before accessing protected records. Only a live verified member selects a generation. A changed identity, explicit logout or confirmed loss of access fences old handles. Retired Auth session identifiers are hashes. Unfinished file purges remain durable. Normal restart restores an existing generation only after identity verification. The device layer keeps one shared connection for coordination. A retired account handle cannot access that connection through its public repository methods. [Session binding](../lib/local/session.dart) · [Account transactions](../lib/local/store.dart)

## 7. Draft persistence and restart recovery

A post draft is keyed by community and a project draft is keyed to the new-project form. This supplies one recoverable post per community and one project in progress per account. The 450 ms debounce preserves incomplete input. Saved feedback follows a committed write. Post title, body, target and image order survive reopening. Projects retain title, description, skills, roles, capacity, status, category, type, deadline and the three existing URL fields. The existing project preview and validation remain in place. Draft deletion requires confirmation. A failed send retains the work. A stale edit cannot overwrite the newer revision. [Draft repository](../lib/local/draft_repository.dart) · [Post form](../lib/features/community_composer.dart) · [Project form](../lib/features/projects.dart)

## 8. Draft media storage

The picker validates images before staging. Native storage uses generation-scoped, SHA-256-named files in app-support storage and a flushed temporary file followed by rename. Browser media uses an origin-private Cache Storage namespace. SQLite retains ordered digest and size references. Recovery validates the actual bytes. Missing images are reported and require explicit removal or reselection before a new publication. Existing receipts can be queried without uploading those images again. Cleanup checks references across drafts and downloads, and reconciles orphaned staging files during activation. [Native vault](../lib/local/platform_native.dart) · [Browser vault](../lib/local/platform_web.dart) · [Image validation](../lib/features/community_photos.dart)

## 9. Local bookmarks

Saving or removing a bookmark changes a device-local unique resource ID. The Library and Home Saved views fetch current resource data through the server. Opening an external resource link requires a fresh authorized read. Missing resources can be removed locally. Explicit import pages through the current owner's earlier cloud saves, imports visible references and deduplicates repeat runs. Cloud records are preserved. Cross-device synchronization remains an owner decision. The server's historical Home summary remains compatible with older clients. [Local bookmark integration](../lib/local/bookmarks.dart) · [Resource UI](../lib/features/resources.dart)

## 10. Download inventory

The inventory identifies a resource version, display filename, expected size, checksum, managed reference, completion/check time and state. Verified bytes can become available. Size/hash mismatch, missing bytes, interrupted work and verified revocation have distinct outcomes. File data stays outside SQLite. The Library exposes a device inventory. Tests use synthetic files. Google Drive links remain external references. The authorized academic upload/download path, 10 MB file enforcement and entitlement adapter remain Phase 11/R2 work. [Inventory repository](../lib/local/download_repository.dart)

## 11. Durable operation and retry implementation

A transaction freezes the draft revision and payload, issues one operation UUID, and records its creation time and lease. A second worker receives a busy result. After lease expiry a new worker uses the same UUID and frozen envelope. The client asks for the receipt before posting or uploading. A lookup-only action is available for an uncertain outcome. Transient sends are bounded, permanent rejection requires review, and local cancellation can only remove local work. Confirmation stores the server entity reference, clears the frozen content and removes that draft revision atomically. A process crash may leave an outstanding lease for up to two minutes. [Operation repository](../lib/local/operation_repository.dart) · [Editor and feedback](../lib/local/draft_editor.dart)

## 12. Server-side idempotency evidence

Both new creation paths call the trusted dispatcher. Current session, role, status, epoch and owner are checked. Posts require current community membership and department eligibility for department-restricted communities. Receipt replay for a project checks ownership and visibility. The receipt carries a digest of canonicalized command content. Reusing the ID with a different owner, epoch or payload is rejected. No new PostgreSQL table, migration or grant was required. The default-denied receipt collection and entity share a serializable transaction. Two concurrent clients obtained one identical accepted logical result for each supported kind. The photo case used an actual private Storage object. A separate compiled Flutter test submitted a synthetic post through the UI, let the real server commit, and dropped the response in the test browser. After a page reload the member selected **Check publication**. The browser observed the original operation UUID, one submit request in total, a confirmed receipt and a cleared draft. [Implementation](../supabase/functions/campus/draft_submissions.mjs) · [Real integration assertions](../supabase/integration/phase05.mjs)

## 13. Web persistence and multiple-tab results

Eleven automated Chrome 158.0.8127.88 checks passed. They covered concurrent initialization of a v1 database and upgrade to v2, conflicting draft writes, concurrent bookmarks and one replay lease, reload with media, restart with the same browser profile, switch fencing, injected media quota failure, unsupported shared worker, denied IndexedDB, isolated private contexts and clearing origin data. Private contexts accepted temporary writes and lost them on disposal. A controlled Cache Storage quota error exercised the rollback path. Physical disk exhaustion and natural browser eviction remain unmeasured. When required storage is unavailable, the app reports the failure and declines durable form entry. A volatile database is never substituted. [Browser harness](../tools/phase05_browser.mjs) · [Application adapter probe](../tools/phase05_browser.dart)

## 14. Local cleanup and security tests

Native SQLite tests cover two owners, stale callbacks, role and epoch changes, explicit logout, failed cleanup and subsequent recovery. They also verify file reference sharing, interrupted staging files, missing media, transaction rollback, and corrupt or incompatible database handling. Browser tests separately verify the database generation fence across tabs. The real Edge suite checks suspended/deactivated actors, stale epochs, denied receipt access and revocation before replay. Device files use ordinary filesystem/origin protections. Backups, exported copies and privileged OS access remain outside the purge guarantee. [Native tests](../test/local_persistence_test.dart) · [Security boundaries](SECURITY.md)

## 15. Reusable application infrastructure

The feature repositories share account validation, transactions and errors. DraftEditor handles autosave, committed timestamps, discard confirmation, frozen submission state and receipt lookup. A temporary transport error after live verification can expose only existing draft editing in the restricted view. A cold start requires live verification. Shared writes require real server responses. App-wide navigation and state management remain on their existing Flutter foundations. [Offline editor entry](../lib/local/offline_drafts.dart) · [Identity gate](../lib/features/identity_gate.dart)

## 16. Flutter analyzer and test results

The final analyzer exited 0 with no issues. The full Flutter suite exited 0 with **45 tests**, comprising the earlier 30 and 15 new SQLite, ownership, migration and retry tests. The native persistence suite uses actual file-backed SQLite. It closes and reopens database handles and injects transport loss before sending, during delivery and after a simulated commit. These controlled test faults are distinct from the real Edge service results. Early runs caught the default downgrade behavior and a missing Dart extension import during Web compilation. Both were corrected. [Test source](../test/local_persistence_test.dart) · [Qualification log index](#20-changed-files-and-actual-commands-executed)

## 17. Embedded backend and real integration results

| Check | Result |
|---|---|
| Existing embedded backend baseline | Passed · 14 passing TAP runs, exit 0 |
| Guarded real local baseline | Passed · 14 checks, exit 0 |
| Phase 04 real identity suite | Passed · 9 checks, exit 0 |
| Phase 05 real post/project receipt suite | Passed · 17 checks, exit 0 |
| Separate embedded SRS gate | Failed · canonical role passes, community denial fails, exit 1 |
| Separate real R1 acceptance | Failed · 9 positive/setup controls passed, 6 required denials failed, exit 1 |
| Phase 03 target guards | Passed · 3 Python tests, exit 0 |

R1 affected the private community row and storage object for Alumni, an outsider and a member who had changed department. The new submit command checks its own authorization and does not repair those independent read paths. [Isolated service runner](../tools/phase03.py) · [Existing contract gates](../supabase/integration/architecture-gates.mjs)

## 18. Platform build and runtime results

| Target | Build | Runtime evidence |
|---|---|---|
| Linux x64 | Passed · debug bundle | Flutter restored a live synthetic member, initialized its app-support database, and reopened the same generation and bookmark after terminating and relaunching the app. The native smoke seeded that bookmark in SQLite while the app was stopped. Actual Dart repository tests separately exercised normal writes. |
| Chrome desktop | Passed · debug Web app with local renderer assets | The actual SQLite/WASM adapter and Cache Storage passed the standalone browser suite. In the compiled Flutter app, a live synthetic member edited a project title and a community post body. The exact text returned in both forms after reload. The project form showed its committed local timestamp. A third rendered check reconciled a committed post after a deliberately lost acknowledgement. |
| Android | Passed · debug APK | Blocked · no connected device or configured AVD on this host. SQLite runtime, permissions and device restart still require a device. |
| Windows | Not Run | FFI adapter candidate. Requires a Windows build host and runtime. |
| macOS / iOS | Not Run | Native sqflite candidates. Require selected targets, Apple build tooling and device/simulator qualification. |

## 19. Updated requirements and risk disposition

FR-078–083 and FR-120 have updated, scoped evidence. NFR-003, 007, 009–011 and Phase 02 A23/A24/A26/A30 gain partial evidence for local privacy, integrity, recovery, compatibility and form submission. R4 is reduced on Linux and desktop Chrome. The remaining operating systems, target approval and retention decisions keep it open for release. R1, R2 and R3 remain independent P0 blockers. The remaining F04 project fields and F07 category/preview workflow stay with their domain phases. [Traceability](TRACEABILITY.md) · [Risk register](RISKS.md)

## 20. Changed files and actual commands executed

The application changes touch `lib/main.dart`, `lib/local/`, community composer/discussion/photos, projects, resources, Home and IdentityGate. Dependency changes include `pubspec.yaml`, its lockfile, generated macOS registration and the Web worker/WASM/licenses. Backend changes touch the dispatcher, actions, entry point, community access helper and draft submission handler. Tests and tooling include the native persistence suite, browser harness, real receipt suite, guarded command registration and CI workflow. Canonical architecture, database, SQLite, migration, security, testing, decisions, risks, progress, roadmap, changelog, traceability and README were updated.

The following entries identify the executed qualification commands. `STACK` denotes an owned disposable environment. Manifests contained only the public client configuration. Sensitive settings and tokens were excluded from the report.

| Executed command or command group | Actual result |
|---|---|
| `git status --short`, `git status -sb`, `git rev-parse HEAD`, `git diff`, `git diff --check`, `sha256sum` | Starting/ending state and SRS/assets checked. No staged changes, commits, push or deployment. |
| Temporary adapter project · `flutter pub get`, `dart run sqflite_common_ffi_web:setup`, `dart compile js -O1 web/spike.dart`, two `dart run spike.dart` processes, `node /tmp/camp05-adapter/browser.cjs` | Passed. Generated the matched worker/WASM and verified actual Linux and Chrome persistence before selection. |
| Project · `flutter pub get --offline`, `flutter pub get --offline --enforce-lockfile`, `dart format`, scoped brace corrections and `flutter analyze --no-pub` | Final dependency and analysis exits 0. |
| `flutter test --no-pub --concurrency=2 --reporter expanded` | 45 passed, exit 0. Earlier run surfaced the incompatible-version bug. |
| `npm test --prefix supabase`, `node supabase/integration/architecture-gates.mjs` | Baseline 0, known gate 1. |
| `python3 tools/phase03.py prepare/start/check/migrate/manifest/integration/identity/drafts/acceptance/stop` (each action invoked separately) | Named workspaces `campconnect-p03-6b5dc48d960db4c6` and `campconnect-p03-bf9d162aaba9d5a6`. Only loopback Auth, DB, Edge, Storage and local Mailpit fixtures. Individual check counts appear in section 17. |
| `node tools/phase05_browser.mjs` | Final browser qualification passed. An early capability-injection failure led to a stronger worker-construction check and a corrected Chrome test. |
| `flutter build linux --debug --no-pub`, `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run`, `flutter build apk --debug --no-pub` | Each used `--dart-define-from-file` with the named test manifest, including the emulator-specific manifest for APK. Successful debug artifacts recorded in section 18. |
| `flutter devices --machine`, `python3 /tmp/camp05-native.py`, rendered Chrome smoke | Only Linux and Chrome were available. Linux app relaunch, both rendered Chrome form reloads and the end-to-end acknowledgement-loss test passed. |
| `python3 -B -m unittest discover -s tools -p 'test_phase03.py'`, workflow YAML parse | 3 guards passed, exit 0. Browser and real operation suites are required in separate CI jobs. Remote execution was not run. |

Both disposable stacks were stopped. The rendered Chrome checks used Playwright against a fresh test profile and a loopback-served debug build. Temporary drivers were `/tmp/camp05-ui.cjs` and `/tmp/camp05-ack.cjs`. The automated SQLite, browser and server suites live in the repository. Run logs on this workstation are temporary evidence under `/tmp/camp05-*`. Dependency and source inspection also used `rg`, `sed`, `cat`, Git metadata, package READMEs and the extracted SRS. A generated test stack and a browser profile have no role in release configuration.

<details>
<summary>Observed local check output</summary>

```text
Compiled application checks

PASSED Linux Flutter restored live member and opened app-support SQLite file
PASSED Linux Flutter relaunch preserved generation and synthetic bookmark
PASSED full Flutter Chrome project form restored edited title after reload
PASSED full Flutter Chrome community post restored edited text after reload
PASSED compiled Flutter lost-ack injection: real server commit, reload, same-UUID receipt, one send and cleared draft

Chrome storage contracts

PASSED schema upgrade and concurrent initialization
PASSED same-owner conflicting edits preserve one revision
PASSED concurrent bookmarks and single operation lease
PASSED reload recovers ordered media and fields
PASSED Chrome restart with persistent profile
PASSED account switch fences old tab and retired session
PASSED injected media quota rolls back SQLite revision
PASSED unsupported shared worker fails closed
PASSED denied IndexedDB initialization fails closed
PASSED private contexts discard device bookmarks when closed
PASSED clearing browser data removes local draft and file

Real Edge and Auth contracts

PASSED project first receipt lookup
PASSED project concurrent submission and lost acknowledgement
PASSED project reconciliation after ignored response
PASSED project rejects changed payload and stale epoch
PASSED receipt rows denied through member REST
PASSED another owner cannot reuse or inspect an operation
PASSED removed project receipt denied
PASSED managed photo upload and receipt permission
PASSED post first receipt lookup
PASSED post concurrent submission and lost acknowledgement
PASSED post reconciliation after ignored response
PASSED post rejects changed payload and stale epoch
PASSED department changed before replay
PASSED membership revoked before replay
PASSED invalid project retains no server receipt
PASSED Suspended blocks queued submission
PASSED Deactivated blocks queued submission

Independent release gate

PASSED migration, policy, trigger and private bucket catalog
PASSED synthetic actor matrix and idempotent replay
PASSED local Auth password login student
PASSED local Auth password login alumni
PASSED local Auth password login outsider
PASSED local Auth password login moved
PASSED local Auth password login pending
PASSED local Auth password login admin
PASSED R1 positive control: owner can read the private post and file
FAILED R1 row denial for alumni AssertionError
FAILED R1 file denial for alumni AssertionError
FAILED R1 row denial for outsider AssertionError
FAILED R1 file denial for outsider AssertionError
FAILED R1 row denial for moved AssertionError
FAILED R1 file denial for moved AssertionError
```

</details>

## 21. Remaining blockers and decisions

The project owner must select supported release OS/browser versions and the institutional retention and bookmark portability policies. Ordinary SQLite does not provide encryption at rest. Browser eviction/private use and operating-system backups limit guarantees. A closed tab or crashed worker can hold a lease until expiry. Full renderer coverage on all device sizes, Android runtime recovery, Windows and Apple qualification, hardware-backed storage security and remote CI remain open. R1, managed academic files, per-challenge OTP attempt enforcement, outstanding operator/inactivity/evidence controls, existing Realtime socket limitations, institutional policies, Brevo and production deployment qualification remain release gates.

## 22. Recommended Phase 06 scope

After owner review, qualify the existing design system and responsive shell, accessibility semantics, form status language, keyboard/focus behavior and recovery/permission states on selected targets. Use the verified device and server contracts when presenting progress. Retain the separate R1/R2/R3 release gates and keep missing project/resource functionality assigned to its domain phase. Phase 06 requires separate authorization.
