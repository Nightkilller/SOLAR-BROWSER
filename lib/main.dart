import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/solar_theme.dart';
import 'browser/views/browser_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: SolarBrowserApp(),
    ),
  );
}

class SolarBrowserApp extends StatelessWidget {
  const SolarBrowserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solar Browser',
      debugShowCheckedModeBanner: false,
      theme: SolarTheme.lightTheme,
      darkTheme: SolarTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: const BrowserScreen(),
    );
  }
}
