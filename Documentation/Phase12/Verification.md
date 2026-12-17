# Phase 12 verification ledger

All user data discussed here belongs to the synthetic disposable environment. Dates in command receipts are UTC.

## Starting state

The initial checkout was main at `0d6581bf202c48b133408c46c778139a3187617f`, one commit ahead of its tracking branch. The index was empty. The existing Phase 11D working changes and untracked review evidence were preserved. All 366 paths in the prior source manifest matched. Its digest was `845fc4de29e5e6e1890396e74472f08eac23d49772b80aed18276393c0218b71`. Baseline SRS digest matched the Phase 12 brief.

The starting host had eight logical CPUs, about 2.5 GiB available memory and 3.3 GiB occupied swap. On resume it reported 2.8 GiB available and 3.8 GiB occupied swap. Heavy verification was serialized. The first local CLI check returned exit 1 with the stack stopped. Starting stack `campconnect-p03-3bc388814164176a` exited 0. Its Postgres 17.12, Auth, REST, Mailpit, Storage, Studio, Edge and Realtime health checks passed. No hosted environment was used.

## Database cutover and independent sessions

| Command against the named local stack | Exit | Observation |
|---|---:|---|
| `python3 tools/phase03.py mentorship-inventory <stack>` | 0 | Zero historical mentorship documents in this disposable database. Historical migration qualification uses separate representative data. |
| `python3 tools/phase03.py stage-migrations <stack>` | 0 | Owner-checked copy staged migration 202612140001. An earlier automatic approval review could not complete while workspace credits were exhausted. |
| `python3 tools/phase03.py migrate <stack>` | 0 | All 24 migration filenames verified. |
| `python3 tools/phase03.py stage-functions <stack>`, followed by `stop` and `start` | 0 each | Reloaded the staged Edge source. |
| `python3 tools/phase03.py mentorship <stack>` | 0 | Independent live Auth actors, concurrent requests and lifecycle decisions, PostgREST reads, direct write rejection, block enforcement, replay and revocation. [Service observations](Receipts/service-1.log) |
| `node supabase/tests/mentorship.test.mjs` initial focused run | 0 | Embedded six-state and recovery test passed. |

## Historical development failures

The first analyzer run reported unused imports and brace diagnostics. Removing an import also revealed a missing explicit catalog repository in the availability dialog. The analyzer and Web build each exited 1 at that point. The dependency was supplied and both checks passed on rerun. The initial full embedded run exited 1 because the local demo still posted a legacy message-only form. Its fixture now supplies F08 and uses the returned relational ID and revision. The original failures are retained. [Initial backend run](Receipts/backend.log)

The first combined browser job ended at the process boundary with exit 143 after successful directory evidence and partial form captures. A subsequent form run exposed a timing issue in the verification driver. A matching name could still be present in the unfiltered list while an earlier card was being removed. The runner now waits for a single filtered result and verifies the selected mentor in the heading. The UI now delivers successful feedback through the session-bound messenger even when its initiating card leaves the tree.

The embedded demo then exposed a transaction issue. A relational permission read inside a document transaction could ask the embedded driver for a second connection when the caller had no outer dispatch. Binding the callback to the active connection fixed the demo. The focused mentorship test also exercises the five-request pending cap, release of one slot by cancellation, retired category rejection and suspension after acceptance. [Failing full run](Receipts/backend-20261214T094134Z.json) · [Demo rerun](Receipts/demo-regression-20261214T094739Z.json) · [Mentorship rerun](Receipts/mentorship-embedded-20261214T094803Z.json)

The browser driver initially advanced before Flutter transferred keyboard focus or opened the confirmation dialog. It now waits for the editable control and the dialog. One run visibly rendered the structured details but the driver could not locate the selectable narrative as a text node. The capture now anchors to the adjacent semantic action. After validation fails, editing a field also revalidates the Flutter form.

The lifecycle run at 09:44 UTC reached acceptance and ending. A subsequent setup command for a different relationship returned HTTP 503. Health probes later passed. In the surrounding three minutes the owned gateway log contained six lines matching 503, the Auth log contained two timeout lines and Edge logged three wall-clock messages. The host had about 540 MiB of available memory shortly afterward. The logs do not identify a common initiating cause. The runner now separates the next relationship into its own browser session. [Failed run](Receipts/p12-lifecycle-20261214T094434Z.json) · [Sanitized diagnostics](Receipts/lifecycle-diagnostics.json) · [Health check](Receipts/health-20261214T094635Z.json)


The first historical rehearsal preserved all six mentorship states, held rows and the original private records. Its final catalog-intake assertion failed because the operator report could no longer read the topic of a held row from the removed participant projection. The operator query now retrieves those labels from restricted mentorship lineage. A fresh historical workspace then passed every assertion with the same original expectation. All 23 baseline migration files still match. [Original failure](Receipts/rehearse-20261214T124946Z.json) · [Fresh rehearsal](Receipts/rehearse-20261214T125108Z.json)

## Final-source qualification

The December 15 backend suite passed 39 of 39 tests. The focused mentorship run passed both tests, including the session check and the exact field-length and rejection-cooldown boundaries. Two architecture checks passed separately. The live suite used fresh authenticated sessions after the private-read policy change. The tables distinguish each browser workflow and all ten cross-module runs. Earlier timeouts and HTTP 503 results remain in the command history. A December 14 rejection capture finished before the wrapper was interrupted, so its missing terminal exit carries no acceptance credit. The December 15 rejection run exited 0. [Focused boundaries](Receipts/mentorship-embedded-20261215T033003Z.json) · [Rejection](Receipts/p12-reject-20261215T032300Z.json)

The reduced local runtime can be started with `python3 tools/phase03.py start-review <owned-stack>` and checked with `python3 tools/phase03.py health-review <owned-stack>`. It retains PostgreSQL, Auth, REST, Edge, Realtime, Storage and captured mail. Service concurrency runs execute independently of the browser request queue. Browser runs use `node tools/phase07_ui.cjs <owned-stack> p12-<scenario>` against the profile-mode Flutter build recorded below.

## Execution ledger

### Source and builds

| Check | Result | Command receipt |
|---|---|---|
| analyze | Passed | [Exit 0](Receipts/analyze-20261214T133712Z.json) |
| flutter | Passed | [Exit 0](Receipts/flutter-20261214T133723Z.json) |
| backend | Passed | [Exit 0](Receipts/backend-20261215T033008Z.json) |
| mentorship-embedded | Passed | [Exit 0](Receipts/mentorship-embedded-20261215T033003Z.json) |
| architecture | Passed | [Exit 0](Receipts/architecture-20261215T033121Z.json) |
| sqlite | Passed | [Exit 0](Receipts/sqlite-20261214T124807Z.json) |
| android | Passed | [Exit 0](Receipts/android-20261214T133959Z.json) |
| linux | Passed | [Exit 0](Receipts/linux-20261214T134039Z.json) |
| web | Passed | [Exit 0](Receipts/web-20261214T133824Z.json) |
| web-review | Passed | [Exit 0](Receipts/web-review-20261214T135910Z.json) |

### Local database and services

| Check | Result | Command receipt |
|---|---|---|
| rehearse | Passed | [Exit 0](Receipts/rehearse-20261215T033248Z.json) |
| clean-migrate | Passed | [Exit 0](Receipts/clean-migrate-20261215T033212Z.json) |
| clean-health | Passed | [Exit 0](Receipts/clean-health-20261215T033213Z.json) |
| mentorship | Passed | [Exit 0](Receipts/mentorship-20261215T033137Z.json) |
| migrate | Passed | [Exit 0](Receipts/migrate-20261215T032328Z.json) |
| health-review | Passed | [Exit 0](Receipts/health-review-20261215T033126Z.json) |

### Cross-module regressions

| Check | Result | Command receipt |
|---|---|---|
| feed-search | Passed | [Exit 0](Receipts/feed-search-20261215T032754Z.json) |
| drafts | Passed | [Exit 0](Receipts/drafts-20261215T032644Z.json) |
| profiles-graduation | Passed | [Exit 0](Receipts/profiles-graduation-20261214T134907Z.json) |
| profiles | Passed | [Exit 0](Receipts/profiles-20261214T134914Z.json) |
| identity | Passed | [Exit 0](Receipts/identity-20261215T032510Z.json) |
| catalog | Passed | [Exit 0](Receipts/catalog-20261214T135057Z.json) |
| community-author | Passed | [Exit 0](Receipts/community-author-20261215T032438Z.json) |
| community-recovery | Passed | [Exit 0](Receipts/community-recovery-20261215T032451Z.json) |
| academic-range-access | Passed | [Exit 0](Receipts/academic-range-access-20261214T140924Z.json) |
| academic-delivery-contract | Passed | [Exit 0](Receipts/academic-delivery-contract-20261214T140946Z.json) |

### Browser workflows

| Check | Result | Command receipt |
|---|---|---|
| p12-directory | Passed | [Exit 0](Receipts/p12-directory-20261214T093023Z.json) |
| p12-form | Passed | [Exit 0](Receipts/p12-form-20261214T140423Z.json) |
| p12-lifecycle | Passed | [Exit 0](Receipts/p12-lifecycle-20261214T140130Z.json) |
| p12-history | Passed | [Exit 0](Receipts/p12-history-20261214T140152Z.json) |
| p12-reject | Passed | [Exit 0](Receipts/p12-reject-20261215T032300Z.json) |
| p12-access | Passed | [Exit 0](Receipts/p12-access-20261215T032317Z.json) |
| p12-unavailable | Passed | [Exit 0](Receipts/p12-unavailable-20261214T140528Z.json) |
| p12-revoked | Passed | [Exit 0](Receipts/p12-revoked-20261215T032425Z.json) |
| p12-notification | Passed | [Exit 0](Receipts/p12-notification-20261214T140509Z.json) |
| p12-denied | Passed | [Exit 0](Receipts/p12-denied-20261214T140501Z.json) |
| p12-recovery | Passed | [Exit 0](Receipts/p12-recovery-20261215T032231Z.json) |
| p12-retry | Passed | [Exit 0](Receipts/p12-retry-20261214T140518Z.json) |

### Command history

Times are UTC. Each receipt includes the command, terminal exit and sanitized observations.

| Start | Check | Exit | Receipt |
|---|---|---:|---|
| 20261214T092736Z | analyze | 1 | [analyze-20261214T092736Z.json](Receipts/analyze-20261214T092736Z.json) |
| 20261214T092752Z | web | 1 | [web-20261214T092752Z.json](Receipts/web-20261214T092752Z.json) |
| 20261214T092905Z | analyze | 0 | [analyze-20261214T092905Z.json](Receipts/analyze-20261214T092905Z.json) |
| 20261214T092914Z | web | 0 | [web-20261214T092914Z.json](Receipts/web-20261214T092914Z.json) |
| 20261214T093023Z | p12-directory | 0 | [p12-directory-20261214T093023Z.json](Receipts/p12-directory-20261214T093023Z.json) |
| 20261214T093407Z | p12-form | 1 | [p12-form-20261214T093407Z.json](Receipts/p12-form-20261214T093407Z.json) |
| 20261214T093529Z | analyze | 0 | [analyze-20261214T093529Z.json](Receipts/analyze-20261214T093529Z.json) |
| 20261214T093543Z | web | 0 | [web-20261214T093543Z.json](Receipts/web-20261214T093543Z.json) |
| 20261214T093716Z | p12-form | 1 | [p12-form-20261214T093716Z.json](Receipts/p12-form-20261214T093716Z.json) |
| 20261214T093826Z | p12-lifecycle | 1 | [p12-lifecycle-20261214T093826Z.json](Receipts/p12-lifecycle-20261214T093826Z.json) |
| 20261214T094134Z | backend | 1 | [backend-20261214T094134Z.json](Receipts/backend-20261214T094134Z.json) |
| 20261214T094308Z | architecture | 0 | [architecture-20261214T094308Z.json](Receipts/architecture-20261214T094308Z.json) |
| 20261214T094324Z | p12-form | 1 | [p12-form-20261214T094324Z.json](Receipts/p12-form-20261214T094324Z.json) |
| 20261214T094434Z | p12-lifecycle | 1 | [p12-lifecycle-20261214T094434Z.json](Receipts/p12-lifecycle-20261214T094434Z.json) |
| 20261214T094635Z | health | 0 | [health-20261214T094635Z.json](Receipts/health-20261214T094635Z.json) |
| 20261214T094739Z | demo-regression | 0 | [demo-regression-20261214T094739Z.json](Receipts/demo-regression-20261214T094739Z.json) |
| 20261214T094803Z | mentorship-embedded | 0 | [mentorship-embedded-20261214T094803Z.json](Receipts/mentorship-embedded-20261214T094803Z.json) |
| 20261214T094804Z | stage-functions | 0 | [stage-functions-20261214T094804Z.json](Receipts/stage-functions-20261214T094804Z.json) |
| 20261214T094827Z | stop | 0 | [stop-20261214T094827Z.json](Receipts/stop-20261214T094827Z.json) |
| 20261214T094830Z | analyze | 0 | [analyze-20261214T094830Z.json](Receipts/analyze-20261214T094830Z.json) |
| 20261214T094844Z | web | 0 | [web-20261214T094844Z.json](Receipts/web-20261214T094844Z.json) |
| 20261214T124526Z | flutter | 0 | [flutter-20261214T124526Z.json](Receipts/flutter-20261214T124526Z.json) |
| 20261214T124703Z | backend | 0 | [backend-20261214T124703Z.json](Receipts/backend-20261214T124703Z.json) |
| 20261214T124804Z | architecture | 0 | [architecture-20261214T124804Z.json](Receipts/architecture-20261214T124804Z.json) |
| 20261214T124807Z | sqlite | 0 | [sqlite-20261214T124807Z.json](Receipts/sqlite-20261214T124807Z.json) |
| 20261214T124833Z | android | 0 | [android-20261214T124833Z.json](Receipts/android-20261214T124833Z.json) |
| 20261214T124917Z | linux | 0 | [linux-20261214T124917Z.json](Receipts/linux-20261214T124917Z.json) |
| 20261214T124939Z | start-history | 0 | [start-history-20261214T124939Z.json](Receipts/start-history-20261214T124939Z.json) |
| 20261214T124946Z | rehearse | 1 | [rehearse-20261214T124946Z.json](Receipts/rehearse-20261214T124946Z.json) |
| 20261214T124951Z | stop-history | 0 | [stop-history-20261214T124951Z.json](Receipts/stop-history-20261214T124951Z.json) |
| 20261214T124953Z | start-clean | 0 | [start-clean-20261214T124953Z.json](Receipts/start-clean-20261214T124953Z.json) |
| 20261214T125000Z | clean-migrate | 0 | [clean-migrate-20261214T125000Z.json](Receipts/clean-migrate-20261214T125000Z.json) |
| 20261214T125002Z | clean-health | 0 | [clean-health-20261214T125002Z.json](Receipts/clean-health-20261214T125002Z.json) |
| 20261214T125026Z | prepare-history | 0 | [prepare-history-20261214T125026Z.json](Receipts/prepare-history-20261214T125026Z.json) |
| 20261214T125042Z | stop-clean | 0 | [stop-clean-20261214T125042Z.json](Receipts/stop-clean-20261214T125042Z.json) |
| 20261214T125101Z | start-history | 0 | [start-history-20261214T125101Z.json](Receipts/start-history-20261214T125101Z.json) |
| 20261214T125108Z | rehearse | 0 | [rehearse-20261214T125108Z.json](Receipts/rehearse-20261214T125108Z.json) |
| 20261214T125113Z | stop-history | 0 | [stop-history-20261214T125113Z.json](Receipts/stop-history-20261214T125113Z.json) |
| 20261214T125115Z | start | 0 | [start-20261214T125115Z.json](Receipts/start-20261214T125115Z.json) |
| 20261214T125118Z | mentorship | 0 | [mentorship-20261214T125118Z.json](Receipts/mentorship-20261214T125118Z.json) |
| 20261214T125153Z | p12-form | 1 | [p12-form-20261214T125153Z.json](Receipts/p12-form-20261214T125153Z.json) |
| 20261214T125420Z | p12-lifecycle | 1 | [p12-lifecycle-20261214T125420Z.json](Receipts/p12-lifecycle-20261214T125420Z.json) |
| 20261214T133709Z | mentorship-embedded | 0 | [mentorship-embedded-20261214T133709Z.json](Receipts/mentorship-embedded-20261214T133709Z.json) |
| 20261214T133712Z | analyze | 0 | [analyze-20261214T133712Z.json](Receipts/analyze-20261214T133712Z.json) |
| 20261214T133723Z | flutter | 0 | [flutter-20261214T133723Z.json](Receipts/flutter-20261214T133723Z.json) |
| 20261214T133824Z | web | 0 | [web-20261214T133824Z.json](Receipts/web-20261214T133824Z.json) |
| 20261214T133910Z | web-review | 0 | [web-review-20261214T133910Z.json](Receipts/web-review-20261214T133910Z.json) |
| 20261214T133959Z | android | 0 | [android-20261214T133959Z.json](Receipts/android-20261214T133959Z.json) |
| 20261214T134039Z | linux | 0 | [linux-20261214T134039Z.json](Receipts/linux-20261214T134039Z.json) |
| 20261214T134059Z | backend | 0 | [backend-20261214T134059Z.json](Receipts/backend-20261214T134059Z.json) |
| 20261214T134205Z | architecture | 0 | [architecture-20261214T134205Z.json](Receipts/architecture-20261214T134205Z.json) |
| 20261214T134212Z | start | 0 | [start-20261214T134212Z.json](Receipts/start-20261214T134212Z.json) |
| 20261214T134216Z | stage-functions | 0 | [stage-functions-20261214T134216Z.json](Receipts/stage-functions-20261214T134216Z.json) |
| 20261214T134217Z | stop | 0 | [stop-20261214T134217Z.json](Receipts/stop-20261214T134217Z.json) |
| 20261214T134218Z | start | 0 | [start-20261214T134218Z.json](Receipts/start-20261214T134218Z.json) |
| 20261214T134220Z | health | 0 | [health-20261214T134220Z.json](Receipts/health-20261214T134220Z.json) |
| 20261214T134249Z | mentorship | 0 | [mentorship-20261214T134249Z.json](Receipts/mentorship-20261214T134249Z.json) |
| 20261214T134322Z | p12-form | 1 | [p12-form-20261214T134322Z.json](Receipts/p12-form-20261214T134322Z.json) |
| 20261214T134401Z | feed-search | 1 | [feed-search-20261214T134401Z.json](Receipts/feed-search-20261214T134401Z.json) |
| 20261214T134619Z | drafts | 1 | [drafts-20261214T134619Z.json](Receipts/drafts-20261214T134619Z.json) |
| 20261214T134907Z | profiles-graduation | 0 | [profiles-graduation-20261214T134907Z.json](Receipts/profiles-graduation-20261214T134907Z.json) |
| 20261214T134914Z | profiles | 0 | [profiles-20261214T134914Z.json](Receipts/profiles-20261214T134914Z.json) |
| 20261214T134949Z | identity | 1 | [identity-20261214T134949Z.json](Receipts/identity-20261214T134949Z.json) |
| 20261214T135057Z | catalog | 0 | [catalog-20261214T135057Z.json](Receipts/catalog-20261214T135057Z.json) |
| 20261214T135910Z | web-review | 0 | [web-review-20261214T135910Z.json](Receipts/web-review-20261214T135910Z.json) |
| 20261214T140003Z | mentorship-embedded | 1 | [mentorship-embedded-20261214T140003Z.json](Receipts/mentorship-embedded-20261214T140003Z.json) |
| 20261214T140007Z | start-review | 0 | [start-review-20261214T140007Z.json](Receipts/start-review-20261214T140007Z.json) |
| 20261214T140023Z | health-review | 0 | [health-review-20261214T140023Z.json](Receipts/health-review-20261214T140023Z.json) |
| 20261214T140035Z | p12-form | 1 | [p12-form-20261214T140035Z.json](Receipts/p12-form-20261214T140035Z.json) |
| 20261214T140130Z | p12-lifecycle | 0 | [p12-lifecycle-20261214T140130Z.json](Receipts/p12-lifecycle-20261214T140130Z.json) |
| 20261214T140152Z | p12-history | 0 | [p12-history-20261214T140152Z.json](Receipts/p12-history-20261214T140152Z.json) |
| 20261214T140423Z | p12-form | 0 | [p12-form-20261214T140423Z.json](Receipts/p12-form-20261214T140423Z.json) |
| 20261214T140501Z | p12-denied | 0 | [p12-denied-20261214T140501Z.json](Receipts/p12-denied-20261214T140501Z.json) |
| 20261214T140509Z | p12-notification | 0 | [p12-notification-20261214T140509Z.json](Receipts/p12-notification-20261214T140509Z.json) |
| 20261214T140518Z | p12-retry | 0 | [p12-retry-20261214T140518Z.json](Receipts/p12-retry-20261214T140518Z.json) |
| 20261214T140528Z | p12-unavailable | 0 | [p12-unavailable-20261214T140528Z.json](Receipts/p12-unavailable-20261214T140528Z.json) |
| 20261214T140601Z | p12-recovery | 1 | [p12-recovery-20261214T140601Z.json](Receipts/p12-recovery-20261214T140601Z.json) |
| 20261214T140703Z | p12-access | 1 | [p12-access-20261214T140703Z.json](Receipts/p12-access-20261214T140703Z.json) |
| 20261214T140828Z | p12-revoked | 1 | [p12-revoked-20261214T140828Z.json](Receipts/p12-revoked-20261214T140828Z.json) |
| 20261214T140924Z | academic-range-access | 0 | [academic-range-access-20261214T140924Z.json](Receipts/academic-range-access-20261214T140924Z.json) |
| 20261214T140946Z | academic-delivery-contract | 0 | [academic-delivery-contract-20261214T140946Z.json](Receipts/academic-delivery-contract-20261214T140946Z.json) |
| 20261214T141033Z | community-author | 1 | [community-author-20261214T141033Z.json](Receipts/community-author-20261214T141033Z.json) |
| 20261215T032215Z | start-review | 0 | [start-review-20261215T032215Z.json](Receipts/start-review-20261215T032215Z.json) |
| 20261215T032218Z | health-review | 0 | [health-review-20261215T032218Z.json](Receipts/health-review-20261215T032218Z.json) |
| 20261215T032231Z | p12-recovery | 0 | [p12-recovery-20261215T032231Z.json](Receipts/p12-recovery-20261215T032231Z.json) |
| 20261215T032300Z | p12-reject | 0 | [p12-reject-20261215T032300Z.json](Receipts/p12-reject-20261215T032300Z.json) |
| 20261215T032317Z | p12-access | 0 | [p12-access-20261215T032317Z.json](Receipts/p12-access-20261215T032317Z.json) |
| 20261215T032327Z | stage-migrations | 0 | [stage-migrations-20261215T032327Z.json](Receipts/stage-migrations-20261215T032327Z.json) |
| 20261215T032328Z | migrate | 0 | [migrate-20261215T032328Z.json](Receipts/migrate-20261215T032328Z.json) |
| 20261215T032425Z | p12-revoked | 0 | [p12-revoked-20261215T032425Z.json](Receipts/p12-revoked-20261215T032425Z.json) |
| 20261215T032438Z | community-author | 0 | [community-author-20261215T032438Z.json](Receipts/community-author-20261215T032438Z.json) |
| 20261215T032451Z | community-recovery | 0 | [community-recovery-20261215T032451Z.json](Receipts/community-recovery-20261215T032451Z.json) |
| 20261215T032510Z | identity | 0 | [identity-20261215T032510Z.json](Receipts/identity-20261215T032510Z.json) |
| 20261215T032644Z | drafts | 0 | [drafts-20261215T032644Z.json](Receipts/drafts-20261215T032644Z.json) |
| 20261215T032754Z | feed-search | 0 | [feed-search-20261215T032754Z.json](Receipts/feed-search-20261215T032754Z.json) |
| 20261215T033003Z | mentorship-embedded | 0 | [mentorship-embedded-20261215T033003Z.json](Receipts/mentorship-embedded-20261215T033003Z.json) |
| 20261215T033008Z | backend | 0 | [backend-20261215T033008Z.json](Receipts/backend-20261215T033008Z.json) |
| 20261215T033121Z | architecture | 0 | [architecture-20261215T033121Z.json](Receipts/architecture-20261215T033121Z.json) |
| 20261215T033124Z | start-review | 0 | [start-review-20261215T033124Z.json](Receipts/start-review-20261215T033124Z.json) |
| 20261215T033126Z | health-review | 0 | [health-review-20261215T033126Z.json](Receipts/health-review-20261215T033126Z.json) |
| 20261215T033137Z | mentorship | 0 | [mentorship-20261215T033137Z.json](Receipts/mentorship-20261215T033137Z.json) |
| 20261215T033157Z | stop | 0 | [stop-20261215T033157Z.json](Receipts/stop-20261215T033157Z.json) |
| 20261215T033203Z | prepare-clean | 0 | [prepare-clean-20261215T033203Z.json](Receipts/prepare-clean-20261215T033203Z.json) |
| 20261215T033204Z | start-clean | 0 | [start-clean-20261215T033204Z.json](Receipts/start-clean-20261215T033204Z.json) |
| 20261215T033212Z | clean-migrate | 0 | [clean-migrate-20261215T033212Z.json](Receipts/clean-migrate-20261215T033212Z.json) |
| 20261215T033213Z | clean-health | 0 | [clean-health-20261215T033213Z.json](Receipts/clean-health-20261215T033213Z.json) |
| 20261215T033237Z | stop-clean | 0 | [stop-clean-20261215T033237Z.json](Receipts/stop-clean-20261215T033237Z.json) |
| 20261215T033241Z | prepare-history | 0 | [prepare-history-20261215T033241Z.json](Receipts/prepare-history-20261215T033241Z.json) |
| 20261215T033241Z | start-history | 0 | [start-history-20261215T033241Z.json](Receipts/start-history-20261215T033241Z.json) |
| 20261215T033248Z | rehearse | 0 | [rehearse-20261215T033248Z.json](Receipts/rehearse-20261215T033248Z.json) |
| 20261215T033251Z | stop-history | 0 | [stop-history-20261215T033251Z.json](Receipts/stop-history-20261215T033251Z.json) |

All reviewed gateway and database ports refused connections, owner locks were available, and no owned verification processes were found. [Shutdown receipt](Receipts/shutdown.json)
