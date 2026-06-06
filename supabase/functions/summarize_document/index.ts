// Supabase Edge Function: summarize_document
// Generates a concise 3-4 bullet summary of a document using Gemini.
// Called after document upload to give users an instant AI-generated summary.
// Deploy: supabase functions deploy summarize_document

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const GEMINI_URL = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent?key=${GEMINI_KEY}`;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  try {
    const { document_title, document_type, extracted_text } = await req.json();

    if (!extracted_text) {
      return new Response(
        JSON.stringify({ summary: `${document_title} — No text available to summarize.` }),
        { headers: { ...CORS, "Content-Type": "application/json" } }
      );
    }

    const prompt = `Summarize this ${document_type ?? "document"} titled "${document_title}" 
in 3-4 concise bullet points. Include key dates, numbers, policy numbers, and amounts.
Be specific and factual. Do not add information that is not in the text.

Document text:
${extracted_text.substring(0, 2000)}`;

    const res = await fetch(GEMINI_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.2, maxOutputTokens: 256 },
      }),
    });

    const data = await res.json();
    const summary = data?.candidates?.[0]?.content?.parts?.[0]?.text ??
      `${document_title} — Could not generate summary.`;

    return new Response(
      JSON.stringify({ summary }),
      { headers: { ...CORS, "Content-Type": "application/json" } }
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ error: String(e) }),
      { status: 500, headers: { ...CORS, "Content-Type": "application/json" } }
    );
  }
});
