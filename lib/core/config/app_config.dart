import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central app configuration — reads from .env at runtime.
/// NEVER hardcode secrets here. All values come from environment.
class AppConfig {
  AppConfig._();

  // ── Supabase ────────────────────────────────────────────────────────────────
  static String get supabaseUrl     => dotenv.env['SUPABASE_URL']      ?? '';
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  // ── AI ──────────────────────────────────────────────────────────────────────
  // TODO: Move Gemini key to Edge Functions only for production security.
  // Keep here for direct Flutter calls during development.
  static String get geminiApiKey    => dotenv.env['GEMINI_API_KEY']    ?? '';
  static String get geminiModel     => dotenv.env['GEMINI_MODEL']      ?? 'gemini-1.5-flash-latest';
  static String get groqApiKey      => dotenv.env['GROQ_API_KEY']      ?? '';
  static String get groqModel       => dotenv.env['GROQ_MODEL']        ?? 'llama3-8b-8192';

  // ── App ─────────────────────────────────────────────────────────────────────
  static String get appEnv          => dotenv.env['APP_ENV']           ?? 'production';
  static bool   get isDevelopment   => appEnv == 'development';
  static String get appVersion      => '4.0.0';

  // ── Supabase Storage ─────────────────────────────────────────────────────────
  static const String documentsBucket  = 'documents';
  static const String thumbnailsBucket = 'thumbnails';

  // ── Supabase Tables ──────────────────────────────────────────────────────────
  static const String tableProfiles       = 'profiles';
  static const String tableFamilies       = 'families';
  static const String tableFamilyMembers  = 'family_members';
  static const String tableDocuments      = 'documents';
  static const String tableDocumentFiles  = 'document_files';
  static const String tableDocumentMeta   = 'document_metadata';
  static const String tableReminders      = 'reminders';
  static const String tableActionItems    = 'action_items';
  static const String tableOpportunities  = 'opportunities';
  static const String tableChatThreads    = 'ai_chat_threads';
  static const String tableChatMessages   = 'ai_chat_messages';
  static const String tableEmbeddings     = 'document_embeddings';
  static const String tableNotifications  = 'notifications';
  static const String tableAuditLogs      = 'audit_logs';

  // Legacy compat alias
  static const String tableUsers      = tableProfiles;
  static const String tableAiMessages = tableChatMessages;

  // ── Edge Functions ────────────────────────────────────────────────────────────
  static const String fnExtractMetadata   = 'extract_document_metadata';
  static const String fnSummarizeDoc      = 'summarize_document';
  static const String fnGenerateEmbedding = 'generate_embedding';
  static const String fnAiAssistant       = 'assistant_response';
  static const String fnDetectOpportunities = 'detect_opportunities';
  static const String fnGenerateActions   = 'generate_action_items';
}
