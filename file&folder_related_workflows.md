# KEEPSAFE – File Workflows

## File Add Workflow

Steps:

1. User selects file via system picker
2. Validate file size
3. Read file bytes into memory
4. Create VaultItem object
5. Store bytes into encrypted Hive box (using HiveAesCipher)
6. Confirm successful write
7. Delete original file from public storage
8. Clear memory reference

Important Rules:

- Never delete original file before confirming encryption success
- If write fails, abort deletion
- Deletion errors must be handled gracefully

Result:

- File removed from public storage
- Only encrypted bytes exist inside Hive

---

## File View Workflow

Steps:

1. Fetch encrypted object from Hive
2. Hive decrypts automatically via HiveAesCipher
3. Render file directly from memory
4. Dispose memory after screen closes

Strict Rules:

- Do NOT write decrypted file to disk
- Do NOT create temporary cache files
- Decryption must remain memory-only

---

## File Restore Workflow

Steps:

1. Read encrypted data from Hive
2. Decrypt in memory
3. Write file to public storage directory
4. Trigger media scan
5. Optionally remove from vault

Security Note:

- Restored files are no longer protected by the vault

---

## File Delete Workflow

Steps:

1. Confirm user intent
2. Delete VaultItem from Hive box
3. Ensure no disk artifacts exist

- Encrypted data is permanently removed.