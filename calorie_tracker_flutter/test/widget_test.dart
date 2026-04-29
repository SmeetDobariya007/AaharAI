import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:calorie_tracker_app/main.dart';
import 'package:calorie_tracker_app/services/api_service.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ApiService(),
        child: const CalorieTrackerApp(),
      ),
    );

    // Verify app title renders
    expect(find.text('Aahar AI'), findsWidgets);
  });
}
