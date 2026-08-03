// Runs on Netlify's server, not in the browser — this is the only place
// the Stripe SECRET key is allowed to be used.
//
// Reads STRIPE_SECRET_KEY from a Netlify environment variable.
// Set it at: Netlify → Site settings → Environment variables → Add a variable
// Key:   STRIPE_SECRET_KEY
// Value: your sk_test_... key from dashboard.stripe.com/test/apikeys

const Stripe = require('stripe');

exports.handler = async function (event) {
  if (event.httpMethod !== 'POST') {
    return { statusCode: 405, body: 'Method Not Allowed' };
  }

  try {
    const stripe = Stripe(process.env.STRIPE_SECRET_KEY);
    const body = JSON.parse(event.body);
    const escrowId = body.escrowId;
    const amount = body.amount;
    const email = body.email;
    const title = body.title;

    if (!escrowId || !amount || !email) {
      return { statusCode: 400, body: JSON.stringify({ error: 'Missing required fields' }) };
    }

    const origin = 'https://' + event.headers.host;

    // Stripe doesn't settle in NGN, so this demo path charges in USD.
    // Paystack (already wired in escrow-detail.html) remains the real
    // Naira payment rail for actual Nigerian users.
    const session = await stripe.checkout.sessions.create({
      payment_method_types: ['card'],
      mode: 'payment',
      customer_email: email,
      line_items: [{
        price_data: {
          currency: 'usd',
          product_data: { name: title || 'SafePay Escrow' },
          unit_amount: Math.round(Number(amount) * 100)
        },
        quantity: 1
      }],
      metadata: { escrow_id: escrowId },
      success_url: origin + '/escrow-detail.html?id=' + escrowId + '&session_id={CHECKOUT_SESSION_ID}',
      cancel_url: origin + '/escrow-detail.html?id=' + escrowId
    });

    return { statusCode: 200, body: JSON.stringify({ url: session.url }) };
  } catch (err) {
    return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
  }
};
