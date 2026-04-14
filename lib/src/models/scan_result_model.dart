class ScanResultModel {
  final int? id;
  final String? imagePath;
  final double asimetryScore;
  final bool facialDroop;
  final String mouthStatus;
  final String createdAt;

  ScanResultModel({
    this.id,
    this.imagePath,
    required this.asimetryScore,
    required this.facialDroop,
    required this.mouthStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'imagePath': imagePath,
      'asimetryScore': asimetryScore,
      'facialDroop': facialDroop ? 1 : 0,
      'mouthStatus': mouthStatus,
      'createdAt': createdAt,
    };
  }

  factory ScanResultModel.fromMap(Map<String, dynamic> map) {
    return ScanResultModel(
      id: map['id'] as int?,
      imagePath: map['imagePath'] as String?,
      asimetryScore: (map['asimetryScore'] as num?)?.toDouble() ?? 0.0,
      facialDroop: (map['facialDroop'] as int?) == 1,
      mouthStatus: map['mouthStatus'] as String? ?? '',
      createdAt: map['createdAt'] as String? ?? '',
    );
  }
}
