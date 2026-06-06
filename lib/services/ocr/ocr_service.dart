import 'dart:io';
import 'dart:typed_data';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/logger.dart';
class OcrService {
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  Future<String> extractFromImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognized = await _textRecognizer.processImage(inputImage);
      final text = recognized.text.trim();
      appLogger.i('ML Kit OCR: ${text.length} chars from image');
      return text;
    } catch (e) {
      appLogger.e('Image OCR failed', error: e);
      throw OcrError('Image OCR failed: $e');
    }
  }
  Future<String> extractFromPdf(File pdfFile) async {
    try {
      final bytes = await pdfFile.readAsBytes();
      final text = _extractStringsFromPdfBytes(bytes);
      appLogger.i('PDF byte extraction: ${text.length} chars');
      return text;
    } catch (e) {
      appLogger.e('PDF extraction failed', error: e);
      throw OcrError('PDF text extraction failed: $e');
    }
  }
  Future<String> extractText(File file) async {
    final path = file.path.toLowerCase();
    if (path.endsWith('.pdf')) return extractFromPdf(file);
    if (path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png')) {
      return extractFromImage(file);
    }
    throw UnsupportedFileError('Cannot extract text from: $path');
  }
  void dispose() => _textRecognizer.close();
  String _extractStringsFromPdfBytes(Uint8List bytes) {
    final sb = StringBuffer();
    int run = 0;
    for (int i = 0; i < bytes.length; i++) {
      final b = bytes[i];
      if (b >= 32 && b <= 126) {
        sb.writeCharCode(b);
        run++;
      } else {
        if (run >= 4) sb.write(' ');
        run = 0;
      }
    }
    final raw = sb.toString();
    final cleaned = raw
        .replaceAll(RegExp(r'[^\x20-\x7E\n]'), ' ')
        .replaceAll(RegExp(r' {3,}'), '  ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return cleaned;
  }
}
