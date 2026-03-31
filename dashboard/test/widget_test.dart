import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_dashboard/main.dart';
import 'package:restaurant_dashboard/screens/auth/login_screen.dart';

void main() {
  testWidgets('Dashboard app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DashboardApp());

    // Verify that we start at the login screen
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Bon retour'), findsOneWidget);
  });
}
