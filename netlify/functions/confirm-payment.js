// Runs on Netlify's server, not in the browser.
//
// Reads three Netlify environment variables (set at Site settings →
// Environment variables — never paste these into any HTML/JS file):
// STRIPE_SECRET_KEY            — same one as create-checkout-session.js
// SUPABASE_URL                 — same value as in config.js (not secret,
//                                 but kept here so the function is self-contained)
// SUPABASE_SERVICE_ROLE_KEY    — Supabase → Project Settings → API →
//                                 "service_role" key (NOT the anon key —
//                                 this one bypasses RLS, so it must only
//                                 ever live server-side, never in config.js)

const Stripe = require('stripe');
const { createClient } = require('@supabase/supabase-js');

exports.handler = async function (event) {
  if (event.httpMethod !== 'POST') {
    return { statusCode: 405, body: 'Method Not Allowed' };
  }

  try {
    const stripe = Stripe(process.env.STRIPE_SECRET_KEY);
    const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY);

    const body = JSON.parse(event.body);
    const sessionId = body.sessionId;
    const escrowId = body.escrowId;

    const session = await stripe.checkout.sessions.retrieve(sessionId);

    if (session.payment_status !== 'paid') {
      return { statusCode: 400, body: JSON.stringify({ error: 'Payment not completed' }) };
    }
    if (session.metadata.escrow_id !== escrowId) {
      return { statusCode: 400, body: JSON.stringify({ error: 'Escrow mismatch' }) };
    }

    await supabase.from('transactions').insert({
      escrow_id: escrowId,
      type: 'deposit',
      amount: session.amount_total / 100,
      paystack_reference: session.id,
      status: 'success'
    });

    await supabase
      .from('escrows')
      .update({ status: 'funded', updated_at: new Date().toISOString() })
      .eq('id', escrowId);

    return { statusCode: 200, body: JSON.stringify({ success: true }) };
  } catch (err) {
    return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
  }
};
