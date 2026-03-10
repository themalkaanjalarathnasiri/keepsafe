import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../widgets/primary_button.dart';
import '../models/vault_item.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<void> _handleBiometricLogin() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();

      if (!canAuthenticate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometrics not available')),
          );
        }
        return;
      }

      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Authenticate to access your vault',
        options: const AuthenticationOptions(stickyAuth: true),
      );

      if (didAuthenticate) {
        // Biometric login defaults to Real Vault
        final String? keyBase64 = await _secureStorage.read(
          key: 'real_vault_key',
        );
        if (keyBase64 != null) {
          final encryptionKey = base64Url.decode(keyBase64);
          if (!Hive.isBoxOpen('realVaultBox')) {
            await Hive.openBox<VaultItem>(
              'realVaultBox',
              encryptionCipher: HiveAesCipher(encryptionKey),
            );
          }
          if (mounted) {
            debugPrint('[AUTH] Biometric Login: REAL VAULT accessed');
            Navigator.of(
              context,
            ).pushReplacementNamed('/home', arguments: {'isDecoy': false});
          }
        }
      }
    } catch (e) {
      debugPrint("Biometric login error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Biometric error: $e')));
      }
    }
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    // 1. Hash entered password
    final passwordBytes = utf8.encode(password);
    final enteredHash = sha256.convert(passwordBytes).toString();

    // 2. Load stored hashes
    final settingsBox = await Hive.openBox('settings');
    final String? realHash = settingsBox.get('password_hash');
    final String? decoyHash = settingsBox.get('decoy_password_hash');
    final String? storedUsername = settingsBox.get('username');

    if (username != storedUsername) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid username')));
      return;
    }

    if (enteredHash == realHash) {
      // Login to Real Vault
      final String? keyBase64 = await _secureStorage.read(
        key: 'real_vault_key',
      );
      if (keyBase64 != null) {
        final encryptionKey = base64Url.decode(keyBase64);
        if (!Hive.isBoxOpen('realVaultBox')) {
          await Hive.openBox<VaultItem>(
            'realVaultBox',
            encryptionCipher: HiveAesCipher(encryptionKey),
          );
        }
        if (mounted) {
          debugPrint('[AUTH] Login: REAL VAULT accessed');
          Navigator.of(
            context,
          ).pushReplacementNamed('/home', arguments: {'isDecoy': false});
        }
      }
    } else if (enteredHash == decoyHash) {
      // Login to Decoy Vault
      final String? keyBase64 = await _secureStorage.read(
        key: 'decoy_vault_key',
      );
      if (keyBase64 != null) {
        final encryptionKey = base64Url.decode(keyBase64);
        if (!Hive.isBoxOpen('decoyVaultBox')) {
          await Hive.openBox<VaultItem>(
            'decoyVaultBox',
            encryptionCipher: HiveAesCipher(encryptionKey),
          );
        }
        if (mounted) {
          debugPrint('[AUTH] Login: DECOY VAULT accessed');
          Navigator.of(
            context,
          ).pushReplacementNamed('/home', arguments: {'isDecoy': true});
        }
      }
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid password')));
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
              const SizedBox(height: 20),
              // Logo
              Text(
                'KEEPSAFE',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF696262),
                  letterSpacing: 4.0,
                ),
              ),
              const SizedBox(height: 100),
              // Title
              Text(
                'Login to your Account',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 60),
              // Form
              _buildTextField('Username', _usernameController),
              const SizedBox(height: 20),
              _buildTextField(
                'Password',
                _passwordController,
                isPassword: true,
              ),
              const SizedBox(height: 150),
              // Biometric Icon
              GestureDetector(
                onTap: _handleBiometricLogin,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.fingerprint,
                    size: 40,
                    color: Colors.black54,
                  ),
                ),
              ),
              const SizedBox(height: 50),
              // Login Button
              PrimaryButton(text: 'Login', onPressed: _handleLogin),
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
