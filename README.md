Keepsafe – Secure Dual Vault Architecture
Project Overview

Keepsafe is a Flutter-based secure vault application designed to hide and protect sensitive files using encrypted local storage.

Core Features:

Dual vault system (Original and Alternate)

AES-256 encrypted Hive storage

Separate encryption keys per vault

Biometric + PIN authentication

Screenshot protection

Secure file lifecycle management

Full vault isolation logic

All UI assets are stored inside the assets/ folder.
Specific asset names and fonts will be defined and added as needed.

Technology Stack

Frontend:

Flutter

Custom fonts from assets

Local illustrations from assets folder

Security & Storage:

Hive (encrypted boxes)

HiveAesCipher (AES-256)

flutter_secure_storage (key storage)

Local file system APIs

Android media scanner

Biometric authentication package

UI Workflow – Screen by Screen
1. Splash Screen

Purpose:

Initialize Hive

Load encryption keys

Determine authentication state

Workflow:

Initialize Flutter bindings

Initialize Hive

Load secure storage

Check if encryption keys exist

Navigate to:

Onboarding (first time)

Login (returning user)

2. Onboarding Screen 1 – "Your Data. Your Control."

Title - Your Data. Your Control.

Subtitle - Advanced encryption with intelligent dual access protection.

Purpose:

Introduce encryption concept

No business logic.
Simple navigation to next onboarding screen.

Assets:

Illustration from assets folder

3. Onboarding Screen 2 – "Two Passwords. Two Environments."

Title - Two Passwords. Two Environments.

Subtitle - Separate environments. Intentional exposure control.

Purpose:

Explain dual vault concept

Navigation:

Continue → Signup Original

4. Signup Original Account

:-)

Title - Create your original account

Purpose:

Create primary secure vault

Fields:

Username

Email

Password

Optional biometrics enable

Workflow:

User enters password

Password is hashed using:

SHA-256 or bcrypt

Store hashed password in Hive settings box

Generate encryption key:

Hive.generateSecureKey()

Store encryption key in flutter_secure_storage

Create encrypted Hive box:

realVaultBox

Redirect to Signup Alternate

Important:
Password is NEVER stored in plain text.
Only hashed value is stored.

Here add biometrics button initializa biometrics of the user too

5. Signup Alternate Account

:-(

Title - Create your Alternate account

Purpose:

Create decoy vault

Fields:

Password only

Workflow:

Hash alternate password

Store separately in settings box

Generate second encryption key

Store in secure storage

Create encrypted Hive box:

decoyVaultBox

Real and decoy vaults use:

Different passwords

Different encryption keys

Different Hive boxes

They must never share keys or data.

*user only enters the password here because username is same as we used in the original account.

6. Login Screen

Title - Login to your Account 

Fields:

Username

Password

Optional biometric login

Authentication Logic:

Hash entered password

Compare with:

Real password hash

Decoy password hash

If matches real:
→ Open realVaultBox with real key

If matches decoy:
→ Open decoyVaultBox with decoy key

Navigation depends entirely on which password was used.

Password Encryption Logic

We do NOT use the password directly for file encryption.

We use:

Password → Hashed → Used for authentication only

Encryption key generation:

Hive.generateSecureKey()
Stored securely in flutter_secure_storage.

File encryption is handled by:

HiveAesCipher(encryptionKey)

This ensures AES-256 encryption at rest.

7. Main Home Screen – Vault Dashboard

Functions:

Add File

View Files

Restore File

Delete File

Vault indicator (Real / Alternate)

Lock vault

Settings

Vault mode is determined at login and stored in session memory.

File Lifecycle Workflows
File Add Workflow

User selects file

Read file bytes

Store bytes in encrypted Hive box

Delete original file from public storage

Confirm deletion

Result:

File disappears from Gallery

Only encrypted bytes exist in Hive

Important:
Original must be deleted after successful encryption.

File View Workflow

Read encrypted bytes from Hive

Decrypt automatically via HiveAesCipher

Display file from memory only

Do not save decrypted file to disk

No temporary file storage allowed.

File Restore Workflow

Read encrypted data from Hive

Decrypt in memory

Save file to public storage directory

Trigger media scan

Optionally remove from vault

Restored file becomes visible again in Gallery.

Decoy Vault Logic

Architecture:

realVaultBox → uses realEncryptionKey
decoyVaultBox → uses decoyEncryptionKey

Rules:

Keys are completely separate

Boxes are completely separate

No shared storage

No shared file references

Authentication decides which box opens.

Vault environments must remain isolated.

Storage Architecture

Encrypted Hive Boxes:

realVaultBox
decoyVaultBox
settingsBox

Keys stored in:
flutter_secure_storage

Storage location:
Application documents directory only

Never use:

Public external storage

Shared preferences for keys

Temporary decrypted disk storage

Security Enhancements

Disable screenshots using secure window flags

Hide sensitive data from recent apps preview

Auto-lock on inactivity

Optional root detection

Biometric authentication support

Memory-only decryption

Assets & Fonts

All UI assets stored in:

assets/

Fonts will be added and declared in pubspec.yaml when finalized.

Agent must not hardcode asset paths unless defined.

AI Agent Development Rules

When generating code:

Always open Hive with encryptionCipher

Never store plaintext files

Never hardcode encryption keys

Never store decrypted files on disk

Maintain vault isolation

Security always has priority over convenience.

