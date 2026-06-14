class LocalSessionModel {
  final String id;
  final String title;
  final String status; // 'draft' | 'submitted' | 'exported'
  final int createdAt; // unix ms
  final int updatedAt; // unix ms
  final bool isSynced;

  const LocalSessionModel({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.isSynced,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  factory LocalSessionModel.fromMap(Map<String, dynamic> map) {
    return LocalSessionModel(
      id: map['id'] as String,
      title: map['title'] as String,
      status: map['status'] as String,
      createdAt: map['created_at'] as int,
      updatedAt: map['updated_at'] as int,
      isSynced: (map['is_synced'] as int) == 1,
    );
  }

  LocalSessionModel copyWith({
    String? id,
    String? title,
    String? status,
    int? createdAt,
    int? updatedAt,
    bool? isSynced,
  }) {
    return LocalSessionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
