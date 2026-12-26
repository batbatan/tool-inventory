# Tool Inventory / Инвентар на инструментите

An offline-first Flutter app for tracking tools, quantities, conditions, and locations across rooms, boxes, and optional buildings.

Приложение с локална база данни за следене на инструменти, количества, състояние и местоположение по помещения, кутии и незадължителни сгради.

## APK downloads

Two Android APKs are provided in [`releases/`](releases/):

| File | First-launch data | Android package |
| --- | --- | --- |
| [`tool-inventory-full.apk`](releases/tool-inventory-full.apk) | 245 tools in 24 populated types, the default “Unspecified” type, the default room, and its default box | `com.detelina.tools_inventory_app` |
| [`tool-inventory-empty.apk`](releases/tool-inventory-empty.apk) | No tools or types; includes the default room, default box, and built-in condition values | `com.detelina.tools_inventory_app.empty` |

The app creates its SQLite database on the device on first launch. The full APK starts with the inventory bundled in the app's initial-data routine; the empty APK starts with no tool records. The two variants have separate Android package IDs and can be installed side by side. Data is stored locally and is not synchronized to a server.

For a normal update of an existing full installation, install the new full APK over the existing app without uninstalling it or clearing its storage. The database migration keeps the existing tools, locations, and settings while adding independent localized names to each tool. The empty APK is a separate Android app (`.empty`) and has its own database.

Local copies with the same filename are available at `local_apps/full-database/tool-inventory.apk` and `local_apps/empty-database/tool-inventory.apk`. These convenience copies are ignored by Git; the downloadable release files remain under `releases/`.

## Features

- Bulgarian, German, and English interface. The initial language follows the device language when supported.
- Four selectable color themes: green, gray, blue, and red.
- Overview cards for tools, buildings, rooms, and boxes, plus recent activity.
- Search and filters for tool name, location, box, and condition.
- Optional buildings with name, address, and notes. Rooms can be assigned to a building or left unassigned.
- Rooms and boxes support notes, favorites, and editable default names. Default rooms and boxes cannot be deleted.
- Each tool has an independent localized name and unique ID, plus a shared tool type, condition, room, and box. The type determines the icon; tools can share a type without sharing their names. A default box is used unless the user configures named boxes.
- Add, edit, move, soft-delete, and restore tools. The history records changes; permanently erased tools are not restored.
- Add, edit, and delete tool types in Settings. Types in use by tools or history cannot be deleted; “Unspecified” is the protected default type. Add custom condition values; “Good” remains the default condition.
- Original, type-aware tool illustrations for common hand and power tools.
- Import CSV, XLSX, and DOCX files; export CSV, XLSX, DOCX, PDF, and a complete JSON backup.
- Local SQLite storage on Android. No account or network connection is required for inventory use.

## Build variants

The standard entry point seeds the bundled initial inventory. `lib/main_empty.dart` uses the same app with initial tool seeding disabled; it still initializes the standard condition list and the required default room and box.

From the project directory, with Flutter and Android Studio's Android SDK configured:

```powershell
flutter pub get
flutter build apk --release --flavor full --target lib/main.dart
Copy-Item build\app\outputs\flutter-apk\app-full-release.apk releases\tool-inventory-full.apk -Force

flutter build apk --release --flavor empty --target lib/main_empty.dart
Copy-Item build\app\outputs\flutter-apk\app-empty-release.apk releases\tool-inventory-empty.apk -Force
```

To run a variant from Android Studio, open this folder as a Flutter project, select the `full` or `empty` Android product flavor, and use `lib/main.dart` or `lib/main_empty.dart` as the entry point. From a terminal:

```powershell
flutter run --flavor full --target lib/main.dart
flutter run --flavor empty --target lib/main_empty.dart
```

The full flavor retains the original package ID. The empty flavor adds the `.empty` suffix so it can be installed alongside the full app. Each flavor keeps its own database and preferences.

## iOS / iPhone and iPad

The Flutter project includes an iOS target with the app icon and Bulgarian, German, and English home-screen names. It supports iOS 15 and later. The full build seeds the bundled starter inventory; the empty build starts without tools.

Building or running the iOS app requires macOS with Xcode and CocoaPods. On a Mac, run:

```bash
flutter pub get
flutter devices
flutter run -d <ios-simulator-id> --target lib/main.dart
flutter run -d <ios-simulator-id> --target lib/main_empty.dart
```

To make unsigned builds for the iOS Simulator:

```bash
flutter build ios --simulator --release --no-codesign --target lib/main.dart
flutter build ios --simulator --release --no-codesign --target lib/main_empty.dart
```

The GitHub Actions workflow [iOS simulator builds](.github/workflows/ios-simulator.yml) runs both builds on a macOS runner and attaches downloadable simulator app archives to each workflow run. These archives are for the simulator and cannot be installed on a physical iPhone. A device IPA or App Store release needs Apple signing configured; publishing to the App Store also requires Apple Developer Program enrollment.

## Development

Requirements are Flutter with Dart SDK `^3.14.4` and an Android SDK installed through Android Studio. Dependencies are declared in [`pubspec.yaml`](pubspec.yaml).

```powershell
flutter pub get
flutter analyze
flutter test
```

Main code is organized under `lib/`:

- `lib/main.dart` — app bootstrap, navigation, screens, and shared cards.
- `lib/main_empty.dart` — empty-inventory app entry point.
- `lib/data/inventory_database.dart` — SQLite schema, initial data, ID tracking, history, and backup restore.
- `lib/services/file_transfer.dart` — CSV, Excel, Word, PDF, and JSON backup handling.
- `lib/l10n/app_strings.dart` — Bulgarian, German, and English strings.
- `lib/widgets/tool_icon_library.dart` — custom tool icon illustrations.

## Data and backups

The inventory is kept in the app's private SQLite database on the device. Use **Settings → Backup** to create a complete JSON backup and **Settings → Restore** to restore it. CSV/XLSX/DOCX are intended for inventory import and human-readable export; the JSON backup also preserves buildings, rooms, boxes, tool types, conditions, movement history, metadata, and the used-ID register.

The empty APK is empty only on a fresh install. Its database remains local and will retain tools added by the user. Uninstalling an app removes its private database unless the user has exported a backup.

## Signing note

The current release build configuration uses Android Studio's debug signing key so the APKs can be installed directly for evaluation. Configure a private release keystore before distributing through Google Play or publishing a production build; do not commit a signing key to this repository.

## License

The Tool Inventory source code and bundled initial inventory are licensed under the MIT License; see [`LICENSE`](LICENSE). Third-party libraries and font files keep their own licenses, summarized in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

---

## Български

### Изтегляне

В папка [`releases/`](releases/) има два APK файла:

- **tool-inventory-full.apk** — при първо стартиране създава началния набор от 245 инструмента и 24 вида, помещението по подразбиране и неговата кутия.
- **tool-inventory-empty.apk** — започва без инструменти и видове, но създава помещението и кутията по подразбиране, както и стандартните състояния. Може да се инсталира едновременно с пълната версия.

И двете приложения съхраняват данните локално в SQLite. Няма синхронизация със сървър. Пълната версия използва пакетирания начален набор от данни; тя не съдържа последващи промени, направени на отделен телефон.

### Компилация

От главната папка на проекта изпълни командите в секция **Build variants**. За Android Studio избери flavor `full` или `empty` и съответно entry point `lib/main.dart` или `lib/main_empty.dart`.

### iPhone и iPad

Добавен е iOS таргет с логото на приложението и име на началния екран на български, немски и английски. Минималната версия е iOS 15. За компилация или стартиране е необходим Mac с Xcode и CocoaPods. В терминал на Mac:

```bash
flutter pub get
flutter devices
flutter run -d <ios-simulator-id> --target lib/main.dart
flutter run -d <ios-simulator-id> --target lib/main_empty.dart
```

GitHub Actions компилира пълния и празния вариант за iOS Simulator и добавя двата архива към съответното изпълнение на workflow-а. Архивите са само за симулатор. За инсталиране на физически iPhone или публикуване е необходимо Apple подписване; за App Store е необходим и Apple Developer Program.

### Важно за подписването

APK файловете са подписани с локалния debug ключ на Android Studio, за да могат да се инсталират за преглед. За Google Play или официално разпространение трябва да се настрои частен release keystore. Ключът за подписване не трябва да се добавя в публичния репозитори.

### Лиценз

Изходният код на Tool Inventory и пакетираният начален набор от инструменти са под MIT лиценз — виж [`LICENSE`](LICENSE). Включените външни библиотеки и шрифтове запазват собствените си лицензи, описани в [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
