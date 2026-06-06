// Supabase Edge Function: detect_opportunities
// Analyzes a family vault and returns detected financial / social opportunities.
// Uses Gemini to enhance rule-based detection with context-aware suggestions.
// Deploy: supabase functions deploy detect_opportunities

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const GEMINI_KEY   = Deno.env.get("GEMINI_API_KEY") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_KEY  = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const GEMINI_URL   = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent?key=${GEMINI_KEY}`;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  try {
    const { family_id } = await req.json();
    if (!family_id) {
      return new Response(
        JSON.stringify({ error: "family_id required" }),
        { status: 400, headers: { ...CORS, "Content-Type": "application/json" } }
      );
    }

    const supabase = createClient(SUPABASE_URL, SERVICE_KEY);

    // Fetch family context
    const { data: members } = await supabase
      .from("family_members")
      .select("name, relation, age")
      .eq("family_id", family_id);

    const { data: docs } = await supabase
      .from("documents")
      .select("title, category, expiry_date, status")
      .eq("family_id", family_id);

    const context = `
Family members: ${JSON.stringify(members ?? [])}
Documents: ${JSON.stringify((docs ?? []).map((d: Record<string, unknown>) => ({ title: d.title, category: d.category, status: d.status })))}
`;

    const prompt = `Based on this Indian family's vault data, identify up to 5 financial or social opportunities.
For each opportunity, return JSON: { title, description, estimated_value, type, confidence (0-1), required_documents: [], next_step }
Types: scholarship, insurance_claim, govt_scheme, tax_benefit, warranty_claim, medical_reimbursement

Return ONLY a JSON array. No markdown. No explanation.

Family data:
${context}`;

    const res = await fetch(GEMINI_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.3, maxOutputTokens: 512 },
      }),
    });

    const data = await res.json();
    const raw  = data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "[]";
    const cleaned = raw.replace(/```json\n?/g, "").replace(/```\n?/g, "").trim();

    let opportunities: unknown[] = [];
    try {
      opportunities = JSON.parse(cleaned);
    } catch {
      opportunities = [];
    }

    return new Response(
      JSON.stringify({ opportunities }),
      { headers: { ...CORS, "Content-Type": "application/json" } }
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ error: String(e) }),
      { status: 500, headers: { ...CORS, "Content-Type": "application/json" } }
    );
  }
});
