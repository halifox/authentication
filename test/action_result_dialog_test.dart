import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/widgets/action_result_dialog.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('long confirmation remains scrollable at large text sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    bool? result;
    var completed = 0;
    await tester.pumpWidget(
      CupertinoApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => AppButton(
            onPressed: () async {
              result = await showActionResultDialog(
                context: context,
                title: 'Confirm',
                message: List.filled(
                  completed < 2 ? 30 : 1,
                  'Review account import details.',
                ).join(' '),
                showCancel: true,
              );
              completed++;
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    Future<void> openDialog() async {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    await openDialog();
    final dialog = find.byType(GlassDialog);
    final scrollable = find.descendant(
      of: dialog,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(completed, 1);
    expect(result, isFalse);

    await openDialog();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(completed, 2);
    expect(result, isTrue);

    await openDialog();
    final platter = find.descendant(
      of: dialog,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.scopesRoute == true,
      ),
    );
    expect(tester.getCenter(platter), const Offset(160, 240));
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(completed, 3);
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
