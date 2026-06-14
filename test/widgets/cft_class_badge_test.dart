import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cft_calculator/core/utils/class_classifier.dart';
import 'package:cft_calculator/presentation/shared/widgets/cft_class_badge.dart';

void main() {
  group('CFTClassBadge Tests', () {
    testWidgets('renders badge text successfully', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CFTClassBadge(
              logClass: LogClass.classA,
              size: BadgeSize.large,
            ),
          ),
        ),
      );

      // Verify display name renders correctly
      expect(find.text('Class A'), findsOneWidget);
    });

    testWidgets('supports small size styling parameters', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CFTClassBadge(
              logClass: LogClass.classB,
              size: BadgeSize.small,
            ),
          ),
        ),
      );

      // Verify small variant text renders
      expect(find.text('Class B'), findsOneWidget);

      final Container container = tester.widget(
        find.descendant(
          of: find.byType(CFTClassBadge),
          matching: find.byType(Container),
        ),
      );
      final TextStyle textStyle = tester.widget<Text>(find.text('Class B')).style!;

      // Verify typography parameters for small size
      expect(textStyle.fontSize, equals(10.0));
      expect((container.padding as EdgeInsets).top, equals(3.0));
    });

    testWidgets('supports semantic accessibility values', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CFTClassBadge(
              logClass: LogClass.secondClass,
              size: BadgeSize.large,
            ),
          ),
        ),
      );

      // Verify custom Semantics label using semantic finder properties
      expect(
        tester.getSemantics(find.byType(CFTClassBadge)),
        matchesSemantics(
          label: 'Log classification: Second class\nSecond class',
        ),
      );
    });
  });
}
