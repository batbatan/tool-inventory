# Third-party notices

The root [`LICENSE`](LICENSE) applies to the Tool Inventory source code and the bundled initial inventory. Third-party components listed below remain under their own licenses. Dependency versions are recorded in [`pubspec.lock`](pubspec.lock).

## Runtime and build components

| Component | License | Copyright / notice |
| --- | --- | --- |
| Flutter SDK and Flutter framework | BSD-3-Clause | Flutter Authors; see the Flutter SDK license and the notices generated in each APK. |
| GetWidget | MIT | Flutter Author and GetWidget. |
| `crypto`, `path`, `intl` | BSD-3-Clause | Dart project authors. |
| `path_provider`, `shared_preferences` | BSD-3-Clause | Flutter Authors. |
| `sqflite`, `sqflite_common_ffi` | BSD-2-Clause | Alexandre Roux Tekartik. |
| `file_picker` | MIT | Miguel Ruivo. |
| `excel` | MIT | Kawaljeet Singh. |
| `archive` | MIT | Brendan Duncan. |
| `xml` | MIT | Lukas Renggli. |
| `pdf` | Apache-2.0 | See the package's Apache License 2.0 notice. |
| Roboto Regular and Bold fonts in `assets/fonts/` | Apache-2.0 | The full font notice is included in [`assets/fonts/Roboto-LICENSE.txt`](assets/fonts/Roboto-LICENSE.txt). |

Flutter includes a generated `NOTICES.Z` asset in the Android APKs with the notices collected from packaged Flutter and Dart dependencies. Transitive packages keep their upstream licenses as recorded by the resolved dependency set.

## Development-only dependency

| Component | License | Copyright / notice |
| --- | --- | --- |
| `flutter_lints` | BSD-3-Clause | Flutter Authors. |
