# Messaging and interface update — 28 November 2026

## Implemented behavior

- A stable participant pair identifies one private conversation. A message request
  needs recipient acceptance; an accepted mentorship grants immediate access.
- Pending and rejected requests cannot send messages. Both accounts must be active
  when a message is sent. Either member's block prevents sending or reopening a
  request, while preserving history. Only the blocker can remove their own block.
- Message writes are server-owned and use operation IDs for idempotency. Separate
  incoming and read counters avoid clearing a newer unread message during a read.
- Messages, request statuses, unread counts, timestamps, older-message loading,
  blocked conversations and incoming-message reports are available in the UI.
- Admin Reports handles both post and message reports. Removing a message leaves
  a moderation notice. Reporting grants admins access to the reported snapshot,
  not the whole private conversation.

## Design reference

The uploaded CampConnect UI PDFs were inspected for the white card surfaces,
navy text, teal actions, subdued borders, avatars, status pills and responsive
navigation. Home shortcuts, profile header, community cards, discussion author
headers, mentorship cards, administrator surfaces and chat share these styles.
The chat has a focused route and persistent composer. The web composer reserves
space for Firebase's development warning so the Send button remains reachable.

## Verification and limits

Flutter analysis, existing widget tests and debug web compilation passed. The
Firebase emulator suite checks request authorization, rejection, mentorship chat,
idempotent sending, unread counters, two-way block enforcement, participant read
privacy, direct-write denial and admin report moderation. Browser checks cover
request creation, recipient acceptance, unread counts, text sending and reporting
at desktop/mobile widths, plus administrator report dismissal.
Native Android has not been run in this cloud machine. Attachments, typing,
delivery/read receipt labels and push notifications are outside this milestone.
Search applies to loaded directory/inbox pages, with explicit load-more controls.
