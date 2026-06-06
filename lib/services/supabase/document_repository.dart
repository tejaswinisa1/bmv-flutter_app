import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/logger.dart';
import '../../models/document_model.dart';
import 'supabase_service.dart';

/// Repository for all document CRUD and storage operations
class DocumentRepository {
  final _client = SupabaseService.client;
  final _storage = SupabaseService.storage;
  final _uuid = const Uuid();

  // ── Upload File to Supabase Storage ──────────────────────────────────────────
  /// Uploads a file and returns the public URL
  Future<String> uploadFile({
    required File file,
    required String familyId,
  }) async {
    try {
      final ext = p.extension(file.path).toLowerCase(); // e.g. ".pdf"
      final fileName = '${_uuid.v4()}$ext';
      final storagePath = '$familyId/$fileName';

      await _storage.from(AppConfig.documentsBucket).upload(
            storagePath,
            file,
            fileOptions: const FileOptions(upsert: false),
          );

      final url = _storage
          .from(AppConfig.documentsBucket)
          .getPublicUrl(storagePath);
      appLogger.i('File uploaded: $storagePath');
      return url;
    } on StorageException catch (e) {
      appLogger.e('File upload failed', error: e);
      throw StorageError('Upload failed: ${e.message}');
    }
  }

  // ── Save Document to DB ────────────────────────────────────────────────────
  Future<DocumentModel> saveDocument({
    required String familyId,
    required String familyMemberId,
    required String title,
    required DocumentCategory category,
    required String documentType,
    required String fileUrl,
    String? extractedText,
    Map<String, dynamic>? metadataJson,
    DateTime? issueDate,
    DateTime? expiryDate,
    double? confidenceScore,
    String? documentNumber,
    String? holderName,
    String? notes,
  }) async {
    final uid = SupabaseService.userId;
    final id = _uuid.v4();
    final now = DateTime.now().toIso8601String();
    final status = DocumentModel.computeStatus(expiryDate);

    final row = {
      'id': id,
      'family_id': familyId,
      'uploaded_by': uid,
      'family_member_id': familyMemberId,
      'title': title,
      'category': category.name,
      'document_type': documentType,
      'file_url': fileUrl,
      'extracted_text': extractedText,
      'metadata_json': metadataJson ?? {},
      'document_number': documentNumber,
      'holder_name': holderName,
      'issue_date': issueDate?.toIso8601String(),
      'expiry_date': expiryDate?.toIso8601String(),
      'status': status.name,
      'confidence_score': confidenceScore ?? 0.0,
      'notes': notes,
      'is_verified': false,
      'created_at': now,
      'updated_at': now,
    };

    try {
      final response = await _client
          .from(AppConfig.tableDocuments)
          .insert(row)
          .select()
          .single();
      appLogger.i('Document saved: $id — $title');
      return _rowToModel(response);
    } on PostgrestException catch (e) {
      appLogger.e('Save document failed', error: e);
      throw StorageError('Save failed: ${e.message}');
    }
  }

  // ── Fetch All Documents for a Family ──────────────────────────────────────
  Future<List<DocumentModel>> getDocuments(String familyId) async {
    try {
      final data = await _client
          .from(AppConfig.tableDocuments)
          .select()
          .eq('family_id', familyId)
          .order('created_at', ascending: false);
      return (data as List).map((r) => _rowToModel(r)).toList();
    } on PostgrestException catch (e) {
      throw StorageError('Fetch failed: ${e.message}');
    }
  }

  // ── Get Single Document ────────────────────────────────────────────────────
  Future<DocumentModel?> getDocument(String id) async {
    try {
      final data = await _client
          .from(AppConfig.tableDocuments)
          .select()
          .eq('id', id)
          .maybeSingle();
      return data != null ? _rowToModel(data) : null;
    } on PostgrestException catch (e) {
      throw StorageError('Fetch failed: ${e.message}');
    }
  }

  // ── Update Document ────────────────────────────────────────────────────────
  Future<DocumentModel> updateDocument({
    required String id,
    String? title,
    DocumentCategory? category,
    String? documentNumber,
    String? holderName,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    bool? isVerified,
  }) async {
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (title != null) updates['title'] = title;
    if (category != null) updates['category'] = category.name;
    if (documentNumber != null) updates['document_number'] = documentNumber;
    if (holderName != null) updates['holder_name'] = holderName;
    if (issueDate != null) updates['issue_date'] = issueDate.toIso8601String();
    if (expiryDate != null) {
      updates['expiry_date'] = expiryDate.toIso8601String();
      updates['status'] = DocumentModel.computeStatus(expiryDate).name;
    }
    if (notes != null) updates['notes'] = notes;
    if (isVerified != null) updates['is_verified'] = isVerified;

    try {
      final response = await _client
          .from(AppConfig.tableDocuments)
          .update(updates)
          .eq('id', id)
          .select()
          .single();
      return _rowToModel(response);
    } on PostgrestException catch (e) {
      throw StorageError('Update failed: ${e.message}');
    }
  }

  // ── Delete Document ────────────────────────────────────────────────────────
  Future<void> deleteDocument(String id) async {
    try {
      // Also remove the file from storage
      final doc = await getDocument(id);
      if (doc?.filePath != null) {
        final storagePath = Uri.parse(doc!.filePath!).pathSegments.last;
        await _storage
            .from(AppConfig.documentsBucket)
            .remove([storagePath]);
      }
      await _client
          .from(AppConfig.tableDocuments)
          .delete()
          .eq('id', id);
      appLogger.i('Document deleted: $id');
    } on PostgrestException catch (e) {
      throw StorageError('Delete failed: ${e.message}');
    }
  }

  // ── Map DB row → DocumentModel ──────────────────────────────────────────────
  DocumentModel _rowToModel(Map<String, dynamic> r) {
    return DocumentModel(
      id: r['id'] as String,
      title: r['title'] as String,
      holderName: (r['holder_name'] as String?) ?? '',
      familyMemberId: r['family_member_id'] as String,
      category: _categoryFromString(r['category'] as String?),
      documentNumber: r['document_number'] as String?,
      issueDate: r['issue_date'] != null
          ? DateTime.tryParse(r['issue_date'] as String)
          : null,
      expiryDate: r['expiry_date'] != null
          ? DateTime.tryParse(r['expiry_date'] as String)
          : null,
      status: _statusFromString(r['status'] as String?),
      filePath: r['file_url'] as String?,
      confidenceScore: (r['confidence_score'] as num?)?.toDouble(),
      isVerified: r['is_verified'] as bool? ?? false,
      createdAt: DateTime.parse(r['created_at'] as String),
      updatedAt: DateTime.parse(r['updated_at'] as String),
      notes: r['notes'] as String?,
    );
  }

  DocumentCategory _categoryFromString(String? s) {
    return DocumentCategory.values.firstWhere(
      (e) => e.name == s,
      orElse: () => DocumentCategory.identity,
    );
  }

  DocumentStatus _statusFromString(String? s) {
    return DocumentStatus.values.firstWhere(
      (e) => e.name == s,
      orElse: () => DocumentStatus.safe,
    );
  }
}
