import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Extracts plain text from uploaded course material so the AI Teacher can
/// actually read it — the same way ChatGPT's file upload works: pull the
/// text out client-side, then hand it to the LLM as context.
///
/// Supported: .pptx, .docx, .xlsx, .pdf, .txt
/// Not supported (returns null with a reason): legacy binary .ppt/.doc/.xls,
/// and images (would need a vision-capable API call, not just text — out of
/// scope here).
class DocumentTextExtractor {
  /// Caps how much extracted text gets sent to the LLM per attachment, so
  /// one huge slide deck doesn't blow past a smaller model's context window
  /// (Groq's free Llama models in particular have limited context).
  static const int _maxCharsPerFile = 6000;

  static Future<ExtractedDocument> extract({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    try {
      switch (ext) {
        case 'pptx':
          return _fromZipXml(
            bytes: bytes,
            fileName: fileName,
            entryPrefix: 'ppt/slides/slide',
            textTagPattern: RegExp(r'<a:t[^>]*>(.*?)</a:t>', dotAll: true),
            sectionLabel: 'Slide',
          );
        case 'docx':
          return _fromDocx(bytes, fileName);
        case 'xlsx':
          return _fromXlsx(bytes, fileName);
        case 'pdf':
          return _fromPdf(bytes, fileName);
        case 'txt':
          return ExtractedDocument(
            fileName: fileName,
            text: _truncate(utf8.decode(bytes, allowMalformed: true)),
            supported: true,
          );
        case 'ppt':
        case 'doc':
        case 'xls':
          return ExtractedDocument(
            fileName: fileName,
            text: null,
            supported: false,
            reason: 'Legacy .$ext format isn\'t supported — please save it as '
                '.${ext}x (Office Open XML) and re-attach.',
          );
        default:
          return ExtractedDocument(
            fileName: fileName,
            text: null,
            supported: false,
            reason: 'This file type can\'t be read as text.',
          );
      }
    } catch (e) {
      return ExtractedDocument(
        fileName: fileName,
        text: null,
        supported: false,
        reason: 'Couldn\'t read this file — it may be corrupted or password '
            'protected.',
      );
    }
  }

  // PPTX: ppt/slides/slide1.xml, slide2.xml, ... each containing <a:t> runs.
  static ExtractedDocument _fromZipXml({
    required Uint8List bytes,
    required String fileName,
    required String entryPrefix,
    required RegExp textTagPattern,
    required String sectionLabel,
  }) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final slideFiles = archive.files
        .where((f) =>
            f.isFile &&
            f.name.startsWith(entryPrefix) &&
            f.name.endsWith('.xml'))
        .toList()
      ..sort((a, b) => _slideNumber(a.name).compareTo(_slideNumber(b.name)));

    if (slideFiles.isEmpty) {
      return ExtractedDocument(
        fileName: fileName,
        text: null,
        supported: false,
        reason: 'No slide content found in this file.',
      );
    }

    final buffer = StringBuffer();
    for (final file in slideFiles) {
      final xml = utf8.decode(file.content as List<int>, allowMalformed: true);
      final matches = textTagPattern.allMatches(xml);
      final slideText =
          matches.map((m) => _decodeXmlEntities(m.group(1) ?? '')).where((t) => t.trim().isNotEmpty).join(' ');
      if (slideText.trim().isNotEmpty) {
        buffer.writeln('$sectionLabel ${_slideNumber(file.name)}: $slideText');
      }
    }

    return ExtractedDocument(
      fileName: fileName,
      text: _truncate(buffer.toString().trim()),
      supported: true,
    );
  }

  // DOCX: word/document.xml — group <w:t> runs by <w:p> paragraph boundaries.
  static ExtractedDocument _fromDocx(Uint8List bytes, String fileName) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final docFile = archive.files
        .where((f) => f.isFile && f.name == 'word/document.xml')
        .cast<ArchiveFile?>()
        .firstWhere((f) => f != null, orElse: () => null);

    if (docFile == null) {
      return ExtractedDocument(
        fileName: fileName,
        text: null,
        supported: false,
        reason: 'No document content found in this file.',
      );
    }

    final xml = utf8.decode(docFile.content as List<int>, allowMalformed: true);
    final paragraphPattern = RegExp(r'<w:p[ >].*?</w:p>', dotAll: true);
    final textPattern = RegExp(r'<w:t[^>]*>(.*?)</w:t>', dotAll: true);

    final buffer = StringBuffer();
    for (final para in paragraphPattern.allMatches(xml)) {
      final paraXml = para.group(0)!;
      final line = textPattern
          .allMatches(paraXml)
          .map((m) => _decodeXmlEntities(m.group(1) ?? ''))
          .join();
      if (line.trim().isNotEmpty) buffer.writeln(line);
    }

    return ExtractedDocument(
      fileName: fileName,
      text: _truncate(buffer.toString().trim()),
      supported: true,
    );
  }

  // XLSX: xl/sharedStrings.xml — flat list of all distinct cell strings.
  // Not a full grid read (no row/column layout), but enough for the AI to
  // work with the sheet's content.
  static ExtractedDocument _fromXlsx(Uint8List bytes, String fileName) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final sharedStrings = archive.files
        .where((f) => f.isFile && f.name == 'xl/sharedStrings.xml')
        .cast<ArchiveFile?>()
        .firstWhere((f) => f != null, orElse: () => null);

    if (sharedStrings == null) {
      return ExtractedDocument(
        fileName: fileName,
        text: null,
        supported: false,
        reason: 'No readable text found in this spreadsheet.',
      );
    }

    final xml =
        utf8.decode(sharedStrings.content as List<int>, allowMalformed: true);
    final textPattern = RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true);
    final cells = textPattern
        .allMatches(xml)
        .map((m) => _decodeXmlEntities(m.group(1) ?? ''))
        .where((t) => t.trim().isNotEmpty)
        .join(' | ');

    return ExtractedDocument(
      fileName: fileName,
      text: _truncate(cells),
      supported: true,
    );
  }

  static ExtractedDocument _fromPdf(Uint8List bytes, String fileName) {
    try {
      final document = PdfDocument(inputBytes: bytes);
      final text = PdfTextExtractor(document).extractText();
      document.dispose();
      return ExtractedDocument(
        fileName: fileName,
        text: _truncate(text.trim()),
        supported: true,
      );
    } catch (e) {
      // Covers corrupt/encrypted PDFs and missing Syncfusion license setup —
      // degrade gracefully instead of crashing the attach flow.
      return ExtractedDocument(
        fileName: fileName,
        text: null,
        supported: false,
        reason: 'Couldn\'t extract text from this PDF (it may be scanned '
            'images rather than real text, or encrypted).',
      );
    }
  }

  static int _slideNumber(String path) {
    final match = RegExp(r'(\d+)\.xml$').firstMatch(path);
    return match != null ? int.parse(match.group(1)!) : 0;
  }

  static String _decodeXmlEntities(String s) {
    return s
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
  }

  static String _truncate(String text) {
    if (text.length <= _maxCharsPerFile) return text;
    return '${text.substring(0, _maxCharsPerFile)}\n[...truncated, file is longer]';
  }
}

class ExtractedDocument {
  final String fileName;
  final String? text;
  final bool supported;
  final String? reason;

  const ExtractedDocument({
    required this.fileName,
    required this.text,
    required this.supported,
    this.reason,
  });
}
