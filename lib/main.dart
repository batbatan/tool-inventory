// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:getwidget/getwidget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/inventory_database.dart';
import 'l10n/app_strings.dart';
import 'models/localized_names.dart';
import 'services/file_transfer.dart';
import 'widgets/tool_icon_library.dart';

const _paletteSeeds = <String, Color>{
  'green': Color(0xff00796b),
  'gray': Color(0xff666666),
  'blue': Color(0xff2864a0),
  'red': Color(0xffbd3f4b),
};

ThemeData _appTheme(Color seedColor) {
  final generatedScheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    brightness: Brightness.light,
  );
  final scheme =
      (seedColor == _paletteSeeds['gray']
              ? generatedScheme.copyWith(
                  primary: const Color(0xff60666b),
                  onPrimary: Colors.white,
                  primaryContainer: const Color(0xffe1e4e6),
                  onPrimaryContainer: const Color(0xff252a2e),
                  secondary: const Color(0xff687077),
                  onSecondary: Colors.white,
                  secondaryContainer: const Color(0xffe5e8ea),
                  onSecondaryContainer: const Color(0xff282d31),
                  tertiary: const Color(0xff565e64),
                  onTertiary: Colors.white,
                  tertiaryContainer: const Color(0xffdce1e4),
                  onTertiaryContainer: const Color(0xff242a2e),
                  surfaceTint: const Color(0xff60666b),
                  outline: const Color(0xff747c82),
                  outlineVariant: const Color(0xffc7cdd1),
                  inversePrimary: const Color(0xffc0c6ca),
                )
              : generatedScheme)
          .copyWith(surface: const Color(0xfff2f4f6));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xfff2f4f6),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xfff2f4f6),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xffe0e3e7)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xfff2f4f6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xffe0e3e7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: scheme.primary.withValues(alpha: .14),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
    dividerColor: const Color(0xffe0e3e7),
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const InventoryBootstrap());
}

class InventoryBootstrap extends StatefulWidget {
  const InventoryBootstrap({super.key, this.seedInitialInventory = true});

  final bool seedInitialInventory;

  @override
  State<InventoryBootstrap> createState() => _InventoryBootstrapState();
}

class _InventoryBootstrapState extends State<InventoryBootstrap> {
  InventoryDatabase? database;
  SharedPreferences? preferences;
  String language = 'bg';
  bool startupFailed = false;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    if (startupFailed && mounted) setState(() => startupFailed = false);
    try {
      final loadedPreferences = await SharedPreferences.getInstance();
      final deviceLanguage =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      final initialLanguage =
          loadedPreferences.getString('language') ??
          (['bg', 'de', 'en'].contains(deviceLanguage) ? deviceLanguage : 'bg');
      if (mounted) setState(() => language = initialLanguage);

      final loadedDatabase = await InventoryDatabase.open(
        preferences: loadedPreferences,
        seedInitialInventory: widget.seedInitialInventory,
      );
      if (!mounted) {
        await loadedDatabase.close();
        return;
      }
      setState(() {
        preferences = loadedPreferences;
        database = loadedDatabase;
      });
    } catch (_) {
      if (mounted) setState(() => startupFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (database != null && preferences != null) {
      return ToolInventoryApp(
        database: database!,
        preferences: preferences!,
        initialLanguage: language,
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppStrings(Locale(language)).t('app_title'),
      locale: Locale(language),
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff5d6670),
          brightness: Brightness.light,
        ),
      ),
      home: LogoLoadingScreen(failed: startupFailed, onRetry: initialize),
    );
  }
}

class LogoLoadingScreen extends StatefulWidget {
  const LogoLoadingScreen({
    super.key,
    required this.failed,
    required this.onRetry,
  });

  final bool failed;
  final Future<void> Function() onRetry;

  @override
  State<LogoLoadingScreen> createState() => _LogoLoadingScreenState();
}

class _LogoLoadingScreenState extends State<LogoLoadingScreen> {
  @override
  Widget build(BuildContext context) {
    const background = Color(0xff505760);
    final strings = AppStrings.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: background,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/tool_inventory_logo.png',
                  key: const ValueKey('startup-logo'),
                  width: 184,
                  height: 184,
                  fit: BoxFit.cover,
                ),
                if (!widget.failed) ...[
                  const SizedBox(height: 22),
                  SizedBox(
                    width: 184,
                    child: LinearProgressIndicator(
                      key: const ValueKey('startup-progress'),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: Colors.white24,
                      color: Colors.white,
                    ),
                  ),
                ],
                if (widget.failed) ...[
                  const SizedBox(height: 24),
                  Text(
                    strings.t('startup_error'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: widget.onRetry,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: Text(strings.t('retry')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ToolInventoryApp extends StatefulWidget {
  const ToolInventoryApp({
    super.key,
    required this.database,
    required this.preferences,
    this.initialLanguage = 'bg',
  });

  final InventoryDatabase database;
  final SharedPreferences preferences;
  final String initialLanguage;

  @override
  State<ToolInventoryApp> createState() => _ToolInventoryAppState();
}

class _ToolInventoryAppState extends State<ToolInventoryApp> {
  late String language = widget.initialLanguage;
  late String colorScheme =
      _paletteSeeds.containsKey(widget.preferences.getString('color_scheme'))
      ? widget.preferences.getString('color_scheme')!
      : 'gray';

  Future<void> changeLanguage(String value) async {
    setState(() => language = value);
    await widget.preferences.setString('language', value);
  }

  Future<void> changeColorScheme(String value) async {
    if (!_paletteSeeds.containsKey(value)) return;
    setState(() => colorScheme = value);
    await widget.preferences.setString('color_scheme', value);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => AppStrings.of(context).t('app_title'),
    locale: Locale(language),
    supportedLocales: AppStrings.supportedLocales,
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: _appTheme(_paletteSeeds[colorScheme]!),
    home: InventoryHome(
      database: widget.database,
      onLanguageChanged: changeLanguage,
      colorScheme: colorScheme,
      onColorSchemeChanged: changeColorScheme,
    ),
  );
}

class InventoryHome extends StatefulWidget {
  const InventoryHome({
    super.key,
    required this.database,
    required this.onLanguageChanged,
    required this.colorScheme,
    required this.onColorSchemeChanged,
  });
  final InventoryDatabase database;
  final Future<void> Function(String) onLanguageChanged;
  final String colorScheme;
  final Future<void> Function(String) onColorSchemeChanged;

  @override
  State<InventoryHome> createState() => _InventoryHomeState();
}

class _InventoryHomeState extends State<InventoryHome> {
  static const int _noBuildingFilter = -2;

  int page = 0;
  bool loading = true;
  String search = '';
  String historySearch = '';
  String? historyConditionFilter;
  DateTimeRange? historyDateRange;
  String historyActionFilter = 'all';
  int? roomFilter;
  int? boxFilter;
  int? buildingFilter;
  List<Map<String, Object?>> items = [];
  List<Map<String, Object?>> types = [];
  List<Map<String, Object?>> rooms = [];
  List<Map<String, Object?>> boxes = [];
  List<Map<String, Object?>> buildings = [];
  List<Map<String, Object?>> conditions = [];
  List<Map<String, Object?>> history = [];
  Map<String, int> counts = {};
  final Map<String, bool> settingsExpanded = {};
  final transfer = FileTransferService();

  AppStrings get s => AppStrings.of(context);

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final results = await Future.wait([
      widget.database.inventory(),
      widget.database.types(),
      widget.database.rooms(),
      widget.database.allBoxes(),
      widget.database.buildings(),
      widget.database.movementHistory(),
      widget.database.counts(),
      widget.database.conditions(),
    ]);
    if (!mounted) return;
    final nextItems = results[0] as List<Map<String, Object?>>;
    final nextTypes = results[1] as List<Map<String, Object?>>;
    final nextRooms = results[2] as List<Map<String, Object?>>;
    final nextBoxes = results[3] as List<Map<String, Object?>>;
    final nextBuildings = results[4] as List<Map<String, Object?>>;
    final nextHistory = results[5] as List<Map<String, Object?>>;
    final nextCounts = results[6] as Map<String, int>;
    final nextConditions = results[7] as List<Map<String, Object?>>;
    var nextBuildingFilter = buildingFilter;
    if (nextBuildingFilter != null &&
        nextBuildingFilter != _noBuildingFilter &&
        !nextBuildings.any((row) => row['id'] == nextBuildingFilter)) {
      nextBuildingFilter = null;
    }
    var nextRoomFilter = roomFilter;
    var nextBoxFilter = boxFilter;
    final selectedRoom = nextRoomFilter == null
        ? null
        : nextRooms.where((row) => row['id'] == nextRoomFilter).firstOrNull;
    if (nextRoomFilter != null && selectedRoom == null) {
      nextRoomFilter = null;
      nextBoxFilter = null;
    } else if (selectedRoom != null) {
      nextBuildingFilter =
          selectedRoom['building_id'] as int? ?? _noBuildingFilter;
    }
    final selectedBox = nextBoxFilter == null
        ? null
        : nextBoxes.where((row) => row['id'] == nextBoxFilter).firstOrNull;
    if (nextBoxFilter != null && selectedBox == null) {
      nextBoxFilter = null;
    } else if (selectedBox != null) {
      final boxRoom = nextRooms
          .where((row) => row['id'] == selectedBox['room_id'])
          .firstOrNull;
      if (boxRoom == null) {
        nextBoxFilter = null;
      } else {
        nextRoomFilter = boxRoom['id'] as int;
        nextBuildingFilter =
            boxRoom['building_id'] as int? ?? _noBuildingFilter;
      }
    }
    setState(() {
      items = nextItems;
      types = nextTypes;
      rooms = nextRooms;
      boxes = nextBoxes;
      buildings = nextBuildings;
      history = nextHistory;
      counts = nextCounts;
      conditions = nextConditions;
      buildingFilter = nextBuildingFilter;
      roomFilter = nextRoomFilter;
      boxFilter = nextBoxFilter;
      loading = false;
    });
  }

  void _toggleSettingsSection(String id) {
    setState(() => settingsExpanded[id] = !(settingsExpanded[id] ?? false));
  }

  String nameOf(Map<String, Object?> row) {
    final key = switch (s.languageCode) {
      'bg' => 'name_bg',
      'de' => 'name_de',
      _ => 'name_en',
    };
    final value = (row[key] ?? '').toString();
    return value.isEmpty ? (row['name_de'] ?? '').toString() : value;
  }

  String typeNameOf(Map<String, Object?> row) =>
      _localizedTypeName(row, s.languageCode);

  String boxOf(Map<String, Object?> row) =>
      _boxLabel({'name': row['box_name'], 'is_default': row['is_default']}, s);

  String conditionName(Map<String, Object?> row) {
    final key = switch (s.languageCode) {
      'bg' => 'name_bg',
      'de' => 'name_de',
      _ => 'name_en',
    };
    final value = (row[key] ?? '').toString();
    return value.isEmpty ? (row['name_de'] ?? '').toString() : value;
  }

  List<Map<String, Object?>> get filteredHistory {
    final query = historySearch.trim().toLowerCase();
    return history.where((row) {
      final action = '${row['action'] ?? ''}';
      if (historyActionFilter != 'all' && action != historyActionFilter) {
        return false;
      }
      if (historyConditionFilter != null &&
          row['asset_condition'] != historyConditionFilter) {
        return false;
      }
      final date = DateTime.fromMillisecondsSinceEpoch(
        row['created_at'] as int? ?? 0,
      );
      if (historyDateRange != null) {
        final start = DateTime(
          historyDateRange!.start.year,
          historyDateRange!.start.month,
          historyDateRange!.start.day,
        );
        final endExclusive = DateTime(
          historyDateRange!.end.year,
          historyDateRange!.end.month,
          historyDateRange!.end.day + 1,
        );
        if (date.isBefore(start) || !date.isBefore(endExclusive)) return false;
      }
      final searchable =
          '${nameOf(row)} ${typeNameOf(row)} ${row['asset_id']} ${row['name_de']} ${row['name_bg']} ${row['name_en']}'
                  ' ${row['type_name_de']} ${row['type_name_bg']} ${row['type_name_en']}'
              .toLowerCase();
      return query.isEmpty || searchable.contains(query);
    }).toList();
  }

  Future<void> _pickHistoryDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: historyDateRange,
    );
    if (picked != null) setState(() => historyDateRange = picked);
  }

  Future<void> _restoreFromHistory(Map<String, Object?> row) async {
    final id = '${row['asset_id']}';
    try {
      await widget.database.restoreAsset(id);
      await refresh();
      notify(s.t('tool_restored'));
    } catch (error) {
      notify('${s.t('error')}: $error');
    }
  }

  Future<void> _deleteAllTools() async {
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_sweep_outlined, color: Color(0xffb33e37)),
        title: Text(s.t('global_delete_title')),
        content: Text(s.t('global_delete_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.t('cancel')),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, 'soft'),
            child: Text(s.t('delete_all_soft')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, 'hard'),
            child: Text(s.t('delete_without_trace')),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'hard') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xffb33e37),
          ),
          title: Text(s.t('delete_without_trace')),
          content: Text(s.t('delete_without_trace_warning')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffb33e37),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.t('delete_forever')),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await widget.database.hardDeleteAllAssets();
      await refresh();
      notify(s.t('global_delete_complete'));
      return;
    }
    await widget.database.softDeleteAllAssets();
    await refresh();
    notify(s.t('global_delete_complete'));
  }

  void notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> addTool() async {
    if (rooms.isEmpty) await _addRoom();
    if (rooms.isEmpty || !mounted) return;
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => _AddToolDialog(
        db: widget.database,
        types: types,
        rooms: rooms,
        strings: s,
      ),
    );
    if (selected == true) {
      await refresh();
      notify(s.t('asset_added'));
    }
  }

  Future<void> _addRoom() async {
    final result = await showDialog<_RoomEditorValue>(
      context: context,
      builder: (context) => _RoomEditorDialog(
        strings: s,
        title: s.t('add_room'),
        buildings: buildings,
      ),
    );
    if (result == null || result.name.isEmpty) return;
    try {
      await widget.database.addRoom(
        result.name,
        description: result.description,
        buildingId: result.buildingId,
      );
      await refresh();
      notify(s.t('room_added'));
    } catch (_) {
      notify(s.t('room_exists'));
    }
  }

  Future<void> _editRoom(Map<String, Object?> room) async {
    final result = await showDialog<_RoomEditorValue>(
      context: context,
      builder: (context) => _RoomEditorDialog(
        strings: s,
        title: s.t('edit_room'),
        buildings: buildings,
        initialName: '${room['name']}',
        initialDescription: '${room['description'] ?? ''}',
        initialBuildingId: room['building_id'] as int?,
      ),
    );
    if (result == null || result.name.isEmpty) return;
    try {
      await widget.database.updateRoomName(
        room['id'] as int,
        result.name,
        description: result.description,
        buildingId: result.buildingId,
      );
      await refresh();
    } catch (_) {
      notify(s.t('room_exists'));
    }
  }

  Future<void> _toggleRoomFavorite(Map<String, Object?> room) async {
    await widget.database.setRoomFavorite(
      room['id'] as int,
      room['is_favorite'] != 1,
    );
    await refresh();
  }

  Future<void> _addBuilding() async {
    final result = await showDialog<_BuildingEditorValue>(
      context: context,
      builder: (context) =>
          _BuildingEditorDialog(strings: s, title: s.t('add_building')),
    );
    if (result == null || result.name.isEmpty) return;
    try {
      await widget.database.addBuilding(
        name: result.name,
        address: result.address,
        description: result.description,
      );
      await refresh();
      notify(s.t('building_added'));
    } catch (_) {
      notify(s.t('building_exists'));
    }
  }

  Future<void> _editBuilding(Map<String, Object?> building) async {
    final result = await showDialog<_BuildingEditorValue>(
      context: context,
      builder: (context) => _BuildingEditorDialog(
        strings: s,
        title: s.t('edit_building'),
        initialName: '${building['name']}',
        initialAddress: '${building['address'] ?? ''}',
        initialDescription: '${building['description'] ?? ''}',
      ),
    );
    if (result == null || result.name.isEmpty) return;
    try {
      await widget.database.updateBuilding(
        building['id'] as int,
        name: result.name,
        address: result.address,
        description: result.description,
      );
      await refresh();
    } catch (_) {
      notify(s.t('building_exists'));
    }
  }

  Future<void> _deleteBuilding(Map<String, Object?> building) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Color(0xffb33e37)),
        title: Text(s.t('delete_building')),
        content: Text(s.t('confirm_delete_building')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteBuilding(building['id'] as int);
      await refresh();
      notify(s.t('building_deleted'));
    } on LocationDeleteException catch (error) {
      notify(
        error.code == 'building_contains_tools'
            ? s.t('building_contains_tools')
            : s.t('error'),
      );
    }
  }

  Future<void> _deleteRoom(Map<String, Object?> room) async {
    final isDefault = room['is_default'] == 1;
    if (isDefault) {
      notify(s.t('default_room_protected'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Color(0xffb33e37)),
        title: Text(s.t('delete_room')),
        content: Text(s.t('confirm_delete_room')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteRoom(room['id'] as int);
      if (roomFilter == room['id']) roomFilter = null;
      await refresh();
      notify(s.t('room_deleted'));
    } on LocationDeleteException catch (error) {
      final key = switch (error.code) {
        'default_room' => 'default_room_protected',
        'room_contains_tools' => 'room_contains_tools',
        _ => 'error',
      };
      notify(s.t(key));
    }
  }

  Future<void> _deleteBox(Map<String, Object?> box) async {
    if (box['is_default'] == 1) {
      notify(s.t('default_box_protected'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Color(0xffb33e37)),
        title: Text(s.t('delete_box')),
        content: Text(s.t('confirm_delete_box')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteBox(box['id'] as int);
      await refresh();
      notify(s.t('box_deleted'));
    } on LocationDeleteException catch (error) {
      final key = switch (error.code) {
        'default_box' => 'default_box_protected',
        'box_contains_tools' => 'box_contains_tools',
        _ => 'error',
      };
      notify(s.t(key));
    }
  }

  Future<void> _addType() async {
    final result = await showDialog<_ToolTypeEditorValue>(
      context: context,
      builder: (context) =>
          _ToolTypeEditorDialog(strings: s, title: s.t('add_type')),
    );
    if (result == null) return;
    try {
      await widget.database.addType(
        nameDe: result.nameDe,
        nameBg: result.nameBg,
        nameEn: result.nameEn,
        category: 'Other',
        unit: 'piece',
      );
      await refresh();
      notify(s.t('type_added'));
    } catch (error) {
      notify(_typeSaveError(error));
    }
  }

  Future<void> _editType(Map<String, Object?> type) async {
    final result = await showDialog<_ToolTypeEditorValue>(
      context: context,
      builder: (context) => _ToolTypeEditorDialog(
        strings: s,
        title: s.t('edit_type'),
        initialNameDe: '${type['name_de'] ?? ''}',
        initialNameBg: '${type['name_bg'] ?? ''}',
        initialNameEn: '${type['name_en'] ?? ''}',
      ),
    );
    if (result == null) return;
    try {
      await widget.database.updateType(
        type['id'] as int,
        nameDe: result.nameDe,
        nameBg: result.nameBg,
        nameEn: result.nameEn,
        category: '${type['category'] ?? 'Other'}',
      );
      await refresh();
      notify(s.t('type_updated'));
    } catch (error) {
      notify(_typeSaveError(error));
    }
  }

  String _typeSaveError(Object error) {
    if (error is StateError && error.message == 'type_exists') {
      return s.t('type_exists');
    }
    if (error is ArgumentError) return s.t('type_required');
    return '${s.t('error')}: $error';
  }

  Future<void> _deleteType(Map<String, Object?> type) async {
    if (type['canonical_key'] == InventoryDatabase.defaultToolTypeKey) {
      notify(s.t('default_type_protected'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Color(0xffb33e37)),
        title: Text(s.t('delete_type')),
        content: Text(s.t('confirm_delete_type')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteType(type['id'] as int);
      await refresh();
      notify(s.t('type_deleted'));
    } on ToolTypeDeleteException catch (error) {
      final key = error.code == 'type_in_use'
          ? 'type_in_use'
          : error.code == 'default_type'
          ? 'default_type_protected'
          : 'error';
      notify(s.t(key));
    }
  }

  Future<void> _addCondition() async {
    final de = TextEditingController();
    final bg = TextEditingController();
    final en = TextEditingController();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('add_condition')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: de,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: s.t('condition_name_de'),
                  ),
                ),
                TextField(
                  controller: bg,
                  decoration: InputDecoration(
                    labelText: s.t('condition_name_bg'),
                  ),
                ),
                TextField(
                  controller: en,
                  decoration: InputDecoration(
                    labelText: s.t('condition_name_en'),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, [de.text, bg.text, en.text]),
            child: Text(s.t('add')),
          ),
        ],
      ),
    );
    de.dispose();
    bg.dispose();
    en.dispose();
    if (result == null) return;
    if (result.any((name) => name.trim().isEmpty)) {
      notify(s.t('condition_required'));
      return;
    }
    try {
      await widget.database.addCondition(
        nameDe: result[0],
        nameBg: result[1],
        nameEn: result[2],
      );
      await refresh();
      notify(s.t('condition_added'));
    } catch (_) {
      notify(s.t('condition_exists'));
    }
  }

  Future<void> openDetails(Map<String, Object?> row) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ToolDetailsDialog(
        db: widget.database,
        row: row,
        rooms: rooms,
        conditions: conditions,
        strings: s,
        nameOf: nameOf,
        typeNameOf: typeNameOf,
        boxOf: boxOf,
        types: types,
        onChanged: refresh,
        notify: notify,
      ),
    );
    await refresh();
  }

  List<Map<String, Object?>> get filteredItems {
    final query = search.trim().toLowerCase();
    return items.where((row) {
      final rowBuildingId = row['building_id'] as int?;
      final matchesBuilding =
          buildingFilter == null ||
          (buildingFilter == _noBuildingFilter
              ? rowBuildingId == null
              : rowBuildingId == buildingFilter);
      final matchesRoom = roomFilter == null || row['room_id'] == roomFilter;
      final matchesBox = boxFilter == null || row['box_id'] == boxFilter;
      final text =
          '${nameOf(row)} ${typeNameOf(row)} ${row['name_de']} ${row['name_bg']} ${row['name_en']} ${row['type_name_de']} ${row['type_name_bg']} ${row['type_name_en']} ${row['id']} ${row['building_name']} ${row['room_name']} ${row['box_name']}'
              .toLowerCase();
      return matchesBuilding &&
          matchesRoom &&
          matchesBox &&
          (query.isEmpty || text.contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      s.t('overview'),
      s.t('inventory'),
      s.t('rooms'),
      s.t('history'),
      s.t('settings'),
    ];
    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.space_dashboard_outlined),
        selectedIcon: const Icon(Icons.space_dashboard_rounded),
        label: s.t('overview'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.handyman_outlined),
        selectedIcon: const Icon(Icons.handyman_rounded),
        label: s.t('inventory'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.meeting_room_outlined),
        selectedIcon: const Icon(Icons.meeting_room_rounded),
        label: s.t('rooms'),
      ),
      NavigationDestination(
        key: const ValueKey('nav-history'),
        icon: const Icon(Icons.history_rounded),
        label: s.t('history'),
      ),
      NavigationDestination(
        key: const ValueKey('nav-settings'),
        icon: const Icon(Icons.tune_rounded),
        selectedIcon: const Icon(Icons.tune_rounded),
        label: s.t('settings'),
      ),
    ];
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 22,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/tool_inventory_logo.png',
                width: 42,
                height: 42,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 11),
            Flexible(
              child: Text(
                titles[page],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (width > 650)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  s.t('app_title'),
                  style: TextStyle(
                    color: Colors.blueGrey.shade500,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : _pageBody(),
      bottomNavigationBar: width < 960
          ? NavigationBar(
              selectedIndex: page,
              onDestinationSelected: (value) => setState(() => page = value),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
              destinations: destinations,
            )
          : null,
      drawer: width >= 960 ? null : null,
    );
  }

  Widget _pageBody() {
    final child = switch (page) {
      0 => _dashboard(),
      1 => _inventoryPage(),
      2 => _roomsPage(),
      3 => _historyPage(),
      _ => _settingsPage(),
    };
    return Row(
      children: [
        if (MediaQuery.sizeOf(context).width >= 960)
          NavigationRail(
            selectedIndex: page,
            onDestinationSelected: (value) => setState(() => page = value),
            labelType: NavigationRailLabelType.all,
            destinations: [
              NavigationRailDestination(
                icon: const Icon(Icons.space_dashboard_outlined),
                selectedIcon: const Icon(Icons.space_dashboard_rounded),
                label: Text(s.t('overview')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.handyman_outlined),
                selectedIcon: const Icon(Icons.handyman_rounded),
                label: Text(s.t('inventory')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.meeting_room_outlined),
                selectedIcon: const Icon(Icons.meeting_room_rounded),
                label: Text(s.t('rooms')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.history_rounded),
                label: Text(s.t('history')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.tune_rounded),
                label: Text(s.t('settings')),
              ),
            ],
          ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: child,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dashboard() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
    children: [
      _HeroPanel(
        title: s.t('welcome'),
        subtitle: s.t('dashboard_subtitle'),
        count: counts['assets'] ?? 0,
        action: s.t('inventory'),
        onTap: () => setState(() => page = 1),
      ),
      const SizedBox(height: 18),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 700 ? 4 : 2;
          const spacing = 12.0;
          final childAspectRatio = columns == 4 ? 1.8 : 1.55;
          final cardHeight =
              (constraints.maxWidth - spacing * (columns - 1)) /
              columns /
              childAspectRatio;
          final cards = [
            _MetricCard(
              height: cardHeight,
              label: s.t('tracked_tools'),
              value: '${counts['assets'] ?? 0}',
              icon: Icons.handyman_outlined,
              color: const Color(0xff5d6670),
            ),
            _MetricCard(
              height: cardHeight,
              label: s.t('building_count'),
              value: '${counts['buildings'] ?? 0}',
              icon: Icons.apartment_outlined,
              color: const Color(0xff7654c8),
            ),
            _MetricCard(
              height: cardHeight,
              label: s.t('locations'),
              value: '${counts['rooms'] ?? 0}',
              icon: Icons.meeting_room_outlined,
              color: const Color(0xffc4781c),
            ),
            _MetricCard(
              height: cardHeight,
              label: s.t('boxes'),
              value: '${counts['boxes'] ?? 0}',
              icon: Icons.inventory_2_outlined,
              color: const Color(0xff3976ba),
            ),
          ];
          return GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: childAspectRatio,
            children: cards,
          );
        },
      ),
      const SizedBox(height: 20),
      _SectionTitle(
        title: s.t('recent_activity'),
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: s.t('add_tool'),
              visualDensity: VisualDensity.compact,
              onPressed: addTool,
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onPrimaryContainer,
              ),
              icon: const Icon(Icons.add_rounded),
            ),
            TextButton(
              onPressed: () => setState(() => page = 3),
              child: Text(s.t('see_all')),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (history.isEmpty)
        _EmptyState(icon: Icons.history, title: s.t('no_history'))
      else
        ...history
            .take(5)
            .map(
              (row) => _HistoryTile(
                row: row,
                strings: s,
                name: nameOf(row),
                isRecent: true,
              ),
            ),
    ],
  );

  Widget _inventoryPage() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 10, 22, 100),
    children: [
      TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: s.t('search'),
        ),
        onChanged: (value) => setState(() => search = value),
      ),
      const SizedBox(height: 11),
      _filters(),
      const SizedBox(height: 12),
      Row(
        children: [
          Text(
            '${filteredItems.length} ${s.t('inventory_count').toLowerCase()}',
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: addTool,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            icon: const Icon(Icons.add_rounded, size: 19),
            label: Text(s.t('add_tool')),
          ),
        ],
      ),
      if (filteredItems.isEmpty)
        _EmptyState(icon: Icons.search_off_rounded, title: s.t('no_tools'))
      else
        ...filteredItems.map(
          (row) => _ToolTile(
            row: row,
            name: nameOf(row),
            typeLabel: typeNameOf(row),
            building: '${row['building_name'] ?? ''}'.trim(),
            room: '${row['room_name'] ?? ''}',
            box: boxOf(row),
            onTap: () => openDetails(row),
          ),
        ),
    ],
  );

  Widget _filters() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      _FilterMenu(
        label: s.t('filter_building'),
        value: buildingFilter,
        allLabel: s.t('all_buildings'),
        options: [
          _Choice(_noBuildingFilter, s.t('no_building')),
          ...buildings.map(
            (row) => _Choice(row['id'] as int, row['name'] as String),
          ),
        ],
        onChanged: (value) => setState(() {
          buildingFilter = value;
          roomFilter = null;
          boxFilter = null;
        }),
      ),
      _FilterMenu(
        label: s.t('filter_room'),
        value: roomFilter,
        allLabel: s.t('all_rooms'),
        options: rooms
            .where((room) {
              if (buildingFilter == null) return true;
              final id = room['building_id'] as int?;
              return buildingFilter == _noBuildingFilter
                  ? id == null
                  : id == buildingFilter;
            })
            .map((row) => _Choice(row['id'] as int, row['name'] as String))
            .toList(),
        onChanged: (value) => setState(() {
          roomFilter = value;
          boxFilter = null;
          if (value != null) {
            final room = rooms.where((row) => row['id'] == value).firstOrNull;
            buildingFilter = room?['building_id'] as int? ?? _noBuildingFilter;
          }
        }),
      ),
      _FilterMenu(
        label: s.t('filter_box'),
        value: boxFilter,
        allLabel: s.t('all_boxes'),
        options: boxes
            .where((box) {
              if (roomFilter != null) return box['room_id'] == roomFilter;
              if (buildingFilter == null) return true;
              final room = rooms
                  .where((row) => row['id'] == box['room_id'])
                  .firstOrNull;
              final id = room?['building_id'] as int?;
              return buildingFilter == _noBuildingFilter
                  ? id == null
                  : id == buildingFilter;
            })
            .map((box) {
              final label = _boxLabel(box, s);
              if (roomFilter != null) return _Choice(box['id'] as int, label);
              final roomName = rooms
                  .where((room) => room['id'] == box['room_id'])
                  .map((room) => '${room['name']}')
                  .firstOrNull;
              return _Choice(
                box['id'] as int,
                roomName == null ? label : '$label · $roomName',
              );
            })
            .toList(),
        onChanged: (value) => setState(() {
          boxFilter = value;
          if (value != null) {
            final box = boxes.where((row) => row['id'] == value).firstOrNull;
            final room = box == null
                ? null
                : rooms.where((row) => row['id'] == box['room_id']).firstOrNull;
            if (box != null && room != null) {
              roomFilter = room['id'] as int;
              buildingFilter = room['building_id'] as int? ?? _noBuildingFilter;
            }
          }
        }),
      ),
      if (buildingFilter != null ||
          roomFilter != null ||
          boxFilter != null ||
          search.isNotEmpty)
        TextButton(
          onPressed: () => setState(() {
            buildingFilter = null;
            roomFilter = null;
            boxFilter = null;
            search = '';
          }),
          child: Text(s.t('clear_filters')),
        ),
    ],
  );

  Widget _roomsPage() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 10, 22, 100),
    children: [
      _HeroPanel(
        title: s.t('locations'),
        subtitle: s.t('box_default_description'),
        count: rooms.length,
        action: s.t('add_room'),
        onTap: _addRoom,
      ),
      const SizedBox(height: 18),
      if (rooms.isEmpty)
        _EmptyState(
          icon: Icons.meeting_room_outlined,
          title: s.t('empty_rooms'),
        )
      else
        ...rooms.map((room) {
          final roomItems = items
              .where((row) => row['room_id'] == room['id'])
              .length;
          final buildingName = '${room['building_name'] ?? ''}'.trim();
          final buildingAddress = '${room['building_address'] ?? ''}'.trim();
          final notes = '${room['description'] ?? ''}'.trim();
          final colorScheme = Theme.of(context).colorScheme;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => setState(() {
                roomFilter = room['id'] as int;
                buildingFilter =
                    room['building_id'] as int? ?? _noBuildingFilter;
                boxFilter = null;
                page = 1;
              }),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.meeting_room_outlined,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${room['name'] ?? ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    _HistoryLocationLine(
                      icon: Icons.handyman_outlined,
                      color: colorScheme.primary,
                      label: '$roomItems ${s.t('room_summary')}',
                    ),
                    if (buildingName.isNotEmpty)
                      _HistoryLocationLine(
                        icon: Icons.apartment_outlined,
                        color: const Color(0xff7654c8),
                        maxLines: 2,
                        label:
                            '$buildingName${buildingAddress.isEmpty ? '' : ' · $buildingAddress'}',
                      ),
                    if (notes.isNotEmpty)
                      _HistoryLocationLine(
                        icon: Icons.notes_outlined,
                        color: Colors.blueGrey.shade500,
                        maxLines: 2,
                        label: '${s.t('notes')}: $notes',
                      ),
                    const SizedBox(height: 5),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: s.t('favorite'),
                            onPressed: () => _toggleRoomFavorite(room),
                            visualDensity: VisualDensity.compact,
                            iconSize: 21,
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 40,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              room['is_favorite'] == 1
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: room['is_favorite'] == 1
                                  ? const Color(0xffffc107)
                                  : Colors.blueGrey.shade400,
                            ),
                          ),
                          IconButton(
                            tooltip: s.t('edit'),
                            onPressed: () => _editRoom(room),
                            visualDensity: VisualDensity.compact,
                            iconSize: 20,
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 40,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          if (room['is_default'] != 1)
                            IconButton(
                              tooltip: s.t('delete_room'),
                              onPressed: () => _deleteRoom(room),
                              color: const Color(0xffb33e37),
                              visualDensity: VisualDensity.compact,
                              iconSize: 20,
                              constraints: const BoxConstraints.tightFor(
                                width: 40,
                                height: 40,
                              ),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
    ],
  );

  Widget _historyPage() {
    final visibleHistory = filteredHistory;
    final rangeText = historyDateRange == null
        ? s.t('filter_date')
        : '${_shortDate(historyDateRange!.start)} – ${_shortDate(historyDateRange!.end)}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 100),
      children: [
        _HeroPanel(
          title: s.t('history'),
          subtitle: s.t('history_intro'),
          count: visibleHistory.length,
          action: s.t('inventory'),
          onTap: () => setState(() => page = 1),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('history-search'),
          decoration: InputDecoration(
            hintText: s.t('history_search'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: historySearch.isEmpty
                ? null
                : IconButton(
                    tooltip: s.t('clear_filters'),
                    onPressed: () => setState(() => historySearch = ''),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
          onChanged: (value) => setState(() => historySearch = value),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: Text(s.t('all')),
              selected: historyActionFilter == 'all',
              onSelected: (_) => setState(() => historyActionFilter = 'all'),
            ),
            FilterChip(
              avatar: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(s.t('deleted_filter')),
              selected: historyActionFilter == 'deleted',
              onSelected: (_) =>
                  setState(() => historyActionFilter = 'deleted'),
            ),
            FilterChip(
              label: Text(s.t('action_moved')),
              selected: historyActionFilter == 'moved',
              onSelected: (_) => setState(() => historyActionFilter = 'moved'),
            ),
            FilterChip(
              label: Text(s.t('action_added')),
              selected: historyActionFilter == 'added',
              onSelected: (_) => setState(() => historyActionFilter = 'added'),
            ),
            FilterChip(
              label: Text(s.t('action_edited')),
              selected: historyActionFilter == 'edited',
              onSelected: (_) => setState(() => historyActionFilter = 'edited'),
            ),
            FilterChip(
              label: Text(s.t('action_imported')),
              selected: historyActionFilter == 'imported',
              onSelected: (_) =>
                  setState(() => historyActionFilter = 'imported'),
            ),
            FilterChip(
              label: Text(s.t('action_restored')),
              selected: historyActionFilter == 'restored',
              onSelected: (_) =>
                  setState(() => historyActionFilter = 'restored'),
            ),
            OutlinedButton.icon(
              onPressed: _pickHistoryDateRange,
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(rangeText),
            ),
            if (historyDateRange != null)
              IconButton(
                tooltip: s.t('clear_filters'),
                onPressed: () => setState(() => historyDateRange = null),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: historyConditionFilter ?? '',
          decoration: InputDecoration(
            labelText: s.t('filter_condition'),
            prefixIcon: const Icon(Icons.health_and_safety_outlined),
          ),
          items: [
            DropdownMenuItem(value: '', child: Text(s.t('all_conditions'))),
            ...conditions.map(
              (condition) => DropdownMenuItem(
                value: '${condition['code']}',
                child: Text(conditionName(condition)),
              ),
            ),
          ],
          onChanged: (value) => setState(
            () => historyConditionFilter = value == null || value.isEmpty
                ? null
                : value,
          ),
        ),
        const SizedBox(height: 14),
        if (visibleHistory.isEmpty)
          _EmptyState(icon: Icons.history, title: s.t('no_history'))
        else
          ...visibleHistory.map(
            (row) => _HistoryTile(
              row: row,
              strings: s,
              name: nameOf(row),
              onRestore:
                  historyActionFilter == 'deleted' &&
                      row['action'] == 'deleted' &&
                      row['asset_deleted_at'] != null
                  ? () => _restoreFromHistory(row)
                  : null,
            ),
          ),
      ],
    );
  }

  String _shortDate(DateTime date) => '${date.day}.${date.month}.${date.year}';

  Widget _settingsPage() => ListView(
    key: const ValueKey('settings-list'),
    padding: const EdgeInsets.fromLTRB(22, 10, 22, 100),
    children: [
      _HeroPanel(
        title: s.t('settings'),
        subtitle: s.t('settings_intro'),
        count: 3,
        action: s.t('language'),
        onTap: () {},
      ),
      const SizedBox(height: 18),
      _SettingsSection(
        id: 'language',
        expanded: settingsExpanded['language'] ?? false,
        onToggle: () => _toggleSettingsSection('language'),
        icon: Icons.translate_rounded,
        title: s.t('appearance'),
        subtitle: s.t('choose_language'),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _LanguageChoice(
              code: 'bg',
              title: 'Български',
              selected: s.languageCode == 'bg',
              onTap: () => widget.onLanguageChanged('bg'),
            ),
            _LanguageChoice(
              code: 'de',
              title: 'Deutsch',
              selected: s.languageCode == 'de',
              onTap: () => widget.onLanguageChanged('de'),
            ),
            _LanguageChoice(
              code: 'en',
              title: 'English',
              selected: s.languageCode == 'en',
              onTap: () => widget.onLanguageChanged('en'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'color',
        expanded: settingsExpanded['color'] ?? false,
        onToggle: () => _toggleSettingsSection('color'),
        icon: Icons.palette_outlined,
        title: s.t('color_scheme'),
        subtitle: s.t('choose_color_scheme'),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _PaletteChoice(
              title: s.t('scheme_green'),
              color: _paletteSeeds['green']!,
              selected: widget.colorScheme == 'green',
              onTap: () => widget.onColorSchemeChanged('green'),
            ),
            _PaletteChoice(
              title: s.t('scheme_gray'),
              color: _paletteSeeds['gray']!,
              selected: widget.colorScheme == 'gray',
              onTap: () => widget.onColorSchemeChanged('gray'),
            ),
            _PaletteChoice(
              title: s.t('scheme_blue'),
              color: _paletteSeeds['blue']!,
              selected: widget.colorScheme == 'blue',
              onTap: () => widget.onColorSchemeChanged('blue'),
            ),
            _PaletteChoice(
              title: s.t('scheme_red'),
              color: _paletteSeeds['red']!,
              selected: widget.colorScheme == 'red',
              onTap: () => widget.onColorSchemeChanged('red'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'buildings',
        expanded: settingsExpanded['buildings'] ?? false,
        onToggle: () => _toggleSettingsSection('buildings'),
        icon: Icons.apartment_outlined,
        title: s.t('buildings'),
        subtitle: s.t('building_optional'),
        child: Column(
          children: [
            if (buildings.isEmpty) Text(s.t('empty_buildings')),
            for (final building in buildings)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xffeceff2),
                  child: Icon(
                    Icons.apartment_outlined,
                    color: Color(0xff5d6670),
                  ),
                ),
                title: Text(
                  '${building['name']}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if ('${building['address'] ?? ''}'.trim().isNotEmpty)
                      '${s.t('address')}: ${building['address']}',
                    if ('${building['description'] ?? ''}'.trim().isNotEmpty)
                      '${s.t('notes')}: ${building['description']}',
                    '${building['room_count'] ?? 0} ${s.t('rooms').toLowerCase()}',
                  ].join(' · '),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: s.t('edit'),
                      onPressed: () => _editBuilding(building),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: s.t('delete_building'),
                      onPressed: () => _deleteBuilding(building),
                      color: const Color(0xffb33e37),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addBuilding,
                icon: const Icon(Icons.add),
                label: Text(s.t('add_building')),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'boxes',
        expanded: settingsExpanded['boxes'] ?? false,
        onToggle: () => _toggleSettingsSection('boxes'),
        icon: Icons.inventory_2_outlined,
        title: s.t('boxes'),
        subtitle: s.t('custom_boxes_description'),
        child: Column(
          children: [
            for (final room in rooms)
              _RoomBoxManager(
                room: room,
                db: widget.database,
                strings: s,
                refresh: refresh,
                notify: notify,
                editRoom: _editRoom,
                deleteRoom: _deleteRoom,
                deleteBox: _deleteBox,
              ),
            if (rooms.isEmpty) Text(s.t('empty_rooms')),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addRoom,
                icon: const Icon(Icons.add),
                label: Text(s.t('add_room')),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'types',
        expanded: settingsExpanded['types'] ?? false,
        onToggle: () => _toggleSettingsSection('types'),
        icon: Icons.category_outlined,
        title: s.t('type_management'),
        subtitle: s.t('type_management_intro'),
        child: Column(
          children: [
            if (types.isEmpty) Text(s.t('empty_types')),
            for (final type in types)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor:
                      type['canonical_key'] ==
                          InventoryDatabase.defaultToolTypeKey
                      ? Theme.of(context).colorScheme.primaryContainer
                      : const Color(0xffeceff2),
                  child: Icon(
                    type['canonical_key'] ==
                            InventoryDatabase.defaultToolTypeKey
                        ? Icons.label_outline_rounded
                        : Icons.category_outlined,
                    color:
                        type['canonical_key'] ==
                            InventoryDatabase.defaultToolTypeKey
                        ? Theme.of(context).colorScheme.primary
                        : const Color(0xff5d6670),
                  ),
                ),
                title: Text(
                  _localized(type, s.languageCode),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle:
                    type['canonical_key'] ==
                        InventoryDatabase.defaultToolTypeKey
                    ? Text(s.t('default_type'))
                    : null,
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: s.t('edit'),
                      onPressed: () => _editType(type),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    if (type['canonical_key'] !=
                        InventoryDatabase.defaultToolTypeKey)
                      IconButton(
                        tooltip: s.t('delete_type'),
                        onPressed: () => _deleteType(type),
                        color: const Color(0xffb33e37),
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addType,
                icon: const Icon(Icons.add),
                label: Text(s.t('add_type')),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'conditions',
        expanded: settingsExpanded['conditions'] ?? false,
        onToggle: () => _toggleSettingsSection('conditions'),
        icon: Icons.health_and_safety_outlined,
        title: s.t('conditions'),
        subtitle: s.t('conditions_intro'),
        child: Column(
          children: [
            for (final condition in conditions)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  condition['is_default'] == 1
                      ? Icons.verified_outlined
                      : Icons.add_task_outlined,
                  color: const Color(0xff5d6670),
                ),
                title: Text(conditionName(condition)),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addCondition,
                icon: const Icon(Icons.add),
                label: Text(s.t('add_condition')),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'data',
        expanded: settingsExpanded['data'] ?? false,
        onToggle: () => _toggleSettingsSection('data'),
        icon: Icons.swap_vert_rounded,
        title: s.t('data_management'),
        subtitle: '${s.t('export_formats')}  ·  ${s.t('import_formats')}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('export_hint'),
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ActionChip(
                  icon: Icons.table_view_outlined,
                  label: s.t('csv'),
                  onTap: () => _export('csv'),
                ),
                _ActionChip(
                  icon: Icons.grid_on_outlined,
                  label: s.t('excel'),
                  onTap: () => _export('xlsx'),
                ),
                _ActionChip(
                  icon: Icons.description_outlined,
                  label: s.t('word'),
                  onTap: () => _export('docx'),
                ),
                _ActionChip(
                  icon: Icons.picture_as_pdf_outlined,
                  label: s.t('pdf'),
                  onTap: () => _export('pdf'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              s.t('import_hint'),
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ActionChip(
                  icon: Icons.file_open_outlined,
                  label: s.t('import'),
                  onTap: _importFile,
                ),
                _ActionChip(
                  icon: Icons.backup_outlined,
                  label: s.t('backup'),
                  onTap: _backup,
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'storage',
        expanded: settingsExpanded['storage'] ?? false,
        onToggle: () => _toggleSettingsSection('storage'),
        icon: Icons.shield_outlined,
        title: s.t('storage_title'),
        subtitle: s.t('save_app_data'),
        child: Text(
          s.t('storage_body'),
          style: TextStyle(color: Colors.blueGrey.shade600, height: 1.45),
        ),
      ),
      const SizedBox(height: 14),
      _SettingsSection(
        id: 'delete',
        expanded: settingsExpanded['delete'] ?? false,
        onToggle: () => _toggleSettingsSection('delete'),
        icon: Icons.delete_sweep_outlined,
        title: s.t('global_delete_title'),
        subtitle: s.t('global_delete_intro'),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
              foregroundColor: Colors.white,
            ),
            onPressed: _deleteAllTools,
            icon: const Icon(Icons.delete_sweep_outlined),
            label: Text(s.t('global_delete_title')),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: Text(
          s.t('app_version'),
          style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12),
        ),
      ),
    ],
  );

  Future<void> _export(String format) async {
    final rows = await widget.database.inventory();
    final bytes = switch (format) {
      'csv' => transfer.exportCsv(rows, s),
      'xlsx' => transfer.exportExcel(rows, s),
      'docx' => transfer.exportDocx(rows, s),
      _ => await transfer.exportPdf(rows, s),
    };
    final path = await transfer.saveBytes(
      'tools_inventory.${format == 'xlsx' ? 'xlsx' : format}',
      bytes,
    );
    if (path != null) notify('${s.t('export_success')}: $path');
  }

  Future<void> _backup() async {
    final path = await transfer.saveBackup(
      await widget.database.exportBundle(),
    );
    if (path != null) notify('${s.t('export_success')}: $path');
  }

  Future<void> _importFile() async {
    if (!mounted) return;
    final strings = s;
    final file = await transfer.pickInventoryFile();
    if (!mounted || file == null || file.bytes == null) return;
    try {
      if (file.extension?.toLowerCase() == 'json') {
        final yes = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(strings.t('restore')),
            content: Text(strings.t('restore_confirm')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.t('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.t('restore')),
              ),
            ],
          ),
        );
        if (!mounted || yes != true) return;
        final bundle = Map<String, Object?>.from(
          jsonDecode(utf8.decode(file.bytes!)) as Map,
        );
        await widget.database.restoreBundle(bundle);
        await refresh();
        notify(strings.t('restore_success'));
        return;
      }
      final rows = await transfer.parseInventoryFile(file.name, file.bytes!);
      if (rows.isEmpty) {
        notify(strings.t('no_import_data'));
        return;
      }
      final report = await widget.database.importRows(
        rows: rows,
        defaultRoomId: rooms.first['id'] as int,
        fingerprint: transfer.fingerprint(file.bytes!),
        fileName: file.name,
      );
      if (report.duplicateFile) {
        notify(strings.t('import_duplicate_file'));
        return;
      }
      await refresh();
      notify(
        '${strings.t('import_success')}: ${report.createdAssets} · ${report.errors.length}',
      );
    } catch (error) {
      notify('${strings.t('error')}: $error');
    }
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final int count;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(primary, Colors.black, .24)!,
            primary,
            Color.lerp(primary, Colors.white, .2)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 19),
                OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: .45),
                    ),
                  ),
                  child: Text(action, maxLines: 1, softWrap: false),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.height,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final double height;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => GFCard(
    height: height,
    elevation: 0,
    padding: EdgeInsets.zero,
    margin: EdgeInsets.zero,
    content: SizedBox(
      height: height,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.blueGrey.shade600,
                  fontSize: 10.5,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      ?action,
    ],
  );
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.row,
    required this.name,
    required this.typeLabel,
    required this.building,
    required this.room,
    required this.box,
    required this.onTap,
  });
  final Map<String, Object?> row;
  final String name, typeLabel, building, room, box;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final toolIcon = ToolIconLibrary.resolve(row);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
        leading: toolIcon == null
            ? null
            : Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xfffff5e9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xffeedfca)),
                ),
                alignment: Alignment.center,
                child: ToolIcon(
                  kind: toolIcon,
                  color: ToolIconLibrary.colorFor(toolIcon),
                ),
              ),
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${row['id'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            _HistoryLocationLine(
              icon: Icons.category_outlined,
              color: const Color(0xff7654c8),
              label: typeLabel,
            ),
            if (building.isNotEmpty)
              _HistoryLocationLine(
                icon: Icons.apartment_outlined,
                color: const Color(0xff7654c8),
                label: building,
              ),
            _HistoryLocationLine(
              icon: Icons.meeting_room_outlined,
              color: const Color(0xffbe7831),
              label: room,
            ),
            _HistoryLocationLine(
              icon: Icons.inventory_2_outlined,
              color: const Color(0xff3976ba),
              label: box,
            ),
          ],
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.row,
    required this.strings,
    required this.name,
    this.onRestore,
    this.isRecent = false,
  });
  final Map<String, Object?> row;
  final AppStrings strings;
  final String name;
  final VoidCallback? onRestore;
  final bool isRecent;
  @override
  Widget build(BuildContext context) {
    final action = (row['action'] ?? '').toString();
    final actionLabel = switch (action) {
      'moved' => strings.t('action_moved'),
      'deleted' => strings.t('action_deleted'),
      'restored' => strings.t('action_restored'),
      'imported' => strings.t('action_imported'),
      'edited' => strings.t('action_edited'),
      _ => strings.t('action_added'),
    };
    final deleted = action == 'deleted';
    final destinationExists = row['to_room'] != null || row['to_box'] != null;
    final roomName =
        (deleted || !destinationExists ? row['from_room'] : row['to_room'])
            ?.toString();
    final rawBoxName =
        (deleted || !destinationExists ? row['from_box'] : row['to_box'])
            ?.toString();
    final buildingName =
        (deleted || !destinationExists
                ? row['from_building']
                : row['to_building'])
            ?.toString()
            .trim();
    final roomDefault = deleted || !destinationExists
        ? row['from_room_default']
        : row['to_room_default'];
    final boxDefault = deleted || !destinationExists
        ? row['from_box_default']
        : row['to_box_default'];
    final displayRoom = roomDefault == 1 && roomName == 'Default room'
        ? strings.t('default_room')
        : roomName;
    final displayBox = rawBoxName == null
        ? null
        : boxDefault == 1 && rawBoxName == InventoryDatabase.defaultBoxName
        ? strings.t('default_box')
        : rawBoxName;
    final actionColor = switch (action) {
      'deleted' => const Color(0xffd94848),
      'edited' => const Color(0xff2878d0),
      'added' || 'imported' => const Color(0xff239466),
      'restored' => const Color(0xff239466),
      _ => const Color(0xff64748b),
    };
    final actionIcon = switch (action) {
      'deleted' => Icons.remove_circle_outline_rounded,
      'edited' => Icons.add_circle_outline_rounded,
      'added' || 'imported' => Icons.add_circle_outline_rounded,
      'moved' => Icons.swap_horiz_rounded,
      'restored' => Icons.restore_rounded,
      _ => Icons.add_circle_outline_rounded,
    };
    final date = DateTime.fromMillisecondsSinceEpoch(
      row['created_at'] as int? ?? 0,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: actionColor.withValues(alpha: .13),
                  child: Icon(actionIcon, color: actionColor, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${date.day}.${date.month}.${date.year}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blueGrey.shade500,
                      ),
                    ),
                    if (onRestore != null)
                      IconButton(
                        key: const ValueKey('history-restore'),
                        tooltip: strings.t('restore_tool'),
                        onPressed: onRestore,
                        icon: const Icon(Icons.restore_from_trash_rounded),
                        color: const Color(0xff5d6670),
                        iconSize: 18,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              isRecent
                  ? '${row['asset_id'] ?? ''}'
                  : '${row['asset_id'] ?? ''} · $actionLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
            ),
            if (_localizedTypeName(row, strings.languageCode).isNotEmpty)
              _HistoryLocationLine(
                icon: Icons.category_outlined,
                color: const Color(0xff7654c8),
                label: _localizedTypeName(row, strings.languageCode),
              ),
            if (buildingName?.isNotEmpty == true)
              _HistoryLocationLine(
                icon: Icons.apartment_outlined,
                color: const Color(0xff7654c8),
                label: buildingName!,
              ),
            if (displayRoom?.isNotEmpty == true)
              _HistoryLocationLine(
                icon: Icons.meeting_room_outlined,
                color: const Color(0xffbe7831),
                label: displayRoom!,
              ),
            if (displayBox?.isNotEmpty == true)
              _HistoryLocationLine(
                icon: Icons.inventory_2_outlined,
                color: const Color(0xff3976ba),
                label: displayBox!,
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryLocationLine extends StatelessWidget {
  const _HistoryLocationLine({
    required this.icon,
    required this.color,
    required this.label,
    this.maxLines = 1,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.id,
    required this.expanded,
    required this.onToggle,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String id;
  final bool expanded;
  final VoidCallback onToggle;
  final IconData icon;
  final String title, subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              expanded: expanded,
              label: title,
              child: InkWell(
                key: ValueKey('settings-section-$id'),
                borderRadius: BorderRadius.circular(15),
                onTap: onToggle,
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.blueGrey.shade600,
                              fontSize: 12,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeInOut,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 25,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 15),
                      child: child,
                    )
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    required this.code,
    required this.title,
    required this.selected,
    required this.onTap,
  });
  final String code, title;
  final bool selected;
  final Future<void> Function() onTap;
  @override
  Widget build(BuildContext context) {
    final selectedColor = Theme.of(context).colorScheme.primary;
    final background = selected ? selectedColor : Colors.white;
    final foreground = selected ? Colors.white : const Color(0xff293a38);
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? selectedColor : const Color(0xffdfe3e8),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: selectedColor.withValues(alpha: .15),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(switch (code) {
                  'bg' => '🇧🇬',
                  'de' => '🇩🇪',
                  _ => '🇬🇧',
                }, style: const TextStyle(fontSize: 17)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteChoice extends StatelessWidget {
  const _PaletteChoice({
    required this.title,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final Color color;
  final bool selected;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: title,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : const Color(0xffdfe3e8),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: .16),
                      blurRadius: 9,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.circle,
                color: selected ? Colors.white : color,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xff293a38),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 18),
    label: Text(label),
    onPressed: onTap,
    side: const BorderSide(color: Color(0xffdfe3e8)),
  );
}

String _boxLabel(Map<String, Object?> box, AppStrings strings) {
  final name = (box['name'] ?? '').toString();
  if (box['is_default'] != 1) return name;
  if (name == InventoryDatabase.defaultBoxName) {
    return strings.t('default_box');
  }
  return '$name (${strings.t('default_marker')})';
}

String _roomLabel(Map<String, Object?> room) {
  final name = (room['name'] ?? '').toString();
  final building = (room['building_name'] ?? '').toString().trim();
  return building.isEmpty ? name : '$name · $building';
}

String _localizedCondition(Map<String, Object?> condition, AppStrings strings) {
  final key = switch (strings.languageCode) {
    'bg' => 'name_bg',
    'de' => 'name_de',
    _ => 'name_en',
  };
  final value = (condition[key] ?? '').toString();
  return value.isEmpty ? strings.t('${condition['code']}') : value;
}

class _DialogFormBody extends StatefulWidget {
  const _DialogFormBody({
    required this.child,
    this.width = 440,
    this.maxHeightFactor = .6,
  });

  final Widget child;
  final double width;
  final double maxHeightFactor;

  @override
  State<_DialogFormBody> createState() => _DialogFormBodyState();
}

class _DialogFormBodyState extends State<_DialogFormBody> {
  final ScrollController controller = ScrollController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * widget.maxHeightFactor,
      ),
      child: Scrollbar(
        controller: controller,
        thumbVisibility: true,
        trackVisibility: true,
        child: SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.only(right: 10, bottom: 8),
          child: widget.child,
        ),
      ),
    ),
  );
}

class _ToolTypeEditorValue {
  const _ToolTypeEditorValue(this.nameDe, this.nameBg, this.nameEn);

  final String nameDe;
  final String nameBg;
  final String nameEn;
}

class _ToolTypeEditorDialog extends StatefulWidget {
  const _ToolTypeEditorDialog({
    required this.strings,
    required this.title,
    this.initialNameDe = '',
    this.initialNameBg = '',
    this.initialNameEn = '',
  });

  final AppStrings strings;
  final String title;
  final String initialNameDe;
  final String initialNameBg;
  final String initialNameEn;

  @override
  State<_ToolTypeEditorDialog> createState() => _ToolTypeEditorDialogState();
}

class _ToolTypeEditorDialogState extends State<_ToolTypeEditorDialog> {
  late final nameDe = TextEditingController(text: widget.initialNameDe);
  late final nameBg = TextEditingController(text: widget.initialNameBg);
  late final nameEn = TextEditingController(text: widget.initialNameEn);

  @override
  void dispose() {
    nameDe.dispose();
    nameBg.dispose();
    nameEn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: _DialogFormBody(
      maxHeightFactor: .55,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameDe,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.strings.t('tool_type_de'),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: nameBg,
            decoration: InputDecoration(
              labelText: widget.strings.t('tool_type_bg'),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: nameEn,
            decoration: InputDecoration(
              labelText: widget.strings.t('tool_type_en'),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.strings.t('cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _ToolTypeEditorValue(
            nameDe.text.trim(),
            nameBg.text.trim(),
            nameEn.text.trim(),
          ),
        ),
        child: Text(widget.strings.t('save')),
      ),
    ],
  );
}

class _RoomEditorValue {
  const _RoomEditorValue(this.name, this.description, this.buildingId);

  final String name;
  final String description;
  final int? buildingId;
}

class _RoomEditorDialog extends StatefulWidget {
  const _RoomEditorDialog({
    required this.strings,
    required this.title,
    required this.buildings,
    this.initialName = '',
    this.initialDescription = '',
    this.initialBuildingId,
  });

  final AppStrings strings;
  final String title;
  final List<Map<String, Object?>> buildings;
  final String initialName;
  final String initialDescription;
  final int? initialBuildingId;

  @override
  State<_RoomEditorDialog> createState() => _RoomEditorDialogState();
}

class _RoomEditorDialogState extends State<_RoomEditorDialog> {
  late final TextEditingController name = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController notes = TextEditingController(
    text: widget.initialDescription,
  );
  late int? buildingId =
      widget.buildings.any(
        (building) => building['id'] == widget.initialBuildingId,
      )
      ? widget.initialBuildingId
      : null;

  @override
  void dispose() {
    name.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: _DialogFormBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.strings.t('room_name'),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            value: buildingId,
            decoration: InputDecoration(
              labelText: widget.strings.t('building_optional'),
            ),
            items: [
              DropdownMenuItem<int?>(
                value: null,
                child: Text(widget.strings.t('no_building')),
              ),
              for (final building in widget.buildings)
                DropdownMenuItem<int?>(
                  value: building['id'] as int,
                  child: Text('${building['name']}'),
                ),
            ],
            onChanged: (value) => setState(() => buildingId = value),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: notes,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: widget.strings.t('notes')),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.strings.t('cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _RoomEditorValue(name.text.trim(), notes.text.trim(), buildingId),
        ),
        child: Text(widget.strings.t('save')),
      ),
    ],
  );
}

class _BuildingEditorValue {
  const _BuildingEditorValue(this.name, this.address, this.description);

  final String name;
  final String address;
  final String description;
}

class _BuildingEditorDialog extends StatefulWidget {
  const _BuildingEditorDialog({
    required this.strings,
    required this.title,
    this.initialName = '',
    this.initialAddress = '',
    this.initialDescription = '',
  });

  final AppStrings strings;
  final String title;
  final String initialName;
  final String initialAddress;
  final String initialDescription;

  @override
  State<_BuildingEditorDialog> createState() => _BuildingEditorDialogState();
}

class _BuildingEditorDialogState extends State<_BuildingEditorDialog> {
  late final TextEditingController name = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController address = TextEditingController(
    text: widget.initialAddress,
  );
  late final TextEditingController notes = TextEditingController(
    text: widget.initialDescription,
  );

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: _DialogFormBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.strings.t('building_name'),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: address,
            decoration: InputDecoration(labelText: widget.strings.t('address')),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: notes,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: widget.strings.t('notes')),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.strings.t('cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _BuildingEditorValue(
            name.text.trim(),
            address.text.trim(),
            notes.text.trim(),
          ),
        ),
        child: Text(widget.strings.t('save')),
      ),
    ],
  );
}

class _RoomBoxManager extends StatefulWidget {
  const _RoomBoxManager({
    required this.room,
    required this.db,
    required this.strings,
    required this.refresh,
    required this.notify,
    required this.editRoom,
    required this.deleteRoom,
    required this.deleteBox,
  });
  final Map<String, Object?> room;
  final InventoryDatabase db;
  final AppStrings strings;
  final Future<void> Function() refresh;
  final void Function(String) notify;
  final Future<void> Function(Map<String, Object?> room) editRoom;
  final Future<void> Function(Map<String, Object?> room) deleteRoom;
  final Future<void> Function(Map<String, Object?> box) deleteBox;
  @override
  State<_RoomBoxManager> createState() => _RoomBoxManagerState();
}

class _RoomBoxManagerState extends State<_RoomBoxManager> {
  late Future<List<Map<String, Object?>>> future = widget.db.boxes(
    widget.room['id'] as int,
  );
  @override
  void didUpdateWidget(covariant _RoomBoxManager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room['id'] != widget.room['id']) {
      future = widget.db.boxes(widget.room['id'] as int);
    }
  }

  Future<void> addBox() async {
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings.t('add_box')),
        content: _DialogFormBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: widget.strings.t('box_name'),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: widget.strings.t('notes'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              nameController.text.trim(),
              notesController.text.trim(),
            ]),
            child: Text(widget.strings.t('add')),
          ),
        ],
      ),
    );
    nameController.dispose();
    notesController.dispose();
    if (result == null || result.first.isEmpty) return;
    try {
      await widget.db.addBox(
        widget.room['id'] as int,
        result.first,
        description: result[1],
      );
      if (mounted) {
        setState(() => future = widget.db.boxes(widget.room['id'] as int));
      }
      await widget.refresh();
      widget.notify(widget.strings.t('box_added'));
    } catch (_) {
      widget.notify(widget.strings.t('box_exists'));
    }
  }

  Future<void> toggleRoomFavorite() async {
    await widget.db.setRoomFavorite(
      widget.room['id'] as int,
      widget.room['is_favorite'] != 1,
    );
    await widget.refresh();
  }

  Future<void> editBox(Map<String, Object?> box) async {
    final nameController = TextEditingController(text: '${box['name']}');
    final notesController = TextEditingController(
      text: '${box['description'] ?? ''}',
    );
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings.t('edit_box')),
        content: _DialogFormBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: widget.strings.t('box_name'),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: widget.strings.t('notes'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              nameController.text.trim(),
              notesController.text.trim(),
            ]),
            child: Text(widget.strings.t('save')),
          ),
        ],
      ),
    );
    nameController.dispose();
    notesController.dispose();
    if (result == null || result.first.isEmpty) return;
    try {
      await widget.db.updateBoxName(
        box['id'] as int,
        result.first,
        description: result[1],
      );
      if (mounted) {
        setState(() => future = widget.db.boxes(widget.room['id'] as int));
      }
      await widget.refresh();
    } catch (_) {
      widget.notify(widget.strings.t('box_exists'));
    }
  }

  Future<void> toggleBoxFavorite(Map<String, Object?> box) async {
    await widget.db.setBoxFavorite(box['id'] as int, box['is_favorite'] != 1);
    if (mounted) {
      setState(() => future = widget.db.boxes(widget.room['id'] as int));
    }
    await widget.refresh();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: future,
    builder: (context, snapshot) {
      final boxes = snapshot.data ?? const [];
      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xfff2f4f6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.meeting_room_outlined,
                    size: 19,
                    color: Color(0xff5d6670),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _roomLabel(widget.room),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if ('${widget.room['description'] ?? ''}'
                            .trim()
                            .isNotEmpty)
                          Text(
                            '${widget.strings.t('notes')}: ${widget.room['description']}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: widget.strings.t('favorite'),
                    visualDensity: VisualDensity.compact,
                    onPressed: toggleRoomFavorite,
                    icon: Icon(
                      widget.room['is_favorite'] == 1
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: widget.room['is_favorite'] == 1
                          ? const Color(0xffffc107)
                          : Colors.blueGrey.shade400,
                    ),
                  ),
                  IconButton(
                    tooltip: widget.strings.t('edit'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.editRoom(widget.room),
                    icon: const Icon(Icons.edit_outlined, size: 19),
                  ),
                  if (widget.room['is_default'] != 1)
                    IconButton(
                      tooltip: widget.strings.t('delete_room'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.deleteRoom(widget.room),
                      color: const Color(0xffb33e37),
                      icon: const Icon(Icons.delete_outline, size: 19),
                    ),
                  IconButton(
                    tooltip: widget.strings.t('add_box'),
                    visualDensity: VisualDensity.compact,
                    onPressed: addBox,
                    icon: const Icon(Icons.add_box_outlined, size: 20),
                  ),
                ],
              ),
              for (final box in boxes)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      const SizedBox(width: 27),
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: Colors.blueGrey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_boxLabel(box, widget.strings)),
                            if ('${box['description'] ?? ''}'.trim().isNotEmpty)
                              Text(
                                '${widget.strings.t('notes')}: ${box['description']}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blueGrey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '${box['active_count']}',
                        style: TextStyle(color: Colors.blueGrey.shade600),
                      ),
                      IconButton(
                        tooltip: widget.strings.t('favorite'),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => toggleBoxFavorite(box),
                        icon: Icon(
                          box['is_favorite'] == 1
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 19,
                          color: box['is_favorite'] == 1
                              ? const Color(0xffffc107)
                              : Colors.blueGrey.shade400,
                        ),
                      ),
                      IconButton(
                        tooltip: widget.strings.t('edit'),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => editBox(box),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                      ),
                      if (box['is_default'] != 1)
                        IconButton(
                          tooltip: widget.strings.t('delete_box'),
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 36,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => widget.deleteBox(box),
                          color: const Color(0xffb33e37),
                          icon: const Icon(Icons.delete_outline, size: 17),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title});
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(icon, size: 42, color: Colors.blueGrey.shade300),
        const SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            color: Colors.blueGrey.shade600,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _Choice {
  const _Choice(this.id, this.label);
  final int id;
  final String label;
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required this.label,
    required this.value,
    required this.allLabel,
    required this.options,
    required this.onChanged,
  });
  final String label, allLabel;
  final int? value;
  final List<_Choice> options;
  final ValueChanged<int?> onChanged;
  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    onSelected: (value) => onChanged(value == -1 ? null : value),
    itemBuilder: (context) => [
      PopupMenuItem<int>(value: -1, child: Text(allLabel)),
      ...options.map(
        (option) =>
            PopupMenuItem<int>(value: option.id, child: Text(option.label)),
      ),
    ],
    child: Chip(
      avatar: const Icon(Icons.filter_list, size: 17),
      label: Text(
        '$label: ${options.where((option) => option.id == value).firstOrNull?.label ?? allLabel}',
      ),
    ),
  );
}

class _AddToolDialog extends StatefulWidget {
  const _AddToolDialog({
    required this.db,
    required this.types,
    required this.rooms,
    required this.strings,
  });
  final InventoryDatabase db;
  final List<Map<String, Object?>> types, rooms;
  final AppStrings strings;
  @override
  State<_AddToolDialog> createState() => _AddToolDialogState();
}

class _AddToolDialogState extends State<_AddToolDialog> {
  final assetNameDe = TextEditingController();
  final assetNameBg = TextEditingController();
  final assetNameEn = TextEditingController();
  final typeName = TextEditingController();
  final quantity = TextEditingController(text: '1');
  int? typeId;
  late int roomId = widget.rooms.first['id'] as int;
  List<Map<String, Object?>> boxes = [];
  int? boxId;
  bool newType = false;
  bool busy = false;
  bool nameTouched = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.types.isNotEmpty) {
      typeId = widget.types.first['id'] as int;
      _fillAssetNameFromType(widget.types.first);
    } else {
      newType = true;
    }
    loadBoxes();
  }

  void _fillAssetNameFromType(Map<String, Object?> type) {
    if (nameTouched) return;
    final names = LocalizedNames.complete(
      de: '${type['name_de'] ?? ''}',
      bg: '${type['name_bg'] ?? ''}',
      en: '${type['name_en'] ?? ''}',
    );
    assetNameDe.text = names[0];
    assetNameBg.text = names[1];
    assetNameEn.text = names[2];
  }

  Future<void> loadBoxes() async {
    final result = await widget.db.boxes(roomId);
    if (mounted) {
      setState(() {
        boxes = result;
        final configuredBox = result.where((box) => box['is_default'] != 1);
        boxId =
            (configuredBox.isNotEmpty
                    ? configuredBox.first
                    : result.first)['id']
                as int?;
      });
    }
  }

  @override
  void dispose() {
    assetNameDe.dispose();
    assetNameBg.dispose();
    assetNameEn.dispose();
    typeName.dispose();
    quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return AlertDialog(
      title: Text(s.t('new_tool')),
      content: _DialogFormBody(
        width: 480,
        maxHeightFactor: .58,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.t('asset_name'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            _field(
              assetNameDe,
              s.t('asset_name_de'),
              onChanged: (_) => setState(() {
                nameTouched = true;
                errorMessage = null;
              }),
            ),
            _field(
              assetNameBg,
              s.t('asset_name_bg'),
              onChanged: (_) => setState(() {
                nameTouched = true;
                errorMessage = null;
              }),
            ),
            _field(
              assetNameEn,
              s.t('asset_name_en'),
              onChanged: (_) => setState(() {
                nameTouched = true;
                errorMessage = null;
              }),
            ),
            if (!newType && widget.types.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DropdownButtonFormField<int>(
                  value: typeId,
                  decoration: InputDecoration(labelText: s.t('tool_type')),
                  items: widget.types
                      .map(
                        (row) => DropdownMenuItem(
                          value: row['id'] as int,
                          child: Text(_localized(row, s.languageCode)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    typeId = value;
                    errorMessage = null;
                    final selected = widget.types
                        .where((row) => row['id'] == value)
                        .firstOrNull;
                    if (selected != null) _fillAssetNameFromType(selected);
                  }),
                ),
              ),
            if (newType || widget.types.isEmpty)
              _field(
                typeName,
                s.t('tool_type'),
                onChanged: (value) {
                  setState(() => errorMessage = null);
                  if (!nameTouched && value.trim().isNotEmpty) {
                    assetNameDe.text = value;
                    assetNameBg.text = value;
                    assetNameEn.text = value;
                  }
                },
              ),
            if (widget.types.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      newType = !newType;
                      if (newType) {
                        typeId = null;
                        typeName.clear();
                      } else {
                        typeId = widget.types.first['id'] as int;
                        _fillAssetNameFromType(widget.types.first);
                      }
                      errorMessage = null;
                    }),
                    icon: Icon(newType ? Icons.list_alt : Icons.add),
                    label: Text(
                      newType ? s.t('existing_type') : s.t('new_type'),
                    ),
                  ),
                ),
              ),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _field(quantity, s.t('quantity'), keyboard: TextInputType.number),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: DropdownButtonFormField<int>(
                value: roomId,
                decoration: InputDecoration(labelText: s.t('room')),
                items: widget.rooms
                    .map(
                      (row) => DropdownMenuItem(
                        value: row['id'] as int,
                        child: Text(_roomLabel(row)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      roomId = value;
                      boxes = [];
                      boxId = null;
                    });
                  }
                  loadBoxes();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: DropdownButtonFormField<int>(
                value: boxes.any((row) => row['id'] == boxId) ? boxId : null,
                decoration: InputDecoration(labelText: s.t('box')),
                items: boxes
                    .map(
                      (row) => DropdownMenuItem(
                        value: row['id'] as int,
                        child: Text(_boxLabel(row, s)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => boxId = value),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(s.t('cancel')),
        ),
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.check),
          label: Text(s.t('save')),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType keyboard = TextInputType.text,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextField(
      controller: controller,
      keyboardType: keyboard,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Future<void> save() async {
    final typeText = typeName.text.trim();
    if ((newType || widget.types.isEmpty) && typeText.isEmpty) {
      setState(() => errorMessage = widget.strings.t('type_required'));
      return;
    }
    final names = LocalizedNames.complete(
      de: assetNameDe.text,
      bg: assetNameBg.text,
      en: assetNameEn.text,
      fallback: typeText,
    );
    if (names.first.isEmpty) {
      setState(() => errorMessage = widget.strings.t('name_required'));
      return;
    }
    setState(() => busy = true);
    try {
      var selectedType = typeId;
      if (newType || widget.types.isEmpty) {
        selectedType = await widget.db.findOrCreateType(typeText);
      }
      if (selectedType == null || boxId == null) {
        throw StateError(widget.strings.t('select_box'));
      }
      await widget.db.addAssets(
        typeId: selectedType,
        roomId: roomId,
        boxId: boxId!,
        quantity: int.tryParse(quantity.text) ?? 1,
        nameDe: names[0],
        nameBg: names[1],
        nameEn: names[2],
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => errorMessage = error.toString());
      }
    }
    if (mounted) setState(() => busy = false);
  }
}

class _ToolDetailsDialog extends StatefulWidget {
  const _ToolDetailsDialog({
    required this.db,
    required this.row,
    required this.rooms,
    required this.types,
    required this.conditions,
    required this.strings,
    required this.nameOf,
    required this.typeNameOf,
    required this.boxOf,
    required this.onChanged,
    required this.notify,
  });
  final InventoryDatabase db;
  final Map<String, Object?> row;
  final List<Map<String, Object?>> rooms, types, conditions;
  final AppStrings strings;
  final String Function(Map<String, Object?>) nameOf, typeNameOf, boxOf;
  final Future<void> Function() onChanged;
  final void Function(String) notify;
  @override
  State<_ToolDetailsDialog> createState() => _ToolDetailsDialogState();
}

class _ToolDetailsDialogState extends State<_ToolDetailsDialog> {
  late final note = TextEditingController(text: '${widget.row['note'] ?? ''}');
  late final nameDe = TextEditingController(
    text: '${widget.row['name_de'] ?? ''}',
  );
  late final nameBg = TextEditingController(
    text: '${widget.row['name_bg'] ?? ''}',
  );
  late final nameEn = TextEditingController(
    text: '${widget.row['name_en'] ?? ''}',
  );
  final customType = TextEditingController();
  int? typeId;
  late String condition = '${widget.row['condition'] ?? 'good'}';
  List<Map<String, Object?>> boxes = [];
  late int roomId = widget.row['room_id'] as int;
  late int boxId = widget.row['box_id'] as int;
  bool moving = false;
  bool busy = false;
  bool newType = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    typeId = widget.row['type_id'] as int;
    loadBoxes();
  }

  @override
  void dispose() {
    note.dispose();
    nameDe.dispose();
    nameBg.dispose();
    nameEn.dispose();
    customType.dispose();
    super.dispose();
  }

  Future<void> loadBoxes() async {
    final result = await widget.db.boxes(roomId);
    if (mounted) {
      setState(() {
        boxes = result;
        if (!result.any((box) => box['id'] == boxId)) {
          boxId = result.first['id'] as int;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return AlertDialog(
      title: Text(s.t('tool_details')),
      content: _DialogFormBody(
        width: 440,
        maxHeightFactor: .58,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.nameOf(widget.row),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            Text(
              '${s.t('tool_type')}: ${widget.typeNameOf(widget.row)}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 7),
            SelectableText('${s.t('id_label')}: ${widget.row['id']}'),
            const SizedBox(height: 14),
            Text(
              '${s.t('room')}: ${widget.row['room_name']} · ${widget.boxOf(widget.row)}',
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: condition,
              decoration: InputDecoration(labelText: s.t('condition')),
              items: widget.conditions
                  .map(
                    (row) => DropdownMenuItem<String>(
                      value: '${row['code']}',
                      child: Text(_localizedCondition(row, s)),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => condition = value ?? condition),
            ),
            _detailField(nameDe, s.t('asset_name_de')),
            _detailField(nameBg, s.t('asset_name_bg')),
            _detailField(nameEn, s.t('asset_name_en')),
            if (!newType && widget.types.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DropdownButtonFormField<int>(
                  initialValue: widget.types.any((row) => row['id'] == typeId)
                      ? typeId
                      : null,
                  decoration: InputDecoration(labelText: s.t('tool_type')),
                  items: widget.types
                      .map(
                        (row) => DropdownMenuItem<int>(
                          value: row['id'] as int,
                          child: Text(_localized(row, s.languageCode)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    typeId = value;
                    errorMessage = null;
                  }),
                ),
              ),
            if (newType) _detailField(customType, s.t('tool_type')),
            if (widget.types.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      newType = !newType;
                      if (newType) {
                        typeId = null;
                        customType.clear();
                      } else {
                        typeId = widget.row['type_id'] as int;
                      }
                      errorMessage = null;
                    }),
                    icon: Icon(newType ? Icons.list_alt : Icons.add),
                    label: Text(
                      newType ? s.t('existing_type') : s.t('new_type'),
                    ),
                  ),
                ),
              ),
            _detailField(note, s.t('note'), lines: 2),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.t('move')),
              value: moving,
              onChanged: (value) => setState(() => moving = value),
            ),
            if (moving) ...[
              DropdownButtonFormField<int>(
                initialValue: roomId,
                decoration: InputDecoration(labelText: s.t('room')),
                items: widget.rooms
                    .map(
                      (row) => DropdownMenuItem(
                        value: row['id'] as int,
                        child: Text(_roomLabel(row)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      roomId = value;
                      boxes = [];
                    });
                  }
                  loadBoxes();
                },
              ),
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: DropdownButtonFormField<int>(
                  initialValue: boxes.any((box) => box['id'] == boxId)
                      ? boxId
                      : null,
                  decoration: InputDecoration(labelText: s.t('box')),
                  items: boxes
                      .map(
                        (row) => DropdownMenuItem(
                          value: row['id'] as int,
                          child: Text(_boxLabel(row, s)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => boxId = value ?? boxId),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: busy ? null : delete,
          icon: const Icon(Icons.delete_outline, color: Color(0xffb33e37)),
          label: Text(
            s.t('delete'),
            style: const TextStyle(color: Color(0xffb33e37)),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.t('cancel')),
        ),
        FilledButton(onPressed: busy ? null : save, child: Text(s.t('save'))),
      ],
    );
  }

  Widget _detailField(
    TextEditingController controller,
    String label, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextField(
      controller: controller,
      minLines: 1,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Future<void> save() async {
    final names = LocalizedNames.complete(
      de: nameDe.text,
      bg: nameBg.text,
      en: nameEn.text,
    );
    if (names.first.isEmpty) {
      setState(() => errorMessage = widget.strings.t('name_required'));
      return;
    }
    if (newType && customType.text.trim().isEmpty) {
      setState(() => errorMessage = widget.strings.t('type_required'));
      return;
    }
    setState(() {
      busy = true;
      errorMessage = null;
    });
    try {
      var selectedTypeId = typeId;
      if (newType) {
        selectedTypeId = await widget.db.findOrCreateType(customType.text);
      }
      if (selectedTypeId == null) {
        throw StateError(widget.strings.t('type_required'));
      }
      await widget.db.updateAsset(
        '${widget.row['id']}',
        typeId: selectedTypeId,
        nameDe: names[0],
        nameBg: names[1],
        nameEn: names[2],
        condition: condition,
        note: note.text,
      );
      if (moving) {
        await widget.db.moveAsset('${widget.row['id']}', roomId, boxId);
      }
      await widget.onChanged();
      if (mounted) Navigator.pop(context);
      widget.notify(
        moving ? widget.strings.t('move_summary') : widget.strings.t('updated'),
      );
    } catch (error) {
      if (mounted) {
        setState(() => errorMessage = '${widget.strings.t('error')}: $error');
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings.t('delete')),
        content: Text(widget.strings.t('confirm_delete')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xffb33e37),
            ),
            child: Text(widget.strings.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.db.softDeleteAsset('${widget.row['id']}');
    await widget.onChanged();
    if (mounted) Navigator.pop(context);
    widget.notify(widget.strings.t('deleted_record'));
  }
}

String _localized(Map<String, Object?> row, String language) {
  final key = switch (language) {
    'bg' => 'name_bg',
    'de' => 'name_de',
    _ => 'name_en',
  };
  final value = (row[key] ?? '').toString();
  return value.isEmpty ? (row['name_de'] ?? '').toString() : value;
}

String _localizedTypeName(Map<String, Object?> row, String language) {
  final key = switch (language) {
    'bg' => 'type_name_bg',
    'de' => 'type_name_de',
    _ => 'type_name_en',
  };
  final selected = (row[key] ?? '').toString().trim();
  if (selected.isNotEmpty) return selected;
  for (final fallbackKey in const [
    'type_name_de',
    'type_name_bg',
    'type_name_en',
    'name_de',
    'name_bg',
    'name_en',
  ]) {
    final fallback = (row[fallbackKey] ?? '').toString().trim();
    if (fallback.isNotEmpty) return fallback;
  }
  return '';
}
