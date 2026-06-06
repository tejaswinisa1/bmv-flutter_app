import 'package:flutter_test/flutter_test.dart';
import 'package:bharat_memory_vault/services/intelligence/document_intelligence_service.dart';
import 'package:bharat_memory_vault/models/document_model.dart';

void main() {
  late DocumentIntelligenceService service;

  setUp(() => service = DocumentIntelligenceService());

  // ── classifyDocument ──────────────────────────────────────────────────────

  group('classifyDocument', () {
    test('identifies Aadhaar card', () {
      const text = 'UNIQUE IDENTIFICATION AUTHORITY OF INDIA AADHAAR 1234 5678 9012';
      expect(service.classifyDocument(text), 'Aadhaar Card');
    });

    test('identifies PAN card', () {
      const text = 'INCOME TAX DEPARTMENT PERMANENT ACCOUNT NUMBER PAN ABCDE1234F';
      expect(service.classifyDocument(text), 'PAN Card');
    });

    test('identifies Passport', () {
      const text = 'PASSPORT REPUBLIC OF INDIA SURNAME KUMAR GIVEN NAME RAVI';
      expect(service.classifyDocument(text), 'Passport');
    });

    test('identifies Driving License', () {
      const text = 'DRIVING LICENCE MOTOR VEHICLES ACT KARNATAKA';
      expect(service.classifyDocument(text), 'Driving License');
    });

    test('identifies Health Insurance', () {
      const text = 'HEALTH INSURANCE POLICY HDFC ERGO HOSPITALISATION MEDICLAIM';
      expect(service.classifyDocument(text), 'Health Insurance');
    });

    test('identifies Electricity Bill', () {
      const text = 'BESCOM ELECTRICITY BILL UNITS CONSUMED 245 AMOUNT PAYABLE';
      expect(service.classifyDocument(text), 'Electricity Bill');
    });

    test('identifies Lab Report', () {
      const text = 'CLINICAL LABORATORY BLOOD TEST CBC HAEMOGLOBIN HB 13.5 g/dL';
      expect(service.classifyDocument(text), 'Lab Report');
    });

    test('identifies Marksheet', () {
      const text = 'CBSE CENTRAL BOARD SECONDARY EDUCATION MARK SHEET CLASS 10';
      expect(service.classifyDocument(text), 'Marksheet');
    });

    test('returns generic for unknown document', () {
      const text = 'Some random unrecognised text with no patterns';
      expect(service.classifyDocument(text), 'Document');
    });
  });

  // ── suggestCategory ───────────────────────────────────────────────────────

  group('suggestCategory', () {
    test('Aadhaar Card → identity', () {
      expect(service.suggestCategory('Aadhaar Card'), DocumentCategory.identity);
    });

    test('Health Insurance → insurance', () {
      expect(service.suggestCategory('Health Insurance'), DocumentCategory.insurance);
    });

    test('Lab Report → medical', () {
      expect(service.suggestCategory('Lab Report'), DocumentCategory.medical);
    });

    test('Marksheet → education', () {
      expect(service.suggestCategory('Marksheet'), DocumentCategory.education);
    });

    test('ITR Acknowledgement → finance', () {
      expect(service.suggestCategory('ITR Acknowledgement'), DocumentCategory.finance);
    });

    test('Electricity Bill → bills', () {
      expect(service.suggestCategory('Electricity Bill'), DocumentCategory.bills);
    });

    test('Property Registration Deed → property', () {
      expect(service.suggestCategory('Property Registration Deed'), DocumentCategory.property);
    });

    test('Warranty Card → legal', () {
      expect(service.suggestCategory('Warranty Card'), DocumentCategory.legal);
    });
  });

  // ── detectDocumentNumber ──────────────────────────────────────────────────

  group('detectDocumentNumber', () {
    test('extracts Aadhaar 12-digit number', () {
      const text = 'Your Aadhaar number is 1234 5678 9012';
      final num = service.detectDocumentNumber(text, 'Aadhaar Card');
      expect(num, '1234 5678 9012');
    });

    test('extracts PAN format', () {
      const text = 'PAN: ABCDE1234F issued by Income Tax Department';
      final num = service.detectDocumentNumber(text, 'PAN Card');
      expect(num, 'ABCDE1234F');
    });

    test('extracts passport number', () {
      const text = 'Passport No. Z4829401 Republic of India';
      final num = service.detectDocumentNumber(text, 'Passport');
      expect(num, isNotNull);
    });

    test('returns null when no number found', () {
      // Only short words — nothing long enough to be a document number (min 5 chars)
      const text = 'This text has no ID or tag or ref at all';
      final num = service.detectDocumentNumber(text, 'Document');
      expect(num, isNull);
    });
  });

  // ── detectExpiryDate ──────────────────────────────────────────────────────

  group('detectExpiryDate', () {
    test('detects expiry with VALID TILL label', () {
      const text = 'Valid Till: 31/12/2028';
      final date = service.detectExpiryDate(text);
      expect(date, isNotNull);
      expect(date!.year, 2028);
      expect(date.month, 12);
      expect(date.day, 31);
    });

    test('detects EXPIRY DATE label', () {
      const text = 'EXPIRY DATE: 15-06-2026';
      final date = service.detectExpiryDate(text);
      expect(date, isNotNull);
      expect(date!.year, 2026);
    });

    test('detects RENEWAL DATE label', () {
      const text = 'Renewal Date 01/01/2025';
      final date = service.detectExpiryDate(text);
      expect(date, isNotNull);
    });

    test('returns null when no expiry found', () {
      const text = 'This document has no expiry information';
      final date = service.detectExpiryDate(text);
      expect(date, isNull);
    });
  });

  // ── detectHolderName ─────────────────────────────────────────────────────

  group('detectHolderName', () {
    test('extracts name from Name: label', () {
      const text = 'Name: Ravi Kumar\nDate of Birth: 01/01/1982';
      final name = service.detectHolderName(text);
      expect(name, isNotNull);
    });

    test('returns null when no name found', () {
      // All-caps text won't trigger name detection — just numbers
      const text = '1234567890 999888777 123456';
      final name = service.detectHolderName(text);
      expect(name, isNull);
    });
  });

  // ── calculateConfidenceScore ──────────────────────────────────────────────

  group('calculateConfidenceScore', () {
    test('higher confidence when type identified + number + date', () {
      const text = 'AADHAAR 1234 5678 9012 Name: Ravi Kumar Valid Till 31/12/2028';
      final score = service.calculateConfidenceScore(text, 'Aadhaar Card');
      expect(score, greaterThan(0.5));
    });

    test('lower confidence for generic document', () {
      const text = 'Some random text without any recognisable fields';
      final score = service.calculateConfidenceScore(text, 'Document');
      expect(score, lessThanOrEqualTo(0.6));
    });

    test('score is between 0.0 and 1.0', () {
      final score = service.calculateConfidenceScore('any text', 'Document');
      expect(score, inInclusiveRange(0.0, 1.0));
    });
  });

  // ── analyze (integration) ─────────────────────────────────────────────────

  group('analyze', () {
    test('full analysis of Aadhaar text', () {
      const text = '''
UNIQUE IDENTIFICATION AUTHORITY OF INDIA
Name: Ravi Kumar
Date of Birth: 15/08/1982
Gender: Male
1234 5678 9012
''';
      final result = service.analyze(text);
      expect(result.documentType, 'Aadhaar Card');
      expect(result.category, DocumentCategory.identity);
      expect(result.holderName, isNotNull);
      expect(result.documentNumber, isNotNull);
      expect(result.confidenceScore, greaterThan(0.7));
    });

    test('full analysis of insurance text', () {
      const text = '''
HEALTH INSURANCE POLICY
Policy No: HDFC-2024-88231
Insured: Lakshmi Kumar
Sum Insured: Rs. 500000
Renewal Date: 17/06/2025
''';
      final result = service.analyze(text);
      expect(result.category, DocumentCategory.insurance);
      expect(result.expiryDate, isNotNull);
      expect(result.documentNumber, isNotNull);
    });
  });
}
