import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../screens/auth_screen.dart';
import '../screens/collection_page.dart';
import '../screens/explore_page.dart';
import '../screens/explore_detail_page.dart';
import '../screens/home_screen.dart';
import '../screens/profile_about_page.dart';
import '../screens/splash_screen.dart';

class AppRouting {
  AppRouting._();

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String explore = '/explore';
  static const String exploreDetail = '/explore/detail';
  static const String collection = '/collection';
  static const String profile = '/profile';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _route(const SplashScreen(), settings);
      case login:
        return _route(const LoginPage(), settings);
      case register:
        return _route(const RegisterPage(), settings);
      case home:
        return _route(const HomeScreen(), settings);
      case explore:
        return _route(const ExplorePage(), settings);
      case exploreDetail:
        final recipe = settings.arguments;
        if (recipe is Recipe) {
          return _route(ExploreDetailPage(recipe: recipe), settings);
        }
        return _route(
          const _RouteErrorScreen(
            message: 'Data resep untuk halaman detail tidak tersedia.',
          ),
          settings,
        );
      case collection:
        return _route(const CollectionPage(), settings);
      case profile:
        return _route(const ProfileAboutPage(), settings);
      default:
        return _route(
          _RouteErrorScreen(
            message: 'Halaman ${settings.name ?? ''} tidak ditemukan.',
          ),
          settings,
        );
    }
  }

  static MaterialPageRoute<void> _route(
    Widget screen,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => screen,
    );
  }
}

class _RouteErrorScreen extends StatelessWidget {
  const _RouteErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Halaman tidak tersedia')),
      body: Center(child: Text(message, textAlign: TextAlign.center)),
    );
  }
}
