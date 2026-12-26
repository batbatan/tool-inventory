// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tools_inventory_app/data/inventory_database.dart';
import 'package:tools_inventory_app/l10n/app_strings.dart';
import 'package:tools_inventory_app/main.dart';
import 'package:tools_inventory_app/widgets/tool_icon_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('startup splash keeps the logo still and shows progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppStrings.delegate],
        supportedLocales: AppStrings.supportedLocales,
        home: LogoLoadingScreen(failed: false, onRetry: () async {}),
      ),
    );

    final logo = find.byKey(const ValueKey('startup-logo'));
    expect(logo, findsOneWidget);
    expect(
      find.ancestor(of: logo, matching: find.byType(RotationTransition)),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('startup-progress')), findsOneWidget);
  });

  test('tool icon library maps popular tools across their local names', () {
    const examples = <ToolIconKind, Map<String, Object?>>{
      ToolIconKind.hammer: {'name_de': 'Hammer'},
      ToolIconKind.pliers: {'name_bg': 'Клещи'},
      ToolIconKind.screwdriver: {'name_en': 'Screwdriver'},
      ToolIconKind.saw: {'name_bg': 'Ръчен трион'},
      ToolIconKind.hacksaw: {'name_bg': 'Ножовка'},
      ToolIconKind.jigsaw: {'name_de': 'Stichsäge'},
      ToolIconKind.drill: {'name_de': 'Bohrmaschine'},
      ToolIconKind.rotaryHammer: {'name_bg': 'Перфоратор'},
      ToolIconKind.demolitionHammer: {'name_en': 'Jackhammer'},
      ToolIconKind.impactDriver: {'name_bg': 'Винтоверт'},
      ToolIconKind.wrench: {'name_de': 'Schraubenschlüssel'},
      ToolIconKind.file: {'name_de': 'Feile'},
      ToolIconKind.clamp: {'name_bg': 'Стяга'},
      ToolIconKind.vise: {'name_de': 'Schraubstock'},
      ToolIconKind.brush: {'name_bg': 'Четка'},
      ToolIconKind.plane: {'name_de': 'Hobel'},
      ToolIconKind.workbench: {'name_bg': 'Тезгях'},
      ToolIconKind.miterBox: {'name_de': 'Gehrungslade'},
      ToolIconKind.sandingBlock: {'name_de': 'Korkklotz / Schleifklotz'},
      ToolIconKind.angleGrinder: {'name_de': 'Winkelschleifer'},
      ToolIconKind.welder: {'name_bg': 'Електрожен'},
      ToolIconKind.sander: {'name_de': 'Schleifmaschine'},
      ToolIconKind.chisel: {'name_bg': 'Длето'},
      ToolIconKind.sandpaper: {'name_en': 'Sandpaper'},
    };
    for (final entry in examples.entries) {
      expect(ToolIconLibrary.resolve(entry.value), entry.key);
    }
    expect(
      ToolIconLibrary.resolve({'name_en': 'Bench vice'}),
      ToolIconKind.vise,
    );
    expect(ToolIconLibrary.resolve({'name_de': 'Unmapped device'}), isNull);
  });

  testWidgets('all local tool glyphs paint without errors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(
          children: [
            for (final kind in ToolIconKind.values)
              SizedBox(
                width: 40,
                height: 40,
                child: ToolIcon(kind: kind, color: Colors.blueGrey),
              ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard and collapsed settings fit a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final database = (await tester.runAsync(
      () => InventoryDatabase.open(databasePath: ':memory:'),
    ))!;

    try {
      await tester.pumpWidget(
        ToolInventoryApp(
          database: database,
          preferences: preferences,
          initialLanguage: 'bg',
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 350)),
      );
      await tester.pumpAndSettle();
      final layoutError = tester.takeException();
      expect(layoutError, isNull, reason: layoutError?.toString());
      expect(find.byIcon(Icons.meeting_room_outlined), findsWidgets);
      expect(find.byIcon(Icons.inventory_2_outlined), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Цветова схема'), 250);
      expect(find.text('Зелена'), findsNothing);
      await tester.tap(find.text('Цветова схема'));
      await tester.pumpAndSettle();
      expect(find.text('Зелена'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.runAsync(database.close);
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }
  });

  testWidgets(
    'dashboard and collapsible settings render with seeded inventory',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final database = (await tester.runAsync(
        () => InventoryDatabase.open(databasePath: ':memory:'),
      ))!;
      await tester.pumpWidget(
        ToolInventoryApp(
          database: database,
          preferences: preferences,
          initialLanguage: 'bg',
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Добре дошли'), findsOneWidget);
      expect(find.text('245'), findsWidgets);
      expect(find.text('Видове'), findsNothing);
      expect(find.text('Сгради'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final themeHeader = find.text('Цветова схема');
      await tester.scrollUntilVisible(themeHeader, 250);
      expect(find.text('Синя'), findsNothing);
      await tester.tap(themeHeader);
      await tester.pumpAndSettle();
      expect(find.text('Зелена'), findsOneWidget);

      for (final choice in const [
        ('Зелена', 'green'),
        ('Сива', 'gray'),
        ('Синя', 'blue'),
        ('Червена', 'red'),
      ]) {
        final option = find.text(choice.$1);
        await tester.ensureVisible(option);
        await tester.pump();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(preferences.getString('color_scheme'), choice.$2);
      }

      await tester.scrollUntilVisible(find.text('Сгради'), 250);
      await tester.tap(find.text('Сгради'));
      await tester.pumpAndSettle();
      expect(find.text('Все още няма сгради'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Състояния на инструментите'),
        350,
      );
      expect(find.text('Състояния на инструментите'), findsOneWidget);
      await tester.tap(find.text('Състояния на инструментите'));
      await tester.pumpAndSettle();
      expect(find.text('Добро'), findsOneWidget);
      expect(find.text('Задоволително'), findsOneWidget);
      expect(find.text('За ремонт'), findsOneWidget);

      await tester.runAsync(() => database.softDeleteAsset('INV-000001'));
      await tester.pumpWidget(
        ToolInventoryApp(
          key: const ValueKey('history-after-delete'),
          database: database,
          preferences: preferences,
          initialLanguage: 'bg',
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('nav-history')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Търси историята по име или ID'), findsOneWidget);
      expect(find.text('Период'), findsOneWidget);
      expect(find.text('Състояние на инструмента'), findsOneWidget);
      await tester.tap(find.text('Изтрити'));
      await tester.pump();
      final restoreButton = find.byKey(const ValueKey('history-restore'));
      expect(restoreButton, findsOneWidget);
      await tester.ensureVisible(restoreButton);
      await tester.pump();
      await tester.tap(restoreButton);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      expect((await tester.runAsync(() => database.counts()))!['assets'], 245);

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.drag(
        find.byKey(const ValueKey('settings-list')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      final globalDeleteHeader = find.text('Глобално изтриване').first;
      expect(globalDeleteHeader, findsOneWidget);
      await tester.tap(globalDeleteHeader);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Глобално изтриване').last);
      await tester.pumpAndSettle();
      expect(find.text('Изтриване без следа'), findsOneWidget);
      expect(find.text('Изтриване'), findsOneWidget);
      await tester.tap(find.text('Отказ').last);

      await tester.runAsync(database.close);
    },
  );
}
