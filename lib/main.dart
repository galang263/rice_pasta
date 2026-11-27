import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'routes/app_routing.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RicePastaApp());
}

class RicePastaApp extends StatelessWidget {
  const RicePastaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rice & Pasta',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: appBackground,
        colorScheme: const ColorScheme.dark(
          primary: appGold,
          secondary: appOrange,
          surface: appSurface,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: appBackground,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: appSurface,
          hintStyle: const TextStyle(color: appMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
        ),
      ),
      initialRoute: AppRouting.splash,
      onGenerateRoute: AppRouting.onGenerateRoute,
    );
  }
}
