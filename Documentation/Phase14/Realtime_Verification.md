# Realtime verification

Supabase private Broadcast sends an opaque changed signal on each participant's personal topic. The Flutter subscriber fetches a fresh authorized projection and drops results whose account, session or invalidation generation has changed. Subscribers share the existing refresh coordinator. Foreground fallback runs once a minute. Returning to the foreground also invalidates the view. Read and typing status come from the authorized projection.

## Initial live receipt

Six service groups passed before the first private-channel join missed its 15-second deadline. The client closed the socket and reported a transport error. That result established neither an authorized subscription nor an authorization denial. The expanded independent test permits 45 seconds for cold tenant startup. The browser incoming-message assertion requires both an observed personal broadcast and the new message in the UI before the fallback interval. [Initial live receipt](Receipts/messaging-live-recheck.json)

## Availability investigation

The first production browser showed the newly committed peer message visually, but its test could not locate the selectable body through the accessibility tree before the deadline. That attempt is recorded as failed. A diagnostic image from it is excluded from the package. The message and introduction now expose an explicit text label while preserving selection. The two-client check matches the viewer's own private topic and the visible body. [Original browser receipt](Receipts/browser-live.json)

## Independent transport and delivery

A fresh authorized member joined their private topic in 103 ms. A different authenticated member received an explicit permission denial for that same topic. The Flutter Web browser received the independent participant's message and a personal Broadcast frame in 5,905 ms, before the one-minute foreground fallback. Flutter's Realtime client received a binary Broadcast frame. The first instrumented browser attempt only recognized a JSON object. After extending the recorder to recognize the binary protocol, incoming delivery passed. That attempt subsequently timed out on the five-second typing indicator. The server-side typing expiry and block checks passed independently. [Personal-topic access](Receipts/messaging-late.json) · [Rendered live delivery](Receipts/browser-fixed-live-attempt-2.json) · [Server typing](Receipts/messaging-qualified.json)

## Browser transport timing correction

The visual runner had serialized short-lived typing and thread reads behind unrelated screen reads. The corrected check uses the application's normal transport for typing, history and acknowledgments, brings the observed thread to the foreground and listens for the participant's private Broadcast. The browser displayed the incoming message after 3,600 ms, showed the real typing indicator and observed it expire. Inbox refresh took 6,611 ms in its separate run. The original signed-in browser recovered after a controlled service restart in 39,543 ms, measured from the start of that procedure. [Live thread and typing](Receipts/browser-final-live-attempt-2.json) · [Inbox refresh](Receipts/browser-final-inbox-update.json) · [Restart](Receipts/browser-fixed-restart.json)

## Final browser qualification

| Local behavior | Result | Receipt |
|---|---|---|
| Incoming message, typing and expiry | Passed | [browser-final-live-attempt-2](Receipts/browser-final-live-attempt-2.json) |
| Directory refresh | Passed | [browser-final-inbox-update](Receipts/browser-final-inbox-update.json) |
| Recipient acknowledgment, block and unblock | Passed | [browser-final-interactions](Receipts/browser-final-interactions.json) |
| Lost acknowledgment and missed-message recovery | Passed | [browser-fixed-recovery](Receipts/browser-fixed-recovery.json) |
| Controlled restart and original session | Passed | [browser-fixed-restart](Receipts/browser-fixed-restart.json) |
| Revoked session and in-flight response | Passed | [browser-fixed-evidence](Receipts/browser-fixed-evidence.json) |
| Account switch with a protected response in flight | Passed | [browser-fixed-account-attempt-2](Receipts/browser-fixed-account-attempt-2.json) |

- incoming browser message 3600 ms · [browser-final-live-attempt-2](Receipts/browser-final-live-attempt-2.json)
- typing expiry in browser · [browser-final-live-attempt-2](Receipts/browser-final-live-attempt-2.json)
- missed message after reconnection 3261 ms · [browser-fixed-recovery](Receipts/browser-fixed-recovery.json)
- service restart through original-session recovery 39543 ms · [browser-fixed-restart](Receipts/browser-fixed-restart.json)
- previously authorized in-flight response excluded after session revocation · [browser-fixed-evidence](Receipts/browser-fixed-evidence.json)
- original-account response excluded after switching accounts · [browser-fixed-account-attempt-2](Receipts/browser-fixed-account-attempt-2.json)
- incoming inbox preview 6611 ms · [browser-final-inbox-update](Receipts/browser-final-inbox-update.json)

A failed browser group establishes only the successful checkpoints recorded before its failure. Hosted Realtime availability and physical-device behavior remain open.
