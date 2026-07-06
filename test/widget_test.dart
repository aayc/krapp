import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krapp/app.dart';
import 'package:krapp/features/profile/profile_screen.dart';

void main() {
  testWidgets('shows setup screen when credentials are missing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: KrappApp(setupError: 'no credentials')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finish setup to run Krapp'), findsOneWidget);
    expect(find.text('Fill in Firebase config'), findsOneWidget);
  });

  testWidgets('shows onboarding when configured but no profile yet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: KrappApp()));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text("Let's go! 🎉"), findsOneWidget);
  });
}
