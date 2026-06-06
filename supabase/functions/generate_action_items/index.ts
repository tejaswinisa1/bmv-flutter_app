// Supabase Edge Function: generate_action_items
// Generates proactive action items for a family vault using Gemini.
// Saves results to the action_items table.
// Deploy: supabase functions deploy generate_action_items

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

    // Fetch expiring and expired documents
    const thirtyDaysFromNow = new Date();
    thirtyDaysFromNow.setDate(thirtyDaysFromNow.getDate() + 60);

    const { data: expiringDocs } = await supabase
      .from("documents")
      .select("id, title, category, expiry_date, holder_name, status")
      .eq("family_id", family_id)
      .lte("expiry_date", thirtyDaysFromNow.toISOString())
      .not("expiry_date", "is", null);

    const prompt = `Generate action items for these expiring/expired Indian family documents.
For each document, create a JSON action item: 
{ title, description, priority ("critical"|"upcoming"|"opportunity"), due_date (ISO), 
  impact, action_type ("renewal"|"upload"|"claim"|"compliance"|"financial") }

Documents:
${JSON.stringify(expiringDocs ?? [])}

Return ONLY a JSON array. No markdown.`;

    const res = await fetch(GEMINI_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.2, maxOutputTokens: 512 },
      }),
    });

    const data    = await res.json();
    const raw     = data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "[]";
    const cleaned = raw.replace(/```json\n?/g, "").replace(/```\n?/g, "").trim();

    let actions: unknown[] = [];
    try {
      actions = JSON.parse(cleaned);
    } catch {
      actions = [];
    }

    // Optionally save to action_items table
    if (Array.isArray(actions) && actions.length > 0) {
      const rows = (actions as Record<string, unknown>[]).map((a) => ({
        family_id,
        title:       a.title ?? "Action Required",
        description: a.description ?? "",
        priority:    a.priority ?? "upcoming",
        due_date:    a.due_date ?? null,
        impact:      a.impact ?? "",
        status:      "active",
        category:    a.action_type ?? "renewal",
      }));
      await supabase.from("action_items").insert(rows);
    }

    return new Response(
      JSON.stringify({ actions }),
      { headers: { ...CORS, "Content-Type": "application/json" } }
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ error: String(e) }),
      { status: 500, headers: { ...CORS, "Content-Type": "application/json" } }
    );
  }
});
