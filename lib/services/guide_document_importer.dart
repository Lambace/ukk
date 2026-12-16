import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../models/guide.dart';

class GuideDocumentImporter {
  static List<GuideSection> parseDocx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final documentFile = archive.findFile('word/document.xml');
    if (documentFile == null) {
      throw const FormatException('File DOCX tidak berisi dokumen Word.');
    }

    final document = XmlDocument.parse(
      utf8.decode(documentFile.content as List<int>),
    );
    final paragraphs = <_GuideParagraph>[];
    for (final paragraph in document.findAllElements('w:p')) {
      final styleElement = paragraph.descendants
          .whereType<XmlElement>()
          .where((element) => element.name.local == 'pStyle')
          .firstOrNull;
      final style = styleElement?.attributes
          .where((attribute) => attribute.name.local == 'val')
          .firstOrNull
          ?.value;
      final text = StringBuffer();
      void collectText(XmlNode node) {
        if (node is XmlElement) {
          switch (node.name.local) {
            case 't':
              text.write(node.innerText);
              break;
            case 'br':
            case 'cr':
              text.write('\n');
              break;
            case 'tab':
              text.write(' ');
              break;
            default:
              for (final child in node.children) {
                collectText(child);
              }
              break;
          }
        }
      }

      collectText(paragraph);
      for (final line in text.toString().split('\n')) {
        final normalized = line.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (normalized.isNotEmpty) {
          paragraphs.add(_GuideParagraph(text: normalized, style: style));
        }
      }
    }
    return _sectionsFromParagraphs(paragraphs);
  }

  static List<GuideSection> parseText(String text) => _sectionsFromParagraphs(
    text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => _GuideParagraph(text: line))
        .toList(),
  );

  static List<GuideSection> _sectionsFromParagraphs(
    List<_GuideParagraph> paragraphs,
  ) {
    if (paragraphs.isEmpty) {
      throw const FormatException('Tidak ada teks panduan yang bisa diimpor.');
    }

    final sections = <GuideSection>[];
    String? title;
    final body = <String>[];

    void addSection() {
      if (title == null || body.isEmpty) return;
      sections.add(GuideSection(judul: title, isi: body.join('\n')));
      body.clear();
    }

    for (final paragraph in paragraphs) {
      if (_isHeading(paragraph)) {
        addSection();
        title = _cleanHeading(paragraph.text);
      } else {
        title ??= 'Langkah ${sections.length + 1}';
        body.add(paragraph.text);
      }
    }
    addSection();

    if (sections.isEmpty) {
      sections.add(
        GuideSection(
          judul: 'Langkah kerja',
          isi: paragraphs.map((paragraph) => paragraph.text).join('\n'),
        ),
      );
    }
    return sections;
  }

  static bool _isHeading(_GuideParagraph paragraph) {
    final text = paragraph.text;
    final style = paragraph.style?.toLowerCase() ?? '';
    if (style.startsWith('heading') ||
        style == 'title' ||
        style == 'subtitle') {
      return true;
    }
    if (RegExp(r'^[a-zA-Z]\s*[.)]\s+').hasMatch(text)) return true;

    final letters = text.replaceAll(RegExp(r'[^A-Za-z]'), '');
    return letters.isNotEmpty &&
        letters == letters.toUpperCase() &&
        text.length <= 100;
  }

  static String _cleanHeading(String heading) =>
      heading.replaceFirst(RegExp(r'^[a-zA-Z]\s*[.)]\s+'), '').trim();
}

class _GuideParagraph {
  final String text;
  final String? style;

  const _GuideParagraph({required this.text, this.style});
}
