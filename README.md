# Workout Log

A simple, mobile-first workout logger for a fixed weekly plan. One `index.html`, plain HTML/CSS/JS, Supabase for the database and login, Chart.js for progress charts.

**Files**

| File | What it is |
| --- | --- |
| `index.html` | The whole app: layout, styles, and all JavaScript. Loads Supabase v2 and Chart.js from a CDN. |
| `supabase-schema.sql` | Run this once in Supabase to create the table, indexes, trigger, and Row Level Security policies. |
| `README.md` | This guide. |

---

## Setup (about 10 minutes)

### 1. Create a Supabase project

Go to [supabase.com/dashboard](https://supabase.com/dashboard), create a free project, and wait for it to finish provisioning.

### 2. Create the database

In your project, open **SQL Editor → New query**, paste the entire contents of `supabase-schema.sql`, and click **Run**.

That creates:

- `public.workout_sets` — one row per logged set, with `user_id` defaulting to `auth.uid()`
- a unique constraint on `(user_id, workout_date, day_key, exercise_key, set_number)`, which the app uses for upserts
- indexes for history/progress lookups and an `updated_at` trigger
- Row Level Security with select / insert / update / delete policies, so each user only sees their own rows

The script is safe to run again.

### 3. Turn on email login

**Authentication → Providers → Email** is enabled by default — leave it on.

For personal use, you can skip the confirmation email: **Authentication → Sign In / Up → Email → Confirm email** → turn it **off**. If you leave it on, you will need to click the link in your inbox before the first sign-in.

### 4. Add your Supabase keys to the app

In Supabase open **Project Settings → API** and copy:

- **Project URL** (looks like `https://abcdefghijklm.supabase.co`)
- **anon / publishable key**

Open `index.html` and replace the two placeholders near the top of the `<script>` block:

```js
const SUPABASE_URL = 'YOUR_SUPABASE_URL';
const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_KEY';
```

> Use the **anon / publishable** key only. The `service_role` key must never be in a web page — it bypasses Row Level Security.

### 5. Open the app

Easiest local run (from the folder containing `index.html`):

```bash
python3 -m http.server 8000
```

Then visit `http://localhost:8000`.

### 6. Make your account

Click **Create account**, then sign in. Open a set, type a weight and reps, and you should see **✓ Saved**. Everything else is automatic.

---

## Deploy

Any static host works — there is no build step.

**Netlify Drop (fastest):** go to [app.netlify.com/drop](https://app.netlify.com/drop) and drag the folder containing `index.html` into the page. You get a public URL immediately.

**GitHub Pages:** push this repository to GitHub, then **Settings → Pages → Source: Deploy from a branch → main → / (root)**. Your app is at `https://<your-user>.github.io/Workout-Logger/`.

**Vercel / Cloudflare Pages:** import the repo, framework preset "Other", no build command, output directory `/`.

After deploying, set **Authentication → URL Configuration → Site URL** in Supabase to your deployed URL so confirmation links point to the right place.

---

## How it works

- **Today's workout** opens automatically using your device's local date (never UTC). Use the date field for another date, or the Mon–Sun chips to run a different day's routine on that date. Rest days show a rest card.
- **Sets** ask for weight (kg) and reps only. Weight can be `0` for bodyweight, and the **±** button makes it negative for assisted exercises (e.g. assisted pull-ups). Reps must be at least 1.
- **Autosave** starts once both fields are valid. A set that already exists for that date, routine, exercise, and set number is updated with an upsert — editing never creates duplicates. Failed saves keep your input and show **⚠ Save failed** with a **Retry** button.
- **Previous sets** are the most recent earlier date for the same exercise, across every day (so Monday's incline press compares to last Friday's if that was the latest). It is shown beside each set.
- **Progressive overload hint**: if every set last time reached the top of the rep range, it suggests adding weight (+2.5 kg). Otherwise it suggests adding a rep.
- **Progress** charts the selected exercise's top weight and total volume per session. Volume sums `weight × reps` using positive weights only (bodyweight `0` and assisted negatives are ignored).
- **History** groups sets into sessions; edit opens that date and routine, delete removes that session's sets after a confirmation.

---

## Security notes

- The browser only ever uses the anon key; Row Level Security limits every query to `auth.uid() = user_id`.
- Never paste the `service_role` key into `index.html` or any client code.
- The session is stored in browser local storage, which is normal for a Supabase single-page app.

---

## Troubleshooting

| What you see | Fix |
| --- | --- |
| "Add your Supabase details" screen | The two placeholders in `index.html` were not replaced yet. |
| "The `workout_sets` table is missing" | Run `supabase-schema.sql` in the Supabase SQL editor. |
| "Blocked by database permissions" | Re-run the SQL file — the RLS policies or grants are missing. |
| "Wrong email or password" | Use **Create account** first, or reset the password in Supabase Auth. |
| Confirmation email never arrives | Check spam; or turn off **Confirm email** in Supabase Auth settings. |
| "Network error — check your connection" while logging | The set is kept on screen. Reconnect and tap **Retry** (or edit a field again). |
| Charts are empty | That exercise has no saved sets yet. Log it once, then return to Progress. |

---

## Customising the plan (optional)

The plan lives in two objects near the top of the script in `index.html`:

- `EXERCISES` — exercise name and rep range, keyed by a permanent `exercise_key`
- `PLAN` — which exercises and how many sets belong to each day

If you edit names or set counts you do not need to touch the database. History is matched by `exercise_key`, so keep keys stable if you want old sets to keep lining up.
