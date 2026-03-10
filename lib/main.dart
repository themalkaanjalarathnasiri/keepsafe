import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'package:keepsafe/screens/splash_screen.dart';
import 'package:keepsafe/screens/onboarding_screen.dart';
import 'package:keepsafe/screens/signup_original_screen.dart';
import 'package:keepsafe/screens/signup_alternate_screen.dart';
import 'package:keepsafe/screens/login_screen.dart';
import 'package:keepsafe/screens/home_screen.dart';
import 'package:keepsafe/screens/settings_screen.dart';
import 'package:keepsafe/screens/file_viewer_screen.dart';
import 'package:keepsafe/utils/fade_page_route.dart';
import 'package:keepsafe/models/vault_item.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(VaultItemAdapter());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KeepSafe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        Widget page;
        switch (settings.name) {
          case '/':
            page = const SplashScreen();
            break;
          case '/onboarding':
            page = const OnboardingScreen();
            break;
          case '/signup_original':
            page = const SignupOriginalScreen();
            break;
          case '/signup_alternate':
            page = const SignupAlternateScreen();
            break;
          case '/login':
            page = const LoginScreen();
            break;
          case '/home':
            final args = settings.arguments as Map<String, dynamic>?;
            page = HomeScreen(isDecoy: args?['isDecoy'] ?? false);
            break;
          case '/settings':
            final args = settings.arguments as Map<String, dynamic>?;
            page = SettingsScreen(isDecoy: args?['isDecoy'] ?? false);
            break;
          case '/view_file':
            final args = settings.arguments as Map<String, dynamic>?;
            page = FileViewerScreen(
              fileName: args?['name'] ?? 'File',
              data: args?['data'] as Uint8List,
            );
            break;
          default:
            page = const SplashScreen();
        }
        return FadePageRoute(page: page);
      },
    );
  }
}
