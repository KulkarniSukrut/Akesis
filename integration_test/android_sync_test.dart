import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:integration_test/integration_test.dart';
import 'package:askesis/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android signs in and completes the Chrome task', (t) async {
    expect(
      const String.fromEnvironment('SUPABASE_URL'),
      'http://127.0.0.1:54321',
    );
    await app.main();
    Future<void> waitFor(Finder f) async {
      for (int i = 0; i < 90; i++) {
        await t.pump(const Duration(milliseconds: 300));
        if (f.evaluate().isNotEmpty) return;
      }
      expect(f, findsWidgets);
    }

    await waitFor(find.byType(TextField));
    await t.enterText(find.byType(TextField).first, 'sync@example.com');
    await t.enterText(find.byType(TextField).last, 'Local-test-only-4359');
    await t.ensureVisible(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await waitFor(find.text('From Chrome'));
    final control = find.byTooltip('Complete task');
    await t.ensureVisible(control);
    await t.pumpAndSettle();
    await t.tap(control);
    await waitFor(find.text('Cloud · v2'));
    expect(find.byTooltip('Reopen task'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
