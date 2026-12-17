# Realtime and performance observations

NFR-001 targets three seconds for 95% of common screen and API operations under normal campus network conditions. The measurements below cover a local synthetic deployment. Times include the initiating operation and observation in the production Flutter Web client. Nearest-rank p95 is shown where at least three samples exist. With three samples, p95 is the slowest observation.

| Operation | Samples | Median ms | p95 ms | Worst ms | At or below 3 s | Evidence |
|---|---:|---:|---:|---:|---:|---|
| delivered | 1 | 1349 | — | 1349 | 1/1 | [Sample values](screenshots/p14a-receipts-eiaGw3/index.json) |
| foregroundRead | 1 | 6363 | — | 6363 | 0/1 | [Sample values](screenshots/p14a-receipts-eiaGw3/index.json) |
| deliveredWarm | 3 | 2140 | 2291 | 2291 | 3/3 | [Sample values](screenshots/p14a-receipts-eiaGw3/index.json) |
| readWarm | 3 | 3179 | 6205 | 6205 | 1/3 | [Sample values](screenshots/p14a-receipts-eiaGw3/index.json) |
| inbox | 3 | 2100 | 4206 | 4206 | 2/3 | [Sample values](screenshots/p14a-performance-np8Vwl/index.json) |
| incoming | 3 | 4307 | 5896 | 5896 | 0/3 | [Sample values](screenshots/p14a-performance-np8Vwl/index.json) |
| typingAppearance | 3 | 2524 | 2548 | 2548 | 3/3 | [Sample values](screenshots/p14a-performance-np8Vwl/index.json) |
| delivered | 1 | 1229 | — | 1229 | 1/1 | [Sample values](screenshots/p14a-receipts-Pp0MeJ/index.json) |
| foregroundRead | 1 | 2957 | — | 2957 | 1/1 | [Sample values](screenshots/p14a-receipts-Pp0MeJ/index.json) |
| deliveredWarm | 3 | 2601 | 5133 | 5133 | 2/3 | [Sample values](screenshots/p14a-receipts-Pp0MeJ/index.json) |
| readWarm | 3 | 5233 | 9039 | 9039 | 1/3 | [Sample values](screenshots/p14a-receipts-Pp0MeJ/index.json) |
| inbox | 3 | 2071 | 4852 | 4852 | 2/3 | [Sample values](screenshots/p14a-performance-9cX3ST/index.json) |
| incoming | 3 | 1737 | 4469 | 4469 | 2/3 | [Sample values](screenshots/p14a-performance-9cX3ST/index.json) |
| typingAppearance | 3 | 3004 | 5640 | 5640 | 1/3 | [Sample values](screenshots/p14a-performance-9cX3ST/index.json) |
| reconnection | 3 | 1423 | 2004 | 2004 | 3/3 | [Sample values](screenshots/p14a-reconnection-8JtpX2/index.json) |
| controlledRestart | 1 | 14838 | — | 14838 | 0/1 | [Sample values](screenshots/p14a-restart-cDB7HO/index.json) |
| inbox | 3 | 2287 | 5041 | 5041 | 2/3 | [Sample values](screenshots/p14a-performance-yggUhm/index.json) |
| incoming | 3 | 4471 | 6287 | 6287 | 0/3 | [Sample values](screenshots/p14a-performance-yggUhm/index.json) |
| typingAppearance | 3 | 2584 | 2651 | 2651 | 3/3 | [Sample values](screenshots/p14a-performance-yggUhm/index.json) |
| typingVisibleDuration | 3 | 3904 | 3965 | 3965 | 0/3 | [Sample values](screenshots/p14a-performance-yggUhm/index.json) |

With single-request workers, cold browser launch through inbox heading, across 29 fresh pages, had a median of 7668 ms and a maximum of 19020 ms. Authentication and startup are included.

The final typing-duration timer starts as soon as the indicator appears and includes screenshot time. Two earlier runs started that timer after capturing the first frame. Their raw measurements are retained in the individual receipts and excluded from the duration table. Reconnection includes deliberate client interruption. Controlled restart includes stopping and restarting the owned service. These are separate from normal request latency. Review runs after the workstation interruption used single-request Edge workers and started each service or browser check separately. This changes local cold-start costs. Earlier receipt timing rows retain their original worker configuration. The harness serializes some ancillary browser calls to fit local worker capacity. History, typing and acknowledgments use the normal transport.

Phase 14 previously recorded 3,600 ms incoming, 6,611 ms for inbox refresh, 3,261 ms for interrupted delivery recovery and 39,543 ms for restart recovery. Those were single observations from the previous build. Hosted Realtime reliability, file-worker capacity and upstream PDF range costs remain open.

## Final local observations against NFR-001

The final three-sample run observed a median of 4,471 ms for an incoming message and 2,287 ms for the inbox. Incoming rendering exceeded three seconds in all three trials. Inbox refresh met the threshold twice. Typing appearance met it in all three trials, with a median of 2,584 ms. Typing stayed visible for a median of 3,904 ms. In the final two-device run, two of three Delivered updates and one of three Read updates met the threshold. Reconnection took a median of 1,423 ms after access returned. These small local samples leave the campus-network 95% objective unqualified.
