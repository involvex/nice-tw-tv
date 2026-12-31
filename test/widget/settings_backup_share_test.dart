import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/auth/data/auth_repository.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:nice_tv/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _IdleAuth extends AuthController {
  @override
  Future<AuthSession> build() async => AuthSession.anonymous;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Backup section offers Share and clipboard Export', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(_IdleAuth.new),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Import'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Export'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Import'), findsOneWidget);
  });
}
