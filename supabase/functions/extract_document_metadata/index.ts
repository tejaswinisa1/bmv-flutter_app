// Supabase Edge Function: extract_document_metadata
// Receives raw OCR text, calls Gemini, returns structured metadata JSON.
// Deploy: supabase functions deploy extract_document_metadata

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const GEMINI_URL =
  `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent?key=${GEMINI_API_KEY}`;

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const { extracted_text, document_type } = await req.json();

    if (!extracted_text) {
      return new Response(
        JSON.stringify({ error: "extracted_text is required" }),
        { status: 400, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
      );
    }

    const prompt = `Extract structured metadata from this ${document_type ?? "document"}.
Return ONLY valid JSON with these fields (use null for missing):
{
  "document_type": string,
  "holder_name": string|null,
  "document_number": string|null,
  "issue_date": "YYYY-MM-DD"|null,
  "expiry_date": "YYYY-MM-DD"|null,
  "category": "identity"|"insurance"|"medical"|"education"|"finance"|"property"|"bills"|"legal",
  "coverage_amount": string|null,
  "premium_amount": string|null,
  "issuing_authority": string|null,
  "notes": string|null
}

Document text:
${extracted_text.substring(0, 2000)}`;

    const geminiRes = await fetch(GEMINI_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.1, maxOutputTokens: 512 },
      }),
    });

    const geminiData = await geminiRes.json();
    const rawText = geminiData?.candidates?.[0]?.content?.parts?.[0]?.text ?? "{}";

    // Strip markdown fences if present
    const cleaned = rawText.replace(/```json\n?/g, "").replace(/```\n?/g, "").trim();

    let metadata: Record<string, unknown> = {};
    try {
      metadata = JSON.parse(cleaned);
    } catch {
      metadata = { raw_response: rawText };
    }

    return new Response(JSON.stringify(metadata), {
      headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
    });
  } catch (error) {
    return new Response(
      JSON.stringify({ error: String(error) }),
      { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
    );
  }
});
