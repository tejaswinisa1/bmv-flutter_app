-- ============================================================
-- Bharat Memory Vault V5 — SaaS / Monetisation Schema
-- Run after 004_v4_schema.sql
-- ============================================================

-- ── subscriptions ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS subscriptions (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  plan                 TEXT NOT NULL DEFAULT 'free',   -- free | premium | familyPlus
  status               TEXT NOT NULL DEFAULT 'active', -- active | expired | cancelled | trial
  billing_cycle        TEXT,                           -- monthly | yearly
  start_date           TIMESTAMPTZ,
  expiry_date          TIMESTAMPTZ,
  razorpay_order_id    TEXT,   -- TODO: set when Razorpay order is created
  razorpay_payment_id  TEXT,   -- TODO: set after payment verification
  is_trial_active      BOOLEAN DEFAULT FALSE,
  created_at           TIMESTAMPTZ DEFAULT NOW(),
  updated_at           TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_subscriptions_user ON subscriptions(user_id);

-- ── usage_limits ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS usage_limits (
  user_id                UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  documents_uploaded     INT DEFAULT 0,
  ai_queries_today       INT DEFAULT 0,
  ai_queries_total       INT DEFAULT 0,
  reminders_count        INT DEFAULT 0,
  storage_bytes_used     BIGINT DEFAULT 0,
  last_reset_date        DATE DEFAULT CURRENT_DATE,
  updated_at             TIMESTAMPTZ DEFAULT NOW()
);

-- ── family_roles ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS family_roles (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id   UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role        TEXT NOT NULL DEFAULT 'member', -- owner | admin | member | viewer | emergencyContact
  joined_at   TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (family_id, user_id)
);

-- ── invites ───────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS invites (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id     UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  invited_by    UUID NOT NULL REFERENCES auth.users(id),
  invite_email  TEXT NOT NULL,
  role          TEXT NOT NULL DEFAULT 'member',
  status        TEXT NOT NULL DEFAULT 'pending', -- pending | accepted | declined | expired
  expires_at    TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '7 days'),
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ── privacy_settings ─────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS privacy_settings (
  user_id                    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  allow_ai_summaries         BOOLEAN DEFAULT TRUE,
  allow_ai_assistant         BOOLEAN DEFAULT TRUE,
  allow_opportunity_detection BOOLEAN DEFAULT TRUE,
  allow_analytics            BOOLEAN DEFAULT TRUE,
  sensitive_document_blur    BOOLEAN DEFAULT FALSE,
  auto_lock_minutes          INT DEFAULT 5,
  updated_at                 TIMESTAMPTZ DEFAULT NOW()
);

-- ── processing_jobs ───────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS processing_jobs (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id      UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  status           TEXT NOT NULL DEFAULT 'uploaded',
  -- uploaded | ocr_processing | text_extracted | metadata_extracted |
  -- summary_generated | embedding_generated | ready | needs_review | failed
  error_message    TEXT,
  ocr_confidence   FLOAT,
  created_at       TIMESTAMPTZ DEFAULT NOW(),
  updated_at       TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_jobs_document ON processing_jobs(document_id);
CREATE INDEX IF NOT EXISTS idx_jobs_status   ON processing_jobs(status);

-- ── metadata_corrections ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS metadata_corrections (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id     UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  field_name      TEXT NOT NULL,
  original_value  TEXT,
  corrected_value TEXT NOT NULL,
  corrected_by    UUID REFERENCES auth.users(id),
  corrected_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ── referrals ─────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS referrals (
  user_id        UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  referral_code  TEXT UNIQUE NOT NULL,
  referred_by    UUID REFERENCES auth.users(id),
  referral_count INT DEFAULT 0,
  reward_credits INT DEFAULT 0,
  created_at     TIMESTAMPTZ DEFAULT NOW()
);

-- ── admin_users ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS admin_users (
  user_id     UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role        TEXT NOT NULL DEFAULT 'admin', -- admin | superadmin
  added_by    UUID REFERENCES auth.users(id),
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── support_tickets ───────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS support_tickets (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID REFERENCES auth.users(id),
  subject     TEXT NOT NULL,
  body        TEXT NOT NULL,
  status      TEXT NOT NULL DEFAULT 'open',  -- open | in_progress | resolved | closed
  priority    TEXT NOT NULL DEFAULT 'medium', -- low | medium | high | critical
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── scheme_rules (Government scheme eligibility) ──────────────────────────────
CREATE TABLE IF NOT EXISTS scheme_rules (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name                TEXT NOT NULL,
  category            TEXT NOT NULL, -- scholarship | health | education | financial
  description         TEXT,
  eligibility_rules   JSONB DEFAULT '{}',
  required_documents  TEXT[],
  source_url          TEXT,         -- TODO: link to official govt website
  application_steps   TEXT[],
  confidence          FLOAT DEFAULT 0.8,
  is_active           BOOLEAN DEFAULT TRUE,
  created_at          TIMESTAMPTZ DEFAULT NOW()
);

-- Seed some scheme rules
INSERT INTO scheme_rules (name, category, description, required_documents, source_url, application_steps, confidence)
VALUES
  ('NSP Post-Matric Scholarship', 'scholarship',
   'National Scholarship Portal for students from minority communities',
   ARRAY['Aadhaar Card', 'Marksheet', 'Income Certificate', 'Bank Passbook', 'Bonafide Certificate'],
   'https://scholarships.gov.in', ARRAY['Check eligibility on NSP portal', 'Create account', 'Fill application', 'Upload documents', 'Submit before deadline'],
   0.9),
  ('PM-JAY Ayushman Bharat', 'health',
   'Free health coverage up to ₹5 lakh for eligible families',
   ARRAY['Aadhaar Card', 'Ration Card', 'Income Proof'],
   'https://pmjay.gov.in', ARRAY['Check eligibility on pmjay.gov.in', 'Visit nearest empanelled hospital', 'Show Aadhaar for verification'],
   0.85),
  ('Senior Citizen Health Insurance Subsidy', 'health',
   'Subsidised health insurance for citizens above 60 years',
   ARRAY['Aadhaar Card', 'Age Proof', 'Bank Account Details'],
   'https://irdai.gov.in', ARRAY['Contact nearest insurance company', 'Apply with Aadhaar and age proof'],
   0.8)
ON CONFLICT DO NOTHING;

-- ── RLS Policies ─────────────────────────────────────────────────────────────

ALTER TABLE subscriptions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE usage_limits       ENABLE ROW LEVEL SECURITY;
ALTER TABLE family_roles       ENABLE ROW LEVEL SECURITY;
ALTER TABLE invites             ENABLE ROW LEVEL SECURITY;
ALTER TABLE privacy_settings   ENABLE ROW LEVEL SECURITY;
ALTER TABLE processing_jobs    ENABLE ROW LEVEL SECURITY;
ALTER TABLE metadata_corrections ENABLE ROW LEVEL SECURITY;
ALTER TABLE referrals          ENABLE ROW LEVEL SECURITY;
ALTER TABLE support_tickets    ENABLE ROW LEVEL SECURITY;

-- Drop existing policies first so re-running migration is safe
DROP POLICY IF EXISTS "Users manage own subscription"        ON subscriptions;
DROP POLICY IF EXISTS "Users manage own usage"               ON usage_limits;
DROP POLICY IF EXISTS "Family owner manages roles"           ON family_roles;
DROP POLICY IF EXISTS "Family owner manages invites"         ON invites;
DROP POLICY IF EXISTS "Users manage own privacy settings"    ON privacy_settings;
DROP POLICY IF EXISTS "Family owner views processing jobs"   ON processing_jobs;
DROP POLICY IF EXISTS "Family owner manages corrections"     ON metadata_corrections;
DROP POLICY IF EXISTS "Users manage own referral"            ON referrals;
DROP POLICY IF EXISTS "Users manage own tickets"             ON support_tickets;
DROP POLICY IF EXISTS "Admins view admin_users"              ON admin_users;
DROP POLICY IF EXISTS "Anyone reads scheme rules"            ON scheme_rules;

-- subscriptions: user can only see/manage their own
CREATE POLICY "Users manage own subscription" ON subscriptions FOR ALL USING (auth.uid() = user_id);

-- usage_limits: user can only see/manage their own
CREATE POLICY "Users manage own usage" ON usage_limits FOR ALL USING (auth.uid() = user_id);

-- family_roles: family owner can manage
CREATE POLICY "Family owner manages roles" ON family_roles FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid()));

-- invites: family owner can manage, invited user can read their invite
CREATE POLICY "Family owner manages invites" ON invites FOR ALL
  USING (family_id IN (SELECT id FROM families WHERE owner_id = auth.uid())
      OR invite_email = (SELECT email FROM auth.users WHERE id = auth.uid()));

-- privacy_settings: user owns their settings
CREATE POLICY "Users manage own privacy settings" ON privacy_settings FOR ALL USING (auth.uid() = user_id);

-- processing_jobs: family-scoped
CREATE POLICY "Family owner views processing jobs" ON processing_jobs FOR ALL
  USING (document_id IN (
    SELECT id FROM documents WHERE family_id IN (
      SELECT id FROM families WHERE owner_id = auth.uid())));

-- metadata_corrections: family-scoped
CREATE POLICY "Family owner manages corrections" ON metadata_corrections FOR ALL
  USING (document_id IN (
    SELECT id FROM documents WHERE family_id IN (
      SELECT id FROM families WHERE owner_id = auth.uid())));

-- referrals: user owns their referral
CREATE POLICY "Users manage own referral" ON referrals FOR ALL USING (auth.uid() = user_id);

-- support_tickets: user sees their own tickets
CREATE POLICY "Users manage own tickets" ON support_tickets FOR ALL USING (auth.uid() = user_id);

-- admin_users: only admins can view (service role handles inserts)
CREATE POLICY "Admins view admin_users" ON admin_users FOR SELECT
  USING (auth.uid() IN (SELECT user_id FROM admin_users));

-- scheme_rules: everyone can read
CREATE POLICY "Anyone reads scheme rules" ON scheme_rules FOR SELECT USING (TRUE);
ALTER TABLE scheme_rules ENABLE ROW LEVEL SECURITY;
