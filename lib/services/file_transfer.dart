import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

import '../data/inventory_database.dart';
import '../l10n/app_strings.dart';
import '../models/import_models.dart';

class FileTransferService {
  Future<PlatformFile?> pickInventoryFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx', 'docx', 'json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    return result.files.first;
  }

  Future<List<ImportRow>> parseInventoryFile(
    String fileName,
    Uint8List bytes,
  ) async {
    final extension = p.extension(fileName).toLowerCase();
    List<List<String>> matrix;
    if (extension == '.csv') {
      final text = utf8
          .decode(bytes, allowMalformed: true)
          .replaceFirst('\uFEFF', '');
      final firstLine = text.split(RegExp(r'\r?\n')).firstOrNull ?? '';
      final delimiter =
          firstLine.split(';').length > firstLine.split(',').length ? ';' : ',';
      matrix = _decodeCsv(text, delimiter);
    } else if (extension == '.xlsx') {
      final workbook = Excel.decodeBytes(bytes);
      if (workbook.tables.isEmpty) return const [];
      final sheet = workbook.tables.values.first;
      matrix = sheet.rows
          .map(
            (row) => row.map<String>((cell) {
              final value = cell?.value;
              return value is TextCellValue
                  ? value.value.text ?? ''
                  : value?.toString() ?? '';
            }).toList(),
          )
          .toList();
    } else if (extension == '.docx') {
      matrix = _readDocxTable(bytes);
    } else {
      throw FormatException('Unsupported inventory file: $extension');
    }
    return _matrixToRows(matrix);
  }

  String fingerprint(Uint8List bytes) => sha256.convert(bytes).toString();

  Uint8List exportCsv(List<Map<String, Object?>> rows, AppStrings strings) {
    final matrix = _exportMatrix(rows, strings);
    final text = matrix
        .map((row) => row.map(_csvEscape).join(';'))
        .join('\r\n');
    return Uint8List.fromList(utf8.encode('\uFEFF$text'));
  }

  Uint8List exportExcel(List<Map<String, Object?>> rows, AppStrings strings) {
    final workbook = Excel.createExcel();
    final sheet = workbook['Sheet1'];
    for (final row in _exportMatrix(rows, strings)) {
      sheet.appendRow(row.map((value) => TextCellValue(value)).toList());
    }
    final encoded = workbook.encode();
    if (encoded == null) throw StateError('Could not generate Excel workbook.');
    return Uint8List.fromList(encoded);
  }

  Uint8List exportDocx(List<Map<String, Object?>> rows, AppStrings strings) {
    final matrix = _exportMatrix(rows, strings);
    final tableRows = matrix.map((row) {
      final cells = row
          .map(
            (value) =>
                '<w:tc><w:tcPr><w:tcW w:w="2500" w:type="dxa"/></w:tcPr><w:p><w:r><w:t xml:space="preserve">${_xmlEscape(value)}</w:t></w:r></w:p></w:tc>',
          )
          .join();
      return '<w:tr>$cells</w:tr>';
    }).join();
    final documentXml =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>
      <w:p><w:r><w:t>${_xmlEscape(strings.t('app_title'))} — ${DateFormat('dd.MM.yyyy').format(DateTime.now())}</w:t></w:r></w:p>
      <w:tbl><w:tblPr><w:tblW w:w="0" w:type="auto"/><w:tblBorders>
      <w:top w:val="single" w:sz="4"/><w:left w:val="single" w:sz="4"/><w:bottom w:val="single" w:sz="4"/><w:right w:val="single" w:sz="4"/><w:insideH w:val="single" w:sz="4"/><w:insideV w:val="single" w:sz="4"/>
      </w:tblBorders></w:tblPr>$tableRows</w:tbl>
      <w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="720" w:right="720" w:bottom="720" w:left="720"/></w:sectPr>
      </w:body></w:document>''';
    final contentTypes =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
      <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
      <Default Extension="xml" ContentType="application/xml"/>
      <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
      </Types>''';
    const relationships =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
      <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
      </Relationships>''';
    final archive = Archive()
      ..addFile(
        ArchiveFile(
          '[Content_Types].xml',
          utf8.encode(contentTypes).length,
          utf8.encode(contentTypes),
        ),
      )
      ..addFile(
        ArchiveFile(
          '_rels/.rels',
          utf8.encode(relationships).length,
          utf8.encode(relationships),
        ),
      )
      ..addFile(
        ArchiveFile(
          'word/document.xml',
          utf8.encode(documentXml).length,
          utf8.encode(documentXml),
        ),
      );
    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) throw StateError('Could not generate Word document.');
    return Uint8List.fromList(encoded);
  }

  Future<Uint8List> exportPdf(
    List<Map<String, Object?>> rows,
    AppStrings strings,
  ) async {
    final document = pw.Document();
    pw.Font? font;
    try {
      final data = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      font = pw.Font.ttf(data);
    } catch (_) {
      font = null;
    }
    final matrix = _exportMatrix(rows, strings);
    document.addPage(
      pw.MultiPage(
        theme: font == null
            ? null
            : pw.ThemeData.withFont(
                base: font,
                bold: pw.Font.ttf(
                  await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
                ),
              ),
        build: (_) => [
          pw.Text(
            strings.t('app_title'),
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            data: matrix,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  Future<String?> saveBytes(String fileName, Uint8List bytes) async {
    final selectedPath = await FilePicker.platform.saveFile(
      fileName: fileName,
      bytes: bytes,
    );
    if (selectedPath != null) return selectedPath;
    if (Platform.isWindows || Platform.isLinux) return null;
    final directory = await getApplicationDocumentsDirectory();
    final output = File(p.join(directory.path, fileName));
    await output.writeAsBytes(bytes, flush: true);
    return output.path;
  }

  Future<String?> saveBackup(Map<String, Object?> data) async {
    final bytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
    );
    return saveBytes('tools_inventory_backup.json', bytes);
  }

  List<List<String>> _readDocxTable(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    ArchiveFile? documentFile;
    for (final entry in archive.files) {
      if (entry.name == 'word/document.xml') {
        documentFile = entry;
        break;
      }
    }
    if (documentFile == null) {
      throw const FormatException('Word document has no document.xml.');
    }
    final content = documentFile.content;
    final documentBytes = content is Uint8List
        ? content
        : Uint8List.fromList(content as List<int>);
    final document = XmlDocument.parse(
      utf8.decode(documentBytes, allowMalformed: true),
    );
    final tables = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'tbl')
        .toList();
    if (tables.isEmpty) return const [];
    final result = <List<String>>[];
    for (final row in tables.first.childElements.where(
      (element) => element.name.local == 'tr',
    )) {
      final cells = <String>[];
      for (final cell in row.childElements.where(
        (element) => element.name.local == 'tc',
      )) {
        cells.add(
          cell.descendants
              .whereType<XmlElement>()
              .where((element) => element.name.local == 't')
              .map((node) => node.innerText)
              .join(),
        );
      }
      result.add(cells);
    }
    return result;
  }

  List<ImportRow> _matrixToRows(List<List<String>> matrix) {
    final nonEmpty = matrix
        .where((row) => row.any((cell) => cell.trim().isNotEmpty))
        .toList();
    if (nonEmpty.isEmpty) return const [];
    final first = nonEmpty.first.map((value) => _headerKey(value)).toList();
    final nameIndex = _findHeader(first, const [
      'name',
      'tool',
      'toolname',
      'assetname',
      'werkzeug',
      'bezeichnung',
      'instrument',
      'originalname',
      'име',
      'инструмент',
    ]);
    final nameDeIndex = _findHeader(first, const [
      'assetnamede',
      'toolnamede',
      'namede',
      'toolnamegerman',
      'werkzeugnamedeutsch',
      'именаинструментанемски',
    ]);
    final nameBgIndex = _findHeader(first, const [
      'assetnamebg',
      'toolnamebg',
      'namebg',
      'toolnamebulgarian',
      'именаинструментабългарски',
    ]);
    final nameEnIndex = _findHeader(first, const [
      'assetnameen',
      'toolnameen',
      'nameen',
      'toolnameenglish',
      'именаинструментаанглийски',
    ]);
    final typeNameIndex = _findHeader(first, const [
      'tooltype',
      'type',
      'toolkind',
      'werkzeugtyp',
      'werkzeugart',
      'типнаинструмента',
      'тип',
    ]);
    final typeNameDeIndex = _findHeader(first, const [
      'tooltypede',
      'typenamede',
      'tooltypegerman',
      'werkzeugtypdeutsch',
      'типнаинструментанемски',
    ]);
    final typeNameBgIndex = _findHeader(first, const [
      'tooltypebg',
      'typenamebg',
      'tooltypebulgarian',
      'типнаинструментабългарски',
    ]);
    final typeNameEnIndex = _findHeader(first, const [
      'tooltypeen',
      'typenameen',
      'tooltypeenglish',
      'типнаинструментаанглийски',
    ]);
    final quantityIndex = _findHeader(first, const [
      'quantity',
      'qty',
      'count',
      'amount',
      'menge',
      'anzahl',
      'quantitypieces',
      'количество',
      'брой',
    ]);
    final idIndex = _findHeader(first, const [
      'id',
      'assetid',
      'toolid',
      'inventarnummer',
      'ид',
    ]);
    final roomIndex = _findHeader(first, const [
      'room',
      'raum',
      'roomname',
      'помещение',
    ]);
    final buildingIndex = _findHeader(first, const [
      'building',
      'buildingname',
      'buildingtitle',
      'gebäude',
      'gebaeude',
      'gebäudename',
      'gebudename',
      'gebaeudename',
      'сграда',
      'имесграда',
    ]);
    final buildingAddressIndex = _findHeader(first, const [
      'buildingaddress',
      'gebäudeadresse',
      'gebaudeadresse',
      'адреснасграда',
    ]);
    final boxIndex = _findHeader(first, const [
      'box',
      'kiste',
      'boxname',
      'кутия',
    ]);
    final categoryIndex = _findHeader(first, const [
      'category',
      'kategorie',
      'категория',
    ]);
    final unitIndex = _findHeader(first, const [
      'unit',
      'einheit',
      'unitofmeasure',
      'мернаединица',
    ]);
    final hasHeader =
        nameIndex >= 0 ||
        nameDeIndex >= 0 ||
        nameBgIndex >= 0 ||
        nameEnIndex >= 0 ||
        typeNameIndex >= 0 ||
        typeNameDeIndex >= 0 ||
        quantityIndex >= 0 ||
        idIndex >= 0;
    final start = hasHeader ? 1 : 0;
    final result = <ImportRow>[];
    for (var index = start; index < nonEmpty.length; index++) {
      final row = nonEmpty[index];
      final cells = row.map((value) => value.trim()).toList();
      String valueAt(int? cellIndex) =>
          cellIndex != null && cellIndex >= 0 && cellIndex < cells.length
          ? cells[cellIndex]
          : '';
      final nameDe = valueAt(nameDeIndex);
      final nameBg = valueAt(nameBgIndex);
      final nameEn = valueAt(nameEnIndex);
      final name = [
        valueAt(nameIndex >= 0 ? nameIndex : null),
        nameDe,
        nameBg,
        nameEn,
      ].firstWhere((value) => value.trim().isNotEmpty, orElse: () => '');
      if (name.isEmpty) continue;
      final typeName = valueAt(typeNameIndex >= 0 ? typeNameIndex : null);
      final typeNameDe = valueAt(typeNameDeIndex);
      final typeNameBg = valueAt(typeNameBgIndex);
      final typeNameEn = valueAt(typeNameEnIndex);
      var qty = 1;
      if (quantityIndex >= 0 && quantityIndex < cells.length) {
        qty = _quantity(cells[quantityIndex]);
      } else {
        for (var cellIndex = cells.length - 1; cellIndex >= 0; cellIndex--) {
          final parsed = _quantity(cells[cellIndex]);
          if (parsed > 0 &&
              cells[cellIndex].trim().isNotEmpty &&
              RegExp(
                r'^\d+\s*(sets?|stücke|stuck|pcs?|pieces?)?$',
                caseSensitive: false,
              ).hasMatch(cells[cellIndex].trim())) {
            qty = parsed;
            break;
          }
        }
      }
      if (const {
        'gesamtbestand',
        'gesamtinventar',
        'totalinventory',
        'totalstock',
        'общоинвентар',
        'общоналичност',
      }.contains(_headerKey(name))) {
        continue;
      }
      final typeForUnit = [
        typeName,
        typeNameDe,
        typeNameBg,
        typeNameEn,
      ].firstWhere((value) => value.trim().isNotEmpty, orElse: () => name);
      final rawUnit = valueAt(unitIndex >= 0 ? unitIndex : null).toLowerCase();
      final unit =
          rawUnit.contains('set') ||
              rawUnit.contains('satz') ||
              typeForUnit.toLowerCase().contains('im set')
          ? 'set'
          : 'piece';
      result.add(
        ImportRow(
          name: name,
          nameDe: nameDe,
          nameBg: nameBg,
          nameEn: nameEn,
          typeName: typeName,
          typeNameDe: typeNameDe,
          typeNameBg: typeNameBg,
          typeNameEn: typeNameEn,
          quantity: qty,
          category: valueAt(categoryIndex >= 0 ? categoryIndex : -1),
          unit: unit,
          buildingName: valueAt(buildingIndex >= 0 ? buildingIndex : -1),
          buildingAddress: valueAt(
            buildingAddressIndex >= 0 ? buildingAddressIndex : -1,
          ),
          roomName: valueAt(roomIndex >= 0 ? roomIndex : -1),
          boxName: valueAt(boxIndex >= 0 ? boxIndex : -1),
          id: valueAt(idIndex >= 0 ? idIndex : -1),
          lineNumber: index + 1,
        ),
      );
    }
    return result;
  }

  int _findHeader(List<String> header, List<String> candidates) {
    for (var index = 0; index < header.length; index++) {
      if (candidates.contains(header[index])) return index;
    }
    return -1;
  }

  String _headerKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9äöüßа-я]'), '');

  int _quantity(String value) {
    final match = RegExp(r'\d+').firstMatch(value);
    return match == null ? 1 : int.tryParse(match.group(0)!) ?? 1;
  }

  List<List<String>> _decodeCsv(String text, String delimiter) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;
    for (var index = 0; index < text.length; index++) {
      final char = text[index];
      if (char == '"') {
        if (quoted && index + 1 < text.length && text[index + 1] == '"') {
          field.write('"');
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted && char == delimiter) {
        row.add(field.toString());
        field.clear();
      } else if (!quoted && (char == '\n' || char == '\r')) {
        if (char == '\r' &&
            index + 1 < text.length &&
            text[index + 1] == '\n') {
          index++;
        }
        row.add(field.toString());
        field.clear();
        if (row.any((cell) => cell.trim().isNotEmpty)) rows.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    row.add(field.toString());
    if (row.any((cell) => cell.trim().isNotEmpty)) rows.add(row);
    return rows;
  }

  List<List<String>> _exportMatrix(
    List<Map<String, Object?>> rows,
    AppStrings strings,
  ) {
    final headers = [
      strings.t('id_label'),
      strings.t('asset_name_de'),
      strings.t('asset_name_bg'),
      strings.t('asset_name_en'),
      strings.t('tool_type_de'),
      strings.t('tool_type_bg'),
      strings.t('tool_type_en'),
      strings.t('category'),
      strings.t('building'),
      strings.t('building_address'),
      strings.t('room'),
      strings.t('box'),
      strings.t('condition'),
      strings.t('note'),
    ];
    return [
      headers,
      ...rows.map(
        (row) => [
          (row['id'] ?? '').toString(),
          (row['name_de'] ?? '').toString(),
          (row['name_bg'] ?? '').toString(),
          (row['name_en'] ?? '').toString(),
          (row['type_name_de'] ?? '').toString(),
          (row['type_name_bg'] ?? '').toString(),
          (row['type_name_en'] ?? '').toString(),
          (row['category'] ?? '').toString(),
          (row['building_name'] ?? '').toString(),
          (row['building_address'] ?? '').toString(),
          (row['room_name'] ?? '').toString(),
          _boxExportName(row, strings),
          _localizedCondition(row, strings),
          (row['note'] ?? '').toString(),
        ],
      ),
    ];
  }

  String _localizedCondition(Map<String, Object?> row, AppStrings strings) {
    final key = switch (strings.languageCode) {
      'bg' => 'condition_name_bg',
      'de' => 'condition_name_de',
      _ => 'condition_name_en',
    };
    final translated = (row[key] ?? '').toString();
    return translated.isNotEmpty
        ? translated
        : strings.t((row['condition'] ?? '').toString());
  }

  String _boxExportName(Map<String, Object?> row, AppStrings strings) {
    final name = (row['box_name'] ?? '').toString();
    if (row['is_default'] != 1) return name;
    if (name == InventoryDatabase.defaultBoxName) {
      return strings.t('default_box');
    }
    return '$name · ${strings.t('default_marker')}';
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    return escaped.contains(';') ||
            escaped.contains('"') ||
            escaped.contains('\n') ||
            escaped.contains('\r')
        ? '"$escaped"'
        : escaped;
  }

  String _xmlEscape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
