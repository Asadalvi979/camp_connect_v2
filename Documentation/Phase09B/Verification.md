# Phase 09B verification

## Owner disposition · December 13, 2026

The owner accepted Phase 09 for local progression to Phase 10. The historical submission HTTP 500 and deployment-runtime reliability remain mandatory production release blockers. Historical attempts and judgments below retain their original context. [Owner decision](../DECISIONS.md)

All service commands used the owned synthetic stack `campconnect-p03-3bc388814164176a`. A short service name below expands to `python3 tools/phase03.py ACTION STACK`. MANIFEST and ANDROID_MANIFEST are the generated local test and emulator configuration files. No secrets are included.

## Cold and warm matrix

Each numbered cold run starts the same persisted stack after a stop. Its paired warm run leaves the services running. The eight event cases include the initial and refreshed socket, revocation, readmission, department transfer and return, fresh approval, and suspension. Each topic pair asserts an owner success and an unrelated member rejection. Timeouts and socket closure throw. The first event run preceded per-write elapsed-time instrumentation.

| Cycle | Event exit | Event groups | WAL ready ms | Confirmed write through observation ms | Join exit | Join pairs | Owner ACK ms | Unrelated reply ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| cold-1 | 0 | 8 | 2–210 | — | 0 | 3 | 10–32 | 5012–5033 |
| warm-1 | 0 | 8 | 3 | 210–304 | 0 | 3 | 13–32 | 5013–5016 |
| cold-2 | 0 | 8 | 2–211 | 227–631 | 0 | 3 | 17–28 | 5013–5027 |
| warm-2 | 0 | 8 | 3–8 | 195–306 | 0 | 3 | 14–41 | 5014–5028 |
| cold-3 | 0 | 8 | 2–210 | 223–665 | 0 | 3 | 13–42 | 5012–5024 |
| warm-3 | 0 | 8 | 1–3 | 228–446 | 0 | 3 | 12–17 | 5011–5015 |
| cold-4 | 0 | 8 | 2–211 | 290–713 | 0 | 3 | 19–46 | 5018–5028 |
| warm-4 | 0 | 8 | 2–4 | 229–305 | 0 | 3 | 9–29 | 5012–5015 |
| cold-5 | 0 | 8 | 2–213 | 234–645 | 0 | 3 | 13–22 | 5012–5018 |
| warm-5 | 0 | 8 | 2–4 | 228–321 | 0 | 3 | 17–74 | 5013–5051 |

## Command receipts

| Check | Command | Exit | Observed result |
|---|---|---:|---|
| Stopped at resumption | `P03 check STACK` | 1 | No running local stack returned by guarded status |
| Standard service checks | `P03 integration STACK` | 0 | 14 named groups |
| Identity checks | `P03 identity STACK` | 0 | 9 named groups |
| Account and profile | `P03 profiles STACK` | 0 | 7 named groups |
| Catalog | `P03 catalog STACK` | 0 | 5 named groups |
| First CMS run | `P03 cms STACK` | 1 | HTTP 504 in legacy profile request after three groups |
| Controlled CMS repeat | `P03 cms STACK` | 0 | 4 named groups |
| Communities | `P03 community STACK` | 0 | 11 named groups |
| Reviewed local fixture | `P03 community-fixture STACK` | 0 | 1 named groups |
| Independent FR-111 gate | `P03 acceptance STACK` | 0 | 15 named groups |
| Trusted receipts and photo publication | `P03 drafts STACK` | 0 | 17 named groups |
| Disconnects, loss, revocation and reconciliation | `P03 community-recovery STACK` | 0 | 16 named groups |
| Strict Broadcast slot and recovery checks | `P03 community-recovery STACK` | 1 | HTTP 500 during the second disconnected submission. One disconnected case had completed. |
| Strict suite with frozen, recorded operations | `P03 community-recovery STACK` | 0 | 16 groups including three receipt-checked disconnected publications |
| Final explicit topic checks | `P03 community-realtime STACK` | 0 | 3 named groups |
| Diagnostic lifecycle test | `timeout 45 flutter test --no-pub test/campus_snapshot_lifecycle_test.dart --name foreground` | 124 | Timeout after the final cancellation checkpoint |
| Initial mounted lifecycle test | `flutter test --no-pub test/campus_snapshot_lifecycle_test.dart` | 1 | Invalid paused-to-resumed Flutter lifecycle transition |
| Guarded resume startup | `P03 start STACK` | 0 | Existing persisted stack started |
| Observability staging | `P03 stage-functions STACK` | 0 | Updated functions copied to the owned workspace |
| Guarded restart · stop | `P03 stop STACK` | 0 | Previous runtime stopped |
| Guarded restart · start | `P03 start STACK` | 0 | Instrumented runtime started |
| Final exact-slot recovery | `P03 community-recovery STACK` | 0 | 16 groups including all three original-envelope replays |
| Final FR-111 | `P03 acceptance STACK` | 0 | 15 original independent groups |
| Final trusted receipts | `P03 drafts STACK` | 0 | 17 groups including validated photo publication |
| Final topic admissions | `P03 community-realtime STACK` | 0 | 3 owner ACKs and 3 explicit unrelated-account denials |
| Initial analyzer | `flutter analyze --no-pub` | 1 | Five control-flow style findings |
| Initial Flutter suite | `flutter test --no-pub --concurrency=2 --reporter expanded` | 1 | Two original snapshot lifecycle tests failed |
| Final analyzer | `flutter analyze --no-pub` | 0 | No issues |
| Final Flutter suite | `flutter test --no-pub --concurrency=2 --reporter expanded` | 0 | 122 passed |
| Embedded backend | `npm --prefix supabase test` | 0 | 28 passed across 18 files |
| Architecture | `node supabase/integration/architecture-gates.mjs` | 0 | 2 gates passed |
| Browser SQLite | `node tools/phase05_browser.mjs` | 0 | 11 groups passed in the completed run. A later interrupted repeat printed all 11 but has no terminal receipt |
| Web debug build | `flutter build web --debug --no-pub --no-web-resources-cdn --no-wasm-dry-run --output=build/phase09b-web --dart-define-from-file=MANIFEST` | 0 | Debug Web artifact built |
| Linux debug build | `flutter build linux --debug --no-pub --dart-define-from-file=MANIFEST` | 0 | Debug Linux artifact built |
| Android debug build | `flutter build apk --debug --no-pub --dart-define-from-file=ANDROID_MANIFEST` | 0 | Debug APK built |
| Browser · first | `node tools/phase07_ui.cjs STACK p09b-recovery` | 1 | 0 checkpoints. The first normal-event assertion could race an already-updated screen. |
| Browser · delivery | `node tools/phase07_ui.cjs STACK p09b-recovery` | 1 | 7 checkpoints. Miss, duplicate, stale read, manual refresh, automatic reconciliation and pause/resume observed. The routed socket did not rejoin within 45 seconds. |
| Browser · network | `node tools/phase07_ui.cjs STACK p09b-recovery` | 1 | 4 checkpoints. Native socket relay. Timed out during the manual refresh step after the disconnect capture. |
| Browser · access | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 1 | 1 checkpoint. The app exposed a combined denial message. The exact-text capture locator timed out. |
| Browser · access-label | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 1 | 2 checkpoints. Open-view removal and direct row denial passed. The runner looked for logout outside Settings. |
| Browser · access-settings | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 0 | 3 checkpoints. Open discussion cleared after membership removal. The second account signed in through the UI and received zero private rows. |
| Browser · service-reconnect | `node tools/phase07_ui.cjs STACK p09b-recovery reconnect` | 0 | 2 checkpoints. The same browser rejoined the private channel after a full owned-stack restart and displayed the committed post. |
| Browser · switch-latest | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 0 | 3 checkpoints. The held response contained the private post. Its queued replacement returned no IDs. Membership removal, sign-out, second sign-in and outsider denial passed. |
| Browser · native-delivery-final | `node tools/phase07_ui.cjs STACK p09b-recovery delivery` | 0 | 7 checkpoints. Ordinary, dropped and duplicate frames, stale reads, offline publication, manual and timed repair, and background/resume. See individual observations. |
| Browser · final-combined | `node tools/phase07_ui.cjs STACK p09b-recovery` | 1 | 9 checkpoints. Membership removal cleared the held private response. After logout, the runner timed out awaiting the second workspace. The gateway recorded logout HTTP 204 and no password sign-in request during that attempt. |
| Browser · auth-combined | `node tools/phase07_ui.cjs STACK p09b-recovery` | 1 | 8 checkpoints. Rejoined and recovered after the real restart. Position-based refresh activation timed out while preparing the delayed read. |
| Browser · switch-keyboard | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 1 | 2 checkpoints. Delayed-read denial passed. The real Auth password grant rejected the positional keyboard-entry attempt with HTTP 400. |
| Browser · switch-committed | `node tools/phase07_ui.cjs STACK p09b-recovery access` | 0 | 3 checkpoints. Completed all selected checkpoints. |
| Browser · end-to-end | `node tools/phase07_ui.cjs STACK p09b-recovery` | 0 | 10 checkpoints. Complete continuous browser session. All ten delivery, recovery, foreground, restart, revocation and second-account checkpoints passed. Final screenshots are from this execution. |
| Combined browser attempt · wrapper | `node tools/phase07_ui.cjs STACK p09b-recovery` | 143 (wrapper) | Browser reported a timeout clicking refresh after revocation. The shell terminated before the inner browser receipt was written. Eight earlier checkpoints are diagnostic only. |
| Final shutdown | `P03 stop STACK` | 0 | Owned stack stopped |

Cold starts 1 (exit 0), 2 (exit 0), 3 (exit 0), 4 (exit 0), 5 (exit 0). Inter-cycle stops 2 (exit 0), 3 (exit 0), 4 (exit 0), 5 (exit 0).

## Individual observations

### cold-1

Event exit 0. Topic exit 0.

```text
Observed Realtime WAL sender streaming after 210 ms
PASSED approved reader receives opaque event and can fetch new post
Observed Realtime WAL sender streaming after 2 ms
PASSED refreshed token reconnects and receives ordered delivery
PASSED existing socket after membership removal
PASSED reviewed readmission restores delivery
PASSED existing socket after department transfer
PASSED return to department keeps previous approval revoked
PASSED fresh private approval after department return restores delivery
PASSED existing socket after account suspension
Observed owner join result ok after 20 ms
Observed unrelated member join result error after 5012 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 10 ms
Observed unrelated member join result error after 5018 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 32 ms
Observed unrelated member join result error after 5033 ms
PASSED private-topic fresh connection and authorization 3
```

### warm-1

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 16 ms
Observed Realtime WAL sender streaming after 3 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 241 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 9 ms
Observed Realtime WAL sender streaming after 3 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 273 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 247 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 247 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 210 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 230 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 304 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 252 ms
PASSED existing socket after account suspension
Observed owner join result ok after 16 ms
Observed unrelated member join result error after 5015 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 32 ms
Observed unrelated member join result error after 5016 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 13 ms
Observed unrelated member join result error after 5013 ms
PASSED private-topic fresh connection and authorization 3
```

### cold-2

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 4703 ms
Observed Realtime WAL sender streaming after 211 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 631 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 8 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 264 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 227 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 233 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 244 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 237 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 241 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 245 ms
PASSED existing socket after account suspension
Observed owner join result ok after 17 ms
Observed unrelated member join result error after 5013 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 20 ms
Observed unrelated member join result error after 5027 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 28 ms
Observed unrelated member join result error after 5022 ms
PASSED private-topic fresh connection and authorization 3
```

### warm-2

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 17 ms
Observed Realtime WAL sender streaming after 3 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 257 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 24 ms
Observed Realtime WAL sender streaming after 8 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 306 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 239 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 278 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 222 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 226 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 208 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 195 ms
PASSED existing socket after account suspension
Observed owner join result ok after 14 ms
Observed unrelated member join result error after 5014 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 41 ms
Observed unrelated member join result error after 5017 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 30 ms
Observed unrelated member join result error after 5028 ms
PASSED private-topic fresh connection and authorization 3
```

### cold-3

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 4494 ms
Observed Realtime WAL sender streaming after 210 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 665 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 10 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 286 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 229 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 225 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 223 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 236 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 301 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 258 ms
PASSED existing socket after account suspension
Observed owner join result ok after 13 ms
Observed unrelated member join result error after 5012 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 24 ms
Observed unrelated member join result error after 5022 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 42 ms
Observed unrelated member join result error after 5024 ms
PASSED private-topic fresh connection and authorization 3
```

### warm-3

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 15 ms
Observed Realtime WAL sender streaming after 3 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 255 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 8 ms
Observed Realtime WAL sender streaming after 1 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 289 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 446 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 313 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 278 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 266 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 228 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 246 ms
PASSED existing socket after account suspension
Observed owner join result ok after 17 ms
Observed unrelated member join result error after 5011 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 16 ms
Observed unrelated member join result error after 5015 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 12 ms
Observed unrelated member join result error after 5011 ms
PASSED private-topic fresh connection and authorization 3
```

### cold-4

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 7662 ms
Observed Realtime WAL sender streaming after 211 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 713 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 15 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 343 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 340 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 440 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 290 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 355 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 360 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 324 ms
PASSED existing socket after account suspension
Observed owner join result ok after 46 ms
Observed unrelated member join result error after 5025 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 19 ms
Observed unrelated member join result error after 5028 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 24 ms
Observed unrelated member join result error after 5018 ms
PASSED private-topic fresh connection and authorization 3
```

### warm-4

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 17 ms
Observed Realtime WAL sender streaming after 4 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 305 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 10 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 255 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 264 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 243 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 229 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 278 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 304 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 259 ms
PASSED existing socket after account suspension
Observed owner join result ok after 29 ms
Observed unrelated member join result error after 5014 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 9 ms
Observed unrelated member join result error after 5015 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 15 ms
Observed unrelated member join result error after 5012 ms
PASSED private-topic fresh connection and authorization 3
```

### cold-5

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 5758 ms
Observed Realtime WAL sender streaming after 213 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 645 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 12 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 280 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 264 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 264 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 260 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 234 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 273 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 235 ms
PASSED existing socket after account suspension
Observed owner join result ok after 22 ms
Observed unrelated member join result error after 5018 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 13 ms
Observed unrelated member join result error after 5017 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 16 ms
Observed unrelated member join result error after 5012 ms
PASSED private-topic fresh connection and authorization 3
```

### warm-5

Event exit 0. Topic exit 0.

```text
Observed authenticated personal-topic ACK after 18 ms
Observed Realtime WAL sender streaming after 4 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 308 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 9 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 263 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 243 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 321 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 289 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 228 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 238 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 247 ms
PASSED existing socket after account suspension
Observed owner join result ok after 17 ms
Observed unrelated member join result error after 5013 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 22 ms
Observed unrelated member join result error after 5026 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 74 ms
Observed unrelated member join result error after 5051 ms
PASSED private-topic fresh connection and authorization 3
```

## Recovery, security and receipt assertions

### recovery

- approved reader receives opaque event and can fetch new post
- refreshed token reconnects and receives ordered delivery
- disconnected commit and protected reconciliation 1
- disconnected commit and protected reconciliation 2
- disconnected commit and protected reconciliation 3
- voluntary leave denies delivery and recovery reads
- review after leave restores both paths
- existing socket after membership removal
- reviewed readmission restores delivery
- existing socket after department transfer
- return to department keeps previous approval revoked
- fresh private approval after department return restores delivery
- pending account on its own topic cannot receive community content or recover rows
- switch back to approved account restores protected reads and delivery
- archive invalidates the open view, denies publication and denies recovery reads
- existing socket after account suspension

### exact-slot

- approved reader receives opaque event and can fetch new post
- refreshed token reconnects and receives ordered delivery
- disconnected commit and protected reconciliation 1

### strict

- approved reader receives opaque event and can fetch new post
- refreshed token reconnects and receives ordered delivery
- disconnected commit and protected reconciliation 1
- disconnected commit and protected reconciliation 2
- disconnected commit and protected reconciliation 3
- voluntary leave denies delivery and recovery reads
- review after leave restores both paths
- existing socket after membership removal
- reviewed readmission restores delivery
- existing socket after department transfer
- return to department keeps previous approval revoked
- fresh private approval after department return restores delivery
- pending account on its own topic cannot receive community content or recover rows
- switch back to approved account restores protected reads and delivery
- archive invalidates the open view, denies publication and denies recovery reads
- existing socket after account suspension

### gate

- migration, policy, trigger and private bucket catalog
- synthetic actor matrix and idempotent replay
- local Auth password login student
- local Auth password login alumni
- local Auth password login outsider
- local Auth password login moved
- local Auth password login pending
- local Auth password login admin
- R1 positive control: owner can read the private post and file
- R1 row denial for alumni
- R1 file denial for alumni
- R1 row denial for outsider
- R1 file denial for outsider
- R1 row denial for moved
- R1 file denial for moved

### receipts

- project first receipt lookup
- project concurrent submission and lost acknowledgement
- project reconciliation after ignored response
- project rejects changed payload and stale epoch
- receipt rows denied through member REST
- another owner cannot reuse or inspect an operation
- removed project receipt denied
- managed photo upload and receipt permission
- post first receipt lookup
- post concurrent submission and lost acknowledgement
- post reconciliation after ignored response
- post rejects changed payload and stale epoch
- department changed before replay
- membership revoked before replay
- invalid project retains no server receipt
- Suspended blocks queued submission
- Deactivated blocks queued submission

## Final evidence boundaries

- The full Flutter and Android rows use final terminal receipts. An earlier interrupted Flutter run and the interrupted SQLite repeat have no final exit and contribute zero passes.
- The first strict exact-slot run exited 1 on disconnected case two. In the preserved group, the first disconnected post and receipt were present. The second case had neither a new post nor a corresponding receipt. The gateway returned 500 on the initial submission at 06:34:41.184 UTC. The worker’s generic error precedes it by 95 ms. No retained request or operation ID links that exception to a specific dependency. Two complete strict repeats exited 0. [Failure analysis and next action](../CampConnect_Phase_09B_Realtime_Closure_Report.md#19-acceptance-disposition)
- CMS returned HTTP 504 during its fourth group on a legacy profile request. The unchanged controlled repeat exited 0 with four groups. Its original timeout cause remains undetermined.
- Results are scoped to the named synthetic native runtime. Hosted configuration, a second runtime, native-device interaction and Phase 14 messaging remain outside this qualification.

## Browser checkpoints

A command with exit 1 is a failed run. Its completed observations are listed for diagnosis. The browser uses the production Flutter entry, synthetic Auth sessions, real Edge publication and protected REST reads. A loopback relay changes only the test browser’s WebSocket traffic. The pause test dispatches browser visibility events. It counts protected queries during a 65-second hidden interval. Compact captures use a Chromium viewport.

### ui-first · exit 1



- Capture failed undefined AssertionError
- Recovery runner location phase09b_ui.cjs:102

### ui-delivery · exit 1

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 35599 ms
- background refresh paused and resume reconciled

- Observation unavailable personal channel rejoined after restart {"binary":4,"personalBroadcast":4,"otherBroadcast":0} reads 10
- Capture failed automatic-foreground-recovery AssertionError
- Recovery runner location phase09b_ui.cjs:90

### ui-network · exit 1

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data

- Capture failed temporarily-disconnected TimeoutError
- Recovery runner location phase09b_ui.cjs:162

### ui-access · exit 1

- normal broadcast and authorized read

- Capture failed revoked-open-discussion TimeoutError
- Recovery runner location phase09b_ui.cjs:215
- Visible semantics markers {"Discussion unavailable":10,"Refresh discussion":10,"Back":8,"Recovery studio":7}

### ui-access-label · exit 1

- normal broadcast and authorized read
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot

- Capture failed revoked-open-discussion TimeoutError
- Recovery runner location phase09b_ui.cjs:224
- Visible semantics markers {"Home":9,"Communities":10,"Groups":9,"My groups":1,"Discover":1,"Requests and suggestions":8}

### ui-access-settings · exit 0

- normal broadcast and authorized read
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot
- second account could discover the group but could not recover its private post

### ui-service-reconnect · exit 0

- normal broadcast and authorized read
- original browser session reconciled after named service restart

### ui-switch-latest · exit 0

- normal broadcast and authorized read
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot
- second account could discover the group but could not recover its private post

### ui-native-delivery-final · exit 0

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 46871 ms
- background refresh paused and resume reconciled

### ui-final-combined · exit 1

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 33364 ms
- background refresh paused and resume reconciled
- original browser session reconciled after named service restart
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot

- Capture failed revoked-open-discussion TimeoutError
- Recovery runner location phase09b_ui.cjs:480
- Visible semantics markers {"Password":8,"Back":6}

### ui-auth-combined · exit 1

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 33274 ms
- background refresh paused and resume reconciled
- original browser session reconciled after named service restart

- Capture failed reconnected-after-restart TimeoutError
- Recovery runner location phase09b_ui.cjs:434
- Visible semantics markers {"New post":10,"replies":17,"Refresh discussion":10,"Back":8,"Recovery studio":17}

### ui-switch-keyboard · exit 1

- normal broadcast and authorized read
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot

- Capture failed revoked-open-discussion AssertionError
- Recovery runner location phase09b_ui.cjs:502
- Visible semantics markers {"Password":8,"Back":6}

### ui-switch-committed · exit 0

- normal broadcast and authorized read
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot
- second account could discover the group but could not recover its private post

### ui-end-to-end · exit 0

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 47704 ms
- background refresh paused and resume reconciled
- original browser session reconciled after named service restart
- membership removal cleared the open discussion and denied protected REST, including a delayed snapshot
- second account could discover the group but could not recover its private post

### Combined browser attempt · wrapper exit 143

- normal broadcast and authorized read
- dropped real broadcast; manual protected read recovered the committed post
- duplicate real broadcast rendered one post
- slow in-flight snapshot followed by latest authorized data
- manual refresh while WebSocket unavailable
- automatic foreground reconciliation without manual refresh after 47319 ms
- background refresh paused and resume reconciled
- original browser session reconciled after named service restart

The denial panel was captured. A subsequent redundant refresh click timed out. The isolated access run observes the actual queued replacement after releasing the held protected response.

## Staged Edge recovery and topic results

Recorded by the final, staged local functions run. Operation prefixes refer to synthetic fixture journals.

```text
Observed authenticated personal-topic ACK after 5090 ms
Observed Realtime WAL sender streaming after 244 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 666 ms
PASSED approved reader receives opaque event and can fetch new post
Observed authenticated personal-topic ACK after 7 ms
Observed Realtime WAL sender streaming after 2 ms
Observed confirmed write, 1 opaque signals and 1 authorized rows within 278 ms
PASSED refreshed token reconnects and receives ordered delivery
Observed pending operation dd7ea240 without a prior receipt
Observed authenticated personal-topic ACK after 9 ms
Observed Realtime WAL sender streaming after 3 ms
PASSED disconnected commit and protected reconciliation 1
Observed pending operation 3b5dcf6e without a prior receipt
Observed authenticated personal-topic ACK after 8 ms
Observed Realtime WAL sender streaming after 2 ms
PASSED disconnected commit and protected reconciliation 2
Observed pending operation 20a8198f without a prior receipt
Observed authenticated personal-topic ACK after 9 ms
Observed Realtime WAL sender streaming after 3 ms
PASSED disconnected commit and protected reconciliation 3
Observed confirmed write, 0 opaque signals and 0 authorized rows within 216 ms
PASSED voluntary leave denies delivery and recovery reads
Observed confirmed write, 1 opaque signals and 1 authorized rows within 218 ms
PASSED review after leave restores both paths
Observed confirmed write, 0 opaque signals and 0 authorized rows within 255 ms
PASSED existing socket after membership removal
Observed confirmed write, 1 opaque signals and 1 authorized rows within 247 ms
PASSED reviewed readmission restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 244 ms
PASSED existing socket after department transfer
Observed confirmed write, 0 opaque signals and 0 authorized rows within 232 ms
PASSED return to department keeps previous approval revoked
Observed confirmed write, 1 opaque signals and 1 authorized rows within 247 ms
PASSED fresh private approval after department return restores delivery
Observed confirmed write, 0 opaque signals and 0 authorized rows within 269 ms
PASSED pending account on its own topic cannot receive community content or recover rows
Observed confirmed write, 1 opaque signals and 1 authorized rows within 233 ms
PASSED switch back to approved account restores protected reads and delivery
PASSED archive invalidates the open view, denies publication and denies recovery reads
Observed confirmed write, 0 opaque signals and 0 authorized rows within 211 ms
PASSED existing socket after account suspension
Observed owner join result ok after 16 ms
Observed unrelated member join result error after 5014 ms
PASSED private-topic fresh connection and authorization 1
Observed owner join result ok after 30 ms
Observed unrelated member join result error after 5014 ms
PASSED private-topic fresh connection and authorization 2
Observed owner join result ok after 44 ms
Observed unrelated member join result error after 5015 ms
PASSED private-topic fresh connection and authorization 3
```

## UI evidence

| State | Desktop 1440 × 960 | Compact 390 × 844 |
|---|---|---|
| automatic foreground recovery | [Desktop](screenshots/automatic-foreground-recovery-desktop.png) | [Compact](screenshots/automatic-foreground-recovery-mobile.png) |
| duplicate event single post | [Desktop](screenshots/duplicate-event-single-post-desktop.png) | [Compact](screenshots/duplicate-event-single-post-mobile.png) |
| manual refresh offline | [Desktop](screenshots/manual-refresh-offline-desktop.png) | [Compact](screenshots/manual-refresh-offline-mobile.png) |
| missed event recovered | [Desktop](screenshots/missed-event-recovered-desktop.png) | [Compact](screenshots/missed-event-recovered-mobile.png) |
| reconnected after restart | [Desktop](screenshots/reconnected-after-restart-desktop.png) | [Compact](screenshots/reconnected-after-restart-mobile.png) |
| revoked open discussion | [Desktop](screenshots/revoked-open-discussion-desktop.png) | [Compact](screenshots/revoked-open-discussion-mobile.png) |
| switched account denied | [Desktop](screenshots/switched-account-denied-desktop.png) | [Compact](screenshots/switched-account-denied-mobile.png) |
| temporarily disconnected | [Desktop](screenshots/temporarily-disconnected-desktop.png) | [Compact](screenshots/temporarily-disconnected-mobile.png) |
