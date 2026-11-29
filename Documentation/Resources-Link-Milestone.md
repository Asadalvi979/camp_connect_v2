# Google Drive resource sharing — 29 November 2026

Resources is available under Explore alongside Mentorship on mobile and desktop.
The form collects title, description, course/program, semester and a Drive file
link. Listings use the shared teal/white card styling and open files externally.
Users can edit/remove their own listings or report broken/inappropriate content.
Admin Reports supports dismissal and removal, with audit records.

## Data and permissions

`resources/{id}` stores the author, metadata, normalized URL, timestamps and
Published/Removed status. All writes are callable functions. Stable client IDs
avoid duplicate listings on a save retry. Only active members can publish and
read published resources; owners can edit/remove; only admins can moderate.
Removed resources cannot be republished through the edit endpoint. Duplicate
reports from one member do not overwrite the first report or reopen a review.

Only HTTPS drive.google.com file links and open?id links are accepted. Folder,
credential-bearing and lookalike-domain URLs are rejected. Resource keys are
preserved. No file is fetched by the backend or stored in Firebase Storage.
Drive permissions and file availability remain with the file owner; link syntax
validation does not prove that the file exists or is accessible.

## Validation and limitations

Flutter analysis, widget tests and web compilation passed. Emulator tests cover
link validation, semester bounds, active-account access, ownership, direct-write
denial, duplicate reports, admin moderation and removed-resource privacy.
Chrome checks exercise sharing at mobile width, search, semester filtering, owner
edits, reporting and administrator removal; screenshots were inspected for the listing and form. Android native execution remains untested in this workspace.

Search/filtering is explicitly limited to loaded pages; Load more fetches older
records. Direct uploads, Google Drive API integration, access checking and
full-database search are not included. No Drive credentials are needed. This
continues to run against local Firebase emulators; live callable Functions need
a billing-enabled Firebase project even without Firebase Storage.
