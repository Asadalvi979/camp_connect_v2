# Phase 12C · Registration dropdown correction

## Final owner acceptance · 16 December 2026

The project owner granted qualified local acceptance of Phase 12, including refinements 12A–12D. The concurrent signup HTTP 500, CMS enumeration protection and all prior production release blockers remain open. [Final acceptance record](../Phase12/Final_Acceptance.md)

## Historical owner review request

The owner asked for registration choices to open directly below the field, with the surrounding form visible and one interaction to select an option. This applies to admission session and degree program for both roles and to semester for Students. The department is derived from the degree. The next decision is visual acceptance by the project owner. Phase 14 is on hold.

## Before and after

The inherited registration screen passed a custom options widget into `CatalogPicker.menuBuilder`. The picker invoked `showDialog` and the options widget rendered an `AlertDialog` with a Cancel action. The previous desktop capture shows the centered list and a dimmed registration form. The correction uses a registration-specific Flutter overlay and keeps the shared academic picker available to other screens.

The desktop sequence shows the same synthetic registration before opening the menu, while open and immediately after selection. The images in the index include the original selectors, the new phone and desktop layouts, a catalog failure and recovery, and enlarged text. [Screenshot index and sequence](Screenshot_Index.md)

At 1440 × 900, the session control measured 302 × 48 logical pixels and its three-option menu measured 302 × 156. At 360 × 800, the same menu matched the 320-pixel field width. Both began two pixels below the field. In the 200% text capture the program name wraps and the remaining options are accessible by scrolling within the panel.

## Placement, input and data

Flutter’s `OverlayPortal.overlayChildLayoutBuilder` supplies the field’s layout transform and current size. The panel follows that rectangle, uses its width, starts two logical pixels below it and grows with the list up to 264 logical pixels. When there are fewer than 96 logical pixels below and more room above, it can open upward. The calculation includes the software keyboard and safe area. The white surface, border, radius, tint, focus color and control dimensions use Academic Journal tokens.

Pointer and touch selection apply immediately. A selected item has a check mark and a selected semantics state. Arrow keys move focus, Enter selects, and Escape returns focus to the field. An outside click dismisses the panel and can activate the next control. The list scrolls inside the overlay. More than eight items enable inline search. Programs can also be filtered by their real catalog department in the same panel.

Session and degree options preload on entry. The form shares pending and successful public catalog requests by kind and parent. Semester loads against the chosen program. A request times out after eight seconds and the menu offers Retry. Changing the registration role or historical scope creates a fresh catalog context. Dismissed widgets cannot apply an old result to the form.

## CMS, Auth and academic records

The original admission session, canonical program code and editable four ASCII digits remain the three CMS controls. Choosing a new program clears the previous semester, and the suffix preserves leading zeros. Students supply a university email and semester. Alumni supply a personal email and graduation year and retain the review lifecycle. The server constructs and reserves the identifier. The exposed signup endpoint returned HTTP 500 for a known duplicate and the UI showed a non-identifying message. The guarded CMS check returned HTTP 409 and verified that the original owner retained the reservation. [Verification ledger](Verification.md)

## Mentorship and project continuity

All 394 Phase 13 source checksums matched before this correction. That baseline recorded 147 Flutter tests, 41 embedded backend tests, two architecture gates, 11 project browser groups, 12 browser SQLite scenarios, 28 migrations, three debug builds, 35 successful command groups and 51 indexed screenshots. The project files, capacity and workspace checks retain their original evidence.

The Phase 12B policy still permits three pending requests across all mentors, a three-day same-mentor rejection cooldown, one open pair and subject/purpose/guidance limits of 200/2,000/2,000 characters. Accepted mentorships have no arbitrary capacity cap. Eligible participants in Completed or Ended mentorships retain communication subject to blocking. The preceding guarded regressions covered biography privacy and current-session authorization. The Phase 12C manifest comparison identifies which sources match the Phase 13 baseline. [Source comparison](Receipts/source-comparison.json)

Local browser emulation, Flutter semantics and native debug builds provide different forms of evidence. Physical screen readers, real devices, hosted Brevo delivery and institutional catalog/CMS assurance still require external qualification. The broader production release risks remain in the project risk register.

## Local acceptance results

**Ready for project-owner visual acceptance.** 149 Flutter tests passed. 26 of 26 listed checks have a passing final receipt. 47 distinct current screenshots are indexed. [Verification ledger](Verification.md)
