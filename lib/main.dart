import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/auth_store.dart';
import 'data/item_store.dart';
import 'data/theme_controller.dart';
import 'screens/main_shell.dart';
import 'services/api_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        ChangeNotifierProvider(create: (_) => AuthStore(api)..restore()),
        ChangeNotifierProvider(create: (_) => ItemStore(api)..load()),
        ChangeNotifierProvider(create: (_) => ThemeController()..restore()),
      ],
      child: const LostAndFoundApp(),
    ),
  );
}

class LostAndFoundApp extends StatelessWidget {
  const LostAndFoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lost & Found',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: context.watch<ThemeController>().mode,
      home: const MainShell(),
    );
  }
}
