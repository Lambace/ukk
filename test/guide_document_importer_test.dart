import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mydocs_app/services/guide_document_importer.dart';

void main() {
  test('converts DOCX headings and paragraphs into guide steps', () {
    const xml = '''
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:t>RESET MIKROTIK</w:t></w:r></w:p>
    <w:p><w:r><w:t>System - Reset Configuration</w:t></w:r><w:r><w:br/><w:t>Confirm Reset.</w:t></w:r></w:p>
    <w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:t>KONFIGURASI IDENTITY</w:t></w:r></w:p>
    <w:p><w:r><w:t>System - Identity - Set Name.</w:t></w:r></w:p>
  </w:body>
</w:document>
''';
    final content = utf8.encode(xml);
    final archive = Archive()
      ..addFile(ArchiveFile('word/document.xml', content.length, content));
    final bytes = ZipEncoder().encode(archive)!;

    final sections = GuideDocumentImporter.parseDocx(Uint8List.fromList(bytes));

    expect(sections, hasLength(2));
    expect(sections[0].judul, 'RESET MIKROTIK');
    expect(sections[0].isi, 'System - Reset Configuration\nConfirm Reset.');
    expect(sections[1].judul, 'KONFIGURASI IDENTITY');
    expect(sections[1].isi, 'System - Identity - Set Name.');
  });

  test('groups plain-text steps under automatic headings', () {
    final sections = GuideDocumentImporter.parseText(
      'PERSIAPAN\nSiapkan router.\na. Atur alamat IP\nBuka menu IP Addresses.',
    );

    expect(sections, hasLength(2));
    expect(sections.first.judul, 'PERSIAPAN');
    expect(sections.last.judul, 'Atur alamat IP');
  });
}
