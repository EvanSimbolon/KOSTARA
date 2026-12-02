import 'package:flutter/material.dart';

import 'package:kostara/config/app.dart';
import 'package:kostara/config/app_config.dart';
import 'package:kostara/config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.environment = Environment.development;
  await SupabaseConfig.initialize();
  runApp(const KostaraApp());
}
