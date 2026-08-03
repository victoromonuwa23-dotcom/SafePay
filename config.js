// ============================================================
// SafePay Configuration
// EDIT THIS FILE ONLY. Do not touch any other file for setup.
//
// SUPABASE — where to find these values:
// 1. Go to https://supabase.com/dashboard
// 2. Open your SafePay project (or create one — it's free)
// 3. Click the gear icon (Project Settings) → API
// 4. Copy "Project URL" and paste it into SUPABASE_URL below
// 5. Copy "anon public" key and paste it into SUPABASE_ANON_KEY below
//
// PAYSTACK — where to find this value (used for real NGN payments):
// 1. Go to https://dashboard.paystack.com/#/settings/developers
// 2. Copy the "Public Key" (starts with pk_test_ in test mode)
// 3. Paste it into PAYSTACK_PUBLIC_KEY below
// (Never paste the Secret Key anywhere in this app — that one stays
// server-side only, and we'll deal with that when we build refunds.)
//
// STRIPE — used for the hackathon demo card payment path.
// Nothing to edit here for Stripe: both Stripe keys live only in
// Netlify's Environment Variables (Site settings → Environment
// variables), never in this file. See SETUP.md for exact steps.
// ============================================================

var SUPABASE_URL = 'https://sbnmqjpaazjwppbfcmfa.supabase.co';
var SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNibm1xanBhYXpqd3BwYmZjbWZhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODU3ODUxNTQsImV4cCI6MjEwMTM2MTE1NH0.4yqmcWUpuY5QNIGIPHLpFKyEx41TnOo6rNFkk7EZiYE';
// Do not edit below this line.
var supabaseClient = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
