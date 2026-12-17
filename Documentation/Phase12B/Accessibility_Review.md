# Accessibility review

| Interaction | Evidence and scope |
|---|---|
| Form labels and focus | Each Flutter input has a visible label, a native editable control and a themed focus border. Public role controls describe their eligibility and expose selection. The keyboard test traverses Student and Alumni and activates Alumni with Enter. Check the suite result in the ledger. |
| Feedback | Authentication feedback is a live semantic region. Required registration fields and F08 fields have individual validation messages. Availability, relationship and terminal states use text independent of color. OTP supports a native numeric field, one-time-code autofill and paste. Secrets and codes are excluded from evidence. |
| Contrast and size | The shared design-system test measures eight foreground/background pairs with a 4.5:1 minimum for normal text. Existing button styles use the 48-logical-pixel standard. The role-control test also measures actual geometry. This does not measure every pixel of every screen. |
| Responsive text | The auth shell uses one scroll region on compact screens and at larger text sizes. At wide widths the navigation switches to a scrollable rail when 16 logical pixels scale above 24. Tooltips and semantic labels identify rail destinations. Mentor-card widget tests include long names and 200% text. |
| Keyboard and reduced motion | Chromium uses reduced motion for runtime evidence. The Flutter auth test supplies 200% text, disabled animations, a 320 × 640 logical viewport and a 260-pixel keyboard inset, then scrolls the primary action above the keyboard. A simulated inset cannot qualify physical IME behavior. |
| Target boundaries | Android, Linux and Web builds have separate result rows. Chromium browser tests qualify the synthetic local stack. Real TalkBack, VoiceOver, physical keyboard/IME, OS high contrast, switch access and platform-specific focus announcement require device qualification. |

The enlarged-text Chromium run selected the compact rail's Mentorship destination by accessible name and reached a populated directory. At 1440 pixels, the former text sidebar wrapped mid-word. At 390 pixels, bottom navigation remained available. [Before and after](Authentication_UI_Audit.md#mentor-cards-and-enlarged-navigation)

The public profile uses Flutter selectable text. In the local Chromium run the biography could be focused, selected and copied. A passive accessibility-tree snapshot alone did not supply its exact value. Confirm announcement of read-only profile text with TalkBack and VoiceOver on the supported platforms. [Browser verification](Verification.md)

[Commands and outcomes](Verification.md) · [Runtime screenshots](Screenshot_Index.md)
