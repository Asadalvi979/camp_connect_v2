# Phase 12B.1 · Login and registration owner review

## Final owner acceptance · 16 December 2026

The project owner granted qualified local acceptance of Phase 12, including refinements 12A–12D. The concurrent signup HTTP 500, CMS enumeration protection and all prior production release blockers remain open. [Final acceptance record](../../Phase12/Final_Acceptance.md)

## Historical Phase 12B.1 review request

**Awaiting the owner's visual decision.** The owner rejected the earlier stock photograph, the Login and Registration presentation, and the selectors that stayed on loading. The owner requested an admission session, a degree program and one CMS field with an immutable prefix and an editable four-digit suffix. The earlier Phase 12B engineering recommendation and its ZIP describe the previous design.

## Rendered screens

| Surface | Production-entry Chromium evidence |
|---|---|
| Login | [1440 × 900](screenshots/after/login-1440.png) · [768 × 1024](screenshots/after/login-768.png) · [390 × 844](screenshots/after/login-390.png) |
| Student registration | [Desktop](screenshots/after/student-registration-1440.png) · [Tablet](screenshots/after/student-registration-768.png) · [Mobile](screenshots/after/student-registration-390.png) |
| Alumni registration | [Desktop](screenshots/after/alumni-registration-1440.png) · [Tablet](screenshots/after/alumni-registration-768.png) · [Mobile](screenshots/after/alumni-registration-390.png) |
| Catalog and CMS field | [Admission sessions](screenshots/after/admission-session-menu.png) · [Degree programs](screenshots/after/degree-program-menu.png) · [Department filter](screenshots/after/department-filter-menu.png) · [Combined field on desktop](screenshots/after/combined-cms-1440.png) · [Combined field on mobile](screenshots/after/combined-cms-390.png) |
| Completed synthetic forms before submission | [Student](screenshots/after/student-completed-form.png) · [Alumni](screenshots/after/alumni-completed-form.png) |
| Recovery from a stalled request | [Error and Retry](screenshots/after/catalog-error-retry.png) · [Real options after Retry](screenshots/after/restored-session-menu.png) |

The desktop Login centers the crest, wordmark, two inputs, recovery link and account creation within a 448-logical-pixel form. Mobile uses a full-width white surface with one scrolling column. The registration page pairs name with email and the two security fields where space permits. It stacks the controls on phones and at enlarged text sizes. The campus crest retains its proportions and the stock photo is gone. At 390 pixels, the captured CMS field displays the complete leading-zero example within one outline. Registration continues vertically through verification and consent. [Previous desktop Login](screenshots/before/login-previous-1440.png) · [CMS presentation amendment](CMS_Presentation_Amendment.md)

## What caused the loading problem

The configured workspace was `campconnect-p03-3bc388814164176a`. Its local gateway refused a host connection on port 54901 before the guarded startup. The local Android Studio emulator configuration uses `10.0.2.2:54901`. Chrome and desktop use `127.0.0.1:54901`. The brief described the owner's screens, but it did not include their original image files or a network trace. We can distinguish two observed failure modes on the previous production entry.

| Observation | Evidence |
|---|---|
| With the gateway stopped, the browser attempted both registration RPCs. A refused connection reached the existing Retry UI. | [Department](screenshots/before/department-original.png) · [Admission session](screenshots/before/session-original.png) |
| With the same browser requests held pending, both dialogs showed loading and offered no Retry after 9.5 seconds. The old picker awaited the entire request and specified no application-level deadline. Reopening started a new request. | [Department pending](screenshots/before/department-pending.png) · [Session pending](screenshots/before/session-pending.png) |
| After guarded startup, Auth, REST, Edge and Realtime responded. An anonymous browser could read the permitted catalog. The CORS preflight passed and the RPC returned only the expected public fields. | [Live CORS, catalog and claim tests](receipts/cms-20261215T132049Z.json) |

The registration form now shares in-flight and completed option requests within the current role and catalog mode. Degree choices are assembled from the permitted departments using at most four department queries concurrently. The old public RPC requires a parent ID. The first degree opening can therefore take multiple requests. Reopening the loaded menus and switching between loaded values took zero additional catalog requests in Chromium. A failed request is evicted. Registration requests have an eight-second transport timeout and a bounded dialog wait. Closing the dialog drops its UI subscription. A late response cannot update a disposed field. Public catalog reads require only the public client configuration.

## Local review setup

In Android Studio, select **CampConnect Web or Desktop (local)** for Chrome or a desktop target. Select **main.dart** with an Android emulator. Both refer to the same disposable workspace and use the appropriate host address. The web/desktop configuration is local to this checkout. To restore the local services after a shutdown, run `python3 tools/phase03.py start-review campconnect-p03-3bc388814164176a` from the repository root, then use `health-review` with the same name.

[Focused verification and outstanding limits](Verification.md) · [Controlled presentation amendment](CMS_Presentation_Amendment.md)
