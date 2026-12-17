# Authenticated academic PDF preview

**Scope.** Phase 11D adds a range-capable preview for the current academic PDF. SRS v1.3 FR-114 requires PDF preview and verified metadata before download. Phase 02 FILE_ACCESS requires authorization on each preview, range and download. A09 covers the size boundary, A10 the validated immutable version and leases, A11 moderation and preview, and A28 file-class and parent isolation. [SRS v1.3](../SRS/CampConnect_SRS_v1.3.docx) · [File contract](../Phase02/FILE_ACCESS.md) · [Acceptance cases](../Phase02/ACCEPTANCE.md) · [Permission model](../Phase02/PERMISSIONS.md)

## Before and after

The fresh 11C-source reproduction requested bytes 0–15 from the existing authenticated POST action and received 200 with the correct whole 8,192-byte document. The original viewer received that entire buffer before opening. GET on the original handler returned 405. Partial retrieval needed its own interface. The existing POST action still supports whole-document downloads and Office exports. [Reproduction and verification](Range_Verification.md)

Flutter Web now opens the bundled PDF.js viewer and requests bytes on demand through the host. A request uses `GET /functions/v1/campus/academic-preview?id=<resource>&version=<immutable-version>`. Only the resource and version are needed in the URL. The purpose defaults to preview. The client supplies the public project key and its own bearer token in request headers. The iframe gets a message port bound to one resource/version. It receives bytes and reader state. The token, API key and Storage path stay outside the bridge.

## Authorization and byte integrity

The same campus handler validates the bearer with live Supabase Auth. The existing dispatch transaction checks the current account, Student/Alumni role, Active status and session validity. The academic file query joins the current resource/file pair and owner, requires an attached academic file, allows Published or Under Review, and requires PDF for preview. The server takes the length, object key, digest and format from that association. It parses the range and returns representation metadata only after authorization. A superseded version or an unavailable resource returns 404 under the existing contract. The caller cannot select a different bucket or object key.

Storage is private. The broker reads the complete immutable upstream object as a stream, checks the upstream whole-response status, bounds the measured bytes, and verifies the entire SHA-256 before releasing the selected interval. It retains the interval in memory during hashing. The persisted identity supplies a whole-file digest, with no independent per-chunk digests. This approach preserves the existing integrity check without a migration. **Each client range still costs a whole-object read and hash at the broker**, up to 10,000,000 bytes. These tests qualify client-facing partial delivery. Hosted transfer cost, latency and gateway buffering need deployment measurements.

## HTTP and browser contract

| Authorized GET | Observed policy |
|---|---|
| No Range | 200 and the complete PDF |
| Single closed, open-ended or suffix range | 206, Content-Range, exact Content-Length and interval bytes. An end past EOF is clipped. A suffix covering the whole representation has the corresponding full-length range. |
| First offset at or beyond EOF, or zero-length suffix | 416, empty body and `Content-Range: bytes */<size>` |
| Unsupported unit, malformed syntax, reversed endpoints, multiple ranges, or a field longer than 512 characters | Ignore the field and return the authorized whole representation. The bundled viewer sends single ranges. Numeric conversion uses bounded input and arbitrary-precision integers before clipping. |
| If-Range | A matching strong digest ETag permits the range. A different tag, weak tag or date gets the current whole representation. The endpoint supplies no Last-Modified validator. |

Authorized document responses use `application/pdf`, `Accept-Ranges: bytes`, a strong digest ETag, `private, no-store` and `nosniff`. The dedicated route allows GET and OPTIONS, accepts Authorization, apikey, Range and If-Range, and exposes Accept-Ranges, Content-Range, Content-Length and ETag. It preserves the existing origin policy. Browser fetch uses omitted credentials, bearer authorization and refused redirects. The iframe retains its local-script, local-worker and restricted connection policy. [RFC 9110 §14](https://www.rfc-editor.org/rfc/rfc9110.html#section-14) · [Browser CORS behavior](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS)

## Viewer lifecycle and platform scope

The host checks the bound device account and live SDK session before a fetch and after receiving its headers and body. It validates the returned range, length, PDF media type and immutable digest tag, then transfers the bytes. Closing or invalidating the viewer aborts outstanding requests. The child clears the previous page and text on failure. It distinguishes a temporary connection failure with retry, an account denial, an unavailable version, and an unsupported preview. Navigation and zoom recheck authorization even if PDF.js already has the next page cached. Width changes refit the page while preserving the reader's selected zoom.

The range viewer is available on Flutter Web. Native clients retain their authorized whole-file export for a device reader. Local debug builds cover compilation. Physical-device storage, OS reader behavior, previously exported copies, deployment-time revocation of in-flight data and other file classes keep their own qualification gates. [Verification](Range_Verification.md)
