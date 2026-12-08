# Demo accounts and review data

Start the local Supabase stack and serve the campus Edge Function using the [project setup](../README.md#run-locally). Seed the running database with `npm run demo --prefix supabase`. Each address below belongs to a fictional, email-confirmed local account.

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

## Preserving your demo

Running the seed again preserves existing changes. Use `supabase stop` to stop the local stack and `supabase start` to resume it. Running `supabase db reset` explicitly discards local campus data. After a reset, run the demo command again for fresh fixtures.
