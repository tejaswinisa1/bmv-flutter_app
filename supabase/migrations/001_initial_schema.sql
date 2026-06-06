-- ============================================================
-- Bharat Memory Vault — Initial Schema
-- Run this in Supabase SQL Editor (Project → SQL Editor → New Query)
-- ============================================================

-- Enable pgvector for semantic search
CREATE EXTENSION IF NOT EXISTS vector;

-- ── user_profiles ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS user_profiles (
  id            UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name     TEXT NOT NULL,
  email         TEXT,
  phone         TEXT,
  preferred_language TEXT DEFAULT 'en',
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  updated_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ── families ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS families (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id   UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ── family_members ─────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS family_members (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id  UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  relation   TEXT NOT NULL DEFAULT 'other',
  age        INT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ── documents ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS documents (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id         UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  uploaded_by       UUID NOT NULL REFERENCES auth.users(id),
  family_member_id  UUID REFERENCES family_members(id) ON DELETE SET NULL,
  title             TEXT NOT NULL,
  category          TEXT NOT NULL DEFAULT 'identity',
  document_type     TEXT,
  file_url          TEXT,
  extracted_text    TEXT,
  metadata_json     JSONB DEFAULT '{}',
  document_number   TEXT,
  holder_name       TEXT,
  issue_date        DATE,
  expiry_date       DATE,
  status            TEXT NOT NULL DEFAULT 'safe',
  confidence_score  FLOAT DEFAULT 0.0,
  notes             TEXT,
  is_verified       BOOLEAN DEFAULT FALSE,
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  updated_at        TIMESTAMPTZ DEFAULT NOW()
);

-- ── document_embeddings ────────────────────────────────────────────────────
-- Used for RAG-based AI search (pgvector)
CREATE TABLE IF NOT EXISTS document_embeddings (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  family_id   UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  embedding   vector(768),         -- text-embedding-004 dimension
  chunk_text  TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── reminders ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS reminders (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id      UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  document_id    UUID REFERENCES documents(id) ON DELETE CASCADE,
  document_title TEXT,
  title          TEXT NOT NULL,
  description    TEXT,
  due_date       TIMESTAMPTZ NOT NULL,
  priority       TEXT NOT NULL DEFAULT 'medium',
  status         TEXT NOT NULL DEFAULT 'upcoming',
  created_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ── ai_chat_messages ───────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS ai_chat_messages (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id  UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  user_id    UUID NOT NULL REFERENCES auth.users(id),
  role       TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content    TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ── action_items ───────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS action_items (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id           UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  title               TEXT NOT NULL,
  description         TEXT,
  priority            TEXT NOT NULL DEFAULT 'upcoming',
  category            TEXT NOT NULL DEFAULT 'upload',
  due_date            TIMESTAMPTZ,
  impact              TEXT,
  status              TEXT NOT NULL DEFAULT 'active',
  linked_document_id  UUID REFERENCES documents(id) ON DELETE SET NULL,
  linked_member_id    UUID REFERENCES family_members(id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ DEFAULT NOW()
);

-- ── opportunities ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS opportunities (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id         UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  title             TEXT NOT NULL,
  description       TEXT,
  potential_benefit TEXT,
  type              TEXT NOT NULL DEFAULT 'govtScheme',
  is_dismissed      BOOLEAN DEFAULT FALSE,
  linked_member_id  UUID REFERENCES family_members(id) ON DELETE SET NULL,
  detected_at       TIMESTAMPTZ DEFAULT NOW()
);

-- ── notifications ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS notifications (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id           UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  user_id             UUID NOT NULL REFERENCES auth.users(id),
  title               TEXT NOT NULL,
  body                TEXT NOT NULL,
  type                TEXT NOT NULL DEFAULT 'reminder',
  is_read             BOOLEAN DEFAULT FALSE,
  linked_document_id  UUID REFERENCES documents(id) ON DELETE SET NULL,
  created_at          TIMESTAMPTZ DEFAULT NOW()
);

-- ── audit_logs ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS audit_logs (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id   UUID REFERENCES families(id) ON DELETE CASCADE,
  user_id     UUID REFERENCES auth.users(id),
  action      TEXT NOT NULL,
  entity_type TEXT,
  entity_id   UUID,
  metadata    JSONB DEFAULT '{}',
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── Indexes ─────────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_documents_family     ON documents(family_id);
CREATE INDEX IF NOT EXISTS idx_documents_member     ON documents(family_member_id);
CREATE INDEX IF NOT EXISTS idx_documents_category   ON documents(category);
CREATE INDEX IF NOT EXISTS idx_documents_expiry     ON documents(expiry_date) WHERE expiry_date IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_reminders_family     ON reminders(family_id);
CREATE INDEX IF NOT EXISTS idx_reminders_due        ON reminders(due_date);
CREATE INDEX IF NOT EXISTS idx_embeddings_doc       ON document_embeddings(document_id);

-- pgvector index for fast similarity search
CREATE INDEX IF NOT EXISTS idx_embeddings_vector
  ON document_embeddings USING ivfflat (embedding vector_cosine_ops)
  WITH (lists = 50);

-- ── updated_at trigger ──────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_documents_updated_at
  BEFORE UPDATE ON documents
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE OR REPLACE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON user_profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();
