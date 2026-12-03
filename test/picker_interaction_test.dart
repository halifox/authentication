import 'package:authentication/widgets/glass_inputs.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'ui_contract.dart';

void main() {
  testWidgets('picker dismisses keyboard and exposes the selected option', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var selected = 2;
    await tester.pumpWidget(
      CupertinoApp(
        localizationsDelegates: const [
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: CupertinoPageScaffold(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoTextField(focusNode: focus),
                AppPickerField<int>(
                  label: 'Algorithm',
                  value: selected,
                  options: const {1: 'First', 2: 'Second'},
                  onChanged: (value) => selected = value,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(CupertinoTextField));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, true);
    await tester.tap(find.byType(GlassPicker));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, false);
    expect(find.byType(GlassMenuItem), findsNWidgets(2));
    expect(find.byType(GlassModalSheet), findsNothing);
    final semantics = find.ancestor(
      of: find.text('Second').last,
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      ),
    );
    expect(semantics, findsWidgets);
    expectNoMaterialWidgets(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(find.byType(GlassMenuItem), findsNothing);
    await tester.tap(find.byType(GlassPicker));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(selected, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
