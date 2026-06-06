-- ============================================================
-- RAG Semantic Search Function
-- Called by the ai_assistant_response Edge Function
-- ============================================================

CREATE OR REPLACE FUNCTION match_document_chunks(
  query_embedding  vector(768),
  match_family_id  UUID,
  match_count      INT DEFAULT 5
)
RETURNS TABLE (
  document_id UUID,
  chunk_text  TEXT,
  similarity  FLOAT
)
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN QUERY
  SELECT
    de.document_id,
    de.chunk_text,
    1 - (de.embedding <=> query_embedding) AS similarity
  FROM document_embeddings de
  WHERE de.family_id = match_family_id
  ORDER BY de.embedding <=> query_embedding
  LIMIT match_count;
END;
$$;
