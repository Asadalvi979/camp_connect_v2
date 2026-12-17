# Private-message files

The owner approved JPEG (both filename extensions), PNG, PDF, DOCX, PPTX and XLSX. Each file must contain 1–2,000,000 bytes. Each message allows five distinct files in selection order and at most 25,000,000 bytes combined. The per-file and count limits together cap attainable size at 10,000,000 bytes. A granted conversation permits a message containing attachments alone. An introductory request accepts text only.

The trusted upload intent binds a sender, pair, immutable object key, filename, byte count and SHA-256 digest. The sender uploads through an authenticated create-only Storage policy. The send transaction locks each intent, validates the actual bytes with the image or document parser, rechecks association and binds the ordered files with the message. Invalid input rolls back the message and its notification. A claimed expired intent cannot be attached. Lazy cleanup runs on a subsequent staging request and removes expired unassociated objects in bounded batches. Periodic operational cleanup remains a deployment obligation.

History returns only file identity and display metadata. Downloads and Web PDF range requests go through current-session commands. An authorized participant keeps historical retrieval after a block. Hiding a message removes the caller's access. Global deletion revokes ordinary retrieval for both participants. A report can retain a separately volunteered text excerpt. Reports in this implementation do not copy source attachment bytes. The app offers authorized image previews and download-only Office files. Web PDF preview uses authenticated ranges. Android renders a page with PdfRenderer using an unlinked temporary descriptor. Linux uses Poppler over standard input. Native page changes reauthorize the file. Physical-device qualification remains open.

| Independent local case | Evidence and status |
|---|---|
| Five-file attachment-only send including an exact 2,000,000-byte PDF, DOCX, PPTX, XLSX and PNG | Passed against guarded Auth, PostgreSQL and private Storage. Every recipient download matched the original digest. |
| Authenticated PDF range | Passed. The first 16 bytes matched the source with HTTP 206. |
| Block and historical access, hide and both-party tombstone | Passed for the reference PDF. The broker served the previously committed file while blocked and denied retrieval after the governing visibility change. |
| Unauthorized intake and retrieval | Pending introduction could not stage a file. An unrelated member and ordinary Admin could not retrieve the protected document. |
| Malformed PDF and oversize descriptor | Both rejected. |
| Qualification scope | Malware scanning, validator compatibility, hosted authorization, upstream PDF range efficiency, in-flight revocation and physical-device export remain release gates. |

[First live file group](Receipts/messaging-live-recheck.json) · [Approved policy](../DECISIONS.md) · [Global R2](../RISKS.md)

## Preview integrity and local runtime

The Web host verifies the PDF content type, exact content range, byte count and version checksum before passing bytes to PDF.js. The direct-file route now emits the version-tag format expected by that host. An earlier run returned HTTP 503 during the max-size PDF range check. The worker recorded its CPU hard limit during that run. Fresh downloads and a matching 206 had passed on the earlier independent run. The Linux page renderer also produced a 900 × 1200 PNG from a one-page synthetic document over standard input. [Range availability](Receipts/range-availability.json) · [Linux renderer](Receipts/linux-renderer.json)

## Expanded independent file cases

The extended service run passed three file groups. Both JPEG extensions round-tripped through private Storage. Raw object access and signing were denied, unrelated listing returned no objects, and an incorrect parent could not retrieve a file. The backend rejected ordinary text presented as JPG, PNG, DOCX, PPTX, XLSX or PDF, and rejected SVG, empty and oversized descriptors. A sixth file and reuse of an already committed file were rejected. A 25-hour unassociated upload became ineligible and was reclaimed. A revoked participant session lost file access while a separate authorized device retained its grant. In a download-versus-global-delete race, the permitted outcomes were a complete original file or an authorization-checked absence. Following the committed removal, both participants lost access. [Extended real-service checks](Receipts/messaging-qualified.json)

The authorized Flutter Web PDF preview rendered page 1 of 1 and the text layer from the synthetic PDF. It passed again after local worker recovery. [Rendered PDF recheck](Receipts/browser-fixed-pdf-attempt-2.json)

## Final service qualification

The browser captured the size error, completed image upload, ordinary authenticated file preview and rendered PDF. The broker denied both participants after global removal and denied the hiding participant after a personal hide. Earlier composite browser attempts stopped while selecting the message menu after returning from the image or while opening the inbox under memory pressure. Their completed image and PDF assertions remain independently inspectable. [Private image](Receipts/browser-final-files-attempt-2.json) · [Private PDF](Receipts/browser-final-pdf.json) · [Independent file cases](Receipts/messaging-qualified.json)

## Final attachment workflow

A fresh sender and recipient opened an otherwise empty, accepted conversation. The browser rejected the oversized descriptor, staged the image, sent it without text and opened its authenticated preview. The peer's authorized history identified the committed file. After returning to the thread, the sender confirmed global removal. The peer's API response then contained a tombstone with a null body and an empty file list. The sender subsequently confirmed Delete for me, and the tombstone disappeared from that view. Giving this scenario a single message made its menu unambiguous. An earlier dense-history browser run had opened a neighboring received message's menu. The original receipts document those unsuccessful attempts. [Final browser and service assertions](Receipts/browser-final-files-attempt-5.json) · [Dedicated deletion checks](Receipts/browser-final-deletion.json) · [Private broker denial after removal](Receipts/messaging-qualified.json)

**Local disposition.** The independently exercised direct-message attachment policy passed on the guarded stack. Physical-device use, scheduled idle cleanup, malware screening, validator compatibility, hosted access and global R2 remain release obligations.
