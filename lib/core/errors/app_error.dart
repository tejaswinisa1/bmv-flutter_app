/// Unified error hierarchy for the app
sealed class AppError implements Exception {
  final String message;
  final String? code;
  const AppError(this.message, {this.code});

  @override
  String toString() => 'AppError[$code]: $message';
}

class NetworkError extends AppError {
  const NetworkError([super.message = 'No internet connection'])
      : super(code: 'NETWORK_ERROR');
}

class AuthError extends AppError {
  const AuthError([super.message = 'Authentication failed'])
      : super(code: 'AUTH_ERROR');
}

class StorageError extends AppError {
  const StorageError([super.message = 'Storage operation failed'])
      : super(code: 'STORAGE_ERROR');
}

class OcrError extends AppError {
  const OcrError([super.message = 'OCR extraction failed'])
      : super(code: 'OCR_ERROR');
}

class AiError extends AppError {
  const AiError([super.message = 'AI service unavailable'])
      : super(code: 'AI_ERROR');
}

class ValidationError extends AppError {
  const ValidationError([super.message = 'Validation failed'])
      : super(code: 'VALIDATION_ERROR');
}

class NotFoundError extends AppError {
  const NotFoundError([super.message = 'Resource not found'])
      : super(code: 'NOT_FOUND');
}

class PermissionError extends AppError {
  const PermissionError([super.message = 'Permission denied'])
      : super(code: 'PERMISSION_DENIED');
}

class FileSizeError extends AppError {
  const FileSizeError([super.message = 'File too large (max 10MB)'])
      : super(code: 'FILE_TOO_LARGE');
}

class UnsupportedFileError extends AppError {
  const UnsupportedFileError(
      [super.message = 'Unsupported file type. Use PDF, JPG, or PNG'])
      : super(code: 'UNSUPPORTED_FILE');
}
