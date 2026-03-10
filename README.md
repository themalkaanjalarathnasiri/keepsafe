<img width="1920" height="651" alt="Github Readme Product Photos" src="https://github.com/user-attachments/assets/afa5dcb1-1194-48c9-b87d-d0d4f1a3eb34" />

# Keepsafe

A secure dual-vault file protection application built with Flutter. Keepsafe encrypts files before storing them locally and hides them from other applications such as Gallery or file managers.

The system uses encrypted Hive storage, biometric authentication, and a decoy vault environment for additional security.

---

# Overview

Keepsafe is designed to protect sensitive files by encrypting them locally before storage. Files placed in the vault disappear from public storage and are only accessible through the application.

The application includes two environments:

- **Original Vault** – the primary secure vault
- **Alternate Vault** – a decoy vault environment

Each vault has its own password, encryption key, and storage box.

---

# Technology Stack

### Frontend
- Flutter
- Dart

### Storage
- Hive database
- Hive AES-256 encryption (`HiveAesCipher`)

### Security
- `flutter_secure_storage` for encryption key storage
- Biometric authentication
- AES-256 encrypted local storage

### File Handling
- Local filesystem APIs
- Android media scanner for restoring files

---

# Project Structure

```
lib/
  controllers/
  screens/
  services/
  widgets/

assets/
  images/
  icons/

pubspec.yaml
README.md
```

All UI assets are stored in the **assets folder**.  
Specific asset names and fonts can be added when needed.

---

# Application UI Workflow

## 1. Splash Screen

Purpose:
Initialize the application and determine the authentication state.

Workflow:

1. Initialize Hive
2. Load secure storage
3. Check for existing user setup
4. Navigate to:
   - Onboarding screens (first launch)
   - Login screen (returning users)

---

## 2. Onboarding Screen 1

Title:
**Your Data. Your Control.**

Purpose:
Introduce secure encrypted storage.

User action:
Navigate to next onboarding screen.

---

## 3. Onboarding Screen 2

Title:
**Two Passwords. Two Environments.**

Purpose:
Explain the dual vault system.

User action:
Navigate to **Original Account Signup**.

---

## 4. Original Account Signup

Purpose:
Create the primary secure vault.

Fields:

- Username
- Email
- Password
- Enable biometric authentication

Workflow:

1. User enters credentials
2. Password is hashed
3. Store password hash
4. Generate encryption key
5. Store encryption key securely
6. Create encrypted Hive box for the real vault

Next step:
Navigate to Alternate Vault signup.

---

## 5. Alternate Account Signup

Purpose:
Create the decoy vault.

Fields:

- Password

Workflow:

1. Hash alternate password
2. Generate second encryption key
3. Store key securely
4. Create encrypted Hive box for the decoy vault

Both vaults must remain completely isolated.

---

## 6. Login Screen

Fields:

- Username
- Password
- Optional biometric login

Authentication workflow:

1. Hash the entered password
2. Compare with stored hashes

Results:

- If matches **Original password** → open real vault
- If matches **Alternate password** → open decoy vault

The vault environment is determined entirely by the password used.

---

# Main Vault Dashboard

Main features:

- Add file
- View vault files
- Restore file
- Delete file
- Lock vault
- Vault indicator (Original / Alternate)
- Settings

The vault type is stored in session memory after login.

---

# File Lifecycle Workflows

## File Add Workflow

1. User selects file
2. Read file bytes
3. Store bytes in encrypted Hive box
4. Delete original file from public storage
5. Confirm deletion

Result:

The file disappears from the Gallery and exists only in encrypted form inside the vault.

---

## File View Workflow

1. Read encrypted bytes from Hive
2. Hive decrypts automatically
3. File is displayed directly from memory
4. Decrypted file is **never written to disk**

---

## File Restore Workflow

1. Read encrypted data from Hive
2. Decrypt in memory
3. Save file to public storage
4. Trigger media scanner
5. Optionally remove from vault

After restoring, the file becomes visible again in the device gallery.

---

# Decoy Vault Architecture

The application maintains two separate environments.

```
Real Vault
   |
   |-- Hive Box: realVaultBox
   |-- Encryption Key: realKey

Alternate Vault
   |
   |-- Hive Box: decoyVaultBox
   |-- Encryption Key: decoyKey
```

Rules:

- Each vault has its own encryption key
- Each vault has its own Hive box
- No data sharing between vaults
- Authentication determines which vault is opened

---

# Storage Architecture

Encrypted Hive boxes:

- `realVaultBox`
- `decoyVaultBox`
- `settingsBox`

Encryption keys are stored in:

```
flutter_secure_storage
```

Storage location:

```
Application Documents Directory
```

Public storage is only used during file restoration.

---

# Security Principles

The system follows strict security rules:

- Files must always be encrypted before storage
- Original public files must be deleted
- Decrypted files must not be stored on disk
- Encryption keys must never be hardcoded
- Vault environments must remain isolated

---

# Assets

All images, icons, and UI graphics are stored in:

```
assets/
```

Example `pubspec.yaml` configuration:

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/
```

Fonts and additional assets can be added later if required.

---

# Future Improvements

Possible improvements include:

- Automatic vault locking
- Root detection
- Encrypted backups
- Key rotation
- Intrusion detection
- Stealth mode

---

# Development Notes

When generating or modifying code:

- Always use encrypted Hive boxes
- Never store plaintext files
- Never store encryption keys in source code
- Decrypt files only in memory
- Maintain complete vault isolation

Security always takes priority over convenience.
