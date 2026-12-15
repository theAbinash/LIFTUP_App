const List<String> kDefaultPhotoCategories = ['Front', 'Side', 'Back'];

class ProgressPhotoEntry {
  final int id;
  final String? syncId;
  final String category;
  final String filePath;
  final DateTime takenAt;
  final String? notes;
  final bool isPrivate;

  const ProgressPhotoEntry({
    required this.id,
    this.syncId,
    required this.category,
    required this.filePath,
    required this.takenAt,
    this.notes,
    this.isPrivate = true,
  });
}
