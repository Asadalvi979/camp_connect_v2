# Demo accounts and review data

These fictional accounts work only in the local `demo-campconnect` Firebase
emulators. They are preverified test fixtures; the `.test` emails do not change
the real registration domain policy, and the seed does not send email.

## Start and seed

From the project root, with dependencies installed:

```bash
npm --prefix functions ci
npx firebase-tools@15.37.0 emulators:start --project demo-campconnect --only auth,firestore,functions
```

Keep that terminal running. In another terminal:

```bash
npm --prefix functions run seed:demo
flutter run -d chrome --dart-define=EMULATOR_HOST=127.0.0.1
```

The seed command sets its own local emulator host defaults. If inherited host
variables point elsewhere, it refuses to run rather than changing the target.
For the Android emulator, run the app with `EMULATOR_HOST=10.0.2.2`; run the seed
command on the computer hosting Firebase, not inside Android.

## Login accounts

All initial passwords are **`Demo12345!`**. Use the normal login page, not Create
an account. Log out before switching roles.

| Email | Role / starting state | Useful review flows |
| --- | --- | --- |
| student@campconnect.test | Areeba Khan — semester 2 student | Home, resources, accepted mentorship/chat, incoming message request, owned project applications |
| senior@campconnect.test | Hamza Ahmed — semester 6 senior | Incoming mentorship request, sent project application, closed project |
| alumni@campconnect.test | Sara Malik — approved alumni | Pending mentorship request, private chat, accepted project team and discussion |
| pending@campconnect.test | Bilal Hassan — alumni awaiting approval | Restricted review screen; approve/request information/reject from admin Verification |
| suspended@campconnect.test | Zain Ali — suspended student | Account-status reason; reactivate from admin Manage members |
| admin@campconnect.test | Administrator | Verification, reports, member controls, announcement draft/publish and audit activity |

These known passwords must never be used for production accounts. If you change
a demo password, the seed does not reset it; use your changed password.

## Suggested walkthrough

1. Log in as **student**. Browse three Demo communities; open the Flutter study
   circle, read the reply, react and add your own comment.
2. In **Explore → Mentorship**, review the pending request to Hamza and the
   accepted mentorship with Sara. Open the accepted conversation.
3. Open **Messages**. Read Sara's reply and accept/reject Hamza's message request.
4. In **Explore → Projects**, open Campus study planner. Accept/reject Hamza's
   application, view Sara on the team, and open the private team discussion.
5. In **Explore → Resources**, sample cards have **Drive link not added** disabled.
   These are deliberate metadata-only examples, not fake links. As the listing
   owner, choose Edit and paste your real Google Drive file sharing link to test
   the external file flow. Student owns the notes; alumni owns the interview card.
6. Open Home's welcome announcement and the bell. Alerts are generated through
   the real local workflows; announcement delivery may take a few seconds.
7. Log in as **admin**. Review Bilal under Verification; dismiss or action the
   harmless sample report; reactivate Zain under Manage members; edit/publish the
   draft campus workshop announcement. Sign in as those members to see outcomes.

## Re-running and preserving data

`seed:demo` uses stable fixture IDs and a progress manifest. A completed rerun
preserves edits, approvals, read flags, passwords and other review decisions;
it does not reset or delete existing data. Pre-existing non-demo account/email,
CMS, community-name or fixture-ID collisions stop the initial seed. Failed runs
can resume after the cause is fixed. An abruptly interrupted process holds its
seed lease for up to five minutes. Do not delete the seed manifest manually.

Firebase emulator data is normally temporary. To keep this review dataset,
export it **while the emulators are running**:

```bash
npx firebase-tools@15.37.0 emulators:export .firebase/demo-review --project demo-campconnect
```

On later starts use:

```bash
npx firebase-tools@15.37.0 emulators:start --project demo-campconnect --only auth,firestore,functions --import=.firebase/demo-review --export-on-exit=.firebase/demo-review
```

Import Auth and Firestore together. A Firestore-only import can contain the seed
manifest without the login accounts. `.firebase/` is ignored by Git. To begin a
fresh disposable review dataset, stop the emulators and start without `--import`,
then run the seed command; this does not erase an exported dataset on disk.

## Implementation

Only local Auth, Firestore and callable Functions endpoints are used, with a
fixed demo project ID. Auth/profile/identity fixtures are created by the trusted
local script; collaborative content and admin actions use the app's actual
callables, producing real counters, application states, notifications and audit
records. Resources are the explicit fixture-only exception for missing file
links; normal resource creation still requires a valid Drive URL. No hosted demo
or production deployment is performed by this command.
