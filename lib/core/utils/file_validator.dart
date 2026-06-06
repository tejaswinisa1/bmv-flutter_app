import '../errors/app_error.dart';

class FileValidator {
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  /// Throws [FileSizeError] or [UnsupportedFileError] if invalid
  static void validate({required String path, required int sizeBytes}) {
    final ext = path.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw UnsupportedFileError(
          'File type ".$ext" not supported. Use: ${allowedExtensions.join(", ")}');
    }
    if (sizeBytes > maxFileSizeBytes) {
      final mb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      throw FileSizeError('File is ${mb}MB. Maximum allowed size is 10MB.');
    }
  }

  static bool isPdf(String path) =>
      path.toLowerCase().endsWith('.pdf');

  static bool isImage(String path) {
    final ext = path.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png'].contains(ext);
  }
}
