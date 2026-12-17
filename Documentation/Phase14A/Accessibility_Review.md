# Accessibility review

The notification control allocates its count within the button’s measured width. A focused Flutter regression measures single-digit, double-digit and 99+ count bounds at 320, 360, 390, 768, 1024, 1440 and 1920 logical pixels at 100% and 200% text. The inbox filter strip scrolls horizontally with keyboard-accessible Material controls. Screen-reader labels identify statuses independently of color. Scoped message menus retain Flutter menu, keyboard and dismissal handling.

Reduced motion uses the existing platform and Material behavior. The design adds no automatic carousel or decorative transition. The selectable message body retains platform copy and selection behavior. Long-press and secondary activation on the bubble surface open the same authorized actions as its overflow button. Private thumbnails are explicitly opened and release their decoded pixels when their widget is disposed.

The production browser rendered both the directory and authorized conversation at 320, 360, 390, 768, 1024, 1440 and 1920 logical pixels at both text sizes. The conversation check locates rendered message content within the history. At 320 pixels and 200% text, the participant name wraps, filters scroll, and the composer remains reachable. [Enlarged-text run](Receipts/p14a-large-4.json) · [Standard-text run](Receipts/p14a-layout-3.json)

Automated layout and semantics checks are local evidence. Physical touch devices, assistive technologies on their supported platforms, and a complete conformance audit remain release qualifications.

## Text contrast

| Element | Contrast ratio |
|---|---|
| outgoing body | 12.07 to 1 |
| outgoing timestamp | 6.78 to 1 |
| incoming body | 13.93 to 1 |
| incoming timestamp | 6.11 to 1 |
| unread label | 10.14 to 1 |
| sidebar label | 12.93 to 1 |

Calculated from the production sRGB tokens, including alpha compositing for the outgoing timestamp. Each listed pair exceeds 4.5 to 1. [Inputs and results](Receipts/contrast.json)
