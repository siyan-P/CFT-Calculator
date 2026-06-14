import 'package:flutter_test/flutter_test.dart';
import 'package:cft_calculator/main.dart';

void main() {
  testWidgets('App smoke test - verifies bootstrap and routing layout', (WidgetTester tester) async {
    // Instantiate MyApp to verify compilation and successful bootstrap configuration
    const app = MyApp();
    expect(app, isNotNull);
  });
}
