// Gemini AI Service — calls Google Gemini API directly from Flutter
// Used for: document summarization, AI assistant responses, extraction enrichment.
// Falls back to Groq if Gemini fails.

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/logger.dart';

class GeminiService {
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  // ── Generate content (main call) ─────────────────────────────────────────
  Future<String> generate(String prompt, {String? systemPrompt}) async {
    try {
      final model = AppConfig.geminiModel;
      final url = Uri.parse('$_baseUrl/$model:generateContent'
          '?key=${AppConfig.geminiApiKey}');

      final contents = <Map<String, dynamic>>[];
      if (systemPrompt != null) {
        contents.add({
          'role': 'user',
          'parts': [{'text': systemPrompt}],
        });
        contents.add({
          'role': 'model',
          'parts': [{'text': 'Understood. I will follow these instructions.'}],
        });
      }
      contents.add({
        'role': 'user',
        'parts': [{'text': prompt}],
      });

      final body = jsonEncode({
        'contents': contents,
        'generationConfig': {
          'temperature': 0.4,
          'maxOutputTokens': 1024,
          'topP': 0.8,
        },
        'safetySettings': [
          {'category': 'HARM_CATEGORY_HARASSMENT', 'threshold': 'BLOCK_NONE'},
          {'category': 'HARM_CATEGORY_HATE_SPEECH', 'threshold': 'BLOCK_NONE'},
        ],
      });

      final response = await http
          .post(url,
              headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            as String?;
        if (text != null && text.isNotEmpty) {
          appLogger.i('Gemini response: ${text.length} chars');
          return text;
        }
      }
      appLogger.w('Gemini returned ${response.statusCode}, trying Groq...');
    } catch (e) {
      appLogger.w('Gemini call failed: $e — trying Groq fallback');
    }
    // Fallback to Groq
    return _groqFallback(prompt, systemPrompt: systemPrompt);
  }

  // ── AI Assistant response with document context ─────────────────────────
  Future<String> assistantResponse({
    required String userQuery,
    required String vaultContext,
  }) async {
    final systemPrompt = '''You are "Bharat Memory Vault AI", an intelligent 
family document assistant for Indian families. You have access to the user's 
document vault context below. Answer questions accurately and concisely.

VAULT CONTEXT:
$vaultContext

INSTRUCTIONS:
- Answer based on the vault context provided
- Be specific: mention document names, dates, and holder names
- Use Indian context (Aadhaar, PAN, BESCOM, etc.)
- Format with bullet points when listing items
- If information is not in the vault, say so clearly
- Always end with a helpful next action
- Keep responses under 300 words''';

    return generate(userQuery, systemPrompt: systemPrompt);
  }

  // ── Summarize a document ─────────────────────────────────────────────────
  Future<String> summarizeDocument({
    required String documentTitle,
    required String extractedText,
    required String documentType,
  }) async {
    if (extractedText.trim().isEmpty) {
      return 'No text content available to summarize for $documentTitle.';
    }
    final prompt = '''Summarize this $documentType in 3-4 bullet points.
Be concise. Include key dates, amounts, policy numbers if present.
Document: $documentTitle

Text:
${extractedText.substring(0, extractedText.length.clamp(0, 2000))}''';

    return generate(prompt);
  }

  // ── Enhance extraction (LLM fallback for fields rules missed) ────────────
  Future<Map<String, String?>> enhanceExtraction({
    required String extractedText,
    required String documentType,
  }) async {
    final prompt = '''Extract the following fields from this $documentType.
Return ONLY valid JSON with these keys: holder_name, document_number, 
issue_date (YYYY-MM-DD), expiry_date (YYYY-MM-DD), notes.
Use null for missing fields. No markdown, no explanation.

Text:
${extractedText.substring(0, extractedText.length.clamp(0, 1500))}''';

    try {
      final raw = await generate(prompt);
      // Strip markdown code fences if present
      final cleaned = raw
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      return json.map((k, v) => MapEntry(k, v?.toString()));
    } catch (e) {
      appLogger.w('Extraction enhancement failed: $e');
      return {};
    }
  }

  // ── Groq Fallback ────────────────────────────────────────────────────────
  Future<String> _groqFallback(String prompt,
      {String? systemPrompt}) async {
    try {
      const url =
          'https://api.groq.com/openai/v1/chat/completions';
      final messages = <Map<String, String>>[];
      if (systemPrompt != null) {
        messages.add({'role': 'system', 'content': systemPrompt});
      }
      messages.add({'role': 'user', 'content': prompt});

      final body = jsonEncode({
        'model': AppConfig.groqModel,
        'messages': messages,
        'max_tokens': 1024,
        'temperature': 0.4,
      });

      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${AppConfig.groqApiKey}',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text =
            data['choices']?[0]?['message']?['content'] as String?;
        if (text != null && text.isNotEmpty) {
          appLogger.i('Groq fallback response: ${text.length} chars');
          return text;
        }
      }
    } catch (e) {
      appLogger.e('Groq fallback also failed: $e');
    }
    throw const AiError(
        'AI service temporarily unavailable. Please try again.');
  }
}
