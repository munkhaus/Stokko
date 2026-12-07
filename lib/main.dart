import 'dart:async';

import 'package:flutter/material.dart';

import 'app/stokko_app.dart';
import 'core/services/stokko_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = StokkoController();
  await controller.hydrate();
  // Kick off live quote/FX/macro refresh immediately and keep live every 60s.
  unawaited(controller.refreshLiveQuotes());
  controller.startLiveAutoRefresh();
  runApp(StokkoApp(controller: controller));
}
