// Supabase Edge Function: create_razorpay_order
// Creates a Razorpay order server-side (RAZORPAY_KEY_SECRET stays here, never in Flutter).
// TODO: Uncomment and test once Razorpay account is set up.
// Deploy: supabase functions deploy create_razorpay_order

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const RAZORPAY_KEY_ID     = Deno.env.get("RAZORPAY_KEY_ID")     ?? "";
const RAZORPAY_KEY_SECRET = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const PLAN_PRICES: Record<string, Record<string, number>> = {
  premium:    { monthly: 19900,  yearly: 179900  }, // paise (₹199 / ₹1799)
  familyPlus: { monthly: 34900,  yearly: 299900  }, // paise (₹349 / ₹2999)
};

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  try {
    const { plan, cycle, userId } = await req.json();

    if (!RAZORPAY_KEY_ID || !RAZORPAY_KEY_SECRET) {
      return new Response(
        JSON.stringify({ error: "Razorpay keys not configured. Add RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET to Edge Function secrets." }),
        { status: 400, headers: { ...CORS, "Content-Type": "application/json" } }
      );
    }

    const amount = PLAN_PRICES[plan]?.[cycle];
    if (!amount) {
      return new Response(
        JSON.stringify({ error: `Invalid plan or cycle: ${plan}/${cycle}` }),
        { status: 400, headers: { ...CORS, "Content-Type": "application/json" } }
      );
    }

    // TODO: Uncomment when Razorpay keys are ready
    /*
    const auth = btoa(`${RAZORPAY_KEY_ID}:${RAZORPAY_KEY_SECRET}`);
    const res = await fetch("https://api.razorpay.com/v1/orders", {
      method: "POST",
      headers: { "Content-Type": "application/json", "Authorization": `Basic ${auth}` },
      body: JSON.stringify({
        amount,
        currency: "INR",
        notes: { userId, plan, cycle },
      }),
    });
    const order = await res.json();
    return new Response(JSON.stringify({ order_id: order.id, amount, currency: "INR", key_id: RAZORPAY_KEY_ID }),
      { headers: { ...CORS, "Content-Type": "application/json" } });
    */

    // Mock response for development
    return new Response(
      JSON.stringify({
        order_id: `mock_order_${Date.now()}`,
        amount,
        currency: "INR",
        key_id: RAZORPAY_KEY_ID || "rzp_test_placeholder",
        note: "TODO: Uncomment real Razorpay call above when keys are ready",
      }),
      { headers: { ...CORS, "Content-Type": "application/json" } }
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ error: String(e) }),
      { status: 500, headers: { ...CORS, "Content-Type": "application/json" } }
    );
  }
});
