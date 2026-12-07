import 'dart:async';

import 'package:flutter/material.dart';

import 'app/stokko_app.dart';
import 'core/services/stokko_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = StokkoController();
  await controller.hydrate();
  // Kick off background live quote refresh without blocking startup.
  unawaited(controller.refreshLiveQuotes());
  runApp(StokkoApp(controller: controller));
}
