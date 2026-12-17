# Phase 14A verification

Production Web bundle SHA-256 `eadf33c3877daaf15850d0b82b8bd5ab81fb695e11b0ae867189ea0a5044afa3`. Browser results below refer to this bundle. The baseline receipt records the starting Git revision, initial clean tree, 413 checked source entries, 49 distinct historical captures and the original migration digests. [Baseline](Receipts/baseline.json)

| Independent check | Outcome | Receipt |
|---|---|---|
| analysis | Passed | [analysis-4](Receipts/analysis-4.json) |
| focused | Passed | [focused-2](Receipts/focused-2.json) |
| flutter | Passed | [flutter-2](Receipts/flutter-2.json) |
| architecture | Passed | [architecture](Receipts/architecture.json) |
| sqlite | Passed | [sqlite](Receipts/sqlite.json) |
| web | Passed | [web-4](Receipts/web-4.json) |
| android | Passed | [android-3](Receipts/android-3.json) |
| linux | Passed | [linux-3](Receipts/linux-3.json) |
| messaging | 12 of 13 passed in this run. The remaining group passed in the focused staging rerun below. | [messaging](Receipts/messaging.json) |
| messaging-staging | Passed | [messaging-staging](Receipts/messaging-staging.json) |
| messaging-concurrency | Passed | [messaging-concurrency](Receipts/messaging-concurrency.json) |
| messaging-visibility | Passed | [messaging-visibility](Receipts/messaging-visibility.json) |
| mentorship | Passed | [mentorship-2](Receipts/mentorship-2.json) |
| projects | Passed | [projects-3](Receipts/projects-3.json) |
| shared-fixtures | Passed | [shared-fixtures-2](Receipts/shared-fixtures-2.json) |
| academic-documents | Passed | [academic-documents-2](Receipts/academic-documents-2.json) |
| academic-replacement-final | Passed | [academic-replacement-final](Receipts/academic-replacement-final.json) |
| shutdown | Passed | [shutdown-101534](Receipts/shutdown-101534.json) |
| Embedded backend | 45 passed across 25 files | [Complete test inventory](Backend_Test_Inventory.md) |

## Browser checkpoints

| Group | Outcome | Assertion and capture receipt |
|---|---|---|
| layout | Passed · 16 asserted captures | [Scenario](screenshots/p14a-layout-sJLBvp/index.json) · [p14a-layout-3](Receipts/p14a-layout-3.json) |
| large | Passed · 16 asserted captures | [Scenario](screenshots/p14a-large-XBcj2i/index.json) · [p14a-large-4](Receipts/p14a-large-4.json) |
| receipts | Passed · 3 asserted captures | [Scenario](screenshots/p14a-receipts-Pp0MeJ/index.json) · [p14a-receipts-3](Receipts/p14a-receipts-3.json) |
| receipt-visibility | Passed · 0 asserted captures | [Scenario](screenshots/p14a-receipt-visibility-bzFmi4/index.json) · [p14a-receipt-visibility](Receipts/p14a-receipt-visibility.json) |
| performance | Passed · 1 asserted capture | [Scenario](screenshots/p14a-performance-yggUhm/index.json) · [p14a-performance-3](Receipts/p14a-performance-3.json) |
| reconnection | Passed · 2 asserted captures | [Scenario](screenshots/p14a-reconnection-8JtpX2/index.json) · [p14a-reconnection](Receipts/p14a-reconnection.json) |
| interactions | Passed · 11 asserted captures | [Scenario](screenshots/p14a-interactions-0N9NtR/index.json) · [p14a-interactions](Receipts/p14a-interactions.json) |
| expiry | Passed · 1 asserted capture | [Scenario](screenshots/p14a-expiry-n9UzKO/index.json) · [p14a-expiry-2](Receipts/p14a-expiry-2.json) |
| files | Passed · 8 asserted captures | [Scenario](screenshots/p14a-files-93R9vr/index.json) · [p14a-files-2](Receipts/p14a-files-2.json) |
| pdf | Passed · 2 asserted captures | [Scenario](screenshots/p14a-pdf-vf8HjN/index.json) · [p14a-pdf-3](Receipts/p14a-pdf-3.json) |
| empty | Passed · 3 asserted captures | [Scenario](screenshots/p14a-empty-RB5JoN/index.json) · [p14a-empty-3](Receipts/p14a-empty-3.json) |
| denial | Passed · 1 asserted capture | [Scenario](screenshots/p14a-denial-DjuaBD/index.json) · [p14a-denial-2](Receipts/p14a-denial-2.json) |
| directory | Passed · 4 asserted captures | [Scenario](screenshots/p14a-directory-nSFKvh/index.json) · [p14a-directory-2](Receipts/p14a-directory-2.json) |
| switch | Passed · 1 asserted capture | [Scenario](screenshots/p14a-switch-4WRlKO/index.json) · [p14a-switch](Receipts/p14a-switch.json) |
| outgoing | Passed · 2 asserted captures | [Scenario](screenshots/p14a-outgoing-tbVYrz/index.json) · [p14a-outgoing-2](Receipts/p14a-outgoing-2.json) |
| requests | Passed · 3 asserted captures | [Scenario](screenshots/p14a-requests-yXbc1l/index.json) · [p14a-requests-3](Receipts/p14a-requests-3.json) |
| account | Passed · 1 asserted capture | [Scenario](screenshots/p14a-account-clbmwX/index.json) · [p14a-account-2](Receipts/p14a-account-2.json) |
| recovery | Passed · 1 asserted capture | [Scenario](screenshots/p14a-recovery-K6DE1T/index.json) · [p14a-recovery](Receipts/p14a-recovery.json) |
| policy | Passed · 2 asserted captures | [Scenario](screenshots/p14a-policy-lXWZVK/index.json) · [p14a-policy-4](Receipts/p14a-policy-4.json) |
| restart | Passed · 1 asserted capture | [Scenario](screenshots/p14a-restart-cDB7HO/index.json) · [p14a-restart](Receipts/p14a-restart.json) |

## Earlier and incomplete attempts

The original backend collector encountered EPERM from child output capture. Its file-level wrappers cannot substantiate a passing count. A separate inventory succeeded with leaf test names for every file. Preliminary static analysis and two focused interaction checks needed correction. The initial test long-pressed blank row space and supplied an invalid simulated IME selection. The corrected tests exercise the timestamp touch surface and an active IME editing range.

The first Web review exposed a collapsed conversation history. Header-only captures on that build are excluded. A compiler run interrupted under memory pressure returned a shell status of zero without the required built-artifact line. Its output matched an earlier build and is excluded from qualified builds. Preliminary mentorship and project runs stopped after nine passing groups each. The early shared academic fixture and file runs also failed before qualification. Later sequential checks retain their own receipts. The two-device and service checks used synthetic members on the named disposable stack. One stop receipt was left open during the prior host interruption. A later shutdown check independently inspects the owner lock, service states and loopback ports.

The enlarged-text sweep initially matched a directory preview outside the viewport. The corrected run requires the authorized message inside its conversation. The first policy selector edited the search field before the introduction opened. Its replacement waits for the named introduction field, checks the server denial, and verifies the painted notification. The temporary-offline assertion now waits for the rendered Retry action. The new switching check withheld the selected conversation response, verified the prior message was absent, exercised Retry, and confirmed that the directory search survived.

All tests and file exports used either isolated fixtures or the owner-checked local environment. Institutional sign-off, physical-device testing, native export, full accessibility acceptance and hosted performance remain release obligations.

The complete project regression passed all twelve recorded checkpoints with retained workers. The same configuration passed the focused messaging cleanup case. Both suites issue real staging requests and observe the resulting Storage state. The one-request worker mode reduced resource use for browser runs and exposed a qualification difference for work continuing after a response. Scheduled cleanup while idle remains open. [Project result](Receipts/projects-3.json) · [Focused file result](Receipts/messaging-staging.json)
