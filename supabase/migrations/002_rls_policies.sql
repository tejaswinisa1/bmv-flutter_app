-- ============================================================
-- Row Level Security Policies
-- Idempotent: safe to re-run (uses DROP POLICY IF EXISTS first)
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE user_profiles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE families            ENABLE ROW LEVEL SECURITY;
ALTER TABLE family_members      ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents           ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_embeddings ENABLE ROW LEVEL SECURITY;
ALTER TABLE reminders           ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_chat_messages    ENABLE ROW LEVEL SECURITY;
ALTER TABLE action_items        ENABLE ROW LEVEL SECURITY;
ALTER TABLE opportunities       ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications       ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs          ENABLE ROW LEVEL SECURITY;

-- ── Drop all policies first so re-running is safe ────────────────────────────
DROP POLICY IF EXISTS "Users can view own profile"        ON user_profiles;
DROP POLICY IF EXISTS "Users can update own profile"      ON user_profiles;
DROP POLICY IF EXISTS "Users can insert own profile"      ON user_profiles;
DROP POLICY IF EXISTS "Users can delete own profile"      ON user_profiles;
DROP POLICY IF EXISTS "Owners can manage their family"    ON families;
DROP POLICY IF EXISTS "Family owner can manage members"   ON family_members;
DROP POLICY IF EXISTS "Family members can view documents" ON documents;
DROP POLICY IF EXISTS "Family owner can insert documents" ON documents;
DROP POLICY IF EXISTS "Family owner can update documents" ON documents;
DROP POLICY IF EXISTS "Family owner can delete documents" ON documents;
DROP POLICY IF EXISTS "Family owner can manage embeddings" ON document_embeddings;
DROP POLICY IF EXISTS "Family owner can manage reminders" ON reminders;
DROP POLICY IF EXISTS "Users can manage own chat messages" ON ai_chat_messages;
DROP POLICY IF EXISTS "Users can manage own notifications" ON notifications;
DROP POLICY IF EXISTS "Family owner can manage action_items" ON action_items;
DROP POLICY IF EXISTS "Family owner can manage opportunities" ON opportunities;
DROP POLICY IF EXISTS "Family owner can view audit_logs"  ON audit_logs;

-- ── user_profiles ─────────────────────────────────────────────────────────────
CREATE POLICY "Users can view own profile"
  ON user_profiles FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON user_profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON user_profiles FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can delete own profile"
  ON user_profiles FOR DELETE USING (auth.uid() = id);

-- ── families ──────────────────────────────────────────────────────────────────
CREATE POLICY "Owners can manage their family"
  ON families FOR ALL
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

-- ── family_members ────────────────────────────────────────────────────────────
CREATE POLICY "Family owner can manage members"
  ON family_members FOR ALL
  USING (
    family_id IN (SELECT id FROM families WHERE owner_id = auth.uid())
  )
  WITH CHECK (
    family_id IN (SELECT id FROM families WHERE owner_id = auth.uid())
  );

-- ── documents ─────────────────────────────────────────────────────────────────
CREATE POLICY "Family members can view documents"
  ON documents FOR SELECT
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

CREATE POLICY "Family owner can insert documents"
  ON documents FOR INSERT
  WITH CHECK (
    auth.uid() = uploaded_by AND
    family_id IN (SELECT id FROM families WHERE owner_id = auth.uid())
  );

CREATE POLICY "Family owner can update documents"
  ON documents FOR UPDATE
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

CREATE POLICY "Family owner can delete documents"
  ON documents FOR DELETE
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- ── document_embeddings ───────────────────────────────────────────────────────
CREATE POLICY "Family owner can manage embeddings"
  ON document_embeddings FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- ── reminders ─────────────────────────────────────────────────────────────────
CREATE POLICY "Family owner can manage reminders"
  ON reminders FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- ── ai_chat_messages ──────────────────────────────────────────────────────────
CREATE POLICY "Users can manage own chat messages"
  ON ai_chat_messages FOR ALL USING (auth.uid() = user_id);

-- ── notifications ─────────────────────────────────────────────────────────────
CREATE POLICY "Users can manage own notifications"
  ON notifications FOR ALL USING (auth.uid() = user_id);

-- ── action_items, opportunities ───────────────────────────────────────────────
CREATE POLICY "Family owner can manage action_items"
  ON action_items FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

CREATE POLICY "Family owner can manage opportunities"
  ON opportunities FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- ── audit_logs ────────────────────────────────────────────────────────────────
CREATE POLICY "Family owner can view audit_logs"
  ON audit_logs FOR SELECT
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- ── Storage bucket policies ───────────────────────────────────────────────────
-- Run these in Supabase Dashboard → Storage → documents → Policies
-- INSERT: auth.uid()::text = (storage.foldername(name))[1]
-- SELECT: auth.uid()::text = (storage.foldername(name))[1]
-- DELETE: auth.uid()::text = (storage.foldername(name))[1]
