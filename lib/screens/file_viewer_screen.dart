import 'dart:typed_data';
import 'package:flutter/material.dart';

class FileViewerScreen extends StatelessWidget {
  final String fileName;
  final Uint8List data;

  const FileViewerScreen({
    super.key,
    required this.fileName,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    // Determine file type by extension
    final extension = fileName.split('.').last.toLowerCase();
    final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(extension);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          fileName,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: Center(
        child: isImage
            ? InteractiveViewer(
                child: Image.memory(
                  data,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.white,
                          size: 48,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Error loading image',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    );
                  },
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.insert_drive_file,
                    color: Colors.white,
                    size: 64,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Preview not available for this file type',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Format: $extension',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
      ),
    );
  }
}
