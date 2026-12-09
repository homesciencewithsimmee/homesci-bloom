import 'dart:convert';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'question_validation.dart';

class McqBulkParser {
  static final _devanagari = RegExp(r'[\u0900-\u097F]');

  static const String sampleTemplate = '''
Q1. Which cooking method retains maximum water-soluble vitamins?
HI: कौन सी पाक-विधि जल में घुलनशील विटामिनों को अधिकतम सुरक्षित रखती है?
A) Deep frying / डीप फ्राई
B) Steaming / भाप से पकाना
C) Open boiling / खुले में उबालना
D) Roasting / भूनना
Ans: B
Year: UGC NET June 2024 (example only — verify actual session)
Source: [official question paper reference]
Exp: Steaming avoids direct water contact, preserving Vitamin C and B-complex.
व्याख्या: भाप से पकाने में भोजन सीधे पानी के संपर्क में नहीं आता, जिससे विटामिन सुरक्षित रहते हैं।

Q2. Butter is an example of which colloidal system?
HI: मक्खन किस कोलाइडल तंत्र का उदाहरण है?
A) Oil-in-Water emulsion / जल में तेल पायस
B) Water-in-Oil emulsion / तेल में जल पायस
C) Solid foam / ठोस फोम
D) Gel / जेल
Ans: B
Exp: Butter has water droplets dispersed in continuous fat phase.
व्याख्या: मक्खन में वसा के भीतर जल की सूक्ष्म बूँदें फैली होती हैं।
''';

  static const String aiFormatterPrompt = '''
Convert all the MCQs below into this exact bilingual English + Hindi format (keep every question and option):
Q1. [English Question]
HI: [Hindi Translation of Question]
A) [English Option A] / [Hindi Option A]
B) [English Option B] / [Hindi Option B]
C) [English Option C] / [Hindi Option C]
D) [English Option D] / [Hindi Option D]
Ans: [A/B/C/D]
Year: [Verified exam month and year if PYQ; otherwise omit]
Source: [Official question paper / answer-key reference; never invent]
For assertion-reason or matching questions use structured JSON preserving assertion, reason or matchRows and all answer options.
Exp: [Short English Explanation]
व्याख्या: [Short Hindi Explanation]
''';

  /// Extracts clean text from .pdf, .html/.htm, or .txt bytes
  static String extractTextFromBytes(Uint8List bytes, String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) {
      final doc = PdfDocument(inputBytes: bytes);
      try {
        return PdfTextExtractor(doc).extractText();
      } finally {
        doc.dispose();
      }
    }
    final raw = utf8.decode(bytes, allowMalformed: true);
    if (lower.endsWith('.html') || lower.endsWith('.htm')) {
      return _htmlToPlainText(raw);
    }
    return raw;
  }

  static String _htmlToPlainText(String html) {
    var s = html
        .replaceAll(
          RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(
            r'<(br|\/p|\/div|\/li|\/tr|\/h[1-6])[^>]*>',
            caseSensitive: false,
          ),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ');

    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
    return s;
  }

  /// Auto-parses English + Hindi MCQs into interactive Student App question objects
  static List<Map<String, dynamic>> parseBulkMcqs({
    required String rawText,
    required String topicId,
    required bool isPyq,
    String defaultYearTag = '',
    List<String>? rejected,
  }) {
    // Structured JSON retains assertion/reason and matching table fields.
    if (rawText.trimLeft().startsWith('[')) {
      final decoded = jsonDecode(rawText);
      if (decoded is! List) throw const FormatException('Expected JSON question array.');
      final result = <Map<String,dynamic>>[];
      for (final item in decoded) {
        try {
          final row = Map<String,dynamic>.from(item as Map);
          validateQuestion(row);
          if (isPyq && !hasPyqSource(row)) throw const FormatException('PYQ session and source required.');
          row['id'] = '${topicId}_${isPyq ? 'pyq' : 'mock'}_${stableQuestionId({...row, 'id': null})}';
          result.add(row);
        } catch (_) { rejected?.add('Invalid structured question or missing PYQ source.'); }
      }
      return result;
    }
    // Normalize lines & split inline A) ... B) ... C) ... D) ... from PDFs
    final normalized = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rawLines = normalized.split('\n');
    final lines = <String>[];

    for (final rawLine in rawLines) {
      var line = rawLine.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty) continue;
      // Split if multiple options sit on the same line (e.g. "A) Milk  B) Butter")
      if (RegExp(r'^\(?[Aa][\.\)]').hasMatch(line) &&
          RegExp(r'\s+\(?[Bb][\.\)]').hasMatch(line)) {
        line = line.replaceAllMapped(
          RegExp(r'\s+(?=\(?[B-Db-d][\.\)]\s)'),
          (_) => '\n',
        );
        lines.addAll(line.split('\n').map((e) => e.trim()));
      } else {
        lines.add(line);
      }
    }

    final results = <Map<String, dynamic>>[];

    String qEn = '';
    String qHi = '';
    final optsEn = <String>['', '', '', ''];
    final optsHi = <String>['', '', '', ''];
    int? correctIdx;
    String expEn = '';
    String expHi = '';
    String yearTag = '';
    String sourceReference = '';
    int lastOptIndex = -1;
    bool inExp = false;

    void flushQuestion() {
      if (qEn.isEmpty && qHi.isNotEmpty) qEn = qHi;
      if (qEn.isEmpty) return;
      if (!validChoices(optsEn) || correctIdx == null ||
          RegExp(r'assertion|reason\s*:|match\s+(?:the|list)|list\s*[-–]?\s*(?:I|II|1|2)\b|अभिकथन|सूची', caseSensitive: false).hasMatch(qEn)) {
        rejected?.add('Incomplete question, missing answer or structured format required: $qEn');
        return;
      }
      if (optsHi.any((s) => s.isNotEmpty) && !validChoices(optsHi)) {
        rejected?.add('Incomplete Hindi options: $qEn'); return;
      }
      final finalOptsEn = List<String>.of(optsEn);
      final hasHiOpts = optsHi.every((o) => o.isNotEmpty);

      final obj = <String, dynamic>{
        'type': 'mcq',
        'question': qEn,
        'options': finalOptsEn,
        'correctIndex': correctIdx,
        'explanation':
            expEn,
      };
      if (qHi.isNotEmpty) obj['questionHi'] = qHi;
      if (hasHiOpts) {
        obj['optionsHi'] = List.generate(
          4,
          (i) => optsHi[i],
        );
      }
      if (expHi.isNotEmpty) obj['explanationHi'] = expHi;
      if (isPyq) {
        obj['yearTag'] = yearTag;
        obj['sourceReference'] = sourceReference;
        if (!hasPyqSource(obj)) { rejected?.add('PYQ exam session and source required: $qEn'); return; }
      }
      obj['id'] = '${topicId}_${isPyq ? 'pyq' : 'mock'}_${stableQuestionId(obj)}';
      results.add(obj);
    }

    void resetCurrent() {
      qEn = '';
      qHi = '';
      for (int i = 0; i < 4; i++) {
        optsEn[i] = '';
        optsHi[i] = '';
      }
      correctIdx = null;
      expEn = '';
      expHi = '';
      yearTag = '';
      sourceReference = '';
      lastOptIndex = -1;
      inExp = false;
    }

    final qStartRe = RegExp(
      r'^(?:Q\.?\s*\d+|Question\s*\d+|\d+)\s*[\.\):\-]\s*(.+)$',
      caseSensitive: false,
    );
    final hiQRe = RegExp(
      r'^(?:HI|Hindi|Q_HI|प्रश्न)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final optRe = RegExp(r'^\(?([A-Da-d])\)?[\.\)]\s*(.+)$');
    final optHiRe = RegExp(
      r'^\(?([A-Da-d])\)?\s*(?:_HI|\(HI\)|\(Hindi\))\s*[\.\):]\s*(.+)$',
      caseSensitive: false,
    );
    final ansRe = RegExp(
      r'^(?:Ans|Answer|Correct|Key|उत्तर)\s*[:\.\-]?\s*\(?([A-Da-d1-4])\)?\s*[.]?\s*
      caseSensitive: false,
    );
    final yearRe = RegExp(
      r'^(?:Year|Exam|Session|वर्ष)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expRe = RegExp(
      r'^(?:Exp|Explanation|Solution|Sol)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expHiRe = RegExp(
      r'^(?:Exp_HI|व्याख्या|हल)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );

    for (final line in lines) {
      // 1. Explicit Answer line
      final ansM = ansRe.firstMatch(line);
      if (ansM != null && qEn.isNotEmpty) {
        final token = ansM.group(1)!.toUpperCase();
        if (token == 'A' || token == '1') correctIdx = 0;
        if (token == 'B' || token == '2') correctIdx = 1;
        if (token == 'C' || token == '3') correctIdx = 2;
        if (token == 'D' || token == '4') correctIdx = 3;
        lastOptIndex = -1;
        inExp = false;
        continue;
      }

      final sourceMatch = RegExp(r'^Source\s*:\s*(.+)
      final yrM = yearRe.firstMatch(line);
      if (yrM != null && qEn.isNotEmpty) {
        yearTag = yrM.group(1)!.trim();
        continue;
      }

      // 3. Explanation Hindi / English
      final expHiM = expHiRe.firstMatch(line);
      if (expHiM != null && qEn.isNotEmpty) {
        expHi = expHiM.group(1)!.trim();
        inExp = true;
        continue;
      }
      final expM = expRe.firstMatch(line);
      if (expM != null && qEn.isNotEmpty) {
        final txt = expM.group(1)!.trim();
        if (_devanagari.hasMatch(txt) && expEn.isNotEmpty) {
          expHi = txt;
        } else {
          expEn = txt;
        }
        inExp = true;
        continue;
      }

      // 4. Explicit Hindi Option line (e.g. A_HI: ...)
      final optHiM = optHiRe.firstMatch(line);
      if (optHiM != null && qEn.isNotEmpty) {
        final idx = optHiM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        if (idx >= 0 && idx < 4) optsHi[idx] = optHiM.group(2)!.trim();
        continue;
      }

      // 5. Option A / B / C / D (supports "English / हिंदी" inline split!)
      final optM = optRe.firstMatch(line);
      if (optM != null && (qEn.isNotEmpty || qHi.isNotEmpty)) {
        final idx = optM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        final body = optM.group(2)!.trim();
        if (idx >= 0 && idx < 4) {
          if (body.contains(' / ') && _devanagari.hasMatch(body)) {
            final parts = body.split(' / ');
            optsEn[idx] = parts.first.trim();
            optsHi[idx] = parts.sublist(1).join(' / ').trim();
          } else if (_devanagari.hasMatch(body) && optsEn[idx].isNotEmpty) {
            optsHi[idx] = body;
          } else {
            optsEn[idx] = body;
          }
          lastOptIndex = idx;
          inExp = false;
        }
        continue;
      }

      // 6. Explicit Hindi Question line (HI: ... / प्रश्न: ...)
      final hiQM = hiQRe.firstMatch(line);
      if (hiQM != null && qEn.isNotEmpty) {
        qHi = hiQM.group(1)!.trim();
        continue;
      }

      // 7. New Question Start (Q1. / 1. / Question 1:)
      final qM = qStartRe.firstMatch(line);
      if (qM != null) {
        if (qEn.isNotEmpty) {
          flushQuestion();
          resetCurrent();
        }
        final txt = qM.group(1)!.trim();
        if (_devanagari.hasMatch(txt)) {
          qHi = txt;
          qEn = txt;
        } else {
          qEn = txt;
        }
        continue;
      }

      // 8. Smart continuation lines (Hindi translation right under English question/option/explanation!)
      if (qEn.isNotEmpty) {
        if (inExp) {
          if (_devanagari.hasMatch(line)) {
            expHi = expHi.isEmpty ? line : '$expHi $line';
          } else {
            expEn = expEn.isEmpty ? line : '$expEn $line';
          }
        } else if (lastOptIndex >= 0 && _devanagari.hasMatch(line)) {
          optsHi[lastOptIndex] = '${optsHi[lastOptIndex]} $line'.trim();
        } else if (lastOptIndex >= 0) {
          optsEn[lastOptIndex] = '${optsEn[lastOptIndex]} $line'.trim();
        } else if (lastOptIndex == -1 && _devanagari.hasMatch(line)) {
          qHi = qHi.isEmpty ? line : '$qHi $line';
        } else if (lastOptIndex == -1) {
          qEn = '$qEn $line';
        }
      }
    }

    flushQuestion();
    return results;
  }
}
,
      caseSensitive: false,
    );
    final yearRe = RegExp(
      r'^(?:Year|Exam|Session|वर्ष)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expRe = RegExp(
      r'^(?:Exp|Explanation|Solution|Sol)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expHiRe = RegExp(
      r'^(?:Exp_HI|व्याख्या|हल)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );

    for (final line in lines) {
      // 1. Explicit Answer line
      final ansM = ansRe.firstMatch(line);
      if (ansM != null && qEn.isNotEmpty) {
        final token = ansM.group(1)!.toUpperCase();
        if (token == 'A' || token == '1') correctIdx = 0;
        if (token == 'B' || token == '2') correctIdx = 1;
        if (token == 'C' || token == '3') correctIdx = 2;
        if (token == 'D' || token == '4') correctIdx = 3;
        lastOptIndex = -1;
        inExp = false;
        continue;
      }

      // 2. Year Tag line
      final yrM = yearRe.firstMatch(line);
      if (yrM != null && qEn.isNotEmpty) {
        yearTag = yrM.group(1)!.trim();
        continue;
      }

      // 3. Explanation Hindi / English
      final expHiM = expHiRe.firstMatch(line);
      if (expHiM != null && qEn.isNotEmpty) {
        expHi = expHiM.group(1)!.trim();
        inExp = true;
        continue;
      }
      final expM = expRe.firstMatch(line);
      if (expM != null && qEn.isNotEmpty) {
        final txt = expM.group(1)!.trim();
        if (_devanagari.hasMatch(txt) && expEn.isNotEmpty) {
          expHi = txt;
        } else {
          expEn = txt;
        }
        inExp = true;
        continue;
      }

      // 4. Explicit Hindi Option line (e.g. A_HI: ...)
      final optHiM = optHiRe.firstMatch(line);
      if (optHiM != null && qEn.isNotEmpty) {
        final idx = optHiM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        if (idx >= 0 && idx < 4) optsHi[idx] = optHiM.group(2)!.trim();
        continue;
      }

      // 5. Option A / B / C / D (supports "English / हिंदी" inline split!)
      final optM = optRe.firstMatch(line);
      if (optM != null && (qEn.isNotEmpty || qHi.isNotEmpty)) {
        final idx = optM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        final body = optM.group(2)!.trim();
        if (idx >= 0 && idx < 4) {
          if (body.contains(' / ') && _devanagari.hasMatch(body)) {
            final parts = body.split(' / ');
            optsEn[idx] = parts.first.trim();
            optsHi[idx] = parts.sublist(1).join(' / ').trim();
          } else if (_devanagari.hasMatch(body) && optsEn[idx].isNotEmpty) {
            optsHi[idx] = body;
          } else {
            optsEn[idx] = body;
          }
          lastOptIndex = idx;
          inExp = false;
        }
        continue;
      }

      // 6. Explicit Hindi Question line (HI: ... / प्रश्न: ...)
      final hiQM = hiQRe.firstMatch(line);
      if (hiQM != null && qEn.isNotEmpty) {
        qHi = hiQM.group(1)!.trim();
        continue;
      }

      // 7. New Question Start (Q1. / 1. / Question 1:)
      final qM = qStartRe.firstMatch(line);
      final hasEnoughOpts = optsEn.where((o) => o.isNotEmpty).length >= 2;
      if (qM != null && (qEn.isEmpty || hasEnoughOpts || line.toUpperCase().startsWith('Q'))) {
        if (qEn.isNotEmpty) {
          flushQuestion();
          resetCurrent();
        }
        final txt = qM.group(1)!.trim();
        if (_devanagari.hasMatch(txt)) {
          qHi = txt;
          qEn = txt;
        } else {
          qEn = txt;
        }
        continue;
      }

      // 8. Smart continuation lines (Hindi translation right under English question/option/explanation!)
      if (qEn.isNotEmpty) {
        if (inExp) {
          if (_devanagari.hasMatch(line)) {
            expHi = expHi.isEmpty ? line : '$expHi $line';
          } else {
            expEn = expEn.isEmpty ? line : '$expEn $line';
          }
        } else if (lastOptIndex >= 0 && _devanagari.hasMatch(line)) {
          optsHi[lastOptIndex] = line;
        } else if (lastOptIndex == -1 && _devanagari.hasMatch(line)) {
          qHi = qHi.isEmpty ? line : '$qHi $line';
        } else if (lastOptIndex == -1) {
          qEn = '$qEn $line';
        }
      }
    }

    flushQuestion();
    return results;
  }
}
, caseSensitive: false).firstMatch(line);
      if (sourceMatch != null && qEn.isNotEmpty) { sourceReference = sourceMatch.group(1)!.trim(); continue; }
      if (RegExp(r'^(?:Ans|Answer|Correct|Key|उत्तर)\s*:', caseSensitive: false).hasMatch(line)) { correctIdx = null; continue; }
      // 2. Year Tag line
      final yrM = yearRe.firstMatch(line);
      if (yrM != null && qEn.isNotEmpty) {
        yearTag = yrM.group(1)!.trim();
        continue;
      }

      // 3. Explanation Hindi / English
      final expHiM = expHiRe.firstMatch(line);
      if (expHiM != null && qEn.isNotEmpty) {
        expHi = expHiM.group(1)!.trim();
        inExp = true;
        continue;
      }
      final expM = expRe.firstMatch(line);
      if (expM != null && qEn.isNotEmpty) {
        final txt = expM.group(1)!.trim();
        if (_devanagari.hasMatch(txt) && expEn.isNotEmpty) {
          expHi = txt;
        } else {
          expEn = txt;
        }
        inExp = true;
        continue;
      }

      // 4. Explicit Hindi Option line (e.g. A_HI: ...)
      final optHiM = optHiRe.firstMatch(line);
      if (optHiM != null && qEn.isNotEmpty) {
        final idx = optHiM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        if (idx >= 0 && idx < 4) optsHi[idx] = optHiM.group(2)!.trim();
        continue;
      }

      // 5. Option A / B / C / D (supports "English / हिंदी" inline split!)
      final optM = optRe.firstMatch(line);
      if (optM != null && (qEn.isNotEmpty || qHi.isNotEmpty)) {
        final idx = optM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        final body = optM.group(2)!.trim();
        if (idx >= 0 && idx < 4) {
          if (body.contains(' / ') && _devanagari.hasMatch(body)) {
            final parts = body.split(' / ');
            optsEn[idx] = parts.first.trim();
            optsHi[idx] = parts.sublist(1).join(' / ').trim();
          } else if (_devanagari.hasMatch(body) && optsEn[idx].isNotEmpty) {
            optsHi[idx] = body;
          } else {
            optsEn[idx] = body;
          }
          lastOptIndex = idx;
          inExp = false;
        }
        continue;
      }

      // 6. Explicit Hindi Question line (HI: ... / प्रश्न: ...)
      final hiQM = hiQRe.firstMatch(line);
      if (hiQM != null && qEn.isNotEmpty) {
        qHi = hiQM.group(1)!.trim();
        continue;
      }

      // 7. New Question Start (Q1. / 1. / Question 1:)
      final qM = qStartRe.firstMatch(line);
      final hasEnoughOpts = optsEn.where((o) => o.isNotEmpty).length >= 2;
      if (qM != null && (qEn.isEmpty || hasEnoughOpts || line.toUpperCase().startsWith('Q'))) {
        if (qEn.isNotEmpty) {
          flushQuestion();
          resetCurrent();
        }
        final txt = qM.group(1)!.trim();
        if (_devanagari.hasMatch(txt)) {
          qHi = txt;
          qEn = txt;
        } else {
          qEn = txt;
        }
        continue;
      }

      // 8. Smart continuation lines (Hindi translation right under English question/option/explanation!)
      if (qEn.isNotEmpty) {
        if (inExp) {
          if (_devanagari.hasMatch(line)) {
            expHi = expHi.isEmpty ? line : '$expHi $line';
          } else {
            expEn = expEn.isEmpty ? line : '$expEn $line';
          }
        } else if (lastOptIndex >= 0 && _devanagari.hasMatch(line)) {
          optsHi[lastOptIndex] = line;
        } else if (lastOptIndex == -1 && _devanagari.hasMatch(line)) {
          qHi = qHi.isEmpty ? line : '$qHi $line';
        } else if (lastOptIndex == -1) {
          qEn = '$qEn $line';
        }
      }
    }

    flushQuestion();
    return results;
  }
}
,
      caseSensitive: false,
    );
    final yearRe = RegExp(
      r'^(?:Year|Exam|Session|वर्ष)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expRe = RegExp(
      r'^(?:Exp|Explanation|Solution|Sol)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );
    final expHiRe = RegExp(
      r'^(?:Exp_HI|व्याख्या|हल)\s*[:\.\-]\s*(.+)$',
      caseSensitive: false,
    );

    for (final line in lines) {
      // 1. Explicit Answer line
      final ansM = ansRe.firstMatch(line);
      if (ansM != null && qEn.isNotEmpty) {
        final token = ansM.group(1)!.toUpperCase();
        if (token == 'A' || token == '1') correctIdx = 0;
        if (token == 'B' || token == '2') correctIdx = 1;
        if (token == 'C' || token == '3') correctIdx = 2;
        if (token == 'D' || token == '4') correctIdx = 3;
        lastOptIndex = -1;
        inExp = false;
        continue;
      }

      // 2. Year Tag line
      final yrM = yearRe.firstMatch(line);
      if (yrM != null && qEn.isNotEmpty) {
        yearTag = yrM.group(1)!.trim();
        continue;
      }

      // 3. Explanation Hindi / English
      final expHiM = expHiRe.firstMatch(line);
      if (expHiM != null && qEn.isNotEmpty) {
        expHi = expHiM.group(1)!.trim();
        inExp = true;
        continue;
      }
      final expM = expRe.firstMatch(line);
      if (expM != null && qEn.isNotEmpty) {
        final txt = expM.group(1)!.trim();
        if (_devanagari.hasMatch(txt) && expEn.isNotEmpty) {
          expHi = txt;
        } else {
          expEn = txt;
        }
        inExp = true;
        continue;
      }

      // 4. Explicit Hindi Option line (e.g. A_HI: ...)
      final optHiM = optHiRe.firstMatch(line);
      if (optHiM != null && qEn.isNotEmpty) {
        final idx = optHiM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        if (idx >= 0 && idx < 4) optsHi[idx] = optHiM.group(2)!.trim();
        continue;
      }

      // 5. Option A / B / C / D (supports "English / हिंदी" inline split!)
      final optM = optRe.firstMatch(line);
      if (optM != null && (qEn.isNotEmpty || qHi.isNotEmpty)) {
        final idx = optM.group(1)!.toUpperCase().codeUnitAt(0) - 65;
        final body = optM.group(2)!.trim();
        if (idx >= 0 && idx < 4) {
          if (body.contains(' / ') && _devanagari.hasMatch(body)) {
            final parts = body.split(' / ');
            optsEn[idx] = parts.first.trim();
            optsHi[idx] = parts.sublist(1).join(' / ').trim();
          } else if (_devanagari.hasMatch(body) && optsEn[idx].isNotEmpty) {
            optsHi[idx] = body;
          } else {
            optsEn[idx] = body;
          }
          lastOptIndex = idx;
          inExp = false;
        }
        continue;
      }

      // 6. Explicit Hindi Question line (HI: ... / प्रश्न: ...)
      final hiQM = hiQRe.firstMatch(line);
      if (hiQM != null && qEn.isNotEmpty) {
        qHi = hiQM.group(1)!.trim();
        continue;
      }

      // 7. New Question Start (Q1. / 1. / Question 1:)
      final qM = qStartRe.firstMatch(line);
      final hasEnoughOpts = optsEn.where((o) => o.isNotEmpty).length >= 2;
      if (qM != null && (qEn.isEmpty || hasEnoughOpts || line.toUpperCase().startsWith('Q'))) {
        if (qEn.isNotEmpty) {
          flushQuestion();
          resetCurrent();
        }
        final txt = qM.group(1)!.trim();
        if (_devanagari.hasMatch(txt)) {
          qHi = txt;
          qEn = txt;
        } else {
          qEn = txt;
        }
        continue;
      }

      // 8. Smart continuation lines (Hindi translation right under English question/option/explanation!)
      if (qEn.isNotEmpty) {
        if (inExp) {
          if (_devanagari.hasMatch(line)) {
            expHi = expHi.isEmpty ? line : '$expHi $line';
          } else {
            expEn = expEn.isEmpty ? line : '$expEn $line';
          }
        } else if (lastOptIndex >= 0 && _devanagari.hasMatch(line)) {
          optsHi[lastOptIndex] = line;
        } else if (lastOptIndex == -1 && _devanagari.hasMatch(line)) {
          qHi = qHi.isEmpty ? line : '$qHi $line';
        } else if (lastOptIndex == -1) {
          qEn = '$qEn $line';
        }
      }
    }

    flushQuestion();
    return results;
  }
}
