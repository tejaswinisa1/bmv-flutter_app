import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/errors/app_error.dart';
import '../core/utils/file_validator.dart';
import '../theme/app_theme.dart';

class UploadScreen extends ConsumerStatefulWidget {
  final void Function(File file, String source) onFileSelected;
  const UploadScreen({super.key, required this.onFileSelected});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  bool _loading = false;
  String? _errorMessage;

  Future<void> _pickCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      _showError('Camera permission denied. Please enable it in Settings.');
      return;
    }
    setState(() => _loading = true);
    try {
      final xf = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        maxWidth: 2048,
      );
      if (xf == null) return;
      final file = File(xf.path);
      final size = await file.length();
      FileValidator.validate(path: xf.path, sizeBytes: size);
      widget.onFileSelected(file, 'camera');
    } on AppError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Could not open camera: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickGallery() async {
    setState(() => _loading = true);
    try {
      final xf = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2048,
      );
      if (xf == null) return;
      final file = File(xf.path);
      final size = await file.length();
      FileValidator.validate(path: xf.path, sizeBytes: size);
      widget.onFileSelected(file, 'gallery');
    } on AppError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Could not open gallery: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPdf() async {
    setState(() => _loading = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;
      final pf = result.files.first;
      if (pf.path == null) throw const StorageError('Could not access file');
      final file = File(pf.path!);
      final size = pf.size;
      FileValidator.validate(path: pf.path!, sizeBytes: size);
      widget.onFileSelected(file, 'pdf');
    } on AppError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Could not pick file: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    setState(() => _errorMessage = msg);
    Future.delayed(const Duration(seconds: 4),
        () { if (mounted) setState(() => _errorMessage = null); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Document')),
      body: _loading
          ? const _ProcessingView(message: 'Preparing your document...')
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Add a document',
                        style: AppTextStyles.displayMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Your document will be scanned and stored securely.',
                      style: AppTextStyles.bodyLarge
                          .copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _UploadOption(
                      emoji: '📷',
                      title: 'Scan with camera',
                      subtitle: 'Point camera at any document',
                      color: AppColors.primary,
                      onTap: _pickCamera,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _UploadOption(
                      emoji: '🖼️',
                      title: 'Upload from gallery',
                      subtitle: 'Choose an existing photo',
                      color: AppColors.categoryEducation,
                      onTap: _pickGallery,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _UploadOption(
                      emoji: '📄',
                      title: 'Upload PDF',
                      subtitle: 'Choose a PDF from storage',
                      color: AppColors.danger,
                      onTap: _pickPdf,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.danger, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_errorMessage!,
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: AppColors.danger)),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Max 10MB. JPG, PNG, PDF supported.\n'
                              'AI reads and extracts fields automatically.',
                              style: AppTextStyles.bodySmall
                                  .copyWith(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ProcessingView extends StatelessWidget {
  final String message;
  const _ProcessingView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🤖', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppSpacing.lg),
            Text(message,
                style: AppTextStyles.headlineMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xl),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _UploadOption extends StatelessWidget {
  final String emoji, title, subtitle;
  final Color color;
  final VoidCallback onTap;

  const _UploadOption({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                  child: Text(emoji,
                      style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.titleMedium),
                  Text(subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 16, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
