import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../widgets/primary_button.dart';

class SignupOriginalScreen extends StatefulWidget {
  const SignupOriginalScreen({super.key});

  @override
  State<SignupOriginalScreen> createState() => _SignupOriginalScreenState();
}

class _SignupOriginalScreenState extends State<SignupOriginalScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  bool _biometricsEnabled = false;

  Future<void> _setupBiometrics() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();

      if (!canAuthenticate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Biometrics not available on this device'),
            ),
          );
        }
        return;
      }

      final bool didAuthenticate = await _auth.authenticate(
        localizedReason:
            'Please authenticate to enable biometrics for your vault',
        options: const AuthenticationOptions(stickyAuth: true),
      );

      if (didAuthenticate) {
        setState(() {
          _biometricsEnabled = true;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometrics enabled successfully')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error setting up biometrics: $e')),
        );
      }
    }
  }

  Future<void> _handleSignup() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    // 1. Hash password
    final passwordBytes = utf8.encode(password);
    final passwordHash = sha256.convert(passwordBytes).toString();

    // 2. Generate and store encryption key
    final encryptionKey = Hive.generateSecureKey();
    await _secureStorage.write(
      key: 'real_vault_key',
      value: base64UrlEncode(encryptionKey),
    );

    // 3. Store metadata in settings box
    var settingsBox = await Hive.openBox('settings');
    await settingsBox.put('username', username);
    await settingsBox.put('email', email);
    await settingsBox.put('password_hash', passwordHash);
    await settingsBox.put('biometrics_enabled', _biometricsEnabled);

    if (mounted) {
      // Redirect to Signup Alternate
      Navigator.of(context).pushReplacementNamed('/signup_alternate');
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
                ':-)',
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
                      text: 'Original',
                      style: const TextStyle(
                        color: const Color(0xFF4CAF50),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(text: ' account'),
                  ],
                ),
              ),
              const SizedBox(height: 80),
              _buildTextField('Username', _usernameController),
              const SizedBox(height: 20),
              _buildTextField('Email', _emailController),
              const SizedBox(height: 20),
              _buildTextField(
                'Password',
                _passwordController,
                isPassword: true,
              ),
              const SizedBox(height: 140),
              PrimaryButton(
                text: 'Add Biometrics',
                onPressed: _setupBiometrics,
                backgroundColor: _biometricsEnabled
                    ? const Color(0xFFE8F5E9)
                    : null,
              ),
              const SizedBox(height: 15),
              PrimaryButton(text: 'Next', onPressed: _handleSignup),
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
            hintStyle: TextStyle(color: Colors.grey),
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
