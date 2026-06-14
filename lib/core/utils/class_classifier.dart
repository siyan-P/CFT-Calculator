import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum LogClass {
  classA,
  classB,
  secondClass,
  thirdClass,
  unclassified,
}

extension LogClassExtension on LogClass {
  String get displayName {
    switch (this) {
      case LogClass.classA:
        return 'Class A';
      case LogClass.classB:
        return 'Class B';
      case LogClass.secondClass:
        return 'Second class';
      case LogClass.thirdClass:
        return 'Third class';
      case LogClass.unclassified:
        return 'Unclassified';
    }
  }

  Color get badgeColor {
    switch (this) {
      case LogClass.classA:
        return AppColors.primary;     // #1B6CA8
      case LogClass.classB:
        return AppColors.accent;      // #27AE60
      case LogClass.secondClass:
        return AppColors.warning;     // #E67E22
      case LogClass.thirdClass:
        return AppColors.thirdClass;  // #95A5A6
      case LogClass.unclassified:
        return AppColors.danger;      // #C0392B
    }
  }

  int get sortOrder {
    switch (this) {
      case LogClass.classA:
        return 0;
      case LogClass.classB:
        return 1;
      case LogClass.secondClass:
        return 2;
      case LogClass.thirdClass:
        return 3;
      case LogClass.unclassified:
        return 4;
    }
  }
}

class ClassClassifier {
  ClassClassifier._();

  /// Classifies a timber log based on its computed CFT value.
  ///
  /// Rules:
  /// - CFT < 10.0   -> Unclassified
  /// - CFT 10 - 17  -> Third class
  /// - CFT 18 - 27  -> Second class
  /// - CFT 28 - 37  -> Class B
  /// - CFT > 37     -> Class A
  ///
  /// Since the boundaries are inclusive on both ends, we map:
  /// - [0.0, 10.0) -> Unclassified
  /// - [10.0, 18.0) -> Third class
  /// - [18.0, 28.0) -> Second class
  /// - [28.0, 37.0] -> Class B
  /// - (37.0, infinity) -> Class A
  static LogClass classify(double cft) {
    if (cft < 10.0) {
      return LogClass.unclassified;
    } else if (cft >= 10.0 && cft < 18.0) {
      return LogClass.thirdClass;
    } else if (cft >= 18.0 && cft < 28.0) {
      return LogClass.secondClass;
    } else if (cft >= 28.0 && cft <= 37.0) {
      return LogClass.classB;
    } else {
      return LogClass.classA;
    }
  }
}
