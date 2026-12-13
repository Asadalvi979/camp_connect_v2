# CampConnect Phase 08.1 · Structured CMS registration

## Outcome and requirements

F01 Student and F02 Alumni registration now build the CMS identifier from the original admission session, the selected degree program's canonical CMS code and exactly four ASCII digits. `F24-BSSE-0044` retains both leading zeros. `0000` is permitted. No current-semester or current-year calculation participates. The owner-approved amendment resolves the format question in OI-02. Institutional ownership verification and approval of the university catalog remain open. [Controlled amendment](Phase08A/CMS_Amendment.md)

The SRS v1.3 SHA-256 remained `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. Work continued on `main` with previous tracked and untracked phase changes intact.

## Registration and catalog integration

The user selects the degree once. Changing department clears an incompatible degree and CMS preview. Switching semester retains the original cohort. Desktop groups program and cohort side by side; compact and large-text layouts stack the controls. Numeric entry supports paste, preserves leading zeros and validates all four characters. Malformed backend values are rejected in full. The registration action validates the form and consent before contacting Auth.

A08 provides admission-session management through the existing proposal, edit, activation, retirement, revision and audit workflow. The database validates the season prefix, two-digit year suffix and four-digit admission year. Programs gain a protected `cms_code` separate from their optional display code. An uncoded program cannot be selected for new CMS registration. Searchable options expose the minimum catalog data required. Empty filtered Admin lists offer **Clear filters**. The owner profile displays its private recorded CMS ID near its actions.

Alumni may select archived approved catalog references in historical mode. Their recorded program/department labels enter the existing applicant review path. An institutionally unlisted program requires steward approval before it can supply a CMS code. Only synthetic fixtures supply example catalog values during testing.

## Database validation, concurrency and immutability

Both the Supabase Auth signup trigger and the verified Edge command call `campus_private.register_identity`. Within one transaction it validates the typed catalog chain, reads its authorized codes, checks the four-character text value and constructs the uppercase claim. Conflicting supplied identifiers abort registration. The existing CMS ledger enforces a single active claim per case-folded full ID and per owner. Membership verification, OTP activation, Alumni review, account isolation and the audited release rules continue through the existing identity writer.

Two concurrent real Auth requests with equivalent case variants produced one Auth UUID and one active reservation. The winner completed numeric OTP and retried registration idempotently. A cross-role duplicate was rejected. Reusing the four digits in another session or program succeeded in the appropriate tests. Error feedback contains no owner identity. GoTrue can mask the underlying trigger error; in that case the signed-out form explains that a reservation conflict or changed catalog can prevent signup.

New private origin rows retain the original cohort/program UUIDs, codes and four-digit number. Changes to a program code, semester, academic assignment, email or account role leave the existing identifier intact. Ordinary profile saves reject CMS ownership fields. The existing controlled release procedure remains separately audited.

## Historical data

Migration 008 adds the registration schema and private intake functions. Migration 009 extends the existing atomic catalog import with admission years and program CMS codes. Both are forward migrations. Old claims retain their UUIDs, original spellings and owners. Their origin IDs are never inferred from strings. The private reconciliation view distinguishes syntactically canonical claims, noncanonical owned claims and unresolved historical reservations. The [read-only operator query](Phase08A/Reconciliation.sql) also lists held accounts with no matching reservation. It does not grant the caller any additional database privileges. [Registration migration](../supabase/migrations/202612120008_structured_cms.sql) · [Catalog import migration](../supabase/migrations/202612120009_cms_catalog_import.sql)

## Verification

The Phase 08 baseline was 112 Flutter tests, 21 embedded backend tests, 11 browser SQLite checks, 14 standard service checks, nine identity checks, 17 receipt checks, seven account/profile groups and five catalog groups. The local runs used synthetic accounts, captured Mailpit email, real Supabase Auth and PostgreSQL. The existing independent FR-111 gate was run unchanged.

<!-- results -->

| Check | Status | Exit | Actual result |
|---|---|---:|---|
| Locked Flutter packages | Passed | 0 | Existing lockfile, offline. |
| Flutter static analysis | Passed | 0 | No issues. |
| Flutter tests | Passed | 0 | 116 passed (Phase 08 baseline 112). |
| Embedded backend | Passed | 0 | 26 tests in 17 files (baseline 21 in 16). |
| Chrome SQLite | Passed | 0 | 11 checks or groups passed. |
| Standard service suite | Passed | 0 | 14 checks or groups passed. |
| Canonical identity and release | Passed | 0 | 9 checks or groups passed. |
| Drafts and trusted receipts | Passed | 0 | 17 checks or groups passed. |
| Account and profile workflows | Passed | 0 | 7 checks or groups passed. |
| Academic catalog | Passed | 0 | 5 checks or groups passed. |
| Structured CMS, real Auth/Edge/SQL | Passed | 0 | 4 checks or groups passed. |
| Forward migration | Passed | 0 | Existing named stack reconciled through 009. |
| Historical migration | Passed | 0 | Seven UUIDs: one canonical, two noncanonical owned claims, four unresolved records. No invented origin rows. Nine related/audit records preserved. |
| Fresh reconstruction | Passed | 0 | Rebuilt from historical migrations through 009. |
| Web debug build | Passed | 0 | Production Flutter entry with local loopback manifest. |
| Linux debug build | Passed | 0 | x64 bundle. |
| Android debug build | Passed | 0 | APK with emulator manifest. |
| Independent FR-111 service gate | Failed | 1 | Positive owner control passed; six row/object denial checks failed. |
| Embedded architecture gate | Failed | 1 | R1 failed; R3 passed. |

[Commands, workspaces and test boundaries](Phase08A/Verification.md)

<!-- /results -->

## Rendered evidence

Screenshots are produced by the production Flutter Web entry using the guarded test stack. Desktop and mobile dimensions are 1440 × 960 and 390 × 844. The images use synthetic identifiers and accounts. The capture directory contains registration, selectors, validation, duplicate feedback, Admin sessions and the owner's private legacy CMS identity. [Screenshots](Phase08A/screenshots/)

<!-- screenshots -->

| Surface | Desktop | Mobile |
|---|---|---|
| Student registration | [Desktop](Phase08A/screenshots/student-registration-desktop.png) | [Mobile](Phase08A/screenshots/student-registration-mobile.png) |
| Alumni registration | [Desktop](Phase08A/screenshots/alumni-registration-desktop.png) | [Mobile](Phase08A/screenshots/alumni-registration-mobile.png) |
| Original admission session dropdown | [Desktop](Phase08A/screenshots/admission-session-selector-desktop.png) | [Mobile](Phase08A/screenshots/admission-session-selector-mobile.png) |
| Degree program selection | [Desktop](Phase08A/screenshots/degree-selection-desktop.png) | [Mobile](Phase08A/screenshots/degree-selection-mobile.png) |
| Four-digit input and generated claim | [Desktop](Phase08A/screenshots/number-and-generated-id-desktop.png) | [Mobile](Phase08A/screenshots/number-and-generated-id-mobile.png) |
| Invalid number feedback | [Desktop](Phase08A/screenshots/invalid-number-desktop.png) | [Mobile](Phase08A/screenshots/invalid-number-mobile.png) |
| Actual duplicate submission | [Desktop](Phase08A/screenshots/duplicate-registration-desktop.png) | [Mobile](Phase08A/screenshots/duplicate-registration-mobile.png) |
| Admin session management | [Desktop](Phase08A/screenshots/admin-sessions-desktop.png) | [Mobile](Phase08A/screenshots/admin-sessions-mobile.png) |
| Private owner profile with preserved CMS | [Desktop](Phase08A/screenshots/private-legacy-cms-desktop.png) | [Mobile](Phase08A/screenshots/private-legacy-cms-mobile.png) |

<!-- /screenshots -->

The rendered review found that an open degree picker lost the selection when the viewport changed from desktop to mobile. The picker now stays mounted through that resize, and the widget regression test verifies the selected code. The signed-out duplicate check reached the local Auth provider and returned HTTP 500. Its app-level feedback was visible at both viewport sizes. The warning explains how to recover without identifying the holder of the claim.

An intermediate browser diagnostic captured a disposable fixture password. The saved log was sanitized, form-content logging was removed, and the shared fixture password was rotated for all 29 matching users in the isolated local stack.

## Changed files

| Area | Files |
|---|---|
| Flutter | `lib/main.dart`, `lib/backend/academic_catalog.dart`, `lib/features/{cms_registration,academic_selectors,academic_management,account_profile}.dart` |
| Database | `supabase/migrations/202612120008_structured_cms.sql`, `202612120009_cms_catalog_import.sql` |
| Tests | `test/{widget_test,phase08a_cms_test}.dart`, `supabase/tests/{database,structured_cms.test,academic_catalog.test,account_management.test,accounts.test,identity.test}.mjs` |
| Local fixtures, service checks and rendering | `supabase/integration/{synthetic-catalog,phase04,phase07,phase08a,architecture-gates,rehearse}.mjs`, `tools/{phase03.py,phase07_ui.cjs,phase08a_ui.cjs}` |
| Requirements and handoff | `Documentation/Phase08A/`, decision register, product, database, architecture, security, design, screens, migration, traceability, testing, progress, risks, changelog and this report |

## Release disposition

**Failed.** FR-111/R1 still permits unauthorized direct reads of private community post rows and objects. The positive owner control passes. The embedded architecture gate also retains the passing R3 canonical Student-role control.

**Blocked.** Public rollout requires institutional approval of cohort/program data, independent CMS ownership verification and an authorized disputes and correction process. The development policy documents also require institutional approval.

**Deferred.** Complete community audience and file authorization remains Phase 09 work and requires separate owner authorization.

**Not run.** Hosted Supabase, external SMTP, deployment, physical devices and iOS/macOS/Windows qualification. Desktop/mobile browser captures and native compilation are distinct forms of evidence.
