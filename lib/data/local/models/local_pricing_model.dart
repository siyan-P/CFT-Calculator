class LocalPricingModel {
  final String id;
  final String sessionId;
  final double classARate;
  final double classBRate;
  final double secondClassRate;
  final double thirdClassRate;
  final double deductionAmount;
  final String? deductionComment;
  final double totalAmount;
  final double finalTotal;
  final int updatedAt; // unix ms

  const LocalPricingModel({
    required this.id,
    required this.sessionId,
    this.classARate = 0.0,
    this.classBRate = 0.0,
    this.secondClassRate = 0.0,
    this.thirdClassRate = 0.0,
    this.deductionAmount = 0.0,
    this.deductionComment,
    this.totalAmount = 0.0,
    this.finalTotal = 0.0,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'class_a_rate': classARate,
      'class_b_rate': classBRate,
      'second_class_rate': secondClassRate,
      'third_class_rate': thirdClassRate,
      'deduction_amount': deductionAmount,
      'deduction_comment': deductionComment,
      'total_amount': totalAmount,
      'final_total': finalTotal,
      'updated_at': updatedAt,
    };
  }

  factory LocalPricingModel.fromMap(Map<String, dynamic> map) {
    return LocalPricingModel(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      classARate: (map['class_a_rate'] as num).toDouble(),
      classBRate: (map['class_b_rate'] as num).toDouble(),
      secondClassRate: (map['second_class_rate'] as num).toDouble(),
      thirdClassRate: (map['third_class_rate'] as num).toDouble(),
      deductionAmount: (map['deduction_amount'] as num).toDouble(),
      deductionComment: map['deduction_comment'] as String?,
      totalAmount: (map['total_amount'] as num).toDouble(),
      finalTotal: (map['final_total'] as num).toDouble(),
      updatedAt: map['updated_at'] as int,
    );
  }

  LocalPricingModel copyWith({
    String? id,
    String? sessionId,
    double? classARate,
    double? classBRate,
    double? secondClassRate,
    double? thirdClassRate,
    double? deductionAmount,
    String? deductionComment,
    double? totalAmount,
    double? finalTotal,
    int? updatedAt,
  }) {
    return LocalPricingModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      classARate: classARate ?? this.classARate,
      classBRate: classBRate ?? this.classBRate,
      secondClassRate: secondClassRate ?? this.secondClassRate,
      thirdClassRate: thirdClassRate ?? this.thirdClassRate,
      deductionAmount: deductionAmount ?? this.deductionAmount,
      deductionComment: deductionComment ?? this.deductionComment,
      totalAmount: totalAmount ?? this.totalAmount,
      finalTotal: finalTotal ?? this.finalTotal,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
