# Candidate visual system

The three boards show an identical society invitation, button and metadata row in Flutter. This lets the owner compare type, scanning rhythm, color and emphasis using the same content. [Rendered boards](screenshots/directions.png) · [Board source](../../lib/preview06a/review.dart)

| Decision | Academic Journal · recommended | Campus Commons | Network Desk |
|---|---|---|---|
| Primary / secondary | Ink blue #173A4A / brass #A66D2A | Forest #20584C / terracotta #A94C3A | Slate blue #283C61 / steel #346592 |
| Background / surface / text | #F7F7F2 / #FFFFFF / #192F39 | #F2F7F3 / #FFFFFF / #20382F | #F1F4F8 / #FFFFFF / #202D40 |
| Supporting text / border | #53656A / #D8DED9 | #50665D / #D2DFD6 | #506077 / #D1D9E4 |
| Success / warning / error / information | #246749 / #784F13 / #A13831 / #255771 | #246749 / #784F13 / #A13831 / #255771 | #246749 / #784F13 / #A13831 / #255771 |
| Type and surface | Liberation Serif page/section headings, Inter body and controls. Flat white panels, 7 px button corner, 10 px Home panel. | Inter semibold headings and regular body. Wider internal space, 14 px corners and warm accent on a pale canvas. | Inter semibold headings, compact rows, fine rules and 3 px corners. |
| Button and navigation | Dark filled primary, quiet text actions. Persistent ink sidebar with pale-gold selected icon, dot and bold text. | Forest button and selected destination, pale navigation with text and active mark. | Slate button, vertical divider and compact labelled navigation. |
| Benefit | Retains recognizable campus typography while giving reading and conversations priority. Suits both a student post and an academic notice. | Friendly and open for groups or orientation. | Fast scanning for directories and operator queues. |
| Cost / accessibility review | Serif small text and brass body copy would be hard to read. Keep serif for headings and brass for accents. | Extra padding displaces feed content sooner on a phone. Use explicit text and symbols alongside green status tones. | Dense views increase target collisions at touch sizes. Separate row height from text density and retain 48 px hit regions. |

The alternative palettes are design proposals. The implemented and measured Home theme is Academic Journal. The event print uses a related amber as authored image content. Its time, venue and purpose are available as text and image semantics.

## Academic Journal tokens

| Token family | Values and use |
|---|---|
| Canvas and surface | Paper #F7F7F2, surface/elevated surface #FFFFFF, sidebar #153544. Panel separation uses a rule, while modal elevation comes from the standard Flutter route. |
| Foreground | Ink #192F39, secondary #53656A, disabled on light surface #53656A. Use a muted fill plus disabled semantics, with a reason where useful. |
| Borders and interaction | Decorative rule #D8DED9, input outline #73827F, focused outline #966016, selected navigation #2C4D59, selected glyph #F2CC88. Use the stronger outline where the boundary identifies an input. |
| Headings | Liberation Serif at 34 phone / 42 wide for the page, 23–26 for sections. Use Inter 16–17 semibold for list titles/subheadings. |
| Reading and controls | Inter 15–16 body, 14 buttons/labels, 12–13 supporting metadata, 11 short navigation labels and section eyebrows. Keep long prose sentence case. Preserve system text scaling. |
| Spacing | Common insets and gaps 4, 8, 12, 14, 18, 24 and 28 logical px. Inner post content and gallery align on shared edges. 12 px compact screen margin, 28 px wide. Do not center text paragraphs. |
| Shape and depth | 5–7 px gallery, fields and buttons, 10 px panels, circular initial avatars. Default flat with 1 px borders. Elevate transient surfaces only. |
| Width | Bottom bar below 680. Rail from 680 to 1119; labelled sidebar from 1120. Right column from 1280 uses a 7:3 share after a 22 px gap. At increased text size the detail column collapses before text competes for space. Single-column content cap 790 including padding; dual-column cap 1160. |
| Interaction | Flutter ink/hover for actionable surfaces. Buttons use visible focused border, dark navigation uses a distinct focused fill. Selection is conveyed with shape/weight and semantics. A disabled action ignores activation. A live status includes a word, symbol and recovery instruction. |
| Motion | Candidate feedback 120 ms; gallery move 180 ms ease-out cubic, swipe can interrupt and reduced motion jumps to the page. Flutter supplies platform dialog/menu transitions. No automatic carousel, animated counter or artificial submission delay. |

## Component use and behavior

| Components | Anatomy, behavior and recovery |
|---|---|
| Filled, outlined and text buttons | One main action per local decision. Use a verb such as Preview. Place a secondary action beside it or wrap it. A 48 px minimum applies on phones and pointer devices. Icon buttons have a spoken label and tooltip. |
| Destructive actions | Name the affected object, explain scope and show Cancel before a deliberate destructive action. Use error-colored text and an icon. Only confirmed removals leave the list. The review fixture can remove an unsubmitted sample image locally. |
| Text and search | Persistent label, required indicator, contextual helper and inline error. Keep entered text when validation fails. Search provides an explicit no-match state. Passwords, OTPs and evidence never become ordinary drafts. |
| Selection | Use dropdowns for short, exclusive options. Academic choices cascade department → program → semester → subject/course. Multi-select uses removable named entries. Use a date picker plus typed date for optional deadlines and expiry. See the form map for field ownership. |
| Files | Show accessible name, order, size/limit, remove or reorder, upload progress and retry. Local inventory, actual available bytes and accessible remote files have different states. Resource files have a 10 MB per-file limit. |
| Panels, rows, avatars, tags | One title per group. Rows put category/time after the title and a chevron on actionable detail. Initials accompany a named identity. Use tags for audience/category sparingly. Status indicators combine language, icon and color. |
| Tabs, bar, sidebar | Maintain destination names and order across widths. Expose current selection. Filters change the feed subset without changing the destination. Put Notifications and Search at the top, secondary modules in the drawer or sidebar. |
| Dialogs and sheets | Put one task, a named heading, explicit Close/Cancel and primary action inside a scrollable route. Use a sheet for a short mobile selection and a full screen for production long-form creation. Restore focus to the invoking action. |
| Feedback and progress | Snackbar for a reversible transient action. Use persistent inline text for failure, permission changes and uncertain publication. Use bounded progress only when bytes or items are measurable. Use a static placeholder in reduced motion. |
| Loading, empty, offline and denied | Keep heading and shell stable while loading; show a brief skeleton. Empty search offers a changed query, empty membership offers discovery where allowed. Offline names device-local options. Denied states avoid revealing private content and offer safe navigation. |
| Draft and publication | Only a receipt supports publication confirmation. Each of the twelve sample states includes a recovery message. Drafts and uploads never impersonate a confirmed post or completed download. [Recovery gallery](screenshots/recovery.png) |

The running showcase demonstrates actions, fields, a selector, dialogs, transfer progress and all twelve recovery examples. Sheets, date pickers, multi-select and destructive account confirmation are specifications for later implementation. [Showcase](screenshots/components.png) · [Theme and components](../../lib/preview06a/system.dart)

## Accessibility and motion qualification

Contrast uses WCAG relative luminance and the ratio (lighter + 0.05) / (darker + 0.05). Normal text target is 4.5:1, meaningful large text and control boundaries 3:1. The focus outline is measured against adjacent light backgrounds. The decorative separator is deliberately lighter. The state gallery uses tinted backgrounds, measured separately below. [W3C contrast guidance](https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum.html)

| Foreground | On paper | On white | On status tint over paper |
|---|---:|---:|---:|
| Ink #192F39 | 12.97:1 | 13.93:1 | — |
| Muted #53656A | 5.68:1 | 6.11:1 | — |
| Primary #173A4A | 11.23:1 | 12.07:1 | — |
| Focus #966016 | 4.91:1 | 5.27:1 | — |
| Outline #73827F | 3.74:1 | 4.02:1 | — |
| Success #246749 | 6.28:1 | 6.75:1 | 5.74:1 |
| Warning #784F13 | 6.68:1 | 7.18:1 | 6.08:1 |
| Error #A13831 | 6.25:1 | 6.72:1 | 5.68:1 |
| Information #255771 | 7.29:1 | 7.83:1 | 6.63:1 |

Selected gold glyph on selected navy measures 5.95:1. White button text on primary measures 12.07:1.

Review covers a 200% phone text scale, long author and body strings, pointer-independent gallery controls, reduced-motion navigation, a labelled 48 px notification control, and keyboard opening and dismissal of the mobile drawer. Text, icon and label supplement state color. At large type the compact bottom bar exposes semantic destination labels and the drawer supplies full visible labels. Dense Admin lists should switch to labelled rows with expandable detail on small screens. Screen reader output, speech input, high contrast modes, all focus sequences, low-end device frame timing and physical touch still need manual qualification.
