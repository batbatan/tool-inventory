import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/import_models.dart';
import '../models/localized_names.dart';

class InventoryDatabase {
  InventoryDatabase._(this.db, this.preferences);

  static const defaultBoxName = '__default_box__';
  static const defaultToolTypeKey = '__default_unspecified__';
  static const _issuedAssetIdHashesKey = 'issued_asset_id_hashes';

  final Database db;
  final SharedPreferences? preferences;

  static Future<InventoryDatabase> open({
    String? databasePath,
    SharedPreferences? preferences,
    bool seedInitialInventory = true,
  }) async {
    if (databasePath != null || Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final String dbPath;
    if (databasePath != null) {
      dbPath = databasePath;
    } else if (Platform.isWindows || Platform.isLinux) {
      final support = await getApplicationSupportDirectory();
      final directory = Directory(p.join(support.path, 'tools_inventory'));
      await directory.create(recursive: true);
      dbPath = p.join(directory.path, 'inventory.db');
    } else {
      dbPath = p.join(await getDatabasesPath(), 'inventory.db');
    }

    final database = await openDatabase(
      dbPath,
      version: 5,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE buildings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            address TEXT NOT NULL DEFAULT '',
            description TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE rooms (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            description TEXT NOT NULL DEFAULT '',
            building_id INTEGER REFERENCES buildings(id),
            is_favorite INTEGER NOT NULL DEFAULT 0,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE boxes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            room_id INTEGER NOT NULL REFERENCES rooms(id),
            name TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            is_default INTEGER NOT NULL DEFAULT 0,
            is_favorite INTEGER NOT NULL DEFAULT 0,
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
            type_id INTEGER NOT NULL REFERENCES tool_types(id),
            name_de TEXT NOT NULL DEFAULT '',
            name_bg TEXT NOT NULL DEFAULT '',
            name_en TEXT NOT NULL DEFAULT '',
            room_id INTEGER NOT NULL REFERENCES rooms(id),
            box_id INTEGER NOT NULL REFERENCES boxes(id),
            condition TEXT NOT NULL DEFAULT 'good',
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL,
            deleted_at INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE movements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            asset_id TEXT NOT NULL,
            type_id INTEGER NOT NULL,
            action TEXT NOT NULL,
            from_room_id INTEGER,
            from_box_id INTEGER,
            to_room_id INTEGER,
            to_box_id INTEGER,
            created_at INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('''
          CREATE TABLE metadata (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tool_conditions (
            code TEXT PRIMARY KEY,
            canonical_key TEXT NOT NULL UNIQUE,
            name_de TEXT NOT NULL,
            name_bg TEXT NOT NULL,
            name_en TEXT NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 0,
            sort_order INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE import_batches (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fingerprint TEXT NOT NULL UNIQUE,
            file_name TEXT NOT NULL,
            imported_at INTEGER NOT NULL,
            asset_count INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX assets_room_box_idx ON assets(room_id, box_id)',
        );
        await db.execute('CREATE INDEX assets_type_idx ON assets(type_id)');
        await db.execute(
          'CREATE INDEX movements_created_idx ON movements(created_at DESC)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE rooms ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE boxes ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute('''
            CREATE TABLE tool_conditions (
              code TEXT PRIMARY KEY,
              canonical_key TEXT NOT NULL UNIQUE,
              name_de TEXT NOT NULL,
              name_bg TEXT NOT NULL,
              name_en TEXT NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 0,
              sort_order INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.update(
            'boxes',
            {'name': defaultBoxName},
            where: 'is_default = 1 AND name = ?',
            whereArgs: ['Кутия по подразбиране'],
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE rooms ADD COLUMN is_default INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE boxes ADD COLUMN description TEXT NOT NULL DEFAULT ''",
          );
          await db.execute('''
            UPDATE rooms SET is_default = 1
            WHERE id = (SELECT id FROM rooms ORDER BY id LIMIT 1)
          ''');
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE buildings (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL UNIQUE,
              address TEXT NOT NULL DEFAULT '',
              description TEXT NOT NULL DEFAULT '',
              created_at INTEGER NOT NULL
            )
          ''');
          await db.execute(
            'ALTER TABLE rooms ADD COLUMN building_id INTEGER REFERENCES buildings(id)',
          );
          await db.execute('''
            UPDATE rooms SET name = 'Default room'
            WHERE is_default = 1 AND name = '03.12 PI'
              AND NOT EXISTS (SELECT 1 FROM rooms WHERE name = 'Default room')
          ''');
        }
        if (oldVersion < 5) {
          await db.execute(
            "ALTER TABLE assets ADD COLUMN name_de TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE assets ADD COLUMN name_bg TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE assets ADD COLUMN name_en TEXT NOT NULL DEFAULT ''",
          );
          await db.execute('''
            UPDATE assets
            SET name_de = COALESCE(
              NULLIF((SELECT name_de FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_bg FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_en FROM tool_types WHERE id = assets.type_id), ''),
              'Tool'
            ),
            name_bg = COALESCE(
              NULLIF((SELECT name_bg FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_de FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_en FROM tool_types WHERE id = assets.type_id), ''),
              'Tool'
            ),
            name_en = COALESCE(
              NULLIF((SELECT name_en FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_de FROM tool_types WHERE id = assets.type_id), ''),
              NULLIF((SELECT name_bg FROM tool_types WHERE id = assets.type_id), ''),
              'Tool'
            )
          ''');
        }
      },
    );

    final store = InventoryDatabase._(
      database,
      preferences ??
          ((Platform.isAndroid || Platform.isIOS)
              ? await SharedPreferences.getInstance()
              : null),
    );
    await store._seedConditions();
    if (seedInitialInventory) {
      await store._seedIfEmpty();
    } else {
      await store._seedEmptyDatabaseIfNeeded();
    }
    await store._ensureDefaultToolType();
    return store;
  }

  Future<void> _ensureDefaultToolType() async {
    final existing = await db.query(
      'tool_types',
      columns: ['id'],
      where: 'canonical_key = ?',
      whereArgs: [defaultToolTypeKey],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final matchingNames = await db.query(
      'tool_types',
      columns: ['id'],
      where: 'LOWER(name_de) = LOWER(?) OR LOWER(name_bg) = LOWER(?) OR LOWER(name_en) = LOWER(?)',
      whereArgs: ['Nicht festgelegt', 'Неопределен', 'Unspecified'],
      limit: 1,
    );
    if (matchingNames.isNotEmpty) {
      await db.update(
        'tool_types',
        {'canonical_key': defaultToolTypeKey},
        where: 'id = ?',
        whereArgs: [matchingNames.first['id']],
      );
      return;
    }

    await db.insert('tool_types', {
      'name_de': 'Nicht festgelegt',
      'name_bg': 'Неопределен',
      'name_en': 'Unspecified',
      'category': 'Other',
      'unit': 'piece',
      'canonical_key': defaultToolTypeKey,
    });
  }

  Future<void> _seedIfEmpty() async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM tool_types');
    if ((rows.first['count'] as int? ?? 0) > 0) return;
    final seedWasCompleted = await db.query(
      'metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['seed_complete'],
      limit: 1,
    );
    if (seedWasCompleted.isNotEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final seededIds = <String>[];
    await db.transaction((txn) async {
      final roomId = await txn.insert('rooms', {
        'name': 'Default room',
        'description': 'Imported from the initial Word inventory.',
        'is_default': 1,
        'created_at': now,
      });
      final boxId = await txn.insert('boxes', {
        'room_id': roomId,
        'name': defaultBoxName,
        'is_default': 1,
        'created_at': now,
      });

      final seed = <_SeedType>[
        _SeedType(
          'Werkbrettstift / Feilkloben',
          'Работна стяга / държач за пила',
          'Workbench pin / file clamp',
          'Clamps',
          27,
        ),
        _SeedType(
          'Feile / Raspel',
          'Пила / рашпил',
          'File / rasp',
          'Files',
          23,
        ),
        _SeedType(
          'Kleine Feile im Set',
          'Комплект малки пили',
          'Small file set',
          'Files',
          20,
          unit: 'set',
        ),
        _SeedType('Kleine Feile', 'Малка пила', 'Small file', 'Files', 17),
        _SeedType('Hammer', 'Чук', 'Hammer', 'Hammers', 16),
        _SeedType('Laubsäge', 'Фигурен трион', 'Coping saw', 'Saws', 28),
        _SeedType(
          'Flachzange',
          'Плоски клещи',
          'Flat-nose pliers',
          'Pliers',
          11,
        ),
        _SeedType(
          'Korkklotz / Schleifklotz',
          'Шлифовъчно блокче',
          'Sanding block',
          'Sanding',
          11,
        ),
        _SeedType(
          'Handbohrmaschine',
          'Ръчна бормашина',
          'Hand drill',
          'Drills',
          10,
        ),
        _SeedType(
          'Rundzange',
          'Кръгли клещи',
          'Round-nose pliers',
          'Pliers',
          9,
        ),
        _SeedType(
          'Seitenschneider',
          'Странични резачки',
          'Side cutters',
          'Pliers',
          9,
        ),
        _SeedType('Rundfeile / Feile', 'Кръгла пила', 'Round file', 'Files', 9),
        _SeedType('Feile', 'Пила', 'File', 'Files', 9),
        _SeedType('Pucksäge', 'Pucksäge', 'Pucksäge', 'Saws', 9),
        _SeedType(
          'Rückensäge / Feinsäge',
          'Фин трион с гръб',
          'Back saw / fine saw',
          'Saws',
          8,
        ),
        _SeedType(
          'Fuchsschwanz / Handsäge',
          'Ръчен трион',
          'Hand saw',
          'Saws',
          5,
        ),
        _SeedType(
          'Drillbohrer / Schneckenbohrer',
          'Свредло / шнеково свредло',
          'Drill bit / auger bit',
          'Drills',
          5,
        ),
        _SeedType(
          'Kneifzange',
          'Клещи резачки',
          'End-cutting pliers',
          'Pliers',
          4,
        ),
        _SeedType('Stichsäge', 'Прободен трион', 'Jigsaw', 'Saws', 4),
        _SeedType(
          'Drahtbürste / Handkarde',
          'Телена четка',
          'Wire brush',
          'Brushes',
          4,
        ),
        _SeedType(
          'Kombizange',
          'Комбинирани клещи',
          'Combination pliers',
          'Pliers',
          2,
        ),
        _SeedType(
          'Gehrungslade',
          'Кутия за рязане под ъгъл',
          'Mitre box',
          'Saws',
          2,
        ),
        _SeedType(
          'Hobel (Putzhobel / Schlichthobel)',
          'Ренде',
          'Plane',
          'Planes',
          2,
        ),
        _SeedType(
          'Spitzzange',
          'Дългоноси клещи',
          'Needle-nose pliers',
          'Pliers',
          1,
        ),
      ];

      var nextNumber = 1;
      for (final item in seed) {
        final typeId = await txn.insert('tool_types', {
          'name_de': item.de,
          'name_bg': item.bg,
          'name_en': item.en,
          'category': item.category,
          'unit': item.unit,
          'canonical_key': _canonical(item.de),
        });
        for (var index = 0; index < item.quantity; index++) {
          final assetId = 'INV-${nextNumber.toString().padLeft(6, '0')}';
          nextNumber++;
          seededIds.add(assetId);
          await txn.insert('assets', {
            'id': assetId,
            'type_id': typeId,
            'name_de': item.de,
            'name_bg': item.bg,
            'name_en': item.en,
            'room_id': roomId,
            'box_id': boxId,
            'condition': 'good',
            'note': '',
            'created_at': now,
          });
          await txn.insert('movements', {
            'asset_id': assetId,
            'type_id': typeId,
            'action': 'added',
            'to_room_id': roomId,
            'to_box_id': boxId,
            'created_at': now,
            'note': 'Initial inventory import',
          });
        }
      }
      await txn.insert('metadata', {
        'key': 'next_asset_number',
        'value': '$nextNumber',
      });
      await txn.insert('metadata', {'key': 'seed_complete', 'value': '1'});
    });
    await _reserveAssetIds(seededIds);
  }

  Future<void> _seedEmptyDatabaseIfNeeded() async {
    final seedWasCompleted = await db.query(
      'metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['seed_complete'],
      limit: 1,
    );
    final existingTypes = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM tool_types',
    );
    if (seedWasCompleted.isNotEmpty ||
        (existingTypes.first['count'] as int? ?? 0) > 0) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final defaults = await txn.query(
        'rooms',
        columns: ['id'],
        where: 'is_default = 1',
        limit: 1,
      );
      final roomId = defaults.isEmpty
          ? await txn.insert('rooms', {
              'name': 'Default room',
              'is_default': 1,
              'created_at': now,
            })
          : defaults.first['id'] as int;
      final defaultBoxes = await txn.query(
        'boxes',
        columns: ['id'],
        where: 'room_id = ? AND is_default = 1',
        whereArgs: [roomId],
        limit: 1,
      );
      if (defaultBoxes.isEmpty) {
        await txn.insert('boxes', {
          'room_id': roomId,
          'name': defaultBoxName,
          'is_default': 1,
          'created_at': now,
        });
      }
      await txn.insert('metadata', {
        'key': 'next_asset_number',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('metadata', {
        'key': 'seed_complete',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  String _assetIdHash(String id) => sha256.convert(utf8.encode(id)).toString();

  Set<String> _issuedAssetIdHashes() =>
      (preferences?.getStringList(_issuedAssetIdHashesKey) ?? const <String>[])
          .toSet();

  Future<void> _reserveAssetIds(Iterable<String> ids) async {
    if (preferences == null) return;
    final hashes = _issuedAssetIdHashes();
    hashes.addAll(ids.map(_assetIdHash));
    await preferences!.setStringList(_issuedAssetIdHashesKey, hashes.toList());
  }

  static String _canonical(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<List<Map<String, Object?>>> inventory() => db.rawQuery('''
    SELECT a.id, a.type_id, a.room_id, a.box_id, a.condition, a.note,
      a.name_de, a.name_bg, a.name_en, a.created_at,
      t.name_de AS type_name_de, t.name_bg AS type_name_bg,
      t.name_en AS type_name_en, t.category, t.unit,
      r.name AS room_name, r.building_id, bl.name AS building_name,
      bl.address AS building_address,
      b.name AS box_name, b.is_default,
      c.name_de AS condition_name_de, c.name_bg AS condition_name_bg,
      c.name_en AS condition_name_en
    FROM assets a
    JOIN tool_types t ON t.id = a.type_id
    JOIN rooms r ON r.id = a.room_id
    LEFT JOIN buildings bl ON bl.id = r.building_id
    JOIN boxes b ON b.id = a.box_id
    LEFT JOIN tool_conditions c ON c.code = a.condition
    WHERE a.deleted_at IS NULL AND t.archived_at IS NULL
    ORDER BY t.name_de COLLATE NOCASE, a.name_de COLLATE NOCASE, a.id
  ''');

  Future<List<Map<String, Object?>>> types() => db.rawQuery('''
    SELECT t.*, COUNT(a.id) AS active_count
    FROM tool_types t
    LEFT JOIN assets a ON a.type_id = t.id AND a.deleted_at IS NULL
    WHERE t.archived_at IS NULL
    GROUP BY t.id
    ORDER BY CASE WHEN t.canonical_key = '$defaultToolTypeKey' THEN 0 ELSE 1 END,
      t.name_de COLLATE NOCASE
  ''');

  Future<List<Map<String, Object?>>> rooms() => db.rawQuery('''
    SELECT r.id, r.name, r.description, r.building_id, bl.name AS building_name,
      bl.address AS building_address, r.is_favorite, r.is_default,
      COUNT(a.id) AS active_count
    FROM rooms r
    LEFT JOIN buildings bl ON bl.id = r.building_id
    LEFT JOIN assets a ON a.room_id = r.id AND a.deleted_at IS NULL
    GROUP BY r.id, bl.id
    ORDER BY r.is_favorite DESC, r.is_default DESC, r.name COLLATE NOCASE
  ''');

  Future<List<Map<String, Object?>>> buildings() => db.rawQuery('''
    SELECT bl.id, bl.name, bl.address, bl.description, bl.created_at,
      COUNT(DISTINCT r.id) AS room_count, COUNT(a.id) AS active_count
    FROM buildings bl
    LEFT JOIN rooms r ON r.building_id = bl.id
    LEFT JOIN assets a ON a.room_id = r.id AND a.deleted_at IS NULL
    GROUP BY bl.id
    ORDER BY bl.name COLLATE NOCASE
  ''');

  Future<List<Map<String, Object?>>> boxes(int roomId) => db.rawQuery(
    '''
    SELECT b.id, b.room_id, b.name, b.description, b.is_default, b.is_favorite,
      COUNT(a.id) AS active_count
    FROM boxes b
    LEFT JOIN assets a ON a.box_id = b.id AND a.deleted_at IS NULL
    WHERE b.room_id = ? GROUP BY b.id
    ORDER BY b.is_favorite DESC, b.is_default DESC, b.name COLLATE NOCASE
  ''',
    [roomId],
  );

  Future<List<Map<String, Object?>>> allBoxes() => db.rawQuery('''
    SELECT b.id, b.room_id, b.name, b.description, b.is_default, b.is_favorite,
      COUNT(a.id) AS active_count
    FROM boxes b
    LEFT JOIN assets a ON a.box_id = b.id AND a.deleted_at IS NULL
    GROUP BY b.id
    ORDER BY b.room_id, b.is_favorite DESC, b.is_default DESC,
      b.name COLLATE NOCASE
  ''');

  Future<List<Map<String, Object?>>> movementHistory() => db.rawQuery('''
    SELECT m.*,
      COALESCE(NULLIF(a.name_de, ''), t.name_de) AS name_de,
      COALESCE(NULLIF(a.name_bg, ''), t.name_bg) AS name_bg,
      COALESCE(NULLIF(a.name_en, ''), t.name_en) AS name_en,
      t.name_de AS type_name_de, t.name_bg AS type_name_bg,
      t.name_en AS type_name_en, r1.name AS from_room,
      r1.is_default AS from_room_default,
      bl1.name AS from_building,
      b1.name AS from_box, b1.is_default AS from_box_default,
      r2.name AS to_room, r2.is_default AS to_room_default,
      bl2.name AS to_building,
      b2.name AS to_box, b2.is_default AS to_box_default,
      a.condition AS asset_condition, a.deleted_at AS asset_deleted_at,
      c.name_de AS condition_name_de, c.name_bg AS condition_name_bg,
      c.name_en AS condition_name_en
    FROM movements m
    JOIN tool_types t ON t.id = m.type_id
    LEFT JOIN assets a ON a.id = m.asset_id
    LEFT JOIN tool_conditions c ON c.code = a.condition
    LEFT JOIN rooms r1 ON r1.id = m.from_room_id
    LEFT JOIN buildings bl1 ON bl1.id = r1.building_id
    LEFT JOIN boxes b1 ON b1.id = m.from_box_id
    LEFT JOIN rooms r2 ON r2.id = m.to_room_id
    LEFT JOIN buildings bl2 ON bl2.id = r2.building_id
    LEFT JOIN boxes b2 ON b2.id = m.to_box_id
    ORDER BY m.created_at DESC, m.id DESC
  ''');

  Future<Map<String, int>> counts() async {
    final active = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM assets WHERE deleted_at IS NULL',
    );
    final typeCount = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM tool_types WHERE archived_at IS NULL',
    );
    final roomCount = await db.rawQuery('SELECT COUNT(*) AS n FROM rooms');
    final boxCount = await db.rawQuery('SELECT COUNT(*) AS n FROM boxes');
    final buildingCount = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM buildings',
    );
    return {
      'assets': active.first['n'] as int,
      'types': typeCount.first['n'] as int,
      'rooms': roomCount.first['n'] as int,
      'boxes': boxCount.first['n'] as int,
      'buildings': buildingCount.first['n'] as int,
    };
  }

  Future<int> addRoom(
    String name, {
    String description = '',
    int? buildingId,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final id = await txn.insert('rooms', {
        'name': name.trim(),
        'description': description.trim(),
        'building_id': buildingId,
        'is_default': 0,
        'created_at': now,
      });
      await txn.insert('boxes', {
        'room_id': id,
        'name': defaultBoxName,
        'is_default': 1,
        'created_at': now,
      });
      return id;
    });
  }

  Future<void> updateRoomName(
    int id,
    String name, {
    String description = '',
    int? buildingId,
  }) => db.update(
    'rooms',
    {
      'name': name.trim(),
      'description': description.trim(),
      'building_id': buildingId,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<int> addBuilding({
    required String name,
    String address = '',
    String description = '',
  }) => db.insert('buildings', {
    'name': name.trim(),
    'address': address.trim(),
    'description': description.trim(),
    'created_at': DateTime.now().millisecondsSinceEpoch,
  });

  Future<void> updateBuilding(
    int id, {
    required String name,
    String address = '',
    String description = '',
  }) => db.update(
    'buildings',
    {
      'name': name.trim(),
      'address': address.trim(),
      'description': description.trim(),
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> deleteBuilding(int id) => db.transaction((txn) async {
    final rows = await txn.query(
      'buildings',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw const LocationDeleteException('building_missing');
    final tools = await txn.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM assets a JOIN rooms r ON r.id = a.room_id
      WHERE r.building_id = ?
      ''',
      [id],
    );
    if ((tools.first['count'] as int? ?? 0) > 0) {
      throw const LocationDeleteException('building_contains_tools');
    }
    await txn.update(
      'rooms',
      {'building_id': null},
      where: 'building_id = ?',
      whereArgs: [id],
    );
    await txn.delete('buildings', where: 'id = ?', whereArgs: [id]);
  });

  Future<void> setRoomFavorite(int id, bool favorite) => db.update(
    'rooms',
    {'is_favorite': favorite ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> deleteRoom(int id) => db.transaction((txn) async {
    final roomRows = await txn.query(
      'rooms',
      columns: ['is_default'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (roomRows.isEmpty) throw const LocationDeleteException('room_missing');
    if (roomRows.first['is_default'] == 1) {
      throw const LocationDeleteException('default_room');
    }
    final tools = await txn.rawQuery(
      'SELECT COUNT(*) AS count FROM assets WHERE room_id = ?',
      [id],
    );
    if ((tools.first['count'] as int? ?? 0) > 0) {
      throw const LocationDeleteException('room_contains_tools');
    }
    await txn.delete('boxes', where: 'room_id = ?', whereArgs: [id]);
    await txn.delete('rooms', where: 'id = ?', whereArgs: [id]);
  });

  Future<void> updateBoxName(int id, String name, {String description = ''}) =>
      db.update(
        'boxes',
        {'name': name.trim(), 'description': description.trim()},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> setBoxFavorite(int id, bool favorite) => db.update(
    'boxes',
    {'is_favorite': favorite ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> deleteBox(int id) => db.transaction((txn) async {
    final boxRows = await txn.query(
      'boxes',
      columns: ['is_default'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (boxRows.isEmpty) throw const LocationDeleteException('box_missing');
    if (boxRows.first['is_default'] == 1) {
      throw const LocationDeleteException('default_box');
    }
    final tools = await txn.rawQuery(
      'SELECT COUNT(*) AS count FROM assets WHERE box_id = ?',
      [id],
    );
    if ((tools.first['count'] as int? ?? 0) > 0) {
      throw const LocationDeleteException('box_contains_tools');
    }
    await txn.delete('boxes', where: 'id = ?', whereArgs: [id]);
  });

  Future<List<Map<String, Object?>>> conditions() => db.query(
    'tool_conditions',
    orderBy: 'is_default DESC, sort_order, name_de COLLATE NOCASE',
  );

  Future<int> addCondition({
    required String nameDe,
    required String nameBg,
    required String nameEn,
  }) async {
    final trimmedDe = nameDe.trim();
    if (trimmedDe.isEmpty || nameBg.trim().isEmpty || nameEn.trim().isEmpty) {
      throw ArgumentError('Condition names are required in all languages.');
    }
    final code = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    return db.insert('tool_conditions', {
      'code': code,
      'canonical_key': _canonical(trimmedDe),
      'name_de': trimmedDe,
      'name_bg': nameBg.trim(),
      'name_en': nameEn.trim(),
      'is_default': 0,
      'sort_order': 100,
    });
  }

  Future<void> _seedConditions() async {
    const defaults = [
      ('good', 'gut', 'Gut', 'Добро', 'Good', 0),
      ('fair', 'befriedigend', 'Befriedigend', 'Задоволително', 'Fair', 1),
      (
        'needs_repair',
        'reparatur nötig',
        'Reparatur nötig',
        'За ремонт',
        'Needs repair',
        2,
      ),
    ];
    final batch = db.batch();
    for (final (code, canonical, de, bg, en, order) in defaults) {
      batch.insert('tool_conditions', {
        'code': code,
        'canonical_key': canonical,
        'name_de': de,
        'name_bg': bg,
        'name_en': en,
        'is_default': 1,
        'sort_order': order,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<int> addBox(int roomId, String name, {String description = ''}) =>
      db.insert('boxes', {
        'room_id': roomId,
        'name': name.trim(),
        'description': description.trim(),
        'is_default': 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  Future<int> addType({
    required String nameDe,
    required String nameBg,
    required String nameEn,
    required String category,
    required String unit,
  }) async {
    final names = LocalizedNames.complete(de: nameDe, bg: nameBg, en: nameEn);
    if (names.first.isEmpty) throw ArgumentError('A type name is required.');
    if (await _typeNameExists(names)) throw StateError('type_exists');
    return db.insert('tool_types', {
      'name_de': names[0],
      'name_bg': names[1],
      'name_en': names[2],
      'category': category.trim(),
      'unit': unit,
      'canonical_key': _canonical(names[0]),
    });
  }

  Future<int> findOrCreateType(
    String name, {
    String category = 'Other',
    String unit = 'piece',
  }) async {
    final value = name.trim();
    if (value.isEmpty) throw ArgumentError('A type name is required.');
    final canonical = _canonical(value);
    final matches = await db.query(
      'tool_types',
      where: 'canonical_key = ? OR LOWER(name_de) = LOWER(?) OR LOWER(name_bg) = LOWER(?) OR LOWER(name_en) = LOWER(?)',
      whereArgs: [canonical, value, value, value],
      limit: 1,
    );
    if (matches.isNotEmpty) return matches.first['id'] as int;
    return addType(
      nameDe: value,
      nameBg: value,
      nameEn: value,
      category: category,
      unit: unit,
    );
  }

  Future<void> updateType(
    int id, {
    required String nameDe,
    required String nameBg,
    required String nameEn,
    required String category,
  }) async {
    final names = LocalizedNames.complete(de: nameDe, bg: nameBg, en: nameEn);
    if (names.first.isEmpty) throw ArgumentError('A type name is required.');
    final current = await db.query(
      'tool_types',
      columns: ['canonical_key'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (current.isEmpty) throw StateError('type_missing');
    if (await _typeNameExists(names, exceptId: id)) {
      throw StateError('type_exists');
    }
    final isDefault = current.first['canonical_key'] == defaultToolTypeKey;
    await db.update(
      'tool_types',
      {
        'name_de': names[0],
        'name_bg': names[1],
        'name_en': names[2],
        'category': category.trim(),
        'canonical_key': isDefault ? defaultToolTypeKey : _canonical(names[0]),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> _typeNameExists(List<String> names, {int? exceptId}) async {
    final where = StringBuffer(
      '(canonical_key = ? OR LOWER(name_de) = LOWER(?) OR LOWER(name_bg) = LOWER(?) OR LOWER(name_en) = LOWER(?))',
    );
    final whereArgs = <Object?>[
      _canonical(names[0]),
      names[0],
      names[1],
      names[2],
    ];
    if (exceptId != null) {
      where.write(' AND id != ?');
      whereArgs.add(exceptId);
    }
    final matches = await db.query(
      'tool_types',
      columns: ['id'],
      where: where.toString(),
      whereArgs: whereArgs,
      limit: 1,
    );
    return matches.isNotEmpty;
  }

  Future<void> deleteType(int id) async {
    final rows = await db.query(
      'tool_types',
      columns: ['canonical_key'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw const ToolTypeDeleteException('type_missing');
    if (rows.first['canonical_key'] == defaultToolTypeKey) {
      throw const ToolTypeDeleteException('default_type');
    }
    final assets = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM assets WHERE type_id = ?',
      [id],
    );
    final movements = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM movements WHERE type_id = ?',
      [id],
    );
    final hasAssets = (assets.first['count'] as int? ?? 0) > 0;
    final hasMovements = (movements.first['count'] as int? ?? 0) > 0;
    if (hasAssets || hasMovements) {
      throw const ToolTypeDeleteException('type_in_use');
    }
    await db.delete('tool_types', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<String>> addAssets({
    required int typeId,
    required int roomId,
    required int boxId,
    required int quantity,
    String nameDe = '',
    String nameBg = '',
    String nameEn = '',
    String note = '',
  }) async {
    if (quantity < 1) throw ArgumentError('Quantity must be positive');
    final now = DateTime.now().millisecondsSinceEpoch;
    final ids = await db.transaction((txn) async {
      final box = await txn.query(
        'boxes',
        where: 'id = ? AND room_id = ?',
        whereArgs: [boxId, roomId],
        limit: 1,
      );
      if (box.isEmpty) {
        throw StateError(
          'The selected box does not belong to the selected room.',
        );
      }
      final typeRows = await txn.query(
        'tool_types',
        columns: ['name_de', 'name_bg', 'name_en'],
        where: 'id = ?',
        whereArgs: [typeId],
        limit: 1,
      );
      if (typeRows.isEmpty) throw StateError('Tool type not found.');
      final type = typeRows.first;
      final names = LocalizedNames.complete(
        de: nameDe,
        bg: nameBg,
        en: nameEn,
        fallback:
            '${type['name_de'] ?? type['name_bg'] ?? type['name_en'] ?? ''}',
      );
      final ids = <String>[];
      for (var index = 0; index < quantity; index++) {
        final id = await _nextId(txn);
        await txn.insert('assets', {
          'id': id,
          'type_id': typeId,
          'name_de': names[0],
          'name_bg': names[1],
          'name_en': names[2],
          'room_id': roomId,
          'box_id': boxId,
          'condition': 'good',
          'note': note.trim(),
          'created_at': now,
        });
        await txn.insert('movements', {
          'asset_id': id,
          'type_id': typeId,
          'action': 'added',
          'to_room_id': roomId,
          'to_box_id': boxId,
          'created_at': now,
        });
        ids.add(id);
      }
      return ids;
    });
    await _reserveAssetIds(ids);
    return ids;
  }

  Future<ImportReport> importRows({
    required List<ImportRow> rows,
    required int defaultRoomId,
    required String fingerprint,
    required String fileName,
  }) async {
    if (await hasImport(fingerprint)) {
      return const ImportReport(
        createdAssets: 0,
        updatedTypes: 0,
        errors: [],
        duplicateFile: true,
      );
    }
    final errors = <String>[];
    var created = 0;
    var updatedTypes = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      for (final row in rows) {
        if (row.name.trim().isEmpty || row.quantity < 1) {
          errors.add('Row ${row.lineNumber}: empty name or invalid quantity.');
          continue;
        }
        if (row.id.trim().isNotEmpty && row.quantity != 1) {
          errors.add(
            'Row ${row.lineNumber}: an explicit ID requires quantity 1.',
          );
          continue;
        }

        int? buildingId;
        if (row.buildingName.trim().isNotEmpty) {
          final foundBuilding = await txn.query(
            'buildings',
            where: 'LOWER(name) = LOWER(?)',
            whereArgs: [row.buildingName.trim()],
            limit: 1,
          );
          buildingId = foundBuilding.isNotEmpty
              ? foundBuilding.first['id'] as int
              : await txn.insert('buildings', {
                  'name': row.buildingName.trim(),
                  'address': row.buildingAddress.trim(),
                  'description': 'Imported from $fileName',
                  'created_at': now,
                });
          if (foundBuilding.isNotEmpty &&
              row.buildingAddress.trim().isNotEmpty) {
            await txn.update(
              'buildings',
              {'address': row.buildingAddress.trim()},
              where: 'id = ?',
              whereArgs: [buildingId],
            );
          }
        }

        var roomId = defaultRoomId;
        if (row.roomName.trim().isNotEmpty) {
          final foundRoom = await txn.query(
            'rooms',
            where: 'LOWER(name) = LOWER(?)',
            whereArgs: [row.roomName.trim()],
            limit: 1,
          );
          if (foundRoom.isNotEmpty) {
            roomId = foundRoom.first['id'] as int;
            if (buildingId != null) {
              await txn.update(
                'rooms',
                {'building_id': buildingId},
                where: 'id = ?',
                whereArgs: [roomId],
              );
            }
          } else {
            roomId = await txn.insert('rooms', {
              'name': row.roomName.trim(),
              'description': 'Imported from $fileName',
              'building_id': buildingId,
              'created_at': now,
            });
            await txn.insert('boxes', {
              'room_id': roomId,
              'name': defaultBoxName,
              'is_default': 1,
              'created_at': now,
            });
          }
        } else if (buildingId != null) {
          await txn.update(
            'rooms',
            {'building_id': buildingId},
            where: 'id = ?',
            whereArgs: [roomId],
          );
        }

        int boxId;
        if (row.boxName.trim().isNotEmpty) {
          final foundBox = await txn.query(
            'boxes',
            where: 'room_id = ? AND LOWER(name) = LOWER(?)',
            whereArgs: [roomId, row.boxName.trim()],
            limit: 1,
          );
          boxId = foundBox.isNotEmpty
              ? foundBox.first['id'] as int
              : await txn.insert('boxes', {
                  'room_id': roomId,
                  'name': row.boxName.trim(),
                  'is_default': 0,
                  'created_at': now,
                });
        } else {
          final configuredBoxes = await txn.query(
            'boxes',
            where: 'room_id = ? AND is_default = 0',
            whereArgs: [roomId],
            orderBy: 'id',
            limit: 1,
          );
          final defaultBoxes = configuredBoxes.isNotEmpty
              ? configuredBoxes
              : await txn.query(
                  'boxes',
                  where: 'room_id = ? AND is_default = 1',
                  whereArgs: [roomId],
                  limit: 1,
                );
          if (defaultBoxes.isEmpty) {
            boxId = await txn.insert('boxes', {
              'room_id': roomId,
              'name': defaultBoxName,
              'is_default': 1,
              'created_at': now,
            });
          } else {
            boxId = defaultBoxes.first['id'] as int;
          }
        }

        final typeFallback =
            [
                  row.typeName,
                  row.typeNameDe,
                  row.typeNameBg,
                  row.typeNameEn,
                  row.name,
                ]
                .map((value) => value.trim())
                .firstWhere((value) => value.isNotEmpty, orElse: () => '');
        final typeNames = LocalizedNames.complete(
          de: row.typeNameDe,
          bg: row.typeNameBg,
          en: row.typeNameEn,
          fallback: typeFallback,
        );
        final itemNames = LocalizedNames.complete(
          de: row.nameDe,
          bg: row.nameBg,
          en: row.nameEn,
          fallback: row.name,
        );
        final key = _canonical(typeNames[0]);
        final existingType = await txn.query(
          'tool_types',
          where: 'canonical_key = ? OR LOWER(name_de) = LOWER(?) OR LOWER(name_bg) = LOWER(?) OR LOWER(name_en) = LOWER(?)',
          whereArgs: [key, typeFallback, typeFallback, typeFallback],
          limit: 1,
        );
        final int typeId;
        if (existingType.isNotEmpty) {
          typeId = existingType.first['id'] as int;
          final oldBg = (existingType.first['name_bg'] as String?) ?? '';
          final oldEn = (existingType.first['name_en'] as String?) ?? '';
          if ((oldBg.isEmpty && typeNames[1].isNotEmpty) ||
              (oldEn.isEmpty && typeNames[2].isNotEmpty)) {
            await txn.update(
              'tool_types',
              {
                if (oldBg.isEmpty && typeNames[1].isNotEmpty)
                  'name_bg': typeNames[1],
                if (oldEn.isEmpty && typeNames[2].isNotEmpty)
                  'name_en': typeNames[2],
              },
              where: 'id = ?',
              whereArgs: [typeId],
            );
            updatedTypes++;
          }
        } else {
          typeId = await txn.insert('tool_types', {
            'name_de': typeNames[0],
            'name_bg': typeNames[1],
            'name_en': typeNames[2],
            'category': row.category.trim().isEmpty
                ? 'Other'
                : row.category.trim(),
            'unit': row.unit,
            'canonical_key': key,
          });
        }

        for (var index = 0; index < row.quantity; index++) {
          final id = row.id.trim().isEmpty ? await _nextId(txn) : row.id.trim();
          if (row.id.trim().isNotEmpty &&
              _issuedAssetIdHashes().contains(_assetIdHash(id))) {
            errors.add(
              'Row ${row.lineNumber}: ID $id was used before and is reserved.',
            );
            break;
          }
          final exists = await txn.query(
            'assets',
            columns: ['id'],
            where: 'id = ?',
            whereArgs: [id],
            limit: 1,
          );
          if (exists.isNotEmpty) {
            errors.add(
              'Row ${row.lineNumber}: ID $id already exists or was deleted before.',
            );
            break;
          }
          await _reserveAssetIds([id]);
          await _advanceNextAssetNumber(txn, id);
          await txn.insert('assets', {
            'id': id,
            'type_id': typeId,
            'name_de': itemNames[0],
            'name_bg': itemNames[1],
            'name_en': itemNames[2],
            'room_id': roomId,
            'box_id': boxId,
            'condition': 'good',
            'note': '',
            'created_at': now,
          });
          await txn.insert('movements', {
            'asset_id': id,
            'type_id': typeId,
            'action': 'imported',
            'to_room_id': roomId,
            'to_box_id': boxId,
            'created_at': now,
            'note': fileName,
          });
          created++;
        }
      }
      await txn.insert('import_batches', {
        'fingerprint': fingerprint,
        'file_name': fileName,
        'imported_at': now,
        'asset_count': created,
      });
    });
    return ImportReport(
      createdAssets: created,
      updatedTypes: updatedTypes,
      errors: errors,
    );
  }

  Future<String> _nextId(Transaction txn) async {
    final issuedHashes = _issuedAssetIdHashes();
    final row = await txn.query(
      'metadata',
      where: 'key = ?',
      whereArgs: ['next_asset_number'],
      limit: 1,
    );
    var number = row.isEmpty
        ? 1
        : int.tryParse(row.first['value'] as String? ?? '') ?? 1;
    while (true) {
      final id = 'INV-${number.toString().padLeft(6, '0')}';
      number++;
      final existing = await txn.query(
        'assets',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existing.isEmpty && !issuedHashes.contains(_assetIdHash(id))) {
        await txn.insert('metadata', {
          'key': 'next_asset_number',
          'value': '$number',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return id;
      }
    }
  }

  Future<void> _advanceNextAssetNumber(Transaction txn, String id) async {
    final match = RegExp(r'^INV-(\d+)$').firstMatch(id);
    if (match == null) return;
    final importedNumber = int.tryParse(match.group(1)!) ?? 0;
    if (importedNumber < 1) return;
    final currentRows = await txn.query(
      'metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['next_asset_number'],
      limit: 1,
    );
    final current = currentRows.isEmpty
        ? 1
        : int.tryParse(currentRows.first['value'] as String? ?? '') ?? 1;
    if (importedNumber >= current) {
      await txn.insert('metadata', {
        'key': 'next_asset_number',
        'value': '${importedNumber + 1}',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> moveAsset(String assetId, int roomId, int boxId) async {
    await db.transaction((txn) async {
      final asset = await txn.query(
        'assets',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [assetId],
        limit: 1,
      );
      if (asset.isEmpty) throw StateError('Active inventory item not found.');
      final box = await txn.query(
        'boxes',
        where: 'id = ? AND room_id = ?',
        whereArgs: [boxId, roomId],
        limit: 1,
      );
      if (box.isEmpty) {
        throw StateError(
          'The selected box does not belong to the selected room.',
        );
      }
      final current = asset.first;
      await txn.update(
        'assets',
        {'room_id': roomId, 'box_id': boxId},
        where: 'id = ?',
        whereArgs: [assetId],
      );
      await txn.insert('movements', {
        'asset_id': assetId,
        'type_id': current['type_id'],
        'action': 'moved',
        'from_room_id': current['room_id'],
        'from_box_id': current['box_id'],
        'to_room_id': roomId,
        'to_box_id': boxId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  Future<void> updateAsset(
    String id, {
    int? typeId,
    String? nameDe,
    String? nameBg,
    String? nameEn,
    required String condition,
    required String note,
  }) async {
    await db.transaction((txn) async {
      final assets = await txn.query(
        'assets',
        columns: [
          'type_id',
          'name_de',
          'name_bg',
          'name_en',
          'room_id',
          'box_id',
        ],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (assets.isEmpty) throw StateError('Active inventory item not found.');
      final asset = assets.first;
      final selectedTypeId = typeId ?? asset['type_id'] as int;
      final names = LocalizedNames.complete(
        de: nameDe ?? '${asset['name_de'] ?? ''}',
        bg: nameBg ?? '${asset['name_bg'] ?? ''}',
        en: nameEn ?? '${asset['name_en'] ?? ''}',
      );
      final roomId = asset['room_id'] as int;
      final boxId = asset['box_id'] as int;
      await txn.update(
        'assets',
        {
          'type_id': selectedTypeId,
          'name_de': names[0],
          'name_bg': names[1],
          'name_en': names[2],
          'condition': condition,
          'note': note.trim(),
        },
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      await txn.insert('movements', {
        'asset_id': id,
        'type_id': selectedTypeId,
        'action': 'edited',
        'from_room_id': roomId,
        'from_box_id': boxId,
        'to_room_id': roomId,
        'to_box_id': boxId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  Future<void> softDeleteAsset(String id) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'assets',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Active inventory item not found.');
      final asset = rows.first;
      final now = DateTime.now().millisecondsSinceEpoch;
      await txn.update(
        'assets',
        {'deleted_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.insert('movements', {
        'asset_id': id,
        'type_id': asset['type_id'],
        'action': 'deleted',
        'from_room_id': asset['room_id'],
        'from_box_id': asset['box_id'],
        'created_at': now,
      });
    });
  }

  Future<int> softDeleteAllAssets() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      final assets = await txn.query(
        'assets',
        columns: ['id', 'type_id', 'room_id', 'box_id'],
        where: 'deleted_at IS NULL',
      );
      for (final asset in assets) {
        final id = asset['id'] as String;
        await txn.update(
          'assets',
          {'deleted_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
        await txn.insert('movements', {
          'asset_id': id,
          'type_id': asset['type_id'],
          'action': 'deleted',
          'from_room_id': asset['room_id'],
          'from_box_id': asset['box_id'],
          'created_at': now,
          'note': 'Global inventory deletion',
        });
      }
      return assets.length;
    });
  }

  Future<void> restoreAsset(String id) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'assets',
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Deleted inventory item not found.');
      final asset = rows.first;
      final now = DateTime.now().millisecondsSinceEpoch;
      await txn.update(
        'assets',
        {'deleted_at': null},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.insert('movements', {
        'asset_id': id,
        'type_id': asset['type_id'],
        'action': 'restored',
        'to_room_id': asset['room_id'],
        'to_box_id': asset['box_id'],
        'created_at': now,
      });
    });
  }

  Future<int> hardDeleteAllAssets() async {
    final rows = await db.query('assets', columns: ['id']);
    final ids = rows.map((row) => row['id'] as String).toList();
    await _reserveAssetIds(ids);
    return db.transaction((txn) async {
      final currentRows = await txn.query(
        'metadata',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['next_asset_number'],
        limit: 1,
      );
      var nextNumber = currentRows.isEmpty
          ? 1
          : int.tryParse(currentRows.first['value'] as String? ?? '') ?? 1;
      for (final id in ids) {
        final match = RegExp(r'^INV-(\d+)$').firstMatch(id);
        final number = match == null ? null : int.tryParse(match.group(1)!);
        if (number != null && number >= nextNumber) nextNumber = number + 1;
      }
      final count = await txn.rawQuery('SELECT COUNT(*) AS count FROM assets');
      await txn.delete('movements');
      await txn.delete('assets');
      await txn.delete('import_batches');
      await txn.delete(
        'tool_types',
        where: 'canonical_key != ?',
        whereArgs: [defaultToolTypeKey],
      );
      await txn.delete('metadata');
      await txn.insert('metadata', {
        'key': 'next_asset_number',
        'value': '$nextNumber',
      });
      await txn.insert('metadata', {'key': 'seed_complete', 'value': '1'});
      return count.first['count'] as int? ?? 0;
    });
  }

  Future<void> recordImport({
    required String fingerprint,
    required String fileName,
    required int assetCount,
  }) async {
    await db.insert('import_batches', {
      'fingerprint': fingerprint,
      'file_name': fileName,
      'imported_at': DateTime.now().millisecondsSinceEpoch,
      'asset_count': assetCount,
    });
  }

  Future<bool> hasImport(String fingerprint) async => (await db.query(
    'import_batches',
    where: 'fingerprint = ?',
    whereArgs: [fingerprint],
    limit: 1,
  )).isNotEmpty;

  Future<Map<String, Object?>> exportBundle() async {
    final meta = await db.query('metadata');
    return {
      'schemaVersion': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'buildings': await db.query('buildings'),
      'rooms': await db.query('rooms'),
      'boxes': await db.query('boxes'),
      'toolTypes': await db.query('tool_types'),
      'assets': await db.query('assets'),
      'movements': await db.query('movements'),
      'metadata': {for (final row in meta) row['key']: row['value']},
      'importBatches': await db.query('import_batches'),
      'issuedAssetIdHashes': _issuedAssetIdHashes().toList(),
    };
  }

  Future<void> restoreBundle(Map<String, Object?> bundle) async {
    final schemaVersion = (bundle['schemaVersion'] as num?)?.toInt() ?? 1;
    if (schemaVersion != 1 && schemaVersion != 2 && schemaVersion != 3) {
      throw const FormatException('Unsupported backup version.');
    }
    List<Map<String, Object?>> list(String key) {
      final value = bundle[key];
      if (value is! List) {
        throw FormatException('Backup section $key is missing.');
      }
      return value.map((row) => Map<String, Object?>.from(row as Map)).toList();
    }

    final buildings = schemaVersion >= 2
        ? list('buildings')
        : <Map<String, Object?>>[];
    final rooms = list('rooms');
    final boxes = list('boxes');
    final types = list('toolTypes');
    final rawAssets = list('assets');
    final typesById = {for (final type in types) type['id']: type};
    final assets = rawAssets.map((asset) {
      final type = typesById[asset['type_id']];
      final fallback = type == null
          ? ''
          : '${type['name_de'] ?? type['name_bg'] ?? type['name_en'] ?? ''}';
      final names = LocalizedNames.complete(
        de: '${asset['name_de'] ?? ''}',
        bg: '${asset['name_bg'] ?? ''}',
        en: '${asset['name_en'] ?? ''}',
        fallback: fallback,
      );
      return {
        ...asset,
        'name_de': names[0],
        'name_bg': names[1],
        'name_en': names[2],
      };
    }).toList();
    final movements = list('movements');
    final batches = list('importBatches');
    final meta = Map<String, Object?>.from(
      bundle['metadata'] as Map? ?? const {},
    );
    final importedHashes = (bundle['issuedAssetIdHashes'] as List? ?? const [])
        .whereType<String>();
    if (preferences != null) {
      final allHashes = {..._issuedAssetIdHashes(), ...importedHashes};
      await preferences!.setStringList(
        _issuedAssetIdHashesKey,
        allHashes.toList(),
      );
    }
    await _reserveAssetIds(
      assets.map((asset) => asset['id']).whereType<String>(),
    );
    await db.transaction((txn) async {
      await txn.delete('movements');
      await txn.delete('assets');
      await txn.delete('import_batches');
      await txn.delete('boxes');
      await txn.delete('tool_types');
      await txn.delete('rooms');
      await txn.delete('buildings');
      await txn.delete('metadata');
      for (final row in buildings) {
        await txn.insert('buildings', row);
      }
      for (final row in rooms) {
        await txn.insert('rooms', row);
      }
      for (final row in boxes) {
        await txn.insert('boxes', row);
      }
      for (final row in types) {
        await txn.insert('tool_types', row);
      }
      for (final row in assets) {
        await txn.insert('assets', row);
      }
      for (final row in movements) {
        await txn.insert('movements', row);
      }
      for (final row in batches) {
        await txn.insert('import_batches', row);
      }
      for (final entry in meta.entries) {
        await txn.insert('metadata', {
          'key': entry.key,
          'value': entry.value.toString(),
        });
      }
      var nextNumber =
          int.tryParse((meta['next_asset_number'] ?? '1').toString()) ?? 1;
      for (final asset in assets) {
        final match = RegExp(r'^INV-(\d+)$').firstMatch('${asset['id']}');
        final number = match == null ? null : int.tryParse(match.group(1)!);
        if (number != null && number >= nextNumber) nextNumber = number + 1;
      }
      await txn.insert('metadata', {
        'key': 'next_asset_number',
        'value': '$nextNumber',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await _ensureDefaultToolType();
  }

  Future<void> close() => db.close();
}

class LocationDeleteException implements Exception {
  const LocationDeleteException(this.code);

  final String code;
}

class ToolTypeDeleteException implements Exception {
  const ToolTypeDeleteException(this.code);

  final String code;
}

class _SeedType {
  const _SeedType(
    this.de,
    this.bg,
    this.en,
    this.category,
    this.quantity, {
    this.unit = 'piece',
  });

  final String de;
  final String bg;
  final String en;
  final String category;
  final int quantity;
  final String unit;
}
