# Selected verification output · Phase 06B

12 December 2026. These are result lines from local diagnostic runs. Full Flutter count includes the two historical preview suites. The prior independent R1 failure is tracked in the completion report.

## Flutter dependency lock

```text
Got dependencies!
```

## Starting Flutter suite

```text
00:56 +92: All tests passed!
```

## Final static analysis

```text
No issues found! (ran in 9.0s)
```

## Final Flutter suite

```text
01:04 +99: All tests passed!
```

## Embedded backend suites

```text
ok 1 - registration, approval and cross-feature access
ok 1 - administration
ok 1 - communities
ok 1 - local demo creates the six roles and preserves review changes on rerun
ok 1 - home
ok 1 - identity domains, projections, trusted grants and fail-closed roles
ok 1 - mentorship
ok 1 - mentorship sessions
ok 1 - messaging
ok 1 - notifications
ok 1 - post photo publication, storage policies, replay, moderation and cleanup
ok 1 - projects
ok 1 - recommendations
ok 1 - resources
```

## Standard local services

```text
PASSED migration, policy, trigger and private bucket catalog
PASSED synthetic actor matrix and idempotent replay
PASSED local Auth password login student
PASSED local Auth password login alumni
PASSED local Auth password login outsider
PASSED local Auth password login moved
PASSED local Auth password login pending
PASSED local Auth password login admin
PASSED Mailpit signup, numeric OTP, invalid OTP, recovery, server refresh and logout
PASSED REST actor isolation for conversations, projects and applicant
PASSED Edge bearer validation and authenticated dispatch
PASSED Edge serializable publish replay
PASSED private Storage upload, member download, checksum and anonymous denial
PASSED Realtime private topic membership
```

## Local identity

```text
PASSED immediate resend cooldown and short-password denial
PASSED real Auth registration, held CMS claim, synthetic consent and confirmed mailbox
PASSED public role, domain, consent, field and operator boundaries
PASSED concurrent normalized CMS reservation and idempotent owner retry
PASSED assigned alumni review, pending isolation, restricted fields, versioned resubmission and approval
PASSED audited reservation release and preserved ownership history
PASSED preexisting member token loses Edge, REST, Storage and new Realtime access
PASSED suspended claim requires a documented fraud review and self-edits cannot confer Alumni privileges
PASSED operator suspension defeats previous Admin session and private discussions stay participant-only
```

## Local receipt checks

```text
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
```

## Chrome storage

```text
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
```

## Repeatable production browser test

```text
PASSED production image decoding, SQLite recovery, gallery keyboard return and single-submit receipt reconciliation
```

## Project discard and restart

```text
PASSED Keep draft survived reload and explicit discard removed the local revision
```

## Linux native restart

```text
PASSED Linux Flutter restored live member and opened app-support SQLite file
PASSED Linux Flutter relaunch preserved generation and synthetic bookmark
```

## Final Linux build

```text
✓ Built build/linux/x64/debug/bundle/camp_connect_v2
```

## Final Android build

```text
✓ Built build/app/outputs/flutter-apk/app-debug.apk
```

## Final Web build

```text
✓ Built build/phase06b-final
```
