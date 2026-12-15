class RoutineFolderEntity {
  final int folderId;
  final String name;
  final int userId;
  final int order;

  const RoutineFolderEntity({
    required this.folderId,
    required this.name,
    required this.userId,
    this.order = 0,
  });
}
