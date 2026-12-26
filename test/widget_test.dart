import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:askesis/main.dart';

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('Daily planner at $width', (t) async {
      t.view.physicalSize = Size(width, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await t.pumpWidget(const AskesisApp());
      await t.pumpAndSettle();
      await tap(find.byTooltip('Add Tasks'));
      await t.enterText(find.byType(TextFormField).first, 'Walk the dog');
      await tap(find.text('Save'));
      await tap(find.byTooltip('Complete task'));
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      await t.pumpWidget(const AskesisApp());
      await t.pumpAndSettle();
      expect(find.byTooltip('Reopen task'), findsOneWidget);
      await tap(find.byTooltip('Next day'));
      expect(find.text('Walk the dog'), findsNothing);
      await tap(find.text('Today'));
      await tap(find.text('Walk the dog'));
      await tap(find.text('Delete'));
      await tap(find.text('Delete'));
      expect(find.text('Walk the dog'), findsNothing);
      await t.drag(find.byType(ListView), const Offset(0, 800));
      await t.pumpAndSettle();
      await tap(find.text('Add sample entries'));
      expect(find.text('Review portfolio sketches'), findsOneWidget);
      await tap(find.text('Akesis'));
      await tap(find.text('Daily check-in'));
      await tap(find.text('Save'));
      expect(find.text('Edit check-in'), findsOneWidget);
    });
  }
}
