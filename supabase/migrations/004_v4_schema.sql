-- ============================================================
-- Bharat Memory Vault V4 — Additional Tables
-- Run after 001_initial_schema.sql
-- ============================================================

-- ── profiles (replaces user_profiles) ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS profiles (
  id                   UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name            TEXT NOT NULL,
  email                TEXT,
  phone                TEXT,
  preferred_language   TEXT DEFAULT 'en',
  blood_group          TEXT,
  emergency_contact    TEXT,
  emergency_phone      TEXT,
  avatar_url           TEXT,
  created_at           TIMESTAMPTZ DEFAULT NOW(),
  updated_at           TIMESTAMPTZ DEFAULT NOW()
);

-- Trigger to keep updated_at fresh
CREATE OR REPLACE TRIGGER trg_profiles_v4_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ── document_metadata (rich extracted fields) ─────────────────────────────────
CREATE TABLE IF NOT EXISTS document_metadata (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id     UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  field_name      TEXT NOT NULL,   -- e.g. 'coverage_amount', 'premium', 'class'
  field_value     TEXT,
  confidence      FLOAT DEFAULT 0.8,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_doc_metadata_doc ON document_metadata(document_id);

-- ── ai_chat_threads ────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS ai_chat_threads (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id   UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  user_id     UUID NOT NULL REFERENCES auth.users(id),
  title       TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── ai_chat_messages (updated to link to threads) ─────────────────────────────
-- Add thread_id column to existing ai_chat_messages if it exists
DO $$
BEGIN
  IF EXISTS (SELECT FROM information_schema.tables
             WHERE table_name = 'ai_chat_messages') THEN
    ALTER TABLE ai_chat_messages
      ADD COLUMN IF NOT EXISTS thread_id UUID REFERENCES ai_chat_threads(id) ON DELETE CASCADE;
  END IF;
END $$;

-- ── document_files (tracks each uploaded file version) ────────────────────────
CREATE TABLE IF NOT EXISTS document_files (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id     UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  file_url        TEXT NOT NULL,
  file_type       TEXT,            -- 'pdf', 'jpg', 'png'
  file_size_bytes INT,
  storage_path    TEXT,
  uploaded_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ── RLS for new tables ─────────────────────────────────────────────────────────

ALTER TABLE profiles         ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_chat_threads  ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_files   ENABLE ROW LEVEL SECURITY;

-- Drop first so re-running is safe
DROP POLICY IF EXISTS "Users manage own profile"             ON profiles;
DROP POLICY IF EXISTS "Family owner manages doc metadata"    ON document_metadata;
DROP POLICY IF EXISTS "Users manage own chat threads"        ON ai_chat_threads;
DROP POLICY IF EXISTS "Family owner manages document files"  ON document_files;

CREATE POLICY "Users manage own profile"
  ON profiles FOR ALL
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Family owner manages doc metadata"
  ON document_metadata FOR ALL
  USING (
    document_id IN (
      SELECT id FROM documents WHERE family_id IN (
        SELECT id FROM families WHERE owner_id = auth.uid()
      )
    )
  );

CREATE POLICY "Users manage own chat threads"
  ON ai_chat_threads FOR ALL
  USING (auth.uid() = user_id);

CREATE POLICY "Family owner manages document files"
  ON document_files FOR ALL
  USING (
    document_id IN (
      SELECT id FROM documents WHERE family_id IN (
        SELECT id FROM families WHERE owner_id = auth.uid()
      )
    )
  );

-- ── Supabase Storage bucket policies ──────────────────────────────────────────
-- Run these in: Supabase Dashboard → Storage → documents bucket → Policies

-- Policy: Allow authenticated users to upload to their own family folder
-- INSERT: (bucket_id = 'documents') AND (auth.uid()::text = (storage.foldername(name))[1])

-- Policy: Allow authenticated users to read their own files
-- SELECT: (bucket_id = 'documents') AND (auth.uid()::text = (storage.foldername(name))[1])

-- Policy: Allow authenticated users to delete their own files
-- DELETE: (bucket_id = 'documents') AND (auth.uid()::text = (storage.foldername(name))[1])
