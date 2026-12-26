import 'package:flutter/material.dart';

import 'main.dart' show InventoryBootstrap;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const InventoryBootstrap(seedInitialInventory: false));
}
