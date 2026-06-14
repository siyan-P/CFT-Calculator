import 'package:flutter_test/flutter_test.dart';
import 'package:cft_calculator/core/utils/cft_calculator.dart';
import 'package:cft_calculator/core/utils/class_classifier.dart';

void main() {
  group('CFT Calculator Tests', () {
    test('Worked example: circumference=40, length=10 -> CFT=6.9444', () {
      final result = CftCalculator.calculateCFT(40, 10);
      expect(result, equals(6.9444));
    });

    test('Precision: returns double rounded to exactly 4 decimal places', () {
      // (circumference=41, length=11.5)
      // Quarter Girth = 41 / 4 = 10.25
      // Quarter Girth^2 = 105.0625
      // CFT = (105.0625 * 11.5) / 144 = 1208.21875 / 144 = 8.390407986...
      // Should round to 8.3904
      final result = CftCalculator.calculateCFT(41, 11.5);
      expect(result, equals(8.3904));
    });

    test('Invalid Inputs: throwing ArgumentError for zero/negative values', () {
      // Zero Circumference
      expect(() => CftCalculator.calculateCFT(0, 10), throwsArgumentError);
      // Zero Length
      expect(() => CftCalculator.calculateCFT(40, 0), throwsArgumentError);
      // Negative Circumference
      expect(() => CftCalculator.calculateCFT(-5.0, 10), throwsArgumentError);
      // Negative Length
      expect(() => CftCalculator.calculateCFT(40, -2.5), throwsArgumentError);
    });
  });

  group('Log Class Classifier Boundary Tests', () {
    test('Unclassified: CFT < 10.0', () {
      expect(ClassClassifier.classify(0.0), equals(LogClass.unclassified));
      expect(ClassClassifier.classify(5.5), equals(LogClass.unclassified));
      expect(ClassClassifier.classify(9.999), equals(LogClass.unclassified));
    });

    test('Third Class: CFT 10.0 to 17.0 (inclusive of 10, up to < 18)', () {
      expect(ClassClassifier.classify(10.0), equals(LogClass.thirdClass));
      expect(ClassClassifier.classify(15.2), equals(LogClass.thirdClass));
      expect(ClassClassifier.classify(17.0), equals(LogClass.thirdClass));
      expect(ClassClassifier.classify(17.999), equals(LogClass.thirdClass));
    });

    test('Second Class: CFT 18.0 to 27.0 (inclusive of 18, up to < 28)', () {
      expect(ClassClassifier.classify(18.0), equals(LogClass.secondClass));
      expect(ClassClassifier.classify(22.5), equals(LogClass.secondClass));
      expect(ClassClassifier.classify(27.0), equals(LogClass.secondClass));
      expect(ClassClassifier.classify(27.999), equals(LogClass.secondClass));
    });

    test('Class B: CFT 28.0 to 37.0 (inclusive on both ends)', () {
      expect(ClassClassifier.classify(28.0), equals(LogClass.classB));
      expect(ClassClassifier.classify(32.4), equals(LogClass.classB));
      expect(ClassClassifier.classify(37.0), equals(LogClass.classB));
    });

    test('Class A: CFT > 37.0', () {
      expect(ClassClassifier.classify(37.0001), equals(LogClass.classA));
      expect(ClassClassifier.classify(38.0), equals(LogClass.classA));
      expect(ClassClassifier.classify(100.0), equals(LogClass.classA));
    });
  });
}
