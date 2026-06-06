// Document Intelligence Service — rule-based extraction + classification
// Runs entirely on-device. No LLM needed for basic extraction.
// TODO: Enhance with Gemini Edge Function for richer extraction.

import '../../models/document_model.dart';

class ExtractionResult {
  final String documentType;
  final DocumentCategory category;
  final String? holderName;
  final String? documentNumber;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final double confidenceScore;
  final Map<String, dynamic> metadata;
  final String summary;

  const ExtractionResult({
    required this.documentType,
    required this.category,
    this.holderName,
    this.documentNumber,
    this.issueDate,
    this.expiryDate,
    required this.confidenceScore,
    required this.metadata,
    required this.summary,
  });
}

class DocumentIntelligenceService {
  // ─── Main Entry Point ────────────────────────────────────────────────────────

  ExtractionResult analyze(String rawText) {
    final text = rawText.toUpperCase();
    final type = classifyDocument(text);
    final category = suggestCategory(type);
    final holder = detectHolderName(rawText);
    final number = detectDocumentNumber(rawText, type);
    final expiry = detectExpiryDate(rawText);
    final issue = detectIssueDate(rawText);
    final meta = extractMetadata(rawText, type);
    final confidence = calculateConfidenceScore(rawText, type);
    final summary = generateSummary(
        type: type,
        holder: holder,
        number: number,
        expiry: expiry,
        category: category);

    return ExtractionResult(
      documentType: type,
      category: category,
      holderName: holder,
      documentNumber: number,
      issueDate: issue,
      expiryDate: expiry,
      confidenceScore: confidence,
      metadata: meta,
      summary: summary,
    );
  }

  // ─── 1. Classify Document ────────────────────────────────────────────────────

  String classifyDocument(String upperText) {
    // Identity
    if (upperText.contains('AADHAAR') ||
        upperText.contains('UIDAI') ||
        upperText.contains('UNIQUE IDENTIFICATION')) {
      return 'Aadhaar Card';
    }
    if (upperText.contains('PERMANENT ACCOUNT') ||
        upperText.contains('INCOME TAX') && upperText.contains('PAN')) {
      return 'PAN Card';
    }
    if (upperText.contains('PASSPORT') ||
        upperText.contains('REPUBLIC OF INDIA') &&
            upperText.contains('SURNAME')) {
      return 'Passport';
    }
    if (upperText.contains('DRIVING LICENCE') ||
        upperText.contains('DRIVING LICENSE') ||
        upperText.contains('MOTOR VEHICLES')) {
      return 'Driving License';
    }
    if (upperText.contains('VOTER') || upperText.contains('ELECTION')) {
      return 'Voter ID';
    }
    if (upperText.contains('BIRTH CERTIFICATE') ||
        upperText.contains('REGISTRATION OF BIRTHS')) {
      return 'Birth Certificate';
    }

    // Insurance
    if (upperText.contains('HEALTH INSURANCE') ||
        upperText.contains('MEDICLAIM') ||
        upperText.contains('HOSPITALISATION')) {
      return 'Health Insurance';
    }
    if (upperText.contains('LIFE INSURANCE') ||
        upperText.contains('LIC') ||
        upperText.contains('TERM PLAN')) {
      return 'Life Insurance';
    }
    if (upperText.contains('VEHICLE INSURANCE') ||
        upperText.contains('MOTOR INSURANCE') ||
        upperText.contains('AUTOMOBILE')) {
      return 'Vehicle Insurance';
    }
    if (upperText.contains('INSURANCE POLICY') ||
        upperText.contains('POLICY NUMBER')) {
      return 'Insurance Policy';
    }

    // Medical
    if (upperText.contains('PRESCRIPTION') ||
        upperText.contains('TABLET') ||
        upperText.contains('CAPSULE') ||
        upperText.contains('MG') && upperText.contains('DR')) {
      return 'Medical Prescription';
    }
    if (upperText.contains('LABORATORY') ||
        upperText.contains('BLOOD TEST') ||
        upperText.contains('HB') ||
        upperText.contains('HAEMOGLOBIN') ||
        upperText.contains('CBC')) {
      return 'Lab Report';
    }
    if (upperText.contains('DISCHARGE SUMMARY') ||
        upperText.contains('HOSPITAL DISCHARGE')) {
      return 'Discharge Summary';
    }
    if (upperText.contains('MEDICAL') && upperText.contains('REPORT')) {
      return 'Medical Report';
    }

    // Education
    if (upperText.contains('MARKSHEET') ||
        upperText.contains('MARK SHEET') ||
        upperText.contains('GRADE REPORT') ||
        upperText.contains('CBSE') ||
        upperText.contains('ICSE')) {
      return 'Marksheet';
    }
    if (upperText.contains('DEGREE') ||
        upperText.contains('BACHELOR') ||
        upperText.contains('MASTER OF') ||
        upperText.contains('UNIVERSITY')) {
      return 'Degree Certificate';
    }
    if (upperText.contains('BONAFIDE') ||
        upperText.contains('SCHOOL CERTIFICATE')) {
      return 'School Certificate';
    }
    if (upperText.contains('SCHOLARSHIP')) return 'Scholarship Certificate';

    // Property
    if (upperText.contains('SALE DEED') ||
        upperText.contains('PROPERTY') && upperText.contains('REGISTERED')) {
      return 'Property Registration Deed';
    }
    if (upperText.contains('LAND RECORD') ||
        upperText.contains('KHATA') ||
        upperText.contains('PATTA')) {
      return 'Land Document';
    }

    // Finance
    if (upperText.contains('INCOME TAX RETURN') ||
        upperText.contains('ITR') ||
        upperText.contains('ACKNOWLEDGEMENT') &&
            upperText.contains('INCOME TAX')) {
      return 'ITR Acknowledgement';
    }
    if (upperText.contains('FORM 16') || upperText.contains('SALARY CERTIFICATE')) {
      return 'Form 16';
    }
    if (upperText.contains('BANK STATEMENT') ||
        upperText.contains('ACCOUNT STATEMENT')) {
      return 'Bank Statement';
    }
    if (upperText.contains('FIXED DEPOSIT') || upperText.contains('FD RECEIPT')) {
      return 'Fixed Deposit';
    }
    if (upperText.contains('MUTUAL FUND') ||
        upperText.contains('NAV') ||
        upperText.contains('FOLIO')) {
      return 'Mutual Fund Statement';
    }

    // Bills
    if (upperText.contains('ELECTRICITY') ||
        upperText.contains('BESCOM') ||
        upperText.contains('MSEDCL') ||
        upperText.contains('UNITS CONSUMED')) {
      return 'Electricity Bill';
    }
    if (upperText.contains('WATER BILL') ||
        upperText.contains('BWSSB') ||
        upperText.contains('WATER CHARGES')) {
      return 'Water Bill';
    }
    if (upperText.contains('GAS BILL') ||
        upperText.contains('LPG') ||
        upperText.contains('HP GAS') ||
        upperText.contains('INDANE')) {
      return 'Gas Bill';
    }
    if (upperText.contains('INTERNET') ||
        upperText.contains('BROADBAND') ||
        upperText.contains('JIO') ||
        upperText.contains('AIRTEL')) {
      return 'Internet/Phone Bill';
    }

    // Legal
    if (upperText.contains('WILL') &&
        (upperText.contains('TESTATOR') || upperText.contains('EXECUTOR'))) {
      return 'Will/Testament';
    }
    if (upperText.contains('WARRANTY') && upperText.contains('CARD')) {
      return 'Warranty Card';
    }
    if (upperText.contains('RENT AGREEMENT') ||
        upperText.contains('LEASE AGREEMENT') ||
        upperText.contains('TENANCY')) {
      return 'Rental Agreement';
    }
    if (upperText.contains('PROPERTY TAX') ||
        upperText.contains('BBMP') ||
        upperText.contains('MUNICIPAL TAX')) {
      return 'Property Tax Receipt';
    }

    return 'Document';
  }

  // ─── 2. Suggest Category ─────────────────────────────────────────────────────

  DocumentCategory suggestCategory(String documentType) {
    const identityTypes = {
      'Aadhaar Card', 'PAN Card', 'Passport', 'Driving License',
      'Voter ID', 'Birth Certificate'
    };
    const insuranceTypes = {
      'Health Insurance', 'Life Insurance', 'Vehicle Insurance',
      'Insurance Policy'
    };
    const medicalTypes = {
      'Medical Prescription', 'Lab Report', 'Discharge Summary',
      'Medical Report'
    };
    const educationTypes = {
      'Marksheet', 'Degree Certificate', 'School Certificate',
      'Scholarship Certificate'
    };
    const propertyTypes = {
      'Property Registration Deed', 'Land Document'
    };
    const financeTypes = {
      'ITR Acknowledgement', 'Form 16', 'Bank Statement',
      'Fixed Deposit', 'Mutual Fund Statement'
    };
    const billsTypes = {
      'Electricity Bill', 'Water Bill', 'Gas Bill', 'Internet/Phone Bill'
    };
    const legalTypes = {
      'Will/Testament', 'Warranty Card', 'Rental Agreement',
      'Property Tax Receipt'
    };

    if (identityTypes.contains(documentType)) return DocumentCategory.identity;
    if (insuranceTypes.contains(documentType)) return DocumentCategory.insurance;
    if (medicalTypes.contains(documentType)) return DocumentCategory.medical;
    if (educationTypes.contains(documentType)) return DocumentCategory.education;
    if (propertyTypes.contains(documentType)) return DocumentCategory.property;
    if (financeTypes.contains(documentType)) return DocumentCategory.finance;
    if (billsTypes.contains(documentType)) return DocumentCategory.bills;
    if (legalTypes.contains(documentType)) return DocumentCategory.legal;
    return DocumentCategory.identity;
  }

  // ─── 3. Detect Holder Name ───────────────────────────────────────────────────

  String? detectHolderName(String text) {
    // Patterns: "Name: Ravi Kumar", "S/O ...", after "ISSUED TO"
    final patterns = [
      RegExp(r'(?:Name|NAME|Holder|HOLDER)[:\s]+([A-Z][a-z]+(?: [A-Z][a-z]+)+)'),
      RegExp(r'(?:S/O|D/O|W/O|C/O)[:\s]+([A-Z][a-z]+(?: [A-Z][a-z]+)*)'),
      RegExp(r'(?:To,?\s*)([A-Z][a-z]+(?: [A-Z][a-z]+)+)'),
      RegExp(r'([A-Z]{2,}(?: [A-Z]{2,})+)'), // ALL CAPS name fallback
    ];
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m != null) {
        final name = m.group(1)?.trim();
        if (name != null && name.length > 3 && name.length < 60) return name;
      }
    }
    return null;
  }

  // ─── 4. Detect Document Number ───────────────────────────────────────────────

  String? detectDocumentNumber(String text, String documentType) {
    // Type-specific patterns first
    if (documentType == 'Aadhaar Card') {
      final m = RegExp(r'\b(\d{4}\s\d{4}\s\d{4})\b').firstMatch(text);
      if (m != null) return m.group(1);
    }
    if (documentType == 'PAN Card') {
      final m = RegExp(r'\b([A-Z]{5}[0-9]{4}[A-Z])\b').firstMatch(text);
      if (m != null) return m.group(1);
    }
    if (documentType == 'Passport') {
      final m =
          RegExp(r'\b([A-Z][0-9]{7})\b').firstMatch(text.toUpperCase());
      if (m != null) return m.group(1);
    }
    if (documentType.contains('Insurance')) {
      final m =
          RegExp(r'(?:Policy No|Policy Number)[.:\s]+([A-Z0-9\-/]+)',
                  caseSensitive: false)
              .firstMatch(text);
      if (m != null) return m.group(1)?.trim();
    }

    // Generic: labeled number patterns
    final labeled = RegExp(
            r'(?:No|Number|Num|ID|Code|Ref)[.:\s#]+([A-Z0-9\-/]{5,20})',
            caseSensitive: false)
        .firstMatch(text);
    if (labeled != null) return labeled.group(1)?.trim();

    return null;
  }

  // ─── 5. Detect Expiry Date ───────────────────────────────────────────────────

  DateTime? detectExpiryDate(String text) {
    final upperText = text.toUpperCase();
    // Look for "expiry", "valid till/until/upto", "renewal date", "due date"
    final labeled = RegExp(
      r'(?:EXPIRY|EXPIRY DATE|VALID TILL|VALID UNTIL|VALID UPTO|RENEWAL DATE|'
      r'RENEWAL|DUE DATE|RENEW BY|RENEW ON)[:\s]+(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4})',
    ).firstMatch(upperText);
    if (labeled != null) {
      return _parseDate(labeled.group(1));
    }

    // Month-name patterns: "31 Jan 2026", "Jan 31, 2026"
    final monthNamed = RegExp(
      r'(?:EXPIRY|VALID TILL|VALID UNTIL|VALID UPTO|EXPIRATION)[:\s]+'
      r'(\d{1,2}\s+(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)\w*\.?\s+\d{4})',
    ).firstMatch(upperText);
    if (monthNamed != null) return _parseDateMonthName(monthNamed.group(1));

    return null;
  }

  // ─── 6. Detect Issue Date ────────────────────────────────────────────────────

  DateTime? detectIssueDate(String text) {
    final upperText = text.toUpperCase();
    final labeled = RegExp(
      r'(?:DATE OF ISSUE|ISSUE DATE|ISSUED ON|ISSUED DATE|DATE OF ENROLMENT|'
      r'DATE)[:\s]+(\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4})',
    ).firstMatch(upperText);
    if (labeled != null) return _parseDate(labeled.group(1));
    return null;
  }

  // ─── 7. Extract Metadata (type-specific fields) ──────────────────────────────

  Map<String, dynamic> extractMetadata(String text, String documentType) {
    final meta = <String, dynamic>{};
    if (documentType.contains('Insurance')) {
      final coverage = RegExp(
              r'(?:sum insured|coverage|sum assured)[:\s]+(?:rs\.?\s*|₹\s*)?(\d[\d,]+)',
              caseSensitive: false)
          .firstMatch(text);
      if (coverage != null) meta['coverage'] = coverage.group(1);

      final premium = RegExp(
              r'(?:premium|annual premium)[:\s]+(?:rs\.?\s*|₹\s*)?(\d[\d,]+)',
              caseSensitive: false)
          .firstMatch(text);
      if (premium != null) meta['premium'] = premium.group(1);
    }
    if (documentType == 'Marksheet') {
      final percentage =
          RegExp(r'(\d{1,3}\.?\d*)\s*%').firstMatch(text);
      if (percentage != null) meta['percentage'] = percentage.group(1);
      final classMatch = RegExp(
              r'CLASS\s+(\d{1,2}|[IVX]+|FIRST|SECOND|THIRD)',
              caseSensitive: false)
          .firstMatch(text);
      if (classMatch != null) meta['class'] = classMatch.group(1);
    }
    if (documentType == 'Lab Report') {
      // Extract common test values
      final hb = RegExp(r'(?:HB|HAEMOGLOBIN)[:\s]+([\d.]+)').firstMatch(text);
      if (hb != null) meta['haemoglobin'] = hb.group(1);
      final sugar =
          RegExp(r'(?:BLOOD SUGAR|GLUCOSE|FBS)[:\s]+([\d.]+)').firstMatch(text);
      if (sugar != null) meta['blood_sugar'] = sugar.group(1);
    }
    if (documentType.contains('Bill')) {
      final amount = RegExp(
              r'(?:amount due|total amount|net payable|bill amount)[:\s]+(?:rs\.?\s*|₹\s*)?(\d[\d,]*)',
              caseSensitive: false)
          .firstMatch(text);
      if (amount != null) meta['amount_due'] = amount.group(1);
    }
    return meta;
  }

  // ─── 8. Confidence Score ─────────────────────────────────────────────────────

  double calculateConfidenceScore(String text, String documentType) {
    double score = 0.5;
    // Not generic
    if (documentType != 'Document') score += 0.2;
    // Has a number
    if (detectDocumentNumber(text, documentType) != null) score += 0.1;
    // Has a date
    if (detectExpiryDate(text) != null || detectIssueDate(text) != null) {
      score += 0.1;
    }
    // Has a holder name
    if (detectHolderName(text) != null) score += 0.1;
    return score.clamp(0.0, 1.0);
  }

  // ─── 9. Generate Summary ─────────────────────────────────────────────────────

  String generateSummary({
    required String type,
    String? holder,
    String? number,
    DateTime? expiry,
    required DocumentCategory category,
  }) {
    final parts = <String>[];
    if (holder != null) parts.add('Holder: $holder');
    if (number != null) parts.add('No: $number');
    if (expiry != null) {
      final days = expiry.difference(DateTime.now()).inDays;
      if (days < 0) {
        parts.add('EXPIRED ${(-days)} days ago');
      } else {
        parts.add('Valid for $days more days');
      }
    }
    return '$type${parts.isEmpty ? "" : " · ${parts.join(" · ")}"}';
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────

  DateTime? _parseDate(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(RegExp(r'[\/\-\.]'));
    if (parts.length != 3) return null;
    try {
      int day = int.parse(parts[0]);
      int month = int.parse(parts[1]);
      int year = int.parse(parts[2]);
      if (year < 100) year += 2000;
      if (month > 12) {
        // Could be MM/DD format
        final tmp = day;
        day = month;
        month = tmp;
      }
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseDateMonthName(String? raw) {
    if (raw == null) return null;
    const months = {
      'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4, 'MAY': 5, 'JUN': 6,
      'JUL': 7, 'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12,
    };
    final normalized = raw.trim().toUpperCase();
    final m = RegExp(r'(\d{1,2})\s+(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)\w*\.?\s+(\d{4})')
        .firstMatch(normalized);
    if (m == null) return null;
    try {
      return DateTime(
        int.parse(m.group(3)!),
        months[m.group(2)] ?? 1,
        int.parse(m.group(1)!),
      );
    } catch (_) {
      return null;
    }
  }
}
