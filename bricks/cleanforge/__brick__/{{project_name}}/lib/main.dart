import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
{{#is_riverpod}}
import 'package:flutter_riverpod/flutter_riverpod.dart';
{{/is_riverpod}}
import 'package:{{package_name}}/app/app.dart';
import 'package:{{package_name}}/common/core/theme/theme_controller.dart';
{{#is_bloc_family}}
import 'package:{{package_name}}/app/di/service_locator.dart';
{{/is_bloc_family}}
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
{{/has_local_storage}}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await ThemeController.loadThemeFromStorage();
{{#has_local_storage}}
  await LocalClient.init();
{{/has_local_storage}}
{{#is_bloc_family}}
  await setupServiceLocator();
{{/is_bloc_family}}
{{#is_riverpod}}
  runApp(const ProviderScope(child: App()));
{{/is_riverpod}}
{{^is_riverpod}}
  runApp(const App());
{{/is_riverpod}}
}