import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cft_calculator/presentation/shared/widgets/responsive_builder.dart';

void main() {
  group('ResponsiveBuilder Layout Tests', () {
    testWidgets('renders phone widget when width is less than 600px', (WidgetTester tester) async {
      // Set device screen constraint (320px width)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ResponsiveBuilder(
              phone: Text('Phone Layout View'),
              tablet: Text('Tablet Layout View'),
            ),
          ),
        ),
      );

      // Verify phone layout renders
      expect(find.text('Phone Layout View'), findsOneWidget);
      expect(find.text('Tablet Layout View'), findsNothing);

      // Reset view constraints
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });

    testWidgets('renders tablet widget when width is 600px or greater', (WidgetTester tester) async {
      // Set device screen constraint (800px width)
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ResponsiveBuilder(
              phone: Text('Phone Layout View'),
              tablet: Text('Tablet Layout View'),
            ),
          ),
        ),
      );

      // Verify tablet layout renders
      expect(find.text('Tablet Layout View'), findsOneWidget);
      expect(find.text('Phone Layout View'), findsNothing);

      // Reset view constraints
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });
}
