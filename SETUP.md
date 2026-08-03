# SafePay — Setup Guide

You now have 4 files that make a real, working slice of SafePay:
signup/login → dashboard → create escrow, all backed by a real database.

## Step 1 — Create your Supabase project
1. Go to supabase.com on your phone/iPad browser, sign in.
2. Create a new project (name it `safepay`, pick any region close to Nigeria e.g. Frankfurt/EU-West).
3. Wait ~2 minutes for it to finish setting up.

## Step 2 — Run the database schema
**If you haven't run schema.sql yet:** follow the steps below as normal.

**If you already ran an earlier version of schema.sql:** don't re-run the whole file (it'll error on tables that already exist). Instead, just run this smaller update in the SQL Editor:
```sql
alter table profiles add column if not exists email text;
update profiles set email = auth.users.email from auth.users where profiles.id = auth.users.id;
alter publication supabase_realtime add table messages;
```

1. In your Supabase project, open the left sidebar → **SQL Editor**.
2. Click **New query**.
3. Open `schema.sql` (attached), copy ALL of it, paste into the SQL editor.
4. Click **Run**. You should see "Success. No rows returned."
5. Go to **Table Editor** on the left — you should now see 7 tables: profiles, escrows, transactions, messages, agreements, disputes, notifications.

## Step 3 — Get your Supabase API keys
1. Left sidebar → **Project Settings** (gear icon) → **API**.
2. Copy the **Project URL**.
3. Copy the **anon public** key (NOT the service_role key — never use that one in frontend code).

## Step 4 — Get your Paystack public key
1. Go to dashboard.paystack.com → sign up if you haven't.
2. Left sidebar → **Settings → API Keys & Webhooks**.
3. Copy the **Public Key** (starts with `pk_test_` while in test mode — that's normal, use it for now).

## Step 5 — Edit config.js (the ONLY file you touch)
Open `config.js` and replace these three lines:
```
var SUPABASE_URL = 'YOUR_SUPABASE_URL_HERE';
var SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_KEY_HERE';
var PAYSTACK_PUBLIC_KEY = 'YOUR_PAYSTACK_PUBLIC_KEY_HERE';
```
with your real values from Steps 3 and 4. Save.
(You can leave the Paystack line as-is for now if you just want to test signup/dashboard/escrow creation first — funding will just show a friendly warning instead of a payment popup until you add it.)

## Step 6 — Put it on GitHub (needed for Functions + env vars to work)
Serverless Functions need real environment variables, which only works
with a Git-connected Netlify site — not the drag-and-drop zip upload.
No `git` command needed; do this entirely in your browser:

1. Go to github.com → sign in → **New repository**.
2. Name it `safepay-app`. Choose **Public** (most hackathons require this
   for judging) or Private if not required. Don't add a README. Create it.
3. On the new empty repo page, click **uploading an existing file**.
4. Drag the WHOLE `safepay-app` folder (all files, including the
   `netlify` folder with the two functions inside it) onto the upload box.
   GitHub's uploader keeps the folder structure, so `netlify/functions/*.js`
   will land in the right place automatically.
5. Scroll down, click **Commit changes**.

## Step 7 — Connect Netlify to that GitHub repo
1. Go to app.netlify.com → **Add new site** → **Import an existing project**.
2. Choose **GitHub**, authorize it, select your `safepay-app` repo.
3. Leave build settings as default (no build command needed) → **Deploy**.
4. Netlify gives you a live URL like `safepay-xyz.netlify.app`.
   From now on, any time you push new file changes to GitHub, Netlify
   redeploys automatically.

## Step 8 — Add your server-side secrets (Netlify, not in any file)
Go to your Netlify site → **Site configuration → Environment variables**
→ **Add a variable**, and add these three, one at a time:

| Key | Where to get it |
|---|---|
| `STRIPE_SECRET_KEY` | dashboard.stripe.com/test/apikeys → "Secret key" (starts `sk_test_`) |
| `SUPABASE_URL` | Same value as in config.js |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase → Project Settings → API → "service_role" key (NOT the anon key) |

After adding all three, go to **Deploys** → **Trigger deploy** → **Deploy site**
so the functions pick up the new variables.

## Step 9 — Test it
1. Open your Netlify URL — it lands on the marketing site (`index.html`).
2. Click **Log In** → sign up with a real email (check inbox to verify).
3. Sign in → land on the dashboard (empty at first).
4. Sign up a SECOND test account (the seller) — escrows need both a buyer and an already-registered seller.
5. From the buyer account: **+ New Escrow** → enter the seller's email → create.
6. Click into the escrow → **Fund with Card (Stripe, USD)** → Stripe's hosted checkout page opens → use test card `4242 4242 4242 4242`, any future expiry, any CVC → pay.
7. You're redirected back and the escrow should show status **funded** automatically.

## What's NOT built yet (next steps, in order)
1. **Real fund releases to the seller's bank** — right now "Approve & Release" marks the deal completed and logs it, but actually paying the seller needs a Stripe Transfer or Paystack Transfer call, which we can add as another serverless function
2. **Notifications UI** — table already exists, needs a bell icon + list
3. **Agreements (digital contracts + PDF)** — table exists, needs UI
4. **Admin dashboard** — view users, review disputes, suspend accounts
5. **AI assistant** — explain escrow, summarize agreements, flag risky deals

Tell me which one to build next once you've confirmed the core flow (signup → create escrow → fund with Stripe → chat → release) works end to end.
