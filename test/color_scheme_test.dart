import 'package:authentication/app.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('io.material.plugins/dynamic_color');
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  test('system accent remains available after the palette API fails', () async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'getCorePalette') {
            throw PlatformException(code: 'unavailable');
          }
          return 0xff008577;
        });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final colors = (await container.read(systemColorsProvider.future))!;
    expect(calls, ['getCorePalette', 'getAccentColor']);
    expect(colors.light, colorsFromSeed(0xff008577, Brightness.light));
    expect(colors.dark, colorsFromSeed(0xff008577, Brightness.dark));
  });
  test(
    'unavailable system colors leave local palette selection intact',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => throw PlatformException(code: 'unavailable'),
          );
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(await container.read(systemColorsProvider.future), isNull);
    },
  );
  test('OS palette roles remain aligned in both brightness modes', () {
    final palette = CorePalette.of(0xff008577);
    for (final brightness in Brightness.values) {
      final expected = brightness == Brightness.dark
          ? Scheme.darkFromCorePalette(palette)
          : Scheme.lightFromCorePalette(palette);
      final colors = colorsFromPalette(palette, brightness);
      expect(colors.primary.toARGB32(), expected.primary);
      expect(colors.onPrimary.toARGB32(), expected.onPrimary);
      expect(colors.surface.toARGB32(), expected.surface);
      expect(colors.onSurface.toARGB32(), expected.onSurface);
      expect(colors.brightness, brightness);
      expect(appColorScheme(brightness, colors, 1, false), colors);
    }
  });
}
