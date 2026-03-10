import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:typed_data';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:intl/intl.dart';
import '../models/vault_item.dart';
import '../widgets/vault_item_card.dart';

class HomeScreen extends StatefulWidget {
  final bool isDecoy;

  const HomeScreen({super.key, this.isDecoy = false});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late Box<VaultItem> _vaultBox;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _initVault();
  }

  Future<void> _initVault() async {
    final boxName = widget.isDecoy ? 'decoyVaultBox' : 'realVaultBox';
    debugPrint(
      '[DEBUG] Home Screen Initialized: ${widget.isDecoy ? "DECOY VAULT" : "REAL VAULT"}',
    );
    _vaultBox = Hive.box<VaultItem>(boxName);
    setState(() {
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _requestStoragePermissions() async {
    if (Platform.isAndroid) {
      if (await Permission.manageExternalStorage.isGranted) {
        return true;
      }

      // Check Android version (approximate via permission types)
      Map<Permission, PermissionStatus> statuses;

      // For Android 13+ (API 33+)
      // Note: We can check this more precisely if we add device_info_plus,
      // but checking the specific media permissions is the standard way.
      statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
        Permission.audio,
        Permission.manageExternalStorage,
      ].request();

      bool granted =
          statuses[Permission.storage]!.isGranted ||
          statuses[Permission.photos]!.isGranted ||
          statuses[Permission.videos]!.isGranted ||
          statuses[Permission.manageExternalStorage]!.isGranted;

      if (!granted) {
        debugPrint('[PERMISSION] Storage permission denied or restricted');
      }
      return granted;
    }
    return true;
  }

  Future<void> _addFile() async {
    if (!await _requestStoragePermissions()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Storage permissions required to secure files'),
          ),
        );
      }
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.any,
      withData: false,
    );

    if (result != null && result.files.isNotEmpty) {
      for (var file in result.files) {
        if (file.path != null) {
          if (file.size > 50 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('File ${file.name} is too large (>50MB)'),
                ),
              );
            }
            continue;
          }

          final originalFile = File(file.path!);
          Uint8List? bytes;

          try {
            bytes = await originalFile.readAsBytes();

            final newItem = VaultItem(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              name: file.name,
              originalPath: file.path!,
              isFolder: false,
              addedDate: DateTime.now(),
              createdDate: DateTime.now(),
              size: file.size,
              data: bytes,
            );

            await _vaultBox.add(newItem);
            await _vaultBox.flush();

            // Strict Deletion for Android
            if (Platform.isAndroid) {
              debugPrint(
                '[DELETE] Attempting strict deletion for ${file.name}',
              );

              // 1. Try deleting via file system
              try {
                if (await originalFile.exists()) {
                  await originalFile.delete();
                  debugPrint('[DELETE] File system delete successful');
                } else {
                  debugPrint(
                    '[DELETE] File does not exist on FS: ${originalFile.path}',
                  );
                }
              } catch (e) {
                debugPrint('[DELETE ERROR] FS delete failed: $e');
              }

              // 2. If it was an image/video, try cleaning via PhotoManager (MediaStore)
              final extension = file.extension?.toLowerCase() ?? '';
              final isMedia = [
                'jpg',
                'jpeg',
                'png',
                'gif',
                'webp',
                'mp4',
                'mov',
              ].contains(extension);

              if (isMedia) {
                debugPrint(
                  '[DELETE] Media detected, attempting MediaStore cleanup',
                );
                try {
                  // Only search the "Recent/All" path first for efficiency
                  final List<AssetPathEntity> paths =
                      await PhotoManager.getAssetPathList(onlyAll: true);

                  bool foundAndDeleted = false;
                  for (var path in paths) {
                    // Search up to 1000 assets to be more thorough
                    final List<AssetEntity> assets = await path
                        .getAssetListRange(start: 0, end: 1000);

                    for (var asset in assets) {
                      final assetFile = await asset.file;
                      // Compare paths or names as a fallback
                      if (assetFile?.path == file.path ||
                          (assetFile?.path != null &&
                              assetFile!.path.endsWith(file.name))) {
                        debugPrint(
                          '[DELETE] Found media asset: ${asset.id}. Requesting deletion.',
                        );
                        // Note: On Android 11+, this will trigger a system confirmation prompt
                        final List<String> result = await PhotoManager.editor
                            .deleteWithIds([asset.id]);
                        if (result.isNotEmpty) {
                          debugPrint('[DELETE] MediaStore delete successful');
                          foundAndDeleted = true;
                        } else {
                          debugPrint(
                            '[DELETE] MediaStore delete returned empty (denied or already gone)',
                          );
                        }
                        break;
                      }
                    }
                    if (foundAndDeleted) break;
                  }
                  if (!foundAndDeleted) {
                    debugPrint(
                      '[DELETE] Media asset not found in first 1000 recent items',
                    );
                  }
                } catch (e) {
                  debugPrint('[DELETE ERROR] MediaStore cleanup failed: $e');
                }
              }
            } else {
              // Non-Android platforms
              try {
                if (await originalFile.exists()) {
                  await originalFile.delete();
                }
              } catch (e) {
                debugPrint('[DELETE ERROR] Non-Android delete failed: $e');
              }
            }
          } catch (e) {
            debugPrint('[ERROR] Failed to process ${file.name}: $e');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to secure ${file.name}: $e')),
              );
            }
          } finally {
            bytes = null;
          }
        }
      }
      setState(() {});
    }
  }

  Future<void> _addFolder() async {
    final TextEditingController folderController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: folderController,
          decoration: const InputDecoration(hintText: 'Folder Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (confirmed == true && folderController.text.trim().isNotEmpty) {
      final name = folderController.text.trim();
      final newItem = VaultItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        originalPath: 'vault://folders/$name',
        isFolder: true,
        addedDate: DateTime.now(),
        createdDate: DateTime.now(),
        size: 0,
        data: null,
      );

      await _vaultBox.add(newItem);
      await _vaultBox.flush();
      setState(() {});
    }
  }

  void _viewFile(VaultItem item) {
    if (item.data == null) return;
    Navigator.pushNamed(
      context,
      '/view_file',
      arguments: {'name': item.name, 'data': item.data},
    );
  }

  Future<void> _restoreFile(VaultItem item) async {
    try {
      if (item.data == null) return;

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
      } else {
        downloadsDir = await getDownloadsDirectory();
      }

      final dir = downloadsDir;
      if (dir == null || !await dir.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not find Downloads folder')),
          );
        }
        return;
      }

      final restorePath = p.join(dir.path, item.name);
      final restoredFile = File(restorePath);

      await restoredFile.writeAsBytes(item.data!);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restored to: $restorePath')));
      }
    } catch (e) {
      debugPrint('Error restoring file: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    }
  }

  void _showItemInfo(VaultItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File Information'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow('Name', item.name),
              _infoRow('Type', item.isFolder ? 'Folder' : 'File'),
              _infoRow('Size', _formatSize(item.size)),
              _infoRow(
                'Added',
                DateFormat('yyyy-MM-dd HH:mm').format(item.addedDate),
              ),
              _infoRow('Original Path', item.originalPath),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ],
      ),
    );
  }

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

  List<VaultItem> _getFilteredItems(bool isFolder) {
    return _vaultBox.values.where((item) {
      final matchesTab = item.isFolder == isFolder;
      final matchesSearch = item.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      return matchesTab && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: Text(
          'KEEPSAFE',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFF696262),
            letterSpacing: 4.0,
          ),
        ),
        actions: [
          IconButton(
            icon: Image.asset('assets/icons/setting.png', width: 24),
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/settings',
                arguments: {'isDecoy': widget.isDecoy},
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Search Bar
            Container(
              height: 50,
              width: 350,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'File Search',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 16,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.transparent,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            // Custom Tab Selector
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 45,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFEEEEEE), width: 1),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: Colors.black,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.black,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                      unselectedLabelColor: Colors.grey,
                      indicatorSize: TabBarIndicatorSize.label,
                      indicatorWeight: 2,
                      tabs: const [
                        Tab(text: 'Files'),
                        Tab(text: 'Folders'),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(width: 1, color: Colors.grey.shade300),
                IconButton(
                  icon: Image.asset('assets/icons/filter.png', width: 20),
                  onPressed: () {
                    // Filter logic
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Item List
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _vaultBox.listenable(),
                builder: (context, Box<VaultItem> box, _) {
                  final items = _getFilteredItems(_tabController.index == 1);

                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        _searchQuery.isEmpty
                            ? 'No ${_tabController.index == 0 ? 'files' : 'folders'} added yet'
                            : 'No results found',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return VaultItemCard(
                        item: item,
                        onTap: () => _viewFile(item),
                        onInfo: () => _showItemInfo(item),
                        onRestore: () => _restoreFile(item),
                        onRemove: () async {
                          // Confirm deletion
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Remove File'),
                              content: const Text(
                                'Are you sure you want to remove this file from your vault?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text(
                                    'Remove',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await item.delete();
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.insert_drive_file,
                    color: Colors.blue,
                  ),
                  title: const Text(
                    'Add File',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _addFile();
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.create_new_folder,
                    color: Colors.amber,
                  ),
                  title: const Text(
                    'Create Folder',
                    style: TextStyle(color: Colors.black),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _addFolder();
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
        backgroundColor: const Color(0xFFE8E8E8),
        elevation: 2,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.black, size: 30),
      ),
    );
  }
}
