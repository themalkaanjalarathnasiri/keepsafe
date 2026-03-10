import 'package:hive/hive.dart';

part 'vault_item.g.dart';

@HiveType(typeId: 0)
class VaultItem extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String originalPath;

  @HiveField(3)
  final bool isFolder;

  @HiveField(4)
  final DateTime addedDate;

  @HiveField(5)
  final DateTime createdDate;

  @HiveField(6)
  final int size;

  @HiveField(7)
  final List<int>? data;

  VaultItem({
    required this.id,
    required this.name,
    required this.originalPath,
    required this.isFolder,
    required this.addedDate,
    required this.createdDate,
    required this.size,
    this.data,
  });
}
