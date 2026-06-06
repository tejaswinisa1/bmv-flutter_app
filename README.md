# 🏛️ Bharat Memory Vault — V5 Launch-Ready SaaS

> **Your Family's AI Chief of Staff**  
> Privacy-first, AI-powered household document intelligence for Indian families.

[![Flutter](https://img.shields.io/badge/Flutter-5.0-blue)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Ready-green)](https://supabase.com)
[![Tests](https://img.shields.io/badge/Tests-72%20passing-brightgreen)](#testing)
[![Plans](https://img.shields.io/badge/Plans-Free%20%7C%20Premium%20%7C%20Family-orange)](#subscription)

---

## 🚀 Quick Start

```bash
# 1. Copy environment template
cp .env.example .env
# Edit .env with your keys

# 2. Install dependencies
flutter pub get

# 3. Set up Supabase (see below)

# 4. Run
flutter run
```

---

## 🔑 Environment Variables

| Variable | Required | Notes |
|---|---|---|
| `SUPABASE_URL` | ✅ | Your Supabase project URL |
| `SUPABASE_ANON_KEY` | ✅ | Supabase anonymous key (safe in app) |
| `GEMINI_API_KEY` | ✅ Dev | Move to Edge Function secrets in production |
| `GEMINI_MODEL` | Optional | Default: `gemini-1.5-flash-latest` |
| `GROQ_API_KEY` | Optional | Fallback LLM if Gemini unavailable |
| `RAZORPAY_KEY_ID` | Payments | Safe to include in Flutter |
| `RAZORPAY_KEY_SECRET` | ⚠️ | **NEVER in Flutter** — Edge Functions only |

---

## 🗄️ Supabase Setup

### Run migrations in order:
```
supabase/migrations/001_initial_schema.sql
supabase/migrations/002_rls_policies.sql
supabase/migrations/003_rag_search_function.sql
supabase/migrations/004_v4_schema.sql
supabase/migrations/005_v5_saas_schema.sql
```

### Create storage bucket:
- Name: `documents`
- Access: **Private**

### Deploy Edge Functions:
```bash
supabase functions deploy extract_document_metadata
supabase functions deploy summarize_document
supabase functions deploy generate_embedding
supabase functions deploy assistant_response
supabase functions deploy detect_opportunities
supabase functions deploy generate_action_items
supabase functions deploy create_razorpay_order
```

### Set Edge Function secrets:
```bash
supabase secrets set GEMINI_API_KEY=your-key
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-service-key
supabase secrets set RAZORPAY_KEY_ID=rzp_live_xxx
supabase secrets set RAZORPAY_KEY_SECRET=your-secret   # server only
```

---

## 🏗️ Architecture

```
lib/
├── core/
│   ├── config/        app_config.dart
│   ├── constants/     app_constants.dart (routes, box names)
│   ├── errors/        app_error.dart
│   ├── extensions/    string_extensions.dart
│   └── router/        app_router.dart (go_router)
│
├── models/            Document, FamilyMember, Reminder, Subscription,
│                      PrivacySettings, ProcessingJob, AuditLog, etc.
│
├── providers/         app_providers.dart (all Riverpod providers)
│
├── screens/           18 core screens + 7 V5 screens
│   ├── pricing_screen.dart
│   ├── paywall_screen.dart
│   ├── privacy_center_screen.dart
│   ├── referral_screen.dart
│   ├── admin_dashboard_screen.dart
│   ├── audit_log_screen.dart
│   └── launch_checklist_screen.dart
│
├── services/
│   ├── supabase/      Auth, Document, Family, Reminder repos
│   ├── ai/            gemini_service.dart (Gemini + Groq fallback)
│   ├── intelligence/  Document classification, reminder engine,
│   │                  missing docs, scheme engine
│   ├── notifications/ Local notification scheduling
│   ├── ocr/           ML Kit image OCR + PDF text extraction
│   ├── subscription_service.dart  (plans, usage, paywall)
│   ├── analytics_service.dart     (abstracted events)
│   └── audit_service.dart         (security audit log)
│
├── shared/
│   ├── models/        Barrel re-exports
│   └── services/      hive_cache_service.dart (offline)
│
└── theme/             AppTheme (light + dark), AppColors
```

---

## 💰 Subscription Plans

| Feature | Free | Premium | Family Plus |
|---|---|---|---|
| Documents | 25 | Unlimited | Unlimited |
| AI Assistant | ❌ | ✅ 50/day | ✅ 100/day |
| Action Center | ❌ | ✅ | ✅ |
| Emergency Vault | ❌ | ✅ | ✅ |
| Family Sharing | ❌ | ❌ | ✅ |
| Export Reports | ❌ | ❌ | ✅ |
| Monthly price | Free | ₹199 | ₹349 |
| Yearly price | Free | ₹1,799 | ₹2,999 |

**Payments:** Razorpay integration scaffolded with TODOs. Run `create_razorpay_order` Edge Function when keys are ready.

---

## ✨ V5 Features

| Feature | Status |
|---|---|
| Subscription plans (Free/Premium/FamilyPlus) | ✅ |
| Pricing screen with billing toggle | ✅ |
| Paywall modal | ✅ |
| Usage tracking (docs, AI queries) | ✅ |
| Razorpay integration placeholder | ✅ |
| Privacy Center screen | ✅ |
| AI privacy controls (per-user toggles) | ✅ |
| Family roles model | ✅ |
| Family invite model | ✅ |
| Referral system | ✅ |
| Analytics abstraction | ✅ |
| Audit log (local + Supabase) | ✅ |
| Document processing pipeline model | ✅ |
| Government Scheme Engine V1 | ✅ |
| Admin dashboard placeholder | ✅ |
| App lock / auto-lock model | ✅ |
| Dark mode (persisted) | ✅ |
| go_router navigation | ✅ |
| Hive offline cache | ✅ |
| Connectivity offline banner | ✅ |
| Launch checklist screen | ✅ |
| V5 SQL migration + RLS | ✅ |
| Razorpay Edge Function placeholder | ✅ |
| Unit tests (72 passing) | ✅ |

---

## 🧪 Tests

```bash
flutter test test/unit/     # 72 unit tests
flutter test test/          # all tests
```

**Coverage:**
- `DocumentIntelligenceService` — 30 tests
- `ReminderEngine` — 8 tests  
- `MissingDocumentEngine` — 7 tests
- `SubscriptionModel` — 21 tests
- `SchemeEngine` — 8 tests
- Widget smoke tests — 4 tests

---

## 🔒 Security Checklist

- [ ] Rotate any API keys shared in chat/docs
- [ ] `GEMINI_API_KEY` moved to Edge Function secrets for production
- [ ] `RAZORPAY_KEY_SECRET` only in Edge Functions, never in Flutter
- [ ] `.env` in `.gitignore`
- [ ] Supabase RLS on all 20+ tables
- [ ] Storage bucket is private
- [ ] `usesCleartextTraffic=false` in AndroidManifest

---

## 🗺️ V6 Roadmap

- [ ] Real Razorpay payment flow
- [ ] Firebase Cloud Messaging push notifications
- [ ] Full speech_to_text voice input
- [ ] Biometric app lock (`local_auth`)
- [ ] Family member invite via deep link
- [ ] Hindi / Kannada UI translations
- [ ] Document QR code sharing
- [ ] Export vault as encrypted ZIP
- [ ] Web app (Flutter Web)
- [ ] Background document sync
