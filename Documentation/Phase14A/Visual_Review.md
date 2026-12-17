# Phase 14A visual review

## Before implementation

The historical 1440px inbox has the primary navigation. Opening the thread removes it and constructs a second directory. The white incoming and navy outgoing bubbles sit near opposite edges of the display. A short sentence reserves an entire second row for its timestamp and overflow control. Wide filters wrap unevenly at enlarged text. The shell badge paints outside its button. The report form places two outlined controls against one another. In the two historical 390px captures the final outgoing bubble first says Sent and later says Read. The first screenshot caption is incorrect.

Inspection of S28/S30 identified two independent routing trees, directory state created again on each route, a page-wide receipt locator, and message menu selection by button position in historical automation. This review uses production Flutter widgets, Inter, Liberation Serif, the established navy palette, existing control variants and 48 logical pixel targets. No additional navigation library or schema is required.

## Corrections during rendering

The first Phase 14A build retained campus navigation but its history viewport took the width of a hidden “Latest messages” control. Messages were absent on screen even when the service returned them. The first responsive assertions checked the participant header, which still rendered. The corrected layout gives the history the available width up to the reading limit. The browser now requires the authorized message body at every reviewed thread width. The directory also starts at the top when it contains only a few rows.

The original dense-history check opened overflow controls by their position in the list. Reordering or scrolling could move the target between actions. Each message now has a stable identity, and its accessible menu and receipt are associated with it. The new destructive-action check verifies the target tombstone and confirms both neighboring messages survive.

## Rendered layout and file inspection

At 390 logical pixels, the conversation uses a full-width route and keeps the composer at the bottom. At 1024 pixels, the navigation rail, directory and conversation remain visible. At 1440 and 1920 pixels, the labelled sidebar stays in place and the reading column keeps the bubbles and composer together. Enlarged directory filters can be reached by horizontally scrolling the filter row.

The selected-images capture shows two named, individually removable thumbnails. The delivered image opens in a separate viewer. Global deletion while the viewer is open replaces the pixels with “Attachment unavailable.” The Office card exposes a download action. The PDF viewer rendered page one of the authorized synthetic poster. [Capture index](Screenshot_Index.md)

The final 79 indexed captures and six labelled comparisons were visually inspected. The comparison inventory identifies the input and output images by checksum. [Comparison inventory](comparisons/index.json)
