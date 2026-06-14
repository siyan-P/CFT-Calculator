import 'package:freezed_annotation/freezed_annotation.dart';
import '../../core/utils/cft_calculator.dart';
import '../../core/utils/class_classifier.dart';

part 'log_entry.freezed.dart';


@Freezed(fromJson: false, toJson: false)
class LogEntry with _$LogEntry {
  const LogEntry._();

  const factory LogEntry({
    required String id,
    required int rowNumber,
    required double circumferenceInches,
    required double lengthFeet,
    required double cft,
    required LogClass logClass,
    required bool isClassOverridden,
    required DateTime createdAt,
  }) = _LogEntry;

  /// Helper factory to automatically calculate CFT and assign the default log class.
  /// If [customLogClass] is provided, it marks [isClassOverridden] as true if it differs
  /// from the naturally calculated class.
  factory LogEntry.create({
    required String id,
    required int rowNumber,
    required double circumferenceInches,
    required double lengthFeet,
    LogClass? customLogClass,
    DateTime? createdAt,
  }) {
    final computedCFT = CftCalculator.calculateCFT(circumferenceInches, lengthFeet);
    final naturalClass = ClassClassifier.classify(computedCFT);
    final finalClass = customLogClass ?? naturalClass;

    return LogEntry(
      id: id,
      rowNumber: rowNumber,
      circumferenceInches: circumferenceInches,
      lengthFeet: lengthFeet,
      cft: computedCFT,
      logClass: finalClass,
      isClassOverridden: finalClass != naturalClass,
      createdAt: createdAt ?? DateTime.now(),
    );
  }
}
