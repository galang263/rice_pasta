import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final hasSession = await AuthService.instance.hasValidSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      hasSession ? AppRouting.home : AppRouting.login,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu, color: appGold, size: 54),
            SizedBox(height: 14),
            Text(
              'RICE & PASTA',
              style: TextStyle(
                color: appGold,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 20),
            CircularProgressIndicator(color: appGold),
          ],
        ),
      ),
    );
  }
}
