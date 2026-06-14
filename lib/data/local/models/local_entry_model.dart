class LocalEntryModel {
  final String id;
  final String sessionId;
  final int rowNumber;
  final double circumferenceInches;
  final double lengthFeet;
  final double cft;
  final String logClass;
  final bool isClassOverridden;
  final int createdAt;

  const LocalEntryModel({
    required this.id,
    required this.sessionId,
    required this.rowNumber,
    required this.circumferenceInches,
    required this.lengthFeet,
    required this.cft,
    required this.logClass,
    required this.isClassOverridden,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'row_number': rowNumber,
      'circumference_inches': circumferenceInches,
      'length_feet': lengthFeet,
      'cft': cft,
      'log_class': logClass,
      'is_class_overridden': isClassOverridden ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory LocalEntryModel.fromMap(Map<String, dynamic> map) {
    return LocalEntryModel(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      rowNumber: map['row_number'] as int,
      circumferenceInches: (map['circumference_inches'] as num).toDouble(),
      lengthFeet: (map['length_feet'] as num).toDouble(),
      cft: (map['cft'] as num).toDouble(),
      logClass: map['log_class'] as String,
      isClassOverridden: (map['is_class_overridden'] as int) == 1,
      createdAt: map['created_at'] as int,
    );
  }

  LocalEntryModel copyWith({
    String? id,
    String? sessionId,
    int? rowNumber,
    double? circumferenceInches,
    double? lengthFeet,
    double? cft,
    String? logClass,
    bool? isClassOverridden,
    int? createdAt,
  }) {
    return LocalEntryModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      rowNumber: rowNumber ?? this.rowNumber,
      circumferenceInches: circumferenceInches ?? this.circumferenceInches,
      lengthFeet: lengthFeet ?? this.lengthFeet,
      cft: cft ?? this.cft,
      logClass: logClass ?? this.logClass,
      isClassOverridden: isClassOverridden ?? this.isClassOverridden,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
