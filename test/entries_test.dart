import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:askesis/main.dart';

void main() {
  for (final p in [2, 3, 4, 5]) {
    testWidgets('Create and edit ${names[p]}', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(MaterialApp(home: Desk(initial: p)));
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.byTooltip('Add ${names[p]}'));
      await t.enterText(find.byType(TextFormField).first, 'Test record');
      if (p >= 4) await t.enterText(find.byType(TextFormField).last, '12 km');
      if (p == 3) await tap(find.byType(Slider));
      await tap(find.text('Save'));
      if (p == 3) expect(find.text('50%'), findsOneWidget);
      if (p == 2) {
        await tap(find.byTooltip(RegExp('Test record')).last);
        expect(find.text('1 / 1'), findsOneWidget);
      }
      await tap(find.text('Test record'));
      await t.enterText(find.byType(TextFormField).first, 'Edited record');
      await tap(find.text('Save'));
      expect(find.text('Edited record'), findsOneWidget);
    });
  }
}
