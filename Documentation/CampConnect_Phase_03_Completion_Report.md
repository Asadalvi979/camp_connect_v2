# CampConnect Phase 03 completion report

11 December 2026 · Riphah International University, Sahiwal

## 1. Executive summary

**The local environment and baseline integration gates passed. Production release remains blocked.** Two separately identified native Supabase stacks reconstructed the checked-in database baseline. The source ran real Auth, Mailpit, PostgREST, PostgreSQL, Storage, Realtime and Edge checks. A separate target restored synthetic records and private object bytes. Flutter analysis passed, all 30 Flutter tests passed, all 13 embedded backend suites passed, and three debug targets built.

| Disposition | Result |
|---|---|
| **Passed** | Environment guards, local service probes, synthetic fixtures, Auth/OTP including expiry, scoped conversations/workspaces, Storage round trip, Realtime, Edge replay, separate-target recovery, compilation and Web login rendering. |
| **Failed** | R1 allowed six unauthorized synthetic post/file reads over real service boundaries. Embedded SRS checks also failed R1 post visibility and R3 canonical Student role assignment. The historical native Admin denial remains observable. |
| **Blocked** | R2 acceptance for managed academic files requires a resource upload implementation. Release also requires owner-approved platform, identity, privacy and operating policies. |
| **Not run** | Remote GitHub Actions, hosted/staging services, Brevo delivery, release builds, production recovery, Android device runtime, and Apple/Windows target qualification. |

The owner accepted prior deliverables for environment setup only. The proposed relational schema and institutional decisions retain their prior review status. Phase 04 has not started.

## 2. Starting environment and Git status

The repository was on `main` at `3f635c607f5235803fb1e2ea0d2b34160430926f`, with no staged files. README.md was already modified. AGENTS.md, the Phase 00–02 reports, the Phase 01 canonical documents, the Phase02 design package and SRS v1.3 were already untracked. The project-local Supabase runtime dependencies and Flutter caches existed. A linked-project reference and pooler metadata existed in ignored `supabase/.temp/`. These were excluded from both new stacks.

The SRS ZIP/XML contains 35 tables. Its SHA-256 matched the recorded baseline, `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. The phase-entry fingerprints of the SRS, prior completion reports and all three migration files were retained for comparison. [SRS v1.3](SRS/CampConnect_SRS_v1.3.docx)

## 3. Installed and verified tools

| Component | Observed result |
|---|---|
| Host | Ubuntu 26.04.1 LTS, Linux 7.0.0-44-generic, x86_64, glibc 2.43. Intel Core i7-8550U, 8 logical CPUs. Initial snapshot showed 7.2 GiB RAM, 4.0 GiB swap and 40 GiB available on the workspace filesystem. |
| Flutter/Dart | Stable Flutter 3.47.4, framework 9584c6713b, Dart 3.13.3, DevTools 2.60.0. Normal SDK-cache access was needed. `flutter doctor -v` returned 0 with no toolchain issues; EGL driver details were unavailable. |
| Development tools | Git 2.53.0, Node 22.22.1, npm 9.2.0, Python 3.14.4. A pnpm launcher was present; npm and the existing lockfile were used. |
| Supabase | No CLI on PATH at entry. Verified a project-local npm installation and pinned stable CLI 3.6.0. Enabled the explicitly named experimental native runtime for the generated workspaces. Docker/Podman were unavailable; no daemon, system package, administrator privilege or group change was required. |
| Android | Android SDK platforms 34, 35, 36 and 37.0; build tools 36.0.0, ADB 37.0.1, emulator binary 37.1.11. Doctor selected Android Studio JBR 25.0.3 and reported accepted licenses. No configured AVD or connected Android target was found. |
| Linux/Web | Clang 21.1.8, CMake 4.2.3, Ninja 1.13.2, pkg-config 2.5.1, GTK 3.24.52. Chrome 158.0.8127.88 was exercised; Firefox 161.0 was installed but untested. |

The installed CLI requires the experimental stack setting for native service execution. Its default start command uses a different runtime path. The [local runbook](DEPLOYMENT.md#phase-03-local-runbook) records setup, command syntax and cold-start behavior. [Official Supabase setup](https://supabase.com/docs/guides/local-development/cli/getting-started) · [Official native-runtime guide](https://supabase.com/docs/guides/local-development/docker-and-native-runtimes)

## 4. Local Supabase service health

Source workspace `campconnect-p03-175e751c3a0d832d`; separate recovery workspace `campconnect-p03-d500728e2da57e4b`. CLI state and archives are inside ignored .phase03/. The host socket check reported **127.0.0.1** for the source API, DB, mail UI and Studio listeners.

| Source service | Local endpoint | Actual final check |
|---|---|---|
| PostgreSQL | 127.0.0.1:54322 | Server version 17.12; migration, policy, job and trigger queries passed. |
| Auth | 127.0.0.1:54321/auth/v1 | Health 200; real password, session and numeric OTP flows passed. |
| PostgREST | 127.0.0.1:54321/rest/v1 | 200; synthetic member/outsider projections checked. |
| Storage | 127.0.0.1:54321/storage/v1 | 200; private upload/download, checksum and anonymous denial verified. |
| Realtime | 127.0.0.1:54321/realtime/v1 | WebSocket connected; own private user topic joined, other user's topic denied. |
| Edge Functions | 127.0.0.1:54321/functions/v1/campus | Health GET returned the expected 405. Unauthorized POST was denied and authenticated POST succeeded. |
| Mailpit | 127.0.0.1:22846 | Local capture API returned 200 and supplied signup and recovery messages. |
| Studio | 127.0.0.1:23695 | Root returned 307 after cold artifact preparation. UI workflows inside Studio were not exercised. |

The recovery API and DB used 127.0.0.1:54341 and :54342 respectively. The named stacks were stopped after verification. Their retained local data and generated configurations are private workspace artifacts.

## 5. Environment isolation design and test evidence

Flutter now validates environment, origin, public publishable key and configuration binding before initializing Supabase. Development and test accept only explicit local ports on 127.0.0.1 or the Android emulator host alias. Staging/production require HTTPS project origins. Release mode rejects development/test. Failing input produces an on-screen setup message without initiating a backend request. The local generator pairs the endpoint and public key from the named stack with its private CLI state. A digest detects accidental mixing; hosted configuration still needs owner-controlled provenance.

Three Flutter tests exercise missing fields, unknown names, malformed origins, swapped keys/endpoints/profiles, privileged key formats and release restrictions. Three Python tests exercise target name, origin validation and environment-variable isolation. The launcher copies an allowlist from the reviewed project configuration into a fresh workspace, excludes linked state and server overrides, checks marker and stack identity, and verifies copied migration bytes before applying them. [Flutter contract](../lib/backend/campus_environment.dart) · [Target guard](../tools/phase03.py) · [Public placeholder example](../config/campus.example.json)

## 6. Database migration baseline

The local migration command returned 0 on both separately initialized stacks. No historical migration bytes changed.

| Checked-in migration | Verification |
|---|---|
| [202612070001_campus.sql](../supabase/migrations/202612070001_campus.sql) | campus_records exists with RLS enabled. Checked campus_read, campus_receive and both application triggers. REST and Edge checks used real rows and roles. |
| [202612070002_schedule.sql](../supabase/migrations/202612070002_schedule.sql) | pg_cron installed and the named announcement job active. Timing of an end-to-end scheduled announcement was outside this check. |
| [202612080001_community_photos.sql](../supabase/migrations/202612080001_community_photos.sql) | Private bucket and three photo policies installed. Authenticated read/write and anonymous denial exercised. R1 actor/parent authorization failed separately. |

The migration baseline remains the legacy campus_records model. The user-approved Phase 03 scope contains no relational migration.

## 7. Synthetic fixture results

The full service harness provisioned ten labeled identities: active legacy Student, approved Alumni, different-department outsider, pending/Needs Information/rejected applicants, suspended and deactivated members, provisioned Admin, and a member whose department changed. It used a separate synthetic signup/recovery identity, an expiry identity and an anonymous client. Private conversation, project, accepted-team, membership and content rows use stable identifiers. The harness repeated creation and compared actor IDs and counts. A separate legacy demo run reported creation once and existing data preserved on the second call. No real university account or external mailbox was used. [Real-service fixtures](../supabase/integration/phase03.mjs)

## 8. Local Auth and OTP test results

**Passed.** Local signup produced a captured six-digit OTP. An incorrect code was denied and a valid code verified. The independent expiry test waited beyond the configured 300 seconds and required an expired-code error. Password login, authenticated user fetch, session restoration through refresh-token exchange, logout, recovery-code verification, password replacement and login with the replacement all passed. The pending actor could log in but received no private conversation/project rows in the tested projections. The initial recovery rehearsal tried to reuse the existing password, correctly received HTTP 422, and was corrected to set a fresh synthetic password. No OTP or password is included here.

The session result covers server-side restoration. A cold restart of Flutter with an existing signed-in session was not separately exercised. Mailpit establishes local capture only. Staging sender ownership, approved OTP policy and Brevo deliverability remain outstanding. [Mailpit documentation](https://supabase.com/docs/guides/local-development/cli/testing-and-linting)

## 9. Flutter analyzer results

`flutter pub get --offline --enforce-lockfile` exited 0. Two packages had newer incompatible versions; the existing Flutter lockfile was preserved. `flutter analyze --no-pub` exited 0 with **No issues found**.

## 10. Flutter test results

`flutter test --no-pub --reporter expanded` exited 0 with **30 passed, 0 failed**. This includes three new environment tests and 27 existing tests. The historical native Admin denial test still passes under current behavior. It is a failing direction for FR-069/108. [Environment tests](../test/campus_environment_test.dart)

## 11. Embedded backend test results

`npm test --prefix supabase` exited 0; **13 suites passed, 0 failed**. Auth identities and Realtime transport here are stand-ins. The separate embedded SRS gate exited 1 with two failed assertions: a controlled nonmember could read the restricted post, and registration returned Junior Student where FR-009 requires Student. These failures remain visible in CI. [Embedded SRS gates](../supabase/integration/architecture-gates.mjs)

## 12. Full Supabase integration test results

The final baseline suite exited 0. It checked the live migration catalog, repeatable fixtures, six actor password logins, OTP/recovery, participant-only conversation and workspace rows, anonymous REST denial, Edge authentication, concurrent duplicate publish with a single durable row, a real private object round trip and private Realtime subscription access. The first cold Edge probe timed out before its runtime was ready; the subsequent authenticated command and concurrency checks passed.

The separate real-service R1 suite exited 1. The eligible author control passed. All six required denials failed: both row and photo were readable for a same-department nonmember, a different-department outsider and a member whose department no longer matched. This evidence is from controlled local fixtures only. [Table and object checks](../supabase/integration/phase03.mjs)

## 13. Platform build and runtime results

| Platform | Actual outcome |
|---|---|
| Linux | Debug build exited 0 and produced the desktop bundle. Desktop UI was not separately launched. |
| Web on Chrome | Debug build exited 0. A second build used the source local manifest and local renderer assets. Headless Chrome reported Flutter's first frame. The 1280 × 707 screenshot was visually checked for the empty login form and campus branding. [Login screenshot](Phase03/web-login.png) |
| Android | Debug APK built successfully. The host Gradle JVM emitted native-access warnings; no Android device runtime result was obtained. |
| iOS / macOS / Windows | Not run. Linux did not provide the native build/qualification hosts. Exact release OS/browser selections remain open. |

The screenshot is a fresh login baseline; no redesign or release transport change was made.

## 14. CI workflow and verification status

The [GitHub Actions workflow](../.github/workflows/phase03.yml) defines independent Flutter, embedded, known-SRS-contract and real-service jobs. It uses pinned checkout/setup-node actions, the project Flutter revision/tag, Node 22.22.1, locked dependencies and read-only repository permissions. The services job reconstructs disposable source/restore stacks, runs the separate R1 gate and propagates failure after recovery evidence is collected. No production credentials, artifact publication or deployment steps are configured. Local verification parsed the workflow, checked shell step syntax with bash -n, and exercised the component commands. **GitHub-hosted execution was not run.** A known failing SRS gate should keep a future integrated check red until fixed.

## 15. Backup and restoration results

**Passed on a separate target.** The rehearsal backed up four synthetic application rows (account, community, membership, post), one Auth identity reference and an independently downloaded 68-byte private PNG. The target generated fresh synthetic credentials for the same Auth UUID. It reconstructed the checked-in migrations, restored the row set and uploaded separate object bytes. Comparisons passed for row content, owner identity, file binding, RLS/private bucket policy, authorized participant access and anonymous denial. Source and restored object SHA-256 both equaled `4da6fa56e392f463d81ea7bdb666a454ebd78c228fcb3e3a3ca617d62788bea9`.

The snapshot is retained only in the ignored private source workspace. This was a representative development recovery exercise. Whole-project point-in-time recovery, all Auth material, complete object inventories, institutional retention, RPO and RTO require later qualification. [Rehearsal implementation](../supabase/integration/recovery.mjs)

## 16. P0/P1 regression findings

| Finding | Current disposition |
|---|---|
| R1 · P0 · community confidentiality | Failed embedded and real row/object authorization. Obtain separate authorization for containment if real users may be exposed. Hosted exposure was not assessed. |
| R2 · P0 · academic resource files | Blocked pending the approved private upload path. Cases for 9,999,999, 10,000,000, 10,000,001 bytes, wrong format/content and unauthorized download remain explicitly planned. |
| R3 · P0 · roles and Admin | Canonical registration assertion failed. Existing native Admin denial regression passed under legacy expectations. All-platform Admin remains a release blocker. |
| R4/R5/R6/R7/R9 · P1 | Environment guards and local recovery provide new R7 evidence. SQLite isolation, institutional identity verification, private lifecycle/evidence controls, production operations and relational integrity remain open. |

[Risk register](RISKS.md) · [Traceability](TRACEABILITY.md)

## 17. Changed files

- Flutter startup and tests: lib/main.dart, lib/backend/campus_backend.dart, lib/backend/campus_environment.dart, test/campus_environment_test.dart and config/campus.example.json.
- Local tooling and reproducibility: .gitignore, tools/phase03.py, tools/test_phase03.py, supabase/package.json, supabase/package-lock.json, supabase/local-demo.mjs and the six files under supabase/integration/. Added .github/workflows/phase03.yml.
- Documentation: README.md, AGENTS.md, DEPLOYMENT.md, TESTING.md, DECISIONS.md, PROGRESS.md, RISKS.md, TRACEABILITY.md, ROADMAP.md, CHANGELOG.md, this report and the Web screenshot.

Final Git branch/revision match entry. Seven tracked files are modified, including the already-modified README. The index has no staged files. Earlier untracked documentation remains present. Generated local service data, keys, SQL/object fixture backups, Flutter builds, node_modules, environment files and editor locks are excluded from Git. No commit, push, deployment or production access occurred.

## 18. Commands executed, exit codes and actual outcomes

Commands below consolidate repeated read-only inspections and cold-start retries. Stack placeholders refer to the source and restore names in section 4.

| Command or group | Exit and actual result |
|---|---|
| git status --short --branch, git rev-parse HEAD, git diff --cached --name-only, git diff --check, git check-ignore and local file inventories | 0 for the Git checks. Absent optional executables/paths returned nonzero on discovery. Confirmed branch, no staged files, ignore behavior and retained prior documents. |
| uname, OS release, nproc, free, df, tool version commands, adb version, emulator -list-avds, pkg-config, Chrome version, Python ZIP/XML/hash inspection | Host and tool results in sections 2–3. Empty AVD list. Initial Flutter/Dart wrapper probes could not write the SDK cache under sandbox permissions. Normal authorized SDK diagnostics succeeded. |
| flutter doctor -v; flutter pub get --offline --enforce-lockfile; flutter analyze --no-pub; flutter test --no-pub --reporter expanded | Each returned 0. Doctor reported two runnable local targets; analysis clean; 30 tests passed. |
| npm package inspection and installation | Cache-only install with an empty temporary npm cache returned 1 (ENOTCACHED). Project-local install succeeded; v2 default help lacked the requested native flag. Registry stable was 3.6.0, installed exactly and recorded in the working lockfile. Native subcommand help required the documented experimental setting. |
| npm test --prefix supabase; python3 -B -m unittest discover -s tools -p 'test_phase03.py'; node supabase/integration/architecture-gates.mjs | 0 / 0 / 1. Thirteen legacy suite passes, three local guard passes, two failing SRS assertions. Direct Node invocation supplied assertion-level evidence. |
| python3 tools/phase03.py prepare, start, check, migrate | Two disposable workspaces prepared. First eager baseline start exited 1 during service preparation; on-demand start exited 0. Sandboxed CLI status could not reach the runtime socket; authorized host status returned 0. Both local migration runs returned 0. |
| python3 tools/phase03.py health, integration, expiry, acceptance | Final codes 0 / 0 / 0 / 1 respectively. Startup diagnostics, recovery-test correction and expected SRS failures are detailed in sections 4, 8 and 12. |
| flutter build linux, web and apk with --debug --no-pub; local-manifest Web rebuild | All returned 0. Linux desktop bundle, Web output and Android APK produced. |
| Local headless Chrome capture and PNG inspection | Initial isolated browser resolver also blocked loopback and did not reach Flutter. Corrected the capture profile to permit loopback, repeated the run and verified Flutter's first frame and the login screenshot. |
| python3 tools/phase03.py backup, restore, demo twice, stop | Backup/restore and both demo operations returned 0; demo's second run preserved the first. Only owned stacks were stopped. |
| Python checks over 38 reachable Git commits and 556 unique blobs; Node syntax checks; YAML/shell validation | Completed without printing secret values from the credential scan. Candidate classes are recorded below. Workflow parsed, shell steps passed syntax checks. Remote CI has no execution result. |

## 19. Security findings

The prior Flutter hosted fallback and ignored CLI link metadata could route an ordinary developer to the wrong project. The fallback was removed; link files were preserved and excluded from the disposable workspaces. The history scan found recognizable demo passwords and a local database connection literal in historical seed/README/guide files. No confirmed production secret was identified by these patterns. An early source-inspection excerpt displayed a historical synthetic demo password; its value is omitted here. Check separately whether such a credential was ever reused before deciding on rotation or history remediation. No history was rewritten.

Generated passwords and keys are confined to private ignored workspaces. Clients use public publishable keys. Checks also cover secret-like formats and ignore behavior; a pattern scan cannot establish the absence of all possible secrets. No server credential was added to Flutter or CI.

## 20. Remaining blockers and owner actions

Keep production release on hold for R1, R2 and R3. Review the local evidence and authorize any hosted containment separately. Confirm named staging/production owners, approved platform versions, CMS and reviewer policies, session/OTP settings, consent and retention rules. A hosted CI run requires normal repository authorization. Real Brevo delivery, signed native releases, production restoration and full cross-device accessibility/compatibility remain outside the demonstrated baseline. [Decisions](DECISIONS.md)

## 21. Recommended scope for Phase 04

After separate owner authorization, use these fixtures and service tests to implement canonical Student/Alumni/Admin identity, status revocation, trusted Admin provisioning and authenticated all-platform access. Obtain the institutional CMS and applicant-review decisions first. Keep the R1 and R2 release gates visible to their assigned delivery phases. The current stopping point is project-owner review of Phase 03.
