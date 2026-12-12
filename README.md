# CAMS — College Attendance Management System

Production-oriented Next.js application for campus attendance. It uses Supabase Auth, PostgreSQL Row Level Security, server actions, Tailwind CSS 4, shadcn-style components, and Recharts. Database credentials are deliberately blank in `.env.local`.

## Run locally

Requirements: Node.js 20.9 or newer and npm.

```bash
npm install
npm run dev
```

Open http://localhost:3000. The app requires a Supabase project before login and dashboard data can work. Type checking and production build:

```bash
npm run typecheck
npm run build
npm start
```

## Connect Supabase

1. Create a Supabase project. In **Project Settings → API**, copy the Project URL and publishable key into the existing `.env.local` fields. Do not use a service-role key in the browser or in this app.
2. In the Supabase SQL Editor, run `supabase/migrations/202612120001_initial_schema.sql`, then run `supabase/seed.sql`. The seed adds example academic catalog rows only; it does not create users or credentials.
3. In **Authentication → Providers**, enable Email/password. Set the site URL to `http://localhost:3000` and add that URL to the allowed redirect URLs. Configure production URLs when deploying. Email confirmation may be left enabled; users then confirm using the message Supabase sends.
4. Open `/login` and create the first account. Confirm the email if required. In the Supabase SQL Editor, make that account the initial administrator (replace the address):

   ```sql
   update public.profiles set role = 'admin' where email = 'admin@your-campus.edu';
   ```

5. Sign in again. Student sign-ups always receive the `student` role; user-supplied metadata cannot grant privileges. An administrator can change an existing profile to faculty/admin, edit campus IDs, enroll students in sections, and assign faculty to subjects from the dashboard. To create accounts for campus members, use the public sign-up flow (or create them in **Authentication → Users**); they must sign in once to create their profile before the administrator can promote or enroll them.

The schema enforces the Department → Semester → Section → Subject relationships, enrollment uniqueness/capacity, and one attendance mark per student/subject/date. `late` remains visible in history and counts as present in all application analytics. Attendance marking is restricted by RLS to assigned faculty (and administrators); students can read only their own marks. Database audit triggers capture changes to academic records and attendance.

## Supabase dashboard checklist

- Confirm the migration and seed completed successfully.
- Confirm the Email provider, confirmation behavior, site URL, and redirect allowlist.
- Promote the first administrator with the one-time SQL above. Avoid allowing users to choose their own role.
- Add production origins to Auth URL configuration before deployment.
- Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` in the deployment environment. Apply the migration and seed to that project before deploying.
- If campus policy requires invite-only registration, disable public sign-ups in Auth settings and create accounts through Supabase Auth dashboard or a separately secured invitation service.

## Project map

- `src/app/login` — password sign-in and student sign-up.
- `src/app/dashboard` — role-specific server-rendered dashboard and protected server actions.
- `src/components` — attendance roll, charts, and reusable shadcn-style UI components.
- `supabase/migrations` — schema, constraints, audit triggers, and RLS policies.
- `supabase/seed.sql` — optional starter academic catalog.
- `.env.local` — blank Supabase URL and publishable-key placeholders.
