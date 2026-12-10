# CampConnect screen inventory

The current Flutter source has 45 app screens and one native-only administration access notice, for 46 full-page views. This inventory counts destinations by what a person can open. A directory inside Explore counts as a destination. Using the same editor for creating and editing counts once. Tabs that only filter a list, dialogs, sheets, loading states and Home search are part of their parent screen.

| Area | Screens | Destinations |
| --- | ---: | --- |
| Sign-in and account access | 7 | Log in, register, email verification, forgot password, reset password, restricted account workspace, account status and updates opened from the bell |
| Home, discovery and profiles | 5 | Member Home, For you in Explore, People directory, public member profile, own profile |
| Communities | 2 | Community directory, community discussion |
| Messages and notifications | 4 | Inbox, new message, conversation, notifications |
| Mentorship | 5 | Mentor directory, mentor profile, My mentorships, mentorship request details, mentorship sessions |
| Study resources | 4 | Resource library, resource details, resource editor, uploader profile |
| Projects | 5 | Project directory, project details, project editor, My applications, team discussion |
| Member announcements | 2 | Campus noticeboard, announcement details |
| Web administration | 11 | Overview, users, member details, community management, create community, announcements management, announcement editor, reports, audit activity, verification queue, administrator profile |
| **App screens** | **45** | |
| Platform-specific notice | 1 | Native admin sign-in opens the “Use the web administration area” screen. |
| **Total full-page views** | **46** | |

The member noticeboard and administrator announcement manager have different tasks and controls. Both use the same announcement reader. The restricted workspace lets a member act on review requests. The separately opened account status page shows that member’s status and account history.

The new-post composer, photo selection and carousel, interest preferences, profile editing, mentorship request and session forms, and report dialogs still need design review alongside their parent pages.

## Source map

- [Account flow](../../../lib/main.dart) and [workspace destinations](../../../lib/features/campus_workspace.dart)
- [Community directory](../../../lib/features/community_directory.dart), [discussion](../../../lib/features/community_discussion.dart) and [admin community editor](../../../lib/features/community_editor.dart)
- [People](../../../lib/features/people_directory.dart), [recommendations](../../../lib/features/recommendations.dart), [messages](../../../lib/features/messaging.dart) and [notifications](../../../lib/features/notifications.dart)
- [Mentorship](../../../lib/features/mentorship.dart) and [sessions](../../../lib/features/mentorship_sessions.dart)
- [Resources](../../../lib/features/resources.dart) and [projects](../../../lib/features/projects.dart)
- [Administration, announcements and account status](../../../lib/features/administration.dart) and [native admin notice](../../../lib/features/ui_components.dart)
