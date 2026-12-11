# Academic Journal refinement specification

**Status:** candidate for owner review, 11 December 2026. The phone, rail and wide layouts are variations of the same member workspace. Production components should display the institution, member identity and destination. The role switch, “Design preview” label, fixture picker and session-only saves belong to the isolated review host.

## Identity, layout and type

| Element | Refined specification |
|---|---|
| Campus signature | Use the original 479×521 transparent Sahiwal PNG, contained in a 36×40 logical-pixel white area with 2 px padding. The source aspect ratio, lettering and colors are preserved. The adjacent CampConnect wordmark stays on one line. The accessible name identifies the full university and campus. The rail shows the crest; the full sidebar adds CampConnect and Sahiwal Campus. |
| Typography | Use the existing Liberation Serif for headings and Inter for body and controls. Compact Home title 30 px, wide 39 px, post author/body 15 px, community/time 12 px. Section titles use serif 22–24 px. The date occupies its own row only at larger widths. Essential event and navigation information is also presented in ordinary text. |
| Phone Home | At widths below 680, keep the 52 px minimum top bar, 12 px page margins, five bottom destinations and one composer row. Campus destinations opens the drawer. A labelled request button next to the heading links directly to mentorship. With large type the heading and controls wrap independently. |
| Tablet and wide | At 680 px use a 72 px rail with tooltips, semantic names, keyboard focus and selected state. From 1120 px the 218 px sidebar shows labels; from 1280 px support uses a right column. Large type moves support below and favors the rail. Preserve 790 px single-column and 1160 px combined width caps. Search is a labelled action on noncompact layouts. Automatic collapse already supplies reading room; a manual toggle would add state and another control without an observed need. |
| Buttons and inputs | Keep one filled primary action, quiet secondary/text actions and a consistent 7 px button radius. Phone and desktop forms retain a 48 px minimum target. Standard Material text fields size to their label/content and can grow with text scale and errors. Desktop retains the larger target for a hybrid keyboard/pointer/touch workspace. The disabled “Submitting…” example holds its space. |
| Surface and feedback | Warm paper #F7F7F2, white panels, ink #192F39 and navy #173A4A. Use brass sparingly. Cards have a 1 px divider or boundary and 10 px corners. Use #73827F for meaningful input outlines and #966016 for focus. Icon plus text, weight, shape or semantic state accompanies color. |

## Feed and access

All posts combines eligible General Campus posts, authorized joined groups and audience-eligible notices in latest-first order. My communities narrows the fixture to joined interest groups; Notices selects addressed announcements. The labels and hints describe a view of a permitted feed. The campus-wide default membership and server enforcement remain part of the real product. [SRS traceability](../TRACEABILITY.md)

Post headers group author, community and relative time. The footer combines each reaction/comment count with its action to avoid a separate metrics row. The menu exposes Edit and Delete for the sample's own author identity, or Report for another author's post. Delete asks for confirmation; confirming a report leaves the post in place. Post bookmarking has been removed. Resource bookmarking remains a distinct requirement. Announcements in the sample have discussion disabled.

In the feed card and composer review, two or more attachments form a manually controlled carousel. It displays one whole image, a visible current/total count and the image description. Previous/Next buttons have 48 px targets and disable at the ends. Touch swipes, desktop horizontal drags and trackpad gestures change images; vertical gestures scroll Home. Focus the image and use Left/Right to navigate. Enter, Space or a tap opens that image in the lightbox. Escape or Close returns to the post with focus and the last viewed image restored. An accessible live label announces the image number, total and description.

The editor owns the attachment list and its order. The carousel reads that list directly, including after reordering or removal. A single attachment opens directly and needs no paging controls. Portrait and landscape images fit inside a stable viewport with space around the image when needed. Reduced motion uses an immediate page change. Long post text can expand in place. Counts and edits exist only in the review session.

## Authoring and validation

| Flow | Presentation and behavior | Contract |
|---|---|---|
| F04 project | Dedicated page with Project details, Team requirements and Additional information. Title, category, description and expected outcome form the first section. Add/remove named skills and team roles. Select difficulty and adjust positive team capacity including the creator. Optional date picker, duration and supporting links follow. Short paired fields share a row only when space permits. | Category options come from the existing project list. Future deadlines and the existing HTTPS URL validator apply. Preview checks required fields; a linked error summary takes the user to the affected field. Save and exit accepts incomplete work in review memory. |
| F07 community post | Full-screen editor on phone and bounded dialog on wide layouts. Choose an eligible community, enter body text and/or select images, optionally add a category, then review. Show order, thumbnail, remove and move-earlier controls. No post title. | Empty text and no images is invalid; either alone is sufficient when a community is selected. The current implementation uses up to five images and a 5 MiB per-image check. These are provisional implementation values. The preview selects bundled fixtures and exercises the count boundary; it does not upload or validate file bytes. |
| Shared form behavior | Keep primary review and Save and exit in the bottom action area above the keyboard. At large type actions can stack. Back to editing preserves inputs and ordering. Dirty dismissal asks whether to continue editing or discard changes. A clean dialog closes with Escape and returns focus to its opener. | A review-session save belongs to one synthetic role and lasts until the preview closes. The real Phase 05 SQLite owner generation, operation ID, retry and receipt controls remain the authority for durable saves and shared publication. |

At 200% text, selections expand into a labelled, wrapping button with a scrollable option dialog. This keeps a long selected community readable. Long values in single-line text editors scroll horizontally while editing. The date can be chosen using the Material picker or its text-entry mode.

## Recovery and file feedback

Each of the twelve examples has a stable colored edge, an icon, a status heading and a plain-language recovery instruction. [Rendered recovery examples](screenshots/states.png)

| State | Action placement and meaning in the real workflow |
|---|---|
| Unsaved changes | Keep Save beside the form's primary action. Leaving prompts for a decision. |
| Saving draft | Keep the current form and current action widths. Wait for the device write. |
| Saved locally | Show device-local confirmation in the editor; publication remains a separate action. |
| Draft save failed | Keep the text and images visible beside the failure and offer save retry. |
| Waiting for network | Let an already verified owner edit an existing draft, then reconnect. |
| Submitting | Retain the original operation while the server checks it. |
| Checking publication | Explain that a previous request may already have succeeded. Query its receipt. |
| Publication unconfirmed | Offer receipt check first. Preserve the original payload and ID for eligible retry. |
| Publication blocked | Explain account or community authorization; return to an authorized destination. |
| Publication confirmed | Present the shared item only after an authoritative receipt. |
| Draft image missing | Place reselect/remove on the missing attachment. |
| Device storage unavailable | Keep the editor open and identify the session-only durability boundary. |

The gallery is a visual reference. Its cards do not perform recovery operations. A pending inventory record cannot support “available on this device” until managed bytes have been verified. [Phase 05 contract](../SQLITE.md)

## Accessibility and motion

The values below use sRGB relative luminance. Status values are measured on their actual 6.5% tint over white. The normal-text target is 4.5:1; meaningful control boundaries target 3:1. Decorative rules do not carry standalone meaning.

| Pair | Foreground | Background | Contrast |
|---|---|---|---:|
| Body on paper | #192F39 | #F7F7F2 | 12.97:1 |
| Metadata on paper | #53656A | #F7F7F2 | 5.68:1 |
| Primary button label | #FFFFFF | #173A4A | 12.07:1 |
| Input outline on white | #73827F | #FFFFFF | 4.02:1 |
| Focus ring on white | #966016 | #FFFFFF | 5.27:1 |
| Selected gold icon on navy | #F2CC88 | #2C4D59 | 5.95:1 |
| Success on its tint | #246749 | #F1F5F3 | 6.14:1 |
| Warning on its tint | #784F13 | #F6F4F0 | 6.53:1 |
| Error on its tint | #A13831 | #F9F2F2 | 6.08:1 |
| Information on its tint | #255771 | #F1F4F6 | 7.09:1 |
| Muted on its tint | #53656A | #F4F5F5 | 5.59:1 |

Keyboard users can activate the composer, traverse the form, choose dates, dismiss dialogs and return to their trigger. Dialogs use standard Flutter focus handling. Gallery arrows use a 180 ms ease-out transition and jump immediately when reduced motion is enabled. No autoplay or timed publication states. The progress example uses a numeric 40% value. A static skeleton represents unknown list progress.

Review evidence covers actual Chrome layouts, the complete native Linux window, automated keyboard and semantics tests, simulated keyboard insets, safe areas, 200% scaling and long content. The screenshots do not establish complete WCAG conformance. Speech output and announcement order with real assistive technologies, physical mobile keyboards/touch and institution-approved crest sizing still need qualification.
