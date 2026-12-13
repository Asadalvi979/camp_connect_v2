# CampConnect Phase 09B · Realtime reliability and recovery

**Current owner disposition · December 13, 2026.** Qualified local acceptance authorizes Phase 10. The subsequent engineering sections preserve the observations and recommendation presented to the owner.

> Approve qualified local acceptance and proceed with Phase 10. Preserve unresolved publication HTTP 500 and deployment-runtime reliability as mandatory production release blockers. Additional feedback: None.


**Engineering recommendation before owner review.** The final strict suite passed. The internal cause of the earlier HTTP 500 during publication is still unclassified. [Command receipts and captures](Phase09B/Verification.md)

## 1. Starting state

The December 13, 2026 run resumed on `main` at `c01d3bb72054c6c0f8ec11ec0e975ed85b8020b6`. The index was empty. The working tree contained 66 tracked changes and 67 untracked entries spanning several phases. The guarded status check returned exit 1 before the first start, consistent with the recorded shutdown. At the later verification handoff, Git reported 67 tracked changes and 72 untracked entries with the same HEAD and an empty index. The guarded stack was resumed from its persisted data. All service work used the existing synthetic stack `campconnect-p03-3bc388814164176a`. SRS v1.3 retained SHA-256 `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. [Phase 09 baseline](CampConnect_Phase_09_Completion_Report.md)

## 2. Historical failure classes

- **Delivery after an ACK.** The database contained the committed checkpoint. The subscribed client received zero broadcasts within 15 seconds.
- **Join failure.** The warm private-topic test failed during its first pair. It did not record whether the owner or the unrelated actor was waiting or whether the socket closed. The subsequent timed probe obtained three legitimate owner acknowledgements and three explicit unrelated-account denials. [Original receipts](Phase09/Verification.md)

## 3. Confirmed observations and hypotheses

The later join failed at 06:09:17 UTC. The owned service logged registry and metrics initialization at 06:09:21 and replication initialization at 06:09:25. This supports reinitialization near the join failure. The available supervisor record does not identify its initiating signal or cause. Service unavailability, contention on this development host, and an unready replication connection remain possible contributors. No retained measurement establishes an out-of-memory termination. The earlier missed checkpoint is a separate observation. A WAL sender becoming ready after a join is measurable, but those historical logs cannot prove which component lost that event.

Code inspection established a separate client race. If a new invalidation arrived during a successful protected read, the stream could deliver the old result before executing the pending read. The regression test holds the first result open, invalidates the view, then publishes only the second authorized result. This addresses view correctness independently of the two historical transport failures.

### Strict disconnect case two · December 13, 2026

The strict run exited 1. In the synthetic group created at 06:33:44.064 UTC, PostgreSQL contained both expected ordering posts and the first disconnected publication at 06:33:59.478 UTC. Its receipt prefix was `0164bfc4`. The second disconnected publication left no corresponding post or receipt in that group. The Edge worker logged a generic error at 06:34:41.089 UTC. At 06:34:41.184 UTC the gateway recorded HTTP 500 on `POST /functions/v1/campus`. The fixture’s call order places the exception at the initial `submitDraft` for case two, before its receipt lookup, protected read, reconnect or replay. The reader had previously acknowledged its personal channel and the exact Broadcast slot was streaming.

The retained Edge record omitted the action, internal error code, request ID and operation ID. The PostgreSQL and Storage records provided no matching internal error. Auth logged template-reloader updates and Realtime logged metrics in the surrounding interval. Worker lifetime warnings were present around the run, without an identifier linking them to this request. The records establish the request boundary and lack of a second committed publication. They cannot distinguish a failure in token validation, dispatch, database execution or another dependency. The original second operation existed only in process memory. A replay of that exact historical operation is blocked.

The strict fixture now journals each new frozen synthetic envelope before sending, checks its authoritative receipt first, and reuses the same envelope through confirmation and replay. A failed call reports the stage and presence of the corresponding receipt and row. The staged Edge function returns an opaque request ID on an unexpected 500 and logs a bounded diagnostic code, dispatch boundary and validated operation where available. Two fresh complete strict runs exited 0, including the exact second-disconnect scenario. Each tested three distinct publications. These changes improve diagnosis and recovery evidence. The historical exception remains unresolved. [Strict fixture](../supabase/integration/phase09-events.mjs) · [Edge diagnostics](../supabase/functions/campus/index.ts)

## 4. Runtime compatibility

The guarded tool selects the experimental native runtime with Supabase CLI 3.6.0. The installed Realtime release descriptor identifies 2.190.3 and Erlang runtime 16.4.0.8. The Edge distribution is v1.81.0-r0. Its bundled executable reports `edge-runtime 0.1.0` and Deno 2.1.4. PostgreSQL reported 17.12. The project locks `supabase_flutter` 2.18.3 and `realtime_client` 2.13.2. Docker and Podman executables and their standard service sockets were unavailable. A second nonproduction runtime was not tested.

Supabase documents private Broadcast authorization at channel join and when a new JWT reaches Realtime. CampConnect independently selects currently eligible recipients at commit and rechecks the user on each protected read. The 2.190.3 release notes list a metrics dependency update and do not attribute either observed failure to it. [Authorization](https://supabase.com/docs/guides/realtime/authorization) · [Realtime architecture](https://supabase.com/docs/guides/realtime/architecture) · [2.190.3 release](https://github.com/supabase/realtime/releases/tag/v2.190.3) · [Local development runtime](https://supabase.com/docs/guides/local-development/cli/getting-started)

## 5. Readiness and observation boundaries

A usable connection requires a successful database query, real Auth login, a WebSocket upgrade, and an acknowledged join of the reader’s personal topic. Event qualification additionally requires an active logical WAL sender. The stricter diagnostic matches the actual Broadcast slot prefix, current database and `pgoutput`. A committed marker on that same topic must reach the client before publication, and a second marker bounds the observations after publication. The join and event deadlines are 15 seconds, WAL readiness is bounded at 20 seconds, and guarded HTTP requests have a 30-second deadline. A socket timeout, close, or infrastructure error fails the private-topic probe. Authorization rejection requires an explicit protocol response. [Service probe](../supabase/integration/phase09-events.mjs) · [Join checks](../supabase/integration/transport.mjs)

## 6. Client recovery architecture

PostgreSQL remains authoritative. A community broadcast carries an empty application object with a service-generated transport ID. Events prompt RLS-protected reads. Posting, commenting, and reacting stay on their existing write paths. Invalidations schedule reads only. Post publication remains successful once its trusted receipt is confirmed.

The shared Flutter subscription observes the personal channel, Auth token refresh, account/session changes and foreground resume. Reopening a listener starts a protected read. A discussion has a keyboard-accessible refresh action and a quiet reconnecting notice. The installed SDK owns socket and channel retries, using exponential delays from one second up to ten seconds. Home, discussion queries and file reads share one foreground fallback timer while at least one listener exists.

The implementation policy uses one 60-second fallback tick, stopped in the background, and an 80-millisecond batching window for nearby signals. Each visible query has at most one read in flight and one outstanding refresh. An invalidation advances the revision immediately. Only the latest result for the same account and session reaches the screen. The identity gate continues to replace private routes on an authorization epoch change. Protected images clear their old bytes on invalidation. Server access changes take effect on the next request; a disconnected client cannot observe a change before it receives a signal or reconciles. [Read coordinator](../lib/backend/authorized_refresh.dart) · [Subscription management](../lib/backend/campus_backend.dart)

## 7. Cold and warm qualification

Five complete cold starts and five warm cycles used the final 20-migration schema. All ten event runs passed eight controls each. Each cycle also ran three authorized/unauthorized private-topic pairs. No positive control depended on an arbitrary sleep. The ledger records each exit and measured ranges. The first cold run predates per-write timing instrumentation. [Individual cycles](Phase09B/Verification.md#cold-and-warm-matrix)

## 8. Failed and successful attempts

Historical broadcast loss and join failure remain in the original ledger. During 09B, the initial Flutter implementation caused two existing snapshot lifecycle tests to fail because it rejected signed-out streams before their authorized read. The shared read path now fences an anonymous session separately, which preserves the original behavior and keeps PostgreSQL permissions intact. The first analyzer run also reported five style findings. A CMS run timed out at a legacy profile request with HTTP 504 after three groups. The ledger keeps separate command results for subsequent runs. [Command receipts](Phase09B/Verification.md#command-receipts)

## 9. Missed-event and disconnect recovery

The recovery suite deliberately closed the reader socket in three independent cases, committed a new post through its original immutable submission envelope, resolved its receipt, and read exactly one row while disconnected. Each new socket authenticated, crossed a real checkpoint and read the same row. Replaying the identical submission returned the same result. Flutter tests independently exercise duplicate signals, a burst during a slow read, cancellation, account switching and foreground resume. [Recovery checks](Phase09B/Verification.md#recovery-security-and-receipt-assertions)

## 10. Authorization and revocation

The real-service matrix retained an established socket while memberships and academic assignments changed. Removal, voluntary leave, department transfer, return without fresh approval, account suspension and archive denied the protected recovery read. Fresh private admission restored delivery and data. A pending applicant on its own permitted personal topic received no protected community invalidation or row. Switching back to the approved account restored the positive control. Archive can deliver an opaque wake-up so an existing screen can clear its contents. Every observed production event in the check contained only the transport ID. [Recovery and revocation assertions](Phase09B/Verification.md#recovery-security-and-receipt-assertions)

## 11. Independent FR-111 results

The original gate checks legitimate post and image reads for the owner and both reads for each of the three ineligible actors. The independent command exited 0 with 15 groups, both before and after staging the Edge diagnostics. [FR-111 assertions](Phase09B/Verification.md#gate)

## 12. Photo publication and receipts

The original suite covers the valid photo that previously returned HTTP 400, concurrent submission, missing acknowledgement, immutable payload conflicts, changed epoch and revocation before retry. Both independent commands exited 0 with all 17 groups, including after staging the Edge diagnostics. [Receipt assertions](Phase09B/Verification.md#receipts)

## 13. Flutter and backend regressions

The command ledger identifies the final analyzer, complete Flutter suite, embedded backend, standard services, identity, account/profile, catalog, CMS, communities, architecture and browser SQLite checks. The full Flutter suite exited 0 with 122 tests. Static analysis exited 0. The embedded backend passed 28 tests across 18 files. Expanded communities passed 11 groups. Standard services passed 14, identity 9, profiles 7, catalog 5 and architecture 2. The controlled CMS rerun passed all four without a code or format change. The original legacy personal-profile HTTP 504 remains recorded. The completed browser SQLite run passed 11 groups. An interrupted repeat printed those groups but supplied no terminal receipt. [Command receipts](Phase09B/Verification.md#command-receipts)

## 14. Migration state

A guarded database read confirmed 20 applied migrations through `202612130004`. Phase 09B adds no migration. Fresh reconstruction and six historical reconciliation groups were verified during Phase 09 on the identical schema and were not repeated in 09B. [Prior reconstruction and rehearsal](Phase09/Verification.md)

## 15. Builds and runtime evidence

Android, Linux and Web debug builds each exited 0. The Web artifact used the production Flutter entry and the generated loopback manifest. Browser screenshots exercise the production Web entry at 1440 × 960 and 390 × 844. The compact viewport is browser evidence. Physical-device behavior and screen-reader qualification remain open. [Build receipts](Phase09B/Verification.md#command-receipts)

## 16. Screenshots

The production browser uses real synthetic users and real local Auth, Edge and REST. Only its Realtime connection is fault-injected. The image index lists completed captures. Original Phase 09 screenshots remain in their own directory. [09B screenshot index](Phase09B/Verification.md#ui-evidence) · [Phase 09 screenshots](Phase09/Verification.md#production-entry-screenshots)

The final end-to-end production-browser command exited 0 with all ten checkpoints in a single page session. Automatic recovery displayed the committed post 47,704 ms after publication. The same run confirmed the replacement query after revocation, the second account’s real Auth response and its denied private row. The final eight screenshot pairs were captured during this successful execution. Earlier combined runs and the individual focused runs retain their own receipts.

The independent delivery scenario exited 0. It observed an actual broadcast, deliberately dropped or duplicated subsequent frames, released a slow protected read during a newer publication and recovered a disconnected write by manual refresh. The automatic foreground fallback displayed another post after 46,871 ms from publication. The hidden discussion made zero periodic queries over 65 seconds and refreshed on resume.

The focused browser run kept the original Chromium page and Auth session alive through a full stop and start of the named local services. After a new private-channel acknowledgement the page showed the post committed while its socket was disconnected. Another run held a real successful REST response containing a private post, removed the viewer’s membership and observed the open discussion clear. Releasing the stale response triggered an authorized replacement that returned zero IDs. The viewer then signed out through Settings, signed in as another synthetic account, opened the private group’s preview and saw the denial state. Direct REST returned zero rows for both ineligible viewers. Eight paired captures cover manual and automatic recovery, duplicates, the outage, restart, revocation and account switching. [Browser checkpoints](Phase09B/Verification.md#browser-checkpoints) · [Screenshot index](Phase09B/Verification.md#ui-evidence)

## 17. Changed files

- Flutter subscription and reconciliation in `lib/backend/{campus_backend,authorized_refresh}.dart`. Home, discussion and authenticated images in `lib/features/{member_home,community_discussion,community_photos}.dart`.
- Tests in `test/{phase09b_refresh,campus_snapshot_lifecycle}_test.dart`, `supabase/integration/{phase09-events,transport}.mjs` and `tools/{phase03.py,phase07_ui.cjs,phase09b_ui.cjs}`.
- Edge diagnostics in `supabase/functions/campus/index.ts`.
- The report, Phase 09B verification ledger, new screenshots and the Phase 09 addendum. The canonical project records link to this disposition. Prior phase changes remain in the working tree.

## 18. Remaining blockers and production gates

**Open local publication gate.** The internal cause of the strict case-two HTTP 500 remains unknown.

**Historical transport uncertainty.** The initiating cause of the historical reinitialization and the earlier lost broadcast remain unconfirmed. Local recovery evidence does not qualify a hosted service or future private messaging, typing or read receipts.

**Deferred for independent qualification.** Hosted community security and possible incident review, existing bearer links, R2 academic resources, institutional catalog approval, independent CMS ownership assurance, OTP attempt limits, trusted Admin inactivity, actual Brevo delivery, device accessibility, production backup and restoration, and production release approval.

**Not run here.** Hosted operations, a second supported runtime, physical native-device interaction, disaster recovery and deployment.

## 19. Acceptance disposition

**Keep Phase 09 open.** The owner’s mandatory publication gate requires a resolved application failure or conclusive evidence of an isolated infrastructure failure. Two passing strict executions and a missing second commit do not establish either conclusion. The engineering owner’s next action is to capture a correlated occurrence during the case-two strict test on an isolated deployment-equivalent runtime. Match the returned request ID and frozen operation to its Edge stage, server diagnostic and PostgreSQL outcome, then verify the specific correction with the original envelope. The local runner now preserves that envelope for subsequent cases. If the exception does not recur, retain the open classification and seek owner disposition. Production and Phase 10 remain gated.

| Owner gate | Local disposition |
|---|---|
| Historical strict submission HTTP 500 | **Open.** The initial submit failed before a second committed publication could be identified. Original operation ID and internal cause are unavailable. |
| FR-111 and trusted publication | **Passed.** The independent suites exited 0 with 15 and 17 groups. |
| Missed broadcasts and authorized recovery | **Passed on the owned stack.** Six disconnected publications across the two strict repeats reconciled without duplication. |
| Browser recovery and access changes | **Passed.** All ten checkpoints in one production-entry browser run, exit 0. Focused delivery, restart and access scenarios also exited 0. |
| Final application regression | **Passed locally.** Clean analysis, 122 Flutter tests, 28 embedded backend tests and Android, Linux and Web debug builds. |
| Deployment-runtime security and availability | **Deferred.** The named native runtime is experimental. The intended deployment and second-runtime comparison remain unqualified. |

The final guarded stop of `campconnect-p03-3bc388814164176a` exited 0 after the combined browser run. [Shutdown receipt](Phase09B/Verification.md#command-receipts)

## 20. Recommended Phase 10 scope

After the owner accepts the disposition, the roadmap assigns Phase 10 to Home and the hybrid social feed. Use the existing eligible community data, latest-first pagination and audience-checked queries. Keep the announcement audience dependency explicit. This report authorizes no Phase 10 implementation. [Roadmap](ROADMAP.md#10-home-and-hybrid-social-feed)
