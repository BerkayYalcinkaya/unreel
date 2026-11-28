import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/backend/backend.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Backend.init();
  runApp(const ProviderScope(child: UnreelApp()));
}
