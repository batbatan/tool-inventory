import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tools_inventory_app/l10n/app_strings.dart';
import 'package:tools_inventory_app/services/file_transfer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'CSV, Excel, Word, and PDF exports produce files; tabular exports parse',
    () async {
      const strings = AppStrings(Locale('bg'));
      final service = FileTransferService();
      final rows = <Map<String, Object?>>[
        {
          'id': 'INV-000001',
          'name_de': 'Hammer',
          'name_bg': 'Чук',
          'name_en': 'Hammer',
          'category': 'Hammers',
          'building_name': 'Workshop',
          'building_address': 'Example street 12',
          'room_name': '03.12 PI',
          'box_name': 'Default',
          'is_default': 1,
          'condition': 'good',
          'note': '',
        },
      ];

      final csv = service.exportCsv(rows, strings);
      final excel = service.exportExcel(rows, strings);
      final docx = service.exportDocx(rows, strings);
      final pdf = await service.exportPdf(rows, strings);

      expect(csv, isNotEmpty);
      expect(excel, isNotEmpty);
      expect(docx, isNotEmpty);
      expect(pdf, isNotEmpty);
      expect(
        (await service.parseInventoryFile('inventory.csv', csv)).single.name,
        'Чук',
      );
      final parsedCsv = (await service.parseInventoryFile(
        'inventory.csv',
        csv,
      )).single;
      expect(parsedCsv.buildingName, 'Workshop');
      expect(parsedCsv.buildingAddress, 'Example street 12');
      expect(
        (await service.parseInventoryFile('inventory.xlsx', excel)).single.name,
        'Чук',
      );
      expect(
        (await service.parseInventoryFile('inventory.docx', docx)).single.name,
        'Чук',
      );
    },
  );

  test('inventory import skips German total rows', () async {
    final csv = Uint8List.fromList(
      utf8.encode('Werkzeug;Menge\r\nHammer;4\r\nGesamtbestand;1'),
    );
    final rows = await FileTransferService().parseInventoryFile(
      'inventory.csv',
      csv,
    );
    expect(rows, hasLength(1));
    expect(rows.single.name, 'Hammer');
    expect(rows.single.quantity, 4);
  });

  test('inventory import reads optional building assignment', () async {
    final csv = Uint8List.fromList(
      utf8.encode(
        'Gebäude;Gebäudeadresse;Raum;Werkzeug;Menge\r\nWerkstatt;Lane 1;Room A;Hammer;2',
      ),
    );
    final rows = await FileTransferService().parseInventoryFile(
      'inventory.csv',
      csv,
    );
    expect(rows.single.buildingName, 'Werkstatt');
    expect(rows.single.buildingAddress, 'Lane 1');
    expect(rows.single.roomName, 'Room A');
    expect(rows.single.quantity, 2);
  });
}
