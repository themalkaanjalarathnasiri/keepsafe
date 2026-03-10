import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // 1. Initialize Hive
    await Hive.initFlutter();

    // 2. Load secure storage keys (if any)
    String? storedKey = await _secureStorage.read(key: 'real_vault_key');
    bool hasKey = storedKey != null;

    // 3. Simulated delay for animation/initialization
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      if (!hasKey) {
        // Redirection logic for first-time users (Onboarding)
        Navigator.of(context).pushReplacementNamed('/onboarding');
      } else {
        // Redirection logic for returning users (Login)
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffffffff),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: Lottie.asset('assets/animations/Vault.json', repeat: true),
            ),

            Text(
              'KEEPSAFE',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xff696262),
                letterSpacing: 4.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
