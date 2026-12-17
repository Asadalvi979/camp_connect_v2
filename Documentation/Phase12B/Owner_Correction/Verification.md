# Phase 12B.1 focused verification

The corrected authentication interface is ready for **owner visual review**. The named local workspace is `campconnect-p03-3bc388814164176a`. Its guarded services were restored for inspection. This review does not grant institutional or production release approval.

| Check | Outcome | Terminal evidence |
|---|---|---|
| Flutter static analysis | Passed | [Exit 0](receipts/analyze-20261215T152909Z.json) |
| 24 Flutter tests covering registration, menus, validation, responsive layout, focus and account forms | Passed | [Exit 0](receipts/widgets-20261215T152920Z.json) |
| Production Flutter entry, local Web profile build | Passed | [Exit 0](receipts/web-20261215T152739Z.json) |
| Owned gateway, Auth, database, REST, Realtime, Storage, Edge and synthetic mail service | Passed | [Exit 0](receipts/health-review-20261215T152551Z.json) |
| Student registration, live catalog, prefix changes, warm reopen and OTP route | Passed | [Exit 0](receipts/registration-student-20261215T132236Z.json) |
| Alumni registration and OTP route | Passed | [Exit 0](receipts/registration-alumni-20261215T132302Z.json) |
| Optional department filter and narrowed program list | Passed | [Exit 0](receipts/registration-department-20261215T152900Z.json) |
| Bounded wait, actionable error and real catalog recovery | Passed | [Exit 0](receipts/registration-retry-20261215T132321Z.json) |
| Public signup duplicate feedback | Passed | [Exit 0](receipts/registration-duplicate-20261215T152847Z.json) |
| Local email verification, password reset and replacement credential | Passed | [Exit 0](receipts/auth-recovery-20261215T132433Z.json) |
| Student, Alumni and provisioned Admin sign-in and role routing | Passed | [Exit 0](receipts/auth-routing-20261215T132503Z.json) |
| Invalid OTP and temporary transport failure | Passed | [Exit 0](receipts/auth-challenge-20261215T152947Z.json) |
| 9 embedded catalog and structured CMS tests | Passed | [Exit 0](receipts/contracts-20261215T132042Z.json) |
| Live CORS, scoped public projections, atomic canonical ownership, HTTP 409 and role lifecycle | Passed | [Exit 0](receipts/cms-20261215T132049Z.json) |

## What the duplicate checks establish

The public Auth signup trigger returned HTTP 500 on the synthetic duplicate. The application now prioritizes the registration-specific server response before the SDK’s generic transport exception. The applicant receives neutral registration feedback and can review the form. That HTTP 500 qualifies only the visible error-handling path.

The trusted registerAccount operation received the same occupied CMS ID from a separately confirmed synthetic Alumni applicant and returned HTTP 409. The live test queried the targeted claim, verified that the original Student remained its only owner, checked that the applicant held zero claims and checked that the response omitted the owner's email and UUID. The concurrent case-variant test also yielded one confirmed owner. Existing historical claim and graduation checks passed.

## Verification scope

The Flutter tests included 320 logical pixels with 200% text, paste/ASCII digit validation, leading zeros, read-only prefix updates, dependent semester reset, focus, simulated mobile keyboard, search with zero results, empty catalog, timeout, retry and dismissal with a late result. Chromium exercised the real pre-registration catalog and form submissions. It inspected the complete form at 390, 768 and 1440 pixels across the review. The SRS v1.3 checksum was `8c3f894583422baf4eaf976e0b4e6541eca44910e40b7d1d052bfa6a66ef2862`. All 25 migrations match the prior manifest. The updated source manifest covers 380 files. Run `sha256sum -c Documentation/Phase12B/Owner_Correction/Source.sha256` from the project root.

The successful Student/Alumni layout and recovery captures used the corrected presentation build. The subsequent Web build changed signup failure classification; duplicate feedback, department filtering, connection failure, invalid OTP, analysis and the focused Flutter tests were verified again. The earlier owner archive remains the historical Phase 12B artifact. The new visual checkpoint reuses its mentorship evidence because the policy handler, mentorship UI and database migrations retain their recorded hashes. Native device and physical screen-reader operation, hosted services, Brevo delivery, registrar-approved catalogs and release operations retain their prior qualification requirements. No production-facing denial relies on a timeout.

## Earlier attempts

The first Flutter pass exposed the need for a Material surface behind registration controls and a scroll-aware test on a short viewport. Lint also identified missing control-flow braces. Browser retries exposed a focus-sensitive automation step and the provider's HTTP 500 taking the generic transport-feedback path. The receipts below retain those attempts.

- [analyze-20261215T131632Z](receipts/analyze-20261215T131632Z.json)
- [registration-duplicate-20261215T131813Z](receipts/registration-duplicate-20261215T131813Z.json)
- [registration-duplicate-20261215T132335Z](receipts/registration-duplicate-20261215T132335Z.json)
- [registration-duplicate-20261215T152607Z](receipts/registration-duplicate-20261215T152607Z.json)
- [widgets-20261215T131549Z](receipts/widgets-20261215T131549Z.json)

[Reproduction observations](receipts/baseline-observations.json) · [Rendered screenshots](Screenshot_Index.md) · [Source manifest](Source.sha256) · [Owner review](Visual_Review.md)
