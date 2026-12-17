# Phase 14 messaging contract and acceptance

SRS v1.3 SHA-256 is `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. S28 is the inbox, S29 the request workflow, S30 the thread, S33 the report, and S34 the block list. S10, S16/S17, Home and notifications link into these surfaces. F14 takes a recipient and one introduction. F12 requires the target and reason and allows voluntary evidence and a description.

| Cases | Requirements and disposition to verify |
|---|---|
| A15 | FR-036,057–060,104,113 and BR-007/008. One pending introduction per sorted active non-Admin pair. Recipient accepts or rejects. The Phase 14 owner amendment adds voluntary withdrawal before a recipient decision. An accepted request or accepted/completed/ended mentorship grants chat. Project and community membership confer no grant. Ten outgoing pending requests and a 72-hour sender–recipient rejection cooldown are configured in PostgreSQL. |
| A16 | FR-059–062,113,116 and BR-016. Both directional blocks veto new contact, typing and outward receipts. Participants retain granted history. Removing the final block restores independently valid grants. |
| A17 | FR-060,116. Server commit establishes Sent. A recipient device acknowledging a fetched message establishes Delivered. Explicit foreground display establishes Read. Multiple devices must converge. |
| A18 | FR-063,107,117,119. Per-account hides apply across devices. Sender deletion uses server time, a tombstone and immediate withdrawal of ordinary attachment entitlement. The approved cutoff excludes exactly 24 hours. |
| A19 | FR-063,107,119, BR-021 and NFR-003/004. Only the assigned reviewer may inspect a submitted excerpt. Member-facing surfaces must conceal reporter identity. |
| File delivery | FR-061 and OI-08. The owner approved the direct-message policy in this phase. The project-workspace and academic policies cover different file classes. |

The inherited handler stored both relationship state and messages in document collections. It capped a caller-provided numeric read position to the incoming total, lacked proof of fetch, used a growing history window, and stored a shared last-message preview. Its replay key ignored changed content. Ordinary private records required a separate current-session fence. These are the cutover boundaries. [Lifecycle](../Phase02/LIFECYCLES.md) · [Independent cases](../Phase02/ACCEPTANCE.md)

## SRS v1.3 requirements

The following wording and priority come from the owner-designated SRS. The owner-approved values for OI-08, FR-104 and the FR-117 cutoff are recorded above.

| ID | Priority | SRS requirement |
|---|---|---|
| FR-057 | Must | The system shall allow one private message request with introductory text between active non-blocked members; administrators do not participate. |
| FR-058 | Must | The recipient shall be able to accept or reject a message request. |
| FR-059 | Must | The system shall allow normal private messaging after acceptance of a message request or mentorship; authorization persists after mentorship completion or ending unless blocked or account access is revoked. |
| FR-060 | Must | The system shall display conversation history to authorized participants. |
| FR-061 | Should | The system should support permitted file attachments in conversations, subject to file validation and access controls. |
| FR-062 | Must | The system shall allow blocking/unblocking. While either party blocks the other, new direct communication is denied, existing history remains visible to its authorized participants; unblocking restores previously accepted chat without a new request if no other block exists. |
| FR-063 | Must | The system shall allow reporting messages; administrators may see only evidence explicitly submitted by the reporter, never browse or search the original conversation. |
| FR-104 | Must | The system shall limit pending message requests and prevent repeated requests after rejection for a configurable period. |
| FR-113 | Must | The system shall allow either participant to end an accepted mentorship and mark it completed; completed and ended relationships remain in history and existing chat permission persists subject to blocking. |
| FR-116 | Must | The system shall show message sent, delivered and read states with participant-authorized read receipts; typing indicators are ephemeral and visible only within authorized non-blocked conversations. |
| FR-117 | Must | The system shall allow a participant to Delete for me at any time and a sender to Delete for everyone for their own message within 24 hours of server timestamp; the latter displays a tombstone and revokes ordinary attachment access. Report evidence already submitted follows retention policy. |

## Observed independent controls

| Boundary | Observed result |
|---|---|
| Current role and participant | The expanded live run admitted the correct Student and Alumni. Anonymous access returned 401. A pending Alumni, suspended member, deactivated member, unrelated member and ordinary Admin could not read the thread. The server rejected a caller-supplied sender field and a forged conversation ID. Direct protected record creation failed. |
| Introductory request | Duplicate creation returned the original pair and retained its first introduction. Ordinary sending and file staging were denied while pending. Concurrent recipient acceptances produced one success and one denial. |
| Delivery and notifications | Repeating the original operation returned one message and one generic notification. A recipient fetch and Delivered acknowledgment changed the sender's delivery view. A sender using the recipient's token could not mark the message Read. The recipient's valid acknowledgment succeeded. |
| Deletion, block and report | The recipient hid the item while its author could still read it. The server denied non-sender global deletion. After authorized deletion the body was absent. The assigned reviewer still saw the volunteered excerpt, and both the sender and an unassigned Admin had empty case reads. Blocking stopped sending and typing. Removing the block restored the existing grant. |
| Ordering | Concurrent sends produced two disjoint pages with a 30-row first page. The same-account hide removed the item from visible history. |
| Server time | The deletion predicate in both the eligibility projection and the mutation uses a strict comparison. The native fixture moved the server timestamp back by 24 hours, then the endpoint denied deletion. The request arrived just after that anniversary. |

The expanded run subsequently encountered the PDF range HTTP 503. These earlier completed groups retain their own results. [Independent service checks](Receipts/final-messaging.json) · [Embedded policy](../../supabase/tests/direct_policy.test.mjs) · [Verification](Verification.md)

## Independent session and concurrency results

The extended service run completed nine groups. It returned HTTP 401 for previously signed-in actors after a long interruption, and its last subscription did not receive a permission decision. The four affected groups ran again with newly authenticated synthetic actors. All four passed. A real personal-topic join was acknowledged in 103 ms and the same viewer's topic rejected a different member. The wrong-topic assertion requires an explicit authorization denial. [Extended run](Receipts/messaging-qualified.json) · [Fresh-session recheck](Receipts/messaging-late.json)

Two competing submissions for the sender's tenth available request slot produced one success and one rate-limit response. Competing withdrawal and acceptance produced one success and one denial. Reapplication after rejection was denied until the server-controlled 72-hour boundary. Withdrawal allowed a new introduction immediately. The retained history contained Rejected, Withdrawn and Accepted records. Independent Student–Student, Student–Alumni and Alumni–Alumni conversations all admitted authorized sends. The block-versus-send race agreed with the committed PostgreSQL row count. A concurrent acknowledgment and global deletion left a tombstone for both participants. [Concurrency results](Receipts/messaging-late.json)

The server admits only an explicitly selected message reference, optional matching body, permitted category and optional description. The report dialog lets the member opt in to sharing the displayed text. Related messages and source file bytes are excluded. Profile contact lookup uses participant-filtered metadata so a reconciled pair can keep its historical identifier.

## Final service qualification

Two independently authenticated devices retrieved the same participant history. Concurrent Delivered and Read acknowledgments converged, the unread count decreased once, and a hide on one device changed the other device's preview on its next authorized read. The other participant retained their own preview. A new session confirmed the hide and the global tombstone. Two concurrent introductions retained one pair, one pending request and one notification. [Concurrent visibility receipts](Receipts/messaging-visibility.json)

The member browse denial, live block and unblock, delayed old-account response and delayed pre-revocation response were exercised in Flutter Web. The revoked session also received HTTP 401 directly from the server. Reconnecting recovered a missed message. [Browser evidence](Realtime_Verification.md) · [Screenshot index](Screenshot_Index.md)

The dedicated deletion browser check opened the sender's own message menu, confirmed global removal, saw the tombstone and verified its empty body and file list through the authorized API. It then confirmed Delete for me and verified that the same account's history omitted the tombstone. A separate 25-hour fixture showed that the sender retained Delete for me after the global action expired. [Deletion controls](Receipts/browser-final-deletion.json) · [Expired window](Receipts/browser-final-expiry.json)

PostgreSQL evaluated the same deletion predicate used by the history projection and mutation at one microsecond before, exactly at, and one microsecond after the 24-hour anniversary. Only the first value permitted removal. The independently authenticated service test also denied a repeat global removal of a sender tombstone after its deadline. [Exact cutoff](Receipts/deletion-cutoff.json) · [Independent session result](Receipts/messaging-visibility.json)
