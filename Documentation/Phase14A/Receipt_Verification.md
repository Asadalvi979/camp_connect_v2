# FR-116 receipt verification

The historical 390px capture labelled “acknowledged message” shows **Sent** on the final outgoing message. The later restored-grant capture shows **Read** on that message. The historical browser sent a real recipient acknowledgment, then waited for the first match for “Read” anywhere on the page. It did not require that status on the committed message, or wait for its sender-side refresh. The screenshots and source establish an assertion defect and an early capture. They do not establish a lost server acknowledgment or a specific transport delay.

Blocking happened after the first screenshot. The history query masks sender receipt flags when the pair is blocked or unavailable. Phase 14 then interpreted the masked flags as Sent. Phase 14A hides the receipt label in that state, preserving the approved outward-acknowledgment restriction. Removing the block permits a fresh authorized projection of existing server timestamps.

The new production browser check obtains the message ID from the sender’s confirmed draft receipt. An independently authenticated recipient stays in its inbox, while a second recipient session fetches that exact message and acknowledges Delivered. The foreground recipient then opens the authorized thread and the normal UI sends Read for visible content. The sender check examines the exact receipt node and the authorized history row at each transition. The archive uses a hash of the common message ID. Tokens and private attachment bytes are excluded from the verification records.

The service deliberately treats unknown or foreign fetch tokens as a privacy-safe no-op for an otherwise authorized participant. An HTTP success for that operation is not an applied acknowledgment. General nonparticipants and expired sessions are denied at the authorization boundary.

## Observed on the corrected Web build

A fresh two-device run produced three captures for the same committed message. Each link opens the sender’s view.

- [Sent](screenshots/p14a-receipts-Pp0MeJ/receipt-sent-390.png) · The identified outgoing message shows Sent.
- [Delivered](screenshots/p14a-receipts-Pp0MeJ/receipt-delivered-390.png) · The same outgoing message shows Delivered.
- [Read](screenshots/p14a-receipts-Pp0MeJ/receipt-read-390.png) · The same outgoing message shows Read after foreground visibility.

Common message hash `424144eb95c7c7acdee0fa201905ba5da919d0b6ae089623641c6eac1f9b89af`. The sender’s attempt to use another device’s proof left Read false. A repeated Delivered acknowledgment preserved Read. All three warm repetitions also completed. [Scenario record](screenshots/p14a-receipts-Pp0MeJ/index.json) · [Command receipt](Receipts/p14a-receipts-3.json)

The earlier corrected-build run also produced the three labelled images. Its combined extended check was interrupted under memory pressure. Its raw timings and observations remain in the package. [Earlier record](screenshots/p14a-receipts-eiaGw3/index.json)

The follow-up used a second signed-in browser with a profile page covering the recipient’s thread. A background history fetch observed the new message while Read stayed false. Returning to the visible thread advanced it to Read. Blocking denied a fresh acknowledgment, unblocking left both flags false, and repeating the request with a revoked session returned HTTP 401. [Visibility and session assertions](screenshots/p14a-receipt-visibility-bzFmi4/index.json)
