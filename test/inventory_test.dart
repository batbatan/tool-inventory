import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tools_inventory_app/data/inventory_database.dart';
import 'package:tools_inventory_app/models/import_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seed inventory and default box are available', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    expect((await db.counts())['assets'], 245);
    final rooms = await db.rooms();
    expect(rooms.single['name'], 'Default room');
    expect(rooms.single['building_id'], isNull);
    final boxes = await db.boxes(rooms.single['id'] as int);
    expect(boxes, hasLength(1));
    expect(boxes.single['is_default'], 1);
    expect(rooms.single['is_default'], 1);
    await db.close();
  });

  test('deleted IDs stay reserved and moves are recorded', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final before = await db.inventory();
    final removedId = before.first['id'] as String;
    await db.softDeleteAsset(removedId);
    final rooms = await db.rooms();
    final roomId = await db.addRoom('Test room');
    final boxId = (await db.boxes(roomId)).single['id'] as int;
    final newId = (await db.addAssets(
      typeId: before.first['type_id'] as int,
      roomId: roomId,
      boxId: boxId,
      quantity: 1,
    )).single;
    expect(newId, isNot(removedId));
    await db.moveAsset(
      newId,
      rooms.single['id'] as int,
      (await db.boxes(rooms.single['id'] as int)).single['id'] as int,
    );
    final latest = (await db.movementHistory()).first;
    expect(latest['action'], 'moved');
    expect(latest['asset_id'], newId);
    await db.close();
  });

  test('editing a tool records the edited action and its location', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final asset = (await db.inventory()).first;
    final id = asset['id'] as String;
    await db.updateAsset(id, condition: 'fair', note: 'Checked handles');

    final latest = (await db.movementHistory()).first;
    expect(latest['action'], 'edited');
    expect(latest['asset_id'], id);
    expect(latest['from_room'], latest['to_room']);
    expect(latest['from_box'], latest['to_box']);
    expect(
      (await db.inventory()).singleWhere((row) => row['id'] == id)['note'],
      'Checked handles',
    );
    await db.close();
  });

  test(
    'global deletion supports restoration and irreversible cleanup',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'tool-inventory-global-delete-',
      );
      final databasePath = p.join(directory.path, 'inventory.db');
      try {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final db = await InventoryDatabase.open(
          databasePath: databasePath,
          preferences: preferences,
        );
        final original = await db.inventory();
        expect(original, hasLength(245));
        await db.recordImport(
          fingerprint: 'previous-import',
          fileName: 'previous.csv',
          assetCount: 0,
        );
        expect(await db.hasImport('previous-import'), isTrue);

        expect(await db.softDeleteAllAssets(), 245);
        expect(await db.inventory(), isEmpty);
        final deletedEvents = (await db.movementHistory())
            .where((row) => row['action'] == 'deleted')
            .toList();
        expect(deletedEvents, hasLength(245));
        expect(deletedEvents.first['asset_deleted_at'], isNotNull);

        final idToRestore = deletedEvents.first['asset_id'] as String;
        await db.restoreAsset(idToRestore);
        expect((await db.inventory()).single['id'], idToRestore);
        expect((await db.movementHistory()).first['action'], 'restored');

        expect(await db.hardDeleteAllAssets(), 245);
        expect(await db.inventory(), isEmpty);
        expect(await db.types(), isEmpty);
        expect(await db.movementHistory(), isEmpty);
        expect(await db.hasImport('previous-import'), isFalse);
        final nextId = await db.db.query(
          'metadata',
          columns: ['value'],
          where: 'key = ?',
          whereArgs: ['next_asset_number'],
        );
        expect(nextId.single['value'], '246');
        final backup = await db.exportBundle();
        expect(backup['issuedAssetIdHashes'], isNotEmpty);

        final roomId = (await db.rooms()).single['id'] as int;
        final repeatedIdImport = await db.importRows(
          rows: const [
            ImportRow(name: 'Old tool ID', quantity: 1, id: 'INV-000001'),
          ],
          defaultRoomId: roomId,
          fingerprint: 'reimport-after-hard-delete',
          fileName: 'reimport.csv',
        );
        expect(repeatedIdImport.createdAssets, 0);
        expect(repeatedIdImport.errors.join(' '), contains('INV-000001'));
        await db.hardDeleteAllAssets();
        await db.close();

        final reopened = await InventoryDatabase.open(
          databasePath: databasePath,
          preferences: preferences,
        );
        expect((await reopened.counts())['assets'], 0);
        expect(await reopened.types(), isEmpty);
        await reopened.close();
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('backup restores the full inventory and ID registry', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final backup = await db.exportBundle();
    await db.softDeleteAsset('INV-000001');
    await db.restoreBundle(backup);
    expect((await db.counts())['assets'], 245);
    final ids = (await db.inventory()).map((row) => row['id']).toSet();
    expect(ids, contains('INV-000001'));
    await db.close();
  });

  test('imports without a box use a configured custom box', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final rooms = await db.rooms();
    final roomId = rooms.single['id'] as int;
    final customBoxId = await db.addBox(roomId, 'Box 2');
    await db.importRows(
      rows: const [ImportRow(name: 'Test tool', quantity: 1)],
      defaultRoomId: roomId,
      fingerprint: 'test-import-custom-box',
      fileName: 'test.csv',
    );
    final imported = (await db.inventory()).singleWhere(
      (row) => row['name_de'] == 'Test tool',
    );
    expect(imported['box_id'], customBoxId);
    await db.close();
  });

  test('imports can create an optional building and assign its room', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final defaultRoomId = (await db.rooms()).single['id'] as int;
    final report = await db.importRows(
      rows: const [
        ImportRow(
          name: 'Imported hammer',
          quantity: 1,
          buildingName: 'Import building',
          buildingAddress: 'Import address 1',
          roomName: 'Import room',
        ),
      ],
      defaultRoomId: defaultRoomId,
      fingerprint: 'test-import-building',
      fileName: 'building.csv',
    );
    expect(report.createdAssets, 1);
    final room = (await db.rooms()).singleWhere(
      (row) => row['name'] == 'Import room',
    );
    expect(room['building_name'], 'Import building');
    expect(room['building_address'], 'Import address 1');
    expect((await db.buildings()).single['room_count'], 1);
    await db.close();
  });

  test('rooms and boxes can be renamed and favorites sort first', () async {
    final db = await InventoryDatabase.open(databasePath: ':memory:');
    final roomId = (await db.rooms()).single['id'] as int;
    await db.updateRoomName(roomId, 'Workshop', description: 'Room note');
    await db.setRoomFavorite(roomId, true);
    await db.addRoom('Storage');
    final roomRows = await db.rooms();
    expect(roomRows.first['name'], 'Workshop');
    expect(roomRows.first['is_favorite'], 1);
    expect(roomRows.first['description'], 'Room note');

    final boxes = await db.boxes(roomId);
    final defaultBoxId = boxes.single['id'] as int;
    await db.updateBoxName(defaultBoxId, 'Main case', description: 'Box note');
    await db.setBoxFavorite(defaultBoxId, true);
    await db.addBox(roomId, 'Side case', description: 'Second box note');
    final orderedBoxes = await db.boxes(roomId);
    expect(orderedBoxes.first['name'], 'Main case');
    expect(orderedBoxes.first['is_favorite'], 1);
    expect(orderedBoxes.first['description'], 'Box note');
    expect(orderedBoxes.last['description'], 'Second box note');

    final customId = await db.addCondition(
      nameDe: 'Kalibrieren',
      nameBg: 'За калибриране',
      nameEn: 'Needs calibration',
    );
    expect(customId, greaterThan(0));
    final conditionRows = await db.conditions();
    expect(conditionRows, hasLength(4));
    expect(conditionRows.last['name_bg'], 'За калибриране');
    final firstAssetId = (await db.inventory()).first['id'] as String;
    await db.updateAsset(
      firstAssetId,
      condition: conditionRows.last['code'] as String,
      note: '',
    );
    final updatedAsset = (await db.inventory()).first;
    expect(updatedAsset['condition_name_de'], 'Kalibrieren');
    await db.close();
  });

  test(
    'default locations are protected and occupied locations cannot be deleted',
    () async {
      final db = await InventoryDatabase.open(databasePath: ':memory:');
      final defaultRoom = (await db.rooms()).single;
      final roomId = defaultRoom['id'] as int;
      final defaultBoxId = (await db.boxes(roomId)).single['id'] as int;
      final defaultRoomError = expectLater(
        db.deleteRoom(roomId),
        throwsA(
          isA<LocationDeleteException>().having(
            (error) => error.code,
            'code',
            'default_room',
          ),
        ),
      );
      final defaultBoxError = expectLater(
        db.deleteBox(defaultBoxId),
        throwsA(
          isA<LocationDeleteException>().having(
            (error) => error.code,
            'code',
            'default_box',
          ),
        ),
      );
      await Future.wait([defaultRoomError, defaultBoxError]);

      final tool = (await db.inventory()).first;
      final customBoxId = await db.addBox(roomId, 'Temporary box');
      final toolId = (await db.addAssets(
        typeId: tool['type_id'] as int,
        roomId: roomId,
        boxId: customBoxId,
        quantity: 1,
      )).single;
      await expectLater(
        db.deleteBox(customBoxId),
        throwsA(
          isA<LocationDeleteException>().having(
            (error) => error.code,
            'code',
            'box_contains_tools',
          ),
        ),
      );

      final customRoomId = await db.addRoom('Temporary room');
      final customRoomBoxId =
          (await db.boxes(customRoomId)).single['id'] as int;
      final roomToolId = (await db.addAssets(
        typeId: tool['type_id'] as int,
        roomId: customRoomId,
        boxId: customRoomBoxId,
        quantity: 1,
      )).single;
      await expectLater(
        db.deleteRoom(customRoomId),
        throwsA(
          isA<LocationDeleteException>().having(
            (error) => error.code,
            'code',
            'room_contains_tools',
          ),
        ),
      );

      await db.moveAsset(toolId, roomId, defaultBoxId);
      await db.moveAsset(roomToolId, roomId, defaultBoxId);
      await db.deleteBox(customBoxId);
      await db.deleteRoom(customRoomId);
      expect(
        (await db.rooms()).any((room) => room['id'] == customRoomId),
        isFalse,
      );
      await db.close();
    },
  );

  test(
    'buildings are optional, guarded by inventory, and restored from backup',
    () async {
      final db = await InventoryDatabase.open(databasePath: ':memory:');
      final defaultRoom = (await db.rooms()).single;
      final defaultRoomId = defaultRoom['id'] as int;
      final defaultBoxId = (await db.boxes(defaultRoomId)).single['id'] as int;
      final buildingId = await db.addBuilding(
        name: 'Workshop building',
        address: 'Example street 12',
        description: 'Main workshop',
      );
      final roomId = await db.addRoom(
        'Metal room',
        buildingId: buildingId,
        description: 'Room note',
      );
      final room = (await db.rooms()).singleWhere((row) => row['id'] == roomId);
      expect(room['building_name'], 'Workshop building');
      expect(room['building_address'], 'Example street 12');
      expect((await db.buildings()).single['room_count'], 1);

      final toolTypeId = (await db.inventory()).first['type_id'] as int;
      final roomBoxId = (await db.boxes(roomId)).single['id'] as int;
      final toolId = (await db.addAssets(
        typeId: toolTypeId,
        roomId: roomId,
        boxId: roomBoxId,
        quantity: 1,
      )).single;
      await expectLater(
        db.deleteBuilding(buildingId),
        throwsA(
          isA<LocationDeleteException>().having(
            (error) => error.code,
            'code',
            'building_contains_tools',
          ),
        ),
      );
      await db.moveAsset(toolId, defaultRoomId, defaultBoxId);
      final backupBuildingId = await db.addBuilding(
        name: 'Backup building',
        address: 'Workshop lane 4',
      );
      await db.updateRoomName(
        roomId,
        'Metal room',
        description: 'Room note',
        buildingId: backupBuildingId,
      );
      final backup = await db.exportBundle();
      expect(backup['schemaVersion'], 2);
      await db.deleteBuilding(backupBuildingId);
      expect(
        (await db.rooms()).singleWhere(
          (row) => row['id'] == roomId,
        )['building_id'],
        isNull,
      );
      await db.restoreBundle(backup);
      final restoredRoom = (await db.rooms()).singleWhere(
        (row) => row['id'] == roomId,
      );
      expect(restoredRoom['building_name'], 'Backup building');
      expect(restoredRoom['description'], 'Room note');
      await db.close();
    },
  );

  test(
    'version 1 database upgrades without losing existing inventory',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'tool_inventory_upgrade_',
      );
      final path = p.join(directory.path, 'legacy.db');
      sqfliteFfiInit();
      final legacy = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE rooms (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL UNIQUE,
              description TEXT NOT NULL DEFAULT '',
              created_at INTEGER NOT NULL
            )
          ''');
            await db.execute('''
            CREATE TABLE boxes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              room_id INTEGER NOT NULL REFERENCES rooms(id),
              name TEXT NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL,
              UNIQUE(room_id, name)
            )
          ''');
            await db.execute('''
            CREATE TABLE tool_types (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name_de TEXT NOT NULL,
              name_bg TEXT NOT NULL DEFAULT '',
              name_en TEXT NOT NULL DEFAULT '',
              category TEXT NOT NULL DEFAULT 'Other',
              unit TEXT NOT NULL DEFAULT 'piece',
              canonical_key TEXT NOT NULL UNIQUE,
              archived_at INTEGER
            )
          ''');
            await db.execute('''
            CREATE TABLE assets (
              id TEXT PRIMARY KEY,
              type_id INTEGER NOT NULL,
              room_id INTEGER NOT NULL,
              box_id INTEGER NOT NULL,
              condition TEXT NOT NULL DEFAULT 'good',
              note TEXT NOT NULL DEFAULT '',
              created_at INTEGER NOT NULL,
              deleted_at INTEGER
            )
          ''');
            await db.insert('rooms', {
              'id': 1,
              'name': '03.12 PI',
              'description': '',
              'created_at': 1,
            });
            await db.insert('boxes', {
              'id': 1,
              'room_id': 1,
              'name': 'Кутия по подразбиране',
              'is_default': 1,
              'created_at': 1,
            });
            await db.insert('tool_types', {
              'id': 1,
              'name_de': 'Hammer',
              'name_bg': 'Чук',
              'name_en': 'Hammer',
              'category': 'Hammers',
              'unit': 'piece',
              'canonical_key': 'hammer',
            });
            await db.insert('assets', {
              'id': 'INV-000123',
              'type_id': 1,
              'room_id': 1,
              'box_id': 1,
              'condition': 'good',
              'note': '',
              'created_at': 1,
            });
          },
        ),
      );
      await legacy.close();

      final db = await InventoryDatabase.open(databasePath: path);
      expect((await db.inventory()).single['id'], 'INV-000123');
      expect((await db.rooms()).single['is_favorite'], 0);
      expect((await db.rooms()).single['is_default'], 1);
      expect((await db.rooms()).single['name'], 'Default room');
      expect((await db.rooms()).single['building_id'], isNull);
      expect(
        (await db.boxes(1)).single['name'],
        InventoryDatabase.defaultBoxName,
      );
      expect((await db.boxes(1)).single['description'], '');
      expect(await db.conditions(), hasLength(3));
      await db.close();
      await directory.delete(recursive: true);
    },
  );
}
