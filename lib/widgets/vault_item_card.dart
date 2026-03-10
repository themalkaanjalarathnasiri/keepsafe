import 'package:flutter/material.dart';
import '../models/vault_item.dart';

class VaultItemCard extends StatelessWidget {
  final VaultItem item;
  final VoidCallback? onInfo;
  final VoidCallback? onRemove;
  final VoidCallback? onRestore;
  final VoidCallback? onTap;

  const VaultItemCard({
    super.key,
    required this.item,
    this.onInfo,
    this.onRemove,
    this.onRestore,
    this.onTap,
  });

  String _formatSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Image.asset(
              item.isFolder
                  ? 'assets/icons/icons8-folder-48.png'
                  : 'assets/icons/icons8-file-48.png',
              width: 35,
              height: 35,
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    _formatSize(item.size),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Image.asset('assets/icons/info.png', width: 22),
              onPressed: onInfo,
            ),
            IconButton(
              icon: const Icon(Icons.download, color: Colors.black54, size: 22),
              onPressed: onRestore,
            ),
            IconButton(
              icon: Image.asset('assets/icons/remove.png', width: 22),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
