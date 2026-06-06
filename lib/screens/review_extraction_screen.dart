import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/document_model.dart';
import '../models/family_member_model.dart';
import '../providers/app_providers.dart';
import '../services/ocr/ocr_service.dart';
import '../services/intelligence/document_intelligence_service.dart';
import '../services/intelligence/reminder_engine.dart';
import '../services/supabase/supabase_service.dart';
import '../theme/app_theme.dart';

class ReviewExtractionScreen extends ConsumerStatefulWidget {
  final File file;
  final String source; // 'camera' | 'gallery' | 'pdf'
  final VoidCallback onSaved;

  const ReviewExtractionScreen({
    super.key,
    required this.file,
    required this.source,
    required this.onSaved,
  });

  @override
  ConsumerState<ReviewExtractionScreen> createState() =>
      _ReviewExtractionScreenState();
}

class _ReviewExtractionScreenState
    extends ConsumerState<ReviewExtractionScreen> {
  bool _extracting = true;
  bool _saving = false;
  String? _errorMsg;

  // Extracted + editable fields
  late TextEditingController _titleCtrl;
  late TextEditingController _holderCtrl;
  late TextEditingController _numberCtrl;
  late TextEditingController _notesCtrl;
  DocumentCategory _category = DocumentCategory.identity;
  String? _familyMemberId;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  double _confidence = 0.5;

  final _ocr = OcrService();
  final _intel = DocumentIntelligenceService();

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _holderCtrl = TextEditingController();
    _numberCtrl = TextEditingController();
    _notesCtrl = TextEditingController();
    _runExtraction();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _holderCtrl.dispose();
    _numberCtrl.dispose();
    _notesCtrl.dispose();
    _ocr.dispose();
    super.dispose();
  }

  Future<void> _runExtraction() async {
    try {
      // Step 1: OCR
      final text = await _ocr.extractText(widget.file);

      // Step 2: Classify + extract
      final result = _intel.analyze(text);

      if (!mounted) return;
      setState(() {
        _category = result.category;
        _titleCtrl.text = result.documentType;
        _holderCtrl.text = result.holderName ?? '';
        _numberCtrl.text = result.documentNumber ?? '';
        _issueDate = result.issueDate;
        _expiryDate = result.expiryDate;
        _confidence = result.confidenceScore;

        // Pre-select first family member
        final members = ref.read(familyMembersProvider);
        if (members.isNotEmpty) _familyMemberId = members.first.id;

        _extracting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _extracting = false;
        _errorMsg = 'Extraction failed: $e\nPlease fill in details manually.';
        _titleCtrl.text = 'Untitled Document';
        final members = ref.read(familyMembersProvider);
        if (members.isNotEmpty) _familyMemberId = members.first.id;
      });
    }
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);

    try {
      final members = ref.read(familyMembersProvider);
      final member = members.firstWhere(
        (m) => m.id == _familyMemberId,
        orElse: () => members.first,
      );
      final familyId = ref.read(familyIdProvider);
      final uuid = const Uuid().v4();
      String fileUrl = '';

      // Upload file to Supabase Storage if authenticated
      if (SupabaseService.isAuthenticated && familyId != null) {
        try {
          final repo = ref.read(documentRepoProvider);
          fileUrl = await repo.uploadFile(
              file: widget.file, familyId: familyId);
        } catch (_) {
          // Continue without remote upload in offline/demo mode
        }
      }

      final doc = DocumentModel(
        id: uuid,
        title: _titleCtrl.text.trim(),
        holderName: _holderCtrl.text.trim().isEmpty
            ? member.name
            : _holderCtrl.text.trim(),
        familyMemberId: _familyMemberId ?? members.first.id,
        category: _category,
        documentNumber: _numberCtrl.text.trim().isEmpty
            ? null
            : _numberCtrl.text.trim(),
        issueDate: _issueDate,
        expiryDate: _expiryDate,
        status: DocumentModel.computeStatus(_expiryDate),
        filePath: fileUrl.isEmpty ? widget.file.path : fileUrl,
        confidenceScore: _confidence,
        isVerified: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      // Save locally + to Supabase if online
      await ref.read(documentsProvider.notifier).addDocument(doc);

      // Auto-generate reminder if expiry date found
      final reminder = ReminderEngine.generateFor(doc);
      if (reminder != null) {
        ref.read(remindersProvider.notifier).addReminder(reminder);
      }

      widget.onSaved();
    } catch (e) {
      setState(() {
        _saving = false;
        _errorMsg = 'Save failed: $e';
      });
    }
  }

  Future<void> _pickDate(bool isExpiry) async {
    final init = isExpiry
        ? (_expiryDate ?? DateTime.now().add(const Duration(days: 365)))
        : (_issueDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _issueDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_extracting) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🤖', style: TextStyle(fontSize: 52)),
              SizedBox(height: 16),
              Text('AI is reading your document…',
                  style: AppTextStyles.headlineMedium,
                  textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text(
                'Extracting type, holder name, dates…',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    final members = ref.watch(familyMembersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review & Save'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: _ConfidenceBadge(score: _confidence),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Error banner
            if (_errorMsg != null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: AppColors.warning),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(_errorMsg!,
                            style: AppTextStyles.bodySmall)),
                  ],
                ),
              ),

            // AI info banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'AI extracted these details. Review and edit before saving.',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Document type
            const _FieldLabel('Document title'),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(hintText: 'e.g. Aadhaar Card'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: AppSpacing.md),

            // Category
            const _FieldLabel('Category'),
            DropdownButtonFormField<DocumentCategory>(
              initialValue: _category,
              decoration: const InputDecoration(),
              items: DocumentCategory.values
                  .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text('${c.emoji} ${c.displayName}')))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: AppSpacing.md),

            // Family member
            if (members.isNotEmpty) ...[
              const _FieldLabel('Family member'),
              DropdownButtonFormField<String>(
                initialValue: _familyMemberId,
                decoration: const InputDecoration(),
                items: members
                    .map((m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.relation.emoji} ${m.name}')))
                    .toList(),
                onChanged: (v) => setState(() => _familyMemberId = v),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Holder name
            const _FieldLabel('Holder name'),
            TextField(
              controller: _holderCtrl,
              decoration: const InputDecoration(hintText: 'e.g. Ravi Kumar'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: AppSpacing.md),

            // Document number
            const _FieldLabel('Document number'),
            TextField(
              controller: _numberCtrl,
              decoration:
                  const InputDecoration(hintText: 'e.g. XXXX XXXX 1234'),
            ),
            const SizedBox(height: AppSpacing.md),

            // Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FieldLabel('Issue date'),
                      _DateTile(
                        date: _issueDate,
                        hint: 'Select',
                        onTap: () => _pickDate(false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FieldLabel('Expiry date'),
                      _DateTile(
                        date: _expiryDate,
                        hint: 'No expiry',
                        onTap: () => _pickDate(true),
                        highlightExpiry: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Notes
            const _FieldLabel('Notes (optional)'),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(hintText: 'Any additional info'),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.xl),

            // Save button
            _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Document'),
                  ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: AppTextStyles.labelMedium),
      );
}

class _DateTile extends StatelessWidget {
  final DateTime? date;
  final String hint;
  final VoidCallback onTap;
  final bool highlightExpiry;

  const _DateTile({
    required this.date,
    required this.hint,
    required this.onTap,
    this.highlightExpiry = false,
  });

  @override
  Widget build(BuildContext context) {
    Color? borderColor;
    if (highlightExpiry && date != null) {
      final days = date!.difference(DateTime.now()).inDays;
      if (days < 0) {
        borderColor = AppColors.danger;
      } else if (days <= 30) borderColor = AppColors.warning;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borderColor ?? AppColors.divider),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                date != null
                    ? DateFormat('d MMM yyyy').format(date!)
                    : hint,
                style: date != null
                    ? AppTextStyles.bodyMedium
                        .copyWith(color: borderColor ?? AppColors.textPrimary)
                    : AppTextStyles.bodyMedium,
              ),
            ),
            Icon(Icons.calendar_today_outlined,
                size: 16,
                color: borderColor ?? AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  final double score;
  const _ConfidenceBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100).round();
    final isHigh = score >= 0.8;
    final color = isHigh ? AppColors.safe : AppColors.warning;
    final bg = isHigh ? AppColors.safeLight : AppColors.warningLight;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_outlined, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            isHigh ? 'High confidence ($pct%)' : 'Needs review ($pct%)',
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
