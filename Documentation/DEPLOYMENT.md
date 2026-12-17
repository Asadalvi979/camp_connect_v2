# Environment, release and recovery contract

## Environment separation

| Environment | Ownership and identity | Data and intended work | Gate |
|---|---|---|---|
| Local | Developer-owned explicit loopback URL plus matching local publishable key. Android Emulator host alias where needed. | Synthetic records, local mail capture, disposable containers, local policy tests. | Verify target identity before migrations/seed. No implicit hosted fallback. |
| Staging | Named institutional/team owner, separate project, credentials, storage and approved test sender. | Synthetic or expressly authorized sanitized fixtures. Real Auth/OTP, Storage, Realtime, concurrency, load, migration and restore rehearsals. | Secret-scoped CI job, environment identity check, approval for externally delivered test email. |
| Production | Explicitly selected production project and distribution artifacts. Named service/backup/incident owners. | Real campus data; least-privilege access, approved quotas, retention, monitoring and backups. | Owner authorizes each release and privileged migration after staging evidence, restore proof and rollback review. |

Phase 03 removed the hosted Flutter fallback. Development and test now use a validated public manifest from the owned local stack. Staging and production require their approved HTTPS project configuration. The local build/run procedure and recovery commands are in the [Phase 03 runbook](#phase-03-local-runbook).

## Safe setup sequence for a later authorized phase

1. Confirm target and tool availability. Phase 00 found Linux x86-64, Flutter SDK metadata 3.47.4 stable, Dart 3.13.3, Node 22.22.1, Git, Chrome, Android SDKs/ADB and Linux desktop tools. Supabase CLI, Docker, Deno, Swift and Xcode were absent from the inspected PATH. Installation/connection was outside Phase 01.
2. After environment authorization, prepare pinned project dependencies, local Docker/CLI stack and local mail inbox. Verify the actual API/DB hosts and local project identity before schema or fixture work. Use synthetic accounts only. Follow the retained [local workflow](../README.md).
3. Start from the reviewed immutable migration sequence, verify local SQL policies, private buckets, triggers, job and Edge version together, run seed only on the identified local stack, then run the harness and integrated checks. The [OTP templates](../supabase/templates/) and [config](../supabase/config.toml) need an environment-specific sender. OTP values in local config are not the approved production attempt/resend policy.
4. Promote a reviewed revision and configuration manifest to isolated staging, verify sender/domain with authorized mailboxes, rehearse migration and recovery, compare access/visibility before and after and record sanitized evidence. Do not promote local demo accounts or data.

## CI and release gates

| Stage | Evidence and outcome |
|---|---|
| Change review | SRS linkage, schema compatibility, rollback plan, dependency lock review, secret scanning and risk impact recorded. |
| Build and test | Clean analyzer, Flutter unit/widget suites, embedded backend tests, local Supabase policy/Storage/Auth/Realtime integration, relevant platform builds and accessibility checks. Publish sanitized results. |
| Migration rehearsal | Restore to isolated target, apply reviewed forward sequence, verify constraints, compare source/target ownership, data and ACLs, preserve evidence, measure time and service disruption. |
| Distribution | Android needs a production application ID and managed release signing. Current release uses debug signing. Web needs approved HTTPS host, callback origins, browser matrix and safe cache strategy. Selected desktop OSes need native runner validation, signing/packaging/update path and tested rollback. iOS requires separate owner selection and Apple toolchain. |
| Operations | Confirm service plan, quotas, cost thresholds, status/incident contacts, restore objectives and backup retention. Monitor latency/error rates, denied access anomalies, OTP delivery/failure, storage/DB capacity, stuck jobs and notification failures. Do not log codes, credentials, private conversations or evidence. |
| Release | Named owner signs artifact revision, environment identifiers, migration window, staging results and rollback checkpoint. Deploy in controlled stages and verify sign-in, representative allowed/denied access and object policy post-release. |

## Failure and recovery

Stop rollout on access widening, failed integrity checks, wrong environment, unavailable recovery or critical regressions. Restrict the affected surface, preserve evidence and notify the assigned incident owner through the approved process. Rotate affected secrets if disclosed. Restore compatible client/Edge release or guarded reads; rehearse database/object restoration and reconcile post-checkpoint writes before resuming. Re-run security and synthetic cross-role smoke checks, record time/loss against approved objectives and obtain owner approval. Keep backups encrypted and independently accessible to the authorized recovery owner. [Migration checkpoints](MIGRATION.md) · [Test plan](TESTING.md) · [Open operations decisions](DECISIONS.md)

## Phase 03 local runbook

Use Flutter 3.47.4 (Dart 3.13.3), Node 22.22.1, Python 3.11+ and the project-local Supabase CLI 3.6.0. The wrapper uses the native Linux runtime through the installed CLI. The project pin and lockfile are in supabase/. The official documentation describes project-local installation, the experimental native runtime on Ubuntu amd64, and local email capture. The recorded results and any outstanding gates are in the [Phase 03 report](CampConnect_Phase_03_Completion_Report.md). [CLI setup](https://supabase.com/docs/guides/local-development/cli/getting-started) · [Local runtime options](https://supabase.com/docs/guides/local-development/docker-and-native-runtimes) · [Mailpit](https://supabase.com/docs/guides/local-development/cli/testing-and-linting)

From the repository root:

```bash
npm ci --prefix supabase --no-audit
flutter pub get --enforce-lockfile
stack=$(python3 tools/phase03.py prepare)
python3 tools/phase03.py start "$stack"
python3 tools/phase03.py check "$stack"
python3 tools/phase03.py migrate "$stack"
python3 tools/phase03.py health "$stack"
python3 tools/phase03.py integration "$stack"
python3 tools/phase03.py manifest "$stack" --profile development
flutter run -d linux --dart-define-from-file=".phase03/$stack/development.json"
```

`prepare` creates a fresh marked workspace in .phase03/, copies the existing migrations, templates, Edge code and reviewed config, and assigns a separate local database/API port pair. The private CLI home and generated per-stack secrets live under .phase03/. Legacy linked-project metadata and ambient database, token, SMTP and Docker overrides are excluded. Bootstrap uses on-demand native service preparation. The first run downloads verified service archives. Check reports usable loopback host/port pairs; health makes real requests. Migrate uses the owned workspace's verified stack, with the CLI v3 local target and byte comparison of copied and checked-in migrations. Stop with `python3 tools/phase03.py stop "$stack"`. Stop preserves data. Reuse the generated name to resume. Create another workspace for clean reconstruction. Never run a linked reset, push or deployment as part of the local workflow.

**Configuration.** Flutter requires CAMPUS_ENV, SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY and CAMPUS_CONFIG_SHA256. Missing or inconsistent settings display a setup message before Supabase initialization. Development and test permit HTTP only on 127.0.0.1 or the Android emulator host alias with an explicit port. Release mode accepts only staging or production using a canonical HTTPS Supabase project origin. Only public publishable keys enter Flutter. Legacy anonymous JWTs and service keys are rejected. Scope a staging/production manifest to the owner-approved environment and obtain its URL/key pair together from that project. Pin lowercase SHA-256 of UTF-8 environment, canonical origin and publishable key joined by two newline separators, without a trailing newline. The digest detects configuration mixing; it is public and cannot establish trust in an arbitrarily authored manifest. Keep the approved deployment pairing independently in reviewed build settings. The local generator obtains and cross-checks the pair from its named CLI instance. No hosted settings are shipped. [Placeholder example](../config/campus.example.json)

**Devices.** Desktop/browser use the loopback manifest. For Android Emulator, add `--emulator` to the manifest command and use the generated development-android.json. For a separately authorized connected physical device, use USB ADB reverse on the individual API port printed by check, for example `adb reverse tcp:54321 tcp:54321`, then use the loopback development manifest. Keep the database, Mailpit and Studio off the LAN; review and remove only that ADB mapping after use. Android HTTP remains a debug-manifest setting. A successful build alone does not qualify a platform for release.

**Tests and recovery.** Run Flutter analysis/tests and both Node suites in [Testing](TESTING.md). Integration creates labeled synthetic identities and controlled rows in the owned stack. It tests Mailpit signup/recovery, password/session behavior, REST, private Storage, Realtime and the Edge handler. The separate acceptance command checks known R1 violations and exits nonzero on failure. Use `python3 tools/phase03.py demo "$stack"` only when the legacy synthetic examples are needed. Its generated password stays in the stack's private workspace. Never use demo identities on a hosted service.

For the representative recovery rehearsal, run integration on the source, then `python3 tools/phase03.py backup "$stack"`. Prepare a **different new name** with `recovery=$(python3 tools/phase03.py prepare)`, start and migrate it, then run `python3 tools/phase03.py restore "$recovery" --source "$stack"`. The backup is a selected synthetic row/identity manifest and a separate private PNG. Verification compares the source Auth UUID, four rows, policy state, member/anonymous access and SHA-256 of the restored bytes. Existing target identities/rows stop restoration. This exercise has a narrower scope than institutional recovery covering Auth configuration, all identities, database snapshots, all object versions, holds and agreed RPO/RTO. Stop both named stacks after the run.

**Troubleshooting.** Missing compile-time settings require regenerating and rebuilding with the correct manifest. A status identity mismatch requires inspecting the named disposable workspace; do not substitute another database URL. If an archive download or service startup fails, retain the owned stack, note the service and verify disk, archive-host access and CLI diagnostics. Retry the same stack with the pinned CLI. Local service downloads and loopback sockets require host permissions. Brevo staging qualification is separate: once approved, use only an owned staging project, a verified sender and synthetic authorized mailboxes; verify delivery, expiry, resend/attempt limits and recovery without logging codes.

## Registration email delivery

The Android emulator, desktop and Web clients send the registration request to Supabase Auth. The Student confirmation goes to the submitted Sahiwal student address. Alumni use their submitted personal email. The email subject is **Your CampConnect signup code**. The registration screen shows a masked destination. Email verification proves mailbox control; Alumni still follow the approval workflow.

**Local development.** The named disposable stack delivers into Mailpit. Open Mailpit in the host computer’s browser and select the newest confirmation addressed to your synthetic registration email. Use its six digits in the app. Mailpit ports are assigned per stack. The current checkout’s address and verification evidence are in the [OTP review](Phase12B/Email_Verification/README.md).

**Brevo on a hosted staging project.**

1. Authenticate the sending domain in Brevo and select a verified sender. In **Settings → SMTP & API → SMTP**, obtain the SMTP login and generate an SMTP key for the project. [Brevo sender and relay instructions](https://help.brevo.com/hc/en-us/articles/7924908994450-Send-transactional-emails-using-Brevo-SMTP)
2. In the intended Supabase project’s **Authentication → SMTP Settings**, enable custom SMTP. Use sender name **CampConnect**, the verified sender address, host `smtp-relay.brevo.com`, port `587`, the Brevo SMTP login as username, and the SMTP key as password. Store the key in Supabase’s server-side configuration. [Supabase custom SMTP](https://supabase.com/docs/guides/auth/auth-smtp)
3. Enable email confirmation. Set the hosted signup template to the repository’s **Confirm signup** content, including `{{ .Token }}`. Align the six-digit length, 300-second validity and 60-second resend interval with the reviewed local flow before qualifying that environment. [CampConnect confirmation template](../supabase/templates/confirmation.html) · [Supabase email templates](https://supabase.com/docs/guides/auth/auth-email-templates)
4. With an authorized test recipient, request a signup email from the app pointed at that staging project. Confirm inbox receipt, resend, numeric verification and the expected role/status route. Check Brevo’s transactional log if a message does not arrive. Record the outcome without storing any OTP or SMTP key.

## Phase 12D local configuration

Apply migration 202612160003 before enabling the Auth before-user-created hook against an existing populated environment. The named local workspace can stage the reviewed configuration while it is stopped. A future hosted change requires separate authorization and qualification. [Local procedure](Phase12D/Verification.md)
