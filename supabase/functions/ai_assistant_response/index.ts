// Supabase Edge Function: ai_assistant_response
// Receives user query + vault context, calls Gemini, returns AI response.
// Supports RAG: fetches similar document embeddings before answering.
// Deploy: supabase functions deploy ai_assistant_response

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const GEMINI_URL = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent?key=${GEMINI_API_KEY}`;
const EMBED_URL = `https://generativelanguage.googleapis.com/v1beta/models/text-embedding-004:embedContent?key=${GEMINI_API_KEY}`;

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SYSTEM_PROMPT = `You are "Bharat Memory Vault AI", an intelligent family document assistant for Indian families.
You have access to the user's family vault. Answer questions accurately and concisely in a helpful, friendly tone.
- Always mention specific document names and dates when relevant
- Use Indian context (Aadhaar, PAN, BESCOM, etc.)
- Keep responses under 250 words
- Format lists with bullet points
- End with a clear next action when appropriate`;

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const { query, vault_context, family_id } = await req.json();

    if (!query) {
      return new Response(
        JSON.stringify({ error: "query is required" }),
        { status: 400, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
      );
    }

    let ragContext = "";

    // RAG: fetch similar document chunks if family_id provided
    if (family_id && SUPABASE_SERVICE_KEY) {
      try {
        // Generate query embedding
        const embedRes = await fetch(EMBED_URL, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            model: "models/text-embedding-004",
            content: { parts: [{ text: query }] },
          }),
        });
        const embedData = await embedRes.json();
        const queryEmbedding: number[] = embedData?.embedding?.values ?? [];

        if (queryEmbedding.length > 0) {
          const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
          // Semantic similarity search
          const { data: chunks } = await supabase.rpc("match_document_chunks", {
            query_embedding: queryEmbedding,
            match_family_id: family_id,
            match_count: 5,
          });
          if (chunks && chunks.length > 0) {
            ragContext = "\n\nRELEVANT DOCUMENT EXCERPTS:\n" +
              chunks.map((c: { chunk_text: string }) => `- ${c.chunk_text}`).join("\n");
          }
        }
      } catch {
        // RAG unavailable — continue without it
      }
    }

    const fullContext = (vault_context ?? "") + ragContext;
    const prompt = `${SYSTEM_PROMPT}

VAULT CONTEXT:
${fullContext.substring(0, 3000)}

USER QUESTION: ${query}`;

    const geminiRes = await fetch(GEMINI_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.4, maxOutputTokens: 800 },
      }),
    });

    const geminiData = await geminiRes.json();
    const answer = geminiData?.candidates?.[0]?.content?.parts?.[0]?.text ??
      "I'm unable to answer right now. Please try again.";

    return new Response(
      JSON.stringify({ answer, sources_used: ragContext.length > 0 }),
      { headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: String(error) }),
      { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
    );
  }
});
