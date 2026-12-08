# CampConnect

CampConnect is a Flutter app for campus communities, mentorship, private messaging, shared resources and project teams. Supabase Auth handles sign-in and email verification. Postgres stores campus records, Realtime refreshes open screens and the `campus` Edge Function authorizes writes. The database schedules announcement publication and expiry with pg_cron.

Community members can attach up to five JPG, PNG or WebP photos to a post, with a 5 MiB limit per photo. The composer previews them in publication order. The private `community-post-photos` bucket follows discussion access. Deploy migration `202612080001` and the `campus` function together when updating an existing installation.

## Run with the CampConnect project

Flutter uses the hosted project `kcgpqvjckdcstddbyzft` by default. Run `flutter run -d chrome` or select your Android device. The client uses the project's publishable key. The campus schema, announcement job and `campus` Edge Function are deployed to this project.

## Run locally

Install Flutter, Node.js 22, the Supabase CLI and Docker. Run these commands from the project root.

```bash
flutter pub get
npm ci --prefix supabase
supabase start
supabase migration up --local
npm run demo --prefix supabase
supabase functions serve campus
```

In a second terminal, run `supabase status` and copy the **publishable key** from the local stack. A CLI that lists an **anon key** can use that public key as well. Start the Flutter app with the matching API URL and key.

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_LOCAL_PUBLIC_KEY
```

For an Android emulator, use `http://10.0.2.2:54321` and select the Android device. Local signup and recovery codes appear in the mail inbox shown by `supabase status`. Each code has six digits and expires after five minutes.

To explore the app immediately, sign in as `student@campconnect.test` or `admin@campconnect.test` with initial password `Demo12345!`. The demo runs against the local database on port 54322. It creates six fictional roles and sample conversations, communities and projects in a single transaction. Re-running it preserves review changes. [Demo accounts and walkthrough](Documentation/Demo-Review-Guide.md)

## Connect a hosted Supabase Free project

1. Create a project in a **Free** Supabase organization. From the project root, link it and deploy the schema and Edge Function.

   ```bash
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase db push
   supabase functions deploy campus
   ```

2. In Authentication, enable email/password signups and email confirmation. Set the email OTP length to **6** and expiry to **300 seconds**. Configure a custom SMTP sender for student and alumni email. On Free projects, Supabase requires a custom sender before it accepts changes to email templates. Once SMTP is configured, copy the two HTML templates into the hosted confirmation and recovery templates so that users receive the code requested by the app. [Confirmation template](supabase/templates/confirmation.html) · [Recovery template](supabase/templates/recovery.html) · [Supabase email delivery](https://supabase.com/docs/guides/auth/auth-smtp)

3. If targeting a different project, copy its URL and **publishable** key from the Connect dialog. Supply both values when running or building Flutter to override the CampConnect defaults. Database credentials and secret keys belong only on the server.

   ```bash
   flutter run -d chrome \
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PROJECT_PUBLIC_KEY
   ```

   The same defines work with `flutter build web` and `flutter build apk`. The Edge Function uses the project's supplied database connection by default. To use the transaction pooler, set a `CAMPUS_DATABASE_URL` Edge Function secret to the pooler URL from the Connect dialog.

4. To provision the first administrator, create a dedicated, email-confirmed Auth user in the dashboard. In the SQL editor, replace the UUID below with that user's ID and run the query. Sign in again to load its role.

   ```sql
   update auth.users
   set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"admin":true}'::jsonb
   where id = 'YOUR_ADMIN_USER_UUID'::uuid;
   ```

Student registration requires a university email ending in `@student.riphahsahiwal.edu.pk`. Verified alumni enter the admin review queue. The app starts a fresh campus dataset on a new project. The local demo accounts are created only by the separate demo command.

Free projects currently include a 500 MB database and 50,000 monthly active users. Realtime and Edge Functions also have usage allowances. Projects can pause after a week of inactivity. Check the dashboard's usage page for the project's actual consumption. [Supabase pricing and limits](https://supabase.com/pricing)

## Verify changes

```bash
flutter analyze
flutter test
npm ci --prefix supabase
npm test --prefix supabase
```

The backend suites exercise the production action handlers, SQL read policies, inbox triggers and scheduling logic in embedded PostgreSQL. The tests supply local stand-ins for the Auth identity and Realtime transport. To check those services together on your project, register a student, verify the emailed code, sign in from a second session and send a private message.

The migrations, policies and scheduled job are in `supabase/migrations`. The Flutter backend entry point is `lib/backend/campus_backend.dart`. Design material and older milestone notes under `Design` and `Documentation` record earlier iterations.
