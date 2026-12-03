import 'package:authentication/widgets/glass_inputs.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('wide primary actions stay capsule-shaped across button states', (
    tester,
  ) async {
    var activations = 0;

    Future<void> showButton({required bool enabled}) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: Center(
              child: SizedBox(
                width: 480,
                child: AppButton(
                  onPressed: enabled ? () => activations++ : null,
                  child: const Text('Save password'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final buttonFinder = find.byType(GlassButton);
    await showButton(enabled: false);
    var glassButton = tester.widget<GlassButton>(buttonFinder);
    final bounds = tester.getRect(buttonFinder);
    expect(bounds.width, 480);
    expect(bounds.height, greaterThanOrEqualTo(48));
    expect(glassButton.surfaceStyle, GlassSurfaceStyle.glass);
    expect(glassButton.style, GlassButtonStyle.filled);
    expect(glassButton.tintColor, isNull);
    expect(glassButton.enabled, isFalse);
    const nearLongEdge = Offset(36, 6);
    expect(
      glassButton.shape
          .getOuterPath(Offset.zero & bounds.size)
          .contains(nearLongEdge),
      isTrue,
    );
    await tester.tapAt(bounds.topLeft + nearLongEdge);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(activations, 0);

    await showButton(enabled: true);
    glassButton = tester.widget<GlassButton>(buttonFinder);
    expect(glassButton.style, GlassButtonStyle.prominent);
    expect(glassButton.enabled, isTrue);
    expect(glassButton.useOwnLayer, isTrue);

    await tester.tapAt(tester.getTopLeft(buttonFinder) + nearLongEdge);
    expect(activations, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 200));
    expect(activations, 2);
  });
}
