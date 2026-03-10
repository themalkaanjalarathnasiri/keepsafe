import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../widgets/primary_button.dart';

class SignupAlternateScreen extends StatefulWidget {
  const SignupAlternateScreen({super.key});

  @override
  State<SignupAlternateScreen> createState() => _SignupAlternateScreenState();
}

class _SignupAlternateScreenState extends State<SignupAlternateScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<void> _handleSignup() async {
    final password = _passwordController.text.trim();

    if (password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a password')));
      return;
    }

    // 1. Hash alternate password
    final passwordBytes = utf8.encode(password);
    final passwordHash = sha256.convert(passwordBytes).toString();

    // 2. Generate and store second encryption key
    final encryptionKey = Hive.generateSecureKey();
    await _secureStorage.write(
      key: 'decoy_vault_key',
      value: base64UrlEncode(encryptionKey),
    );

    // 3. Store in settings box
    var settingsBox = await Hive.openBox('settings');
    await settingsBox.put('decoy_password_hash', passwordHash);

    if (mounted) {
      // Signup complete -> go to login
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Text(
                ':-(',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 24),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 26,
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                  children: [
                    const TextSpan(text: 'Create your '),
                    TextSpan(
                      text: 'Alternate',
                      style: const TextStyle(
                        color: const Color(0xFFE53935), // Red for Alternate
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(text: ' account'),
                  ],
                ),
              ),
              const SizedBox(height: 80),
              _buildTextField(
                'Password',
                _passwordController,
                isPassword: true,
              ),
              const SizedBox(height: 400),
              PrimaryButton(text: 'Continue', onPressed: _handleSignup),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, color: Colors.black)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(
            color: Colors.black, // typed text color
            fontSize: 16,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }
}
