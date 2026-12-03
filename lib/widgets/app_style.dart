import 'package:flutter/cupertino.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

typedef AppColors = ({
  Brightness brightness,
  Color primary,
  Color onPrimary,
  Color primaryContainer,
  Color tertiary,
  Color onTertiary,
  Color surface,
  Color surfaceContainer,
  Color surfaceContainerLow,
  Color onSurface,
  Color onSurfaceVariant,
  Color error,
  Color onError,
  Color errorContainer,
});

typedef AppTextStyles = ({
  TextStyle? bodyLarge,
  TextStyle? bodyMedium,
  TextStyle? bodySmall,
  TextStyle? titleMedium,
  TextStyle? titleLarge,
  TextStyle? headlineSmall,
  TextStyle? labelLarge,
});

/// App-owned colors and typography; glass and Cupertino own the controls.
class AppStyle extends InheritedWidget {
  const AppStyle({required this.colors, required super.child, super.key});
  final AppColors colors;

  static ({AppColors colorScheme, AppTextStyles textTheme}) of(
    BuildContext context,
  ) {
    final theme = CupertinoTheme.of(context);
    final colors =
        context.dependOnInheritedWidgetOfExactType<AppStyle>()?.colors ??
        appColorScheme(CupertinoTheme.brightnessOf(context), null, 0, false);
    final text = theme.textTheme.textStyle.copyWith(color: colors.onSurface);
    return (
      colorScheme: colors,
      textTheme: (
        bodyLarge: text.copyWith(fontSize: 16),
        bodyMedium: text.copyWith(fontSize: 13),
        bodySmall: text.copyWith(fontSize: 12),
        titleMedium: text.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
        titleLarge: text.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
        headlineSmall: text.copyWith(fontSize: 28, fontWeight: FontWeight.w700),
        labelLarge: text.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  bool updateShouldNotify(AppStyle oldWidget) => colors != oldWidget.colors;
}

/// The catalog backdrop shared by the tab shell and standalone routes.
class AppPageBackground extends StatelessWidget {
  const AppPageBackground({super.key});

  static const _light = Color(0xfff5f0fa);
  static const _dark = Color(0xff020715);

  static Color baseColorOf(BuildContext context) {
    final colors = AppStyle.of(context).colorScheme;
    if (colors.brightness == Brightness.light) return _light;
    return colors.surface == CupertinoColors.black
        ? CupertinoColors.black
        : _dark;
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = baseColorOf(context);
    if (baseColor == CupertinoColors.black) {
      return const ColoredBox(color: CupertinoColors.black);
    }
    final dark = baseColor == _dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? _dark : null,
        gradient: dark
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_light, Color(0xfff0f4f8), Color(0xffeeeef2)],
              ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -50,
            right: -100,
            child: _glow(
              500,
              dark
                  ? const [Color(0x52a246f7), Color(0x1a9b59ff)]
                  : const [Color(0x26a246f7), Color(0x0f9b59ff)],
            ),
          ),
          Positioned(
            top: 280,
            left: -100,
            child: _glow(
              460,
              dark
                  ? const [Color(0x29eb66ff), Color(0x0de040fb)]
                  : const [Color(0x1feb66ff), Color(0x0de040fb)],
            ),
          ),
          Positioned(
            bottom: -60,
            right: -40,
            child: _glow(
              420,
              dark
                  ? const [Color(0x2e2077ff), Color(0x0f4fc3f7)]
                  : const [Color(0x1f2077ff), Color(0x0d4fc3f7)],
              midpoint: 0.45,
            ),
          ),
          if (dark) ...[
            Positioned(
              top: 120,
              left: 30,
              child: _glow(160, const [Color(0x1a9b59ff)]),
            ),
            Positioned(
              top: 500,
              left: 0,
              right: 0,
              child: Center(
                child: _glow(340, const [Color(0x249b59ff), Color(0x0d7b3fa8)]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _glow(
    double size,
    List<Color> colors, {
    double midpoint = 0.5,
  }) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [...colors, CupertinoColors.transparent],
          stops: [0, if (colors.length == 2) midpoint, 1],
        ),
      ),
    ),
  );
}

CupertinoThemeData appTheme({required AppColors colorScheme}) =>
    CupertinoThemeData(
      brightness: colorScheme.brightness,
      primaryColor: colorScheme.primary,
      primaryContrastingColor: colorScheme.onPrimary,
      scaffoldBackgroundColor: colorScheme.surface,
      barBackgroundColor: colorScheme.surface,
      textTheme: CupertinoTextThemeData(
        primaryColor: colorScheme.primary,
        textStyle: const CupertinoTextThemeData().textStyle.copyWith(
          fontSize: 16,
          color: colorScheme.onSurface,
        ),
      ),
    );

AppColors colorsFromSeed(int seed, Brightness brightness) => _colors(
  SchemeTonalSpot(
    sourceColorHct: Hct.fromInt(seed),
    isDark: brightness == Brightness.dark,
    contrastLevel: 0,
  ),
  brightness,
  false,
  null,
);

AppColors appColorScheme(
  Brightness brightness,
  AppColors? dynamicScheme,
  int accent,
  bool black,
) {
  const seeds = [
    0xff6750a4,
    0xfff44336,
    0xffff9800,
    0xff4caf50,
    0xff009688,
    0xff2196f3,
    0xff3f51b5,
    0xffe91e63,
  ];
  final generated = SchemeTonalSpot(
    sourceColorHct: Hct.fromInt(seeds[accent]),
    isDark: brightness == Brightness.dark,
    contrastLevel: 0,
  );
  return _colors(generated, brightness, black, dynamicScheme);
}

AppColors _colors(
  DynamicScheme scheme,
  Brightness brightness,
  bool black,
  AppColors? override,
) {
  final darkBlack = black && brightness == Brightness.dark;
  return (
    brightness: brightness,
    primary: override?.primary ?? Color(scheme.primary),
    onPrimary: override?.onPrimary ?? Color(scheme.onPrimary),
    primaryContainer:
        override?.primaryContainer ?? Color(scheme.primaryContainer),
    tertiary: override?.tertiary ?? Color(scheme.tertiary),
    onTertiary: override?.onTertiary ?? Color(scheme.onTertiary),
    surface: darkBlack
        ? CupertinoColors.black
        : override?.surface ?? Color(scheme.surface),
    surfaceContainer: darkBlack
        ? CupertinoColors.black
        : override?.surfaceContainer ?? Color(scheme.surfaceContainer),
    surfaceContainerLow: darkBlack
        ? CupertinoColors.black
        : override?.surfaceContainerLow ?? Color(scheme.surfaceContainerLow),
    onSurface: override?.onSurface ?? Color(scheme.onSurface),
    onSurfaceVariant:
        override?.onSurfaceVariant ?? Color(scheme.onSurfaceVariant),
    error: override?.error ?? Color(scheme.error),
    onError: override?.onError ?? Color(scheme.onError),
    errorContainer: override?.errorContainer ?? Color(scheme.errorContainer),
  );
}

/// Preserve the OS palette roles instead of regenerating its accent alone.
AppColors colorsFromPalette(CorePalette palette, Brightness brightness) {
  final scheme = brightness == Brightness.dark
      ? Scheme.darkFromCorePalette(palette)
      : Scheme.lightFromCorePalette(palette);
  final containers = SchemeTonalSpot(
    sourceColorHct: Hct.fromInt(scheme.primary),
    isDark: brightness == Brightness.dark,
    contrastLevel: 0,
  );
  return (
    brightness: brightness,
    primary: Color(scheme.primary),
    onPrimary: Color(scheme.onPrimary),
    primaryContainer: Color(scheme.primaryContainer),
    tertiary: Color(scheme.tertiary),
    onTertiary: Color(scheme.onTertiary),
    surface: Color(scheme.surface),
    surfaceContainer: Color(containers.surfaceContainer),
    surfaceContainerLow: Color(containers.surfaceContainerLow),
    onSurface: Color(scheme.onSurface),
    onSurfaceVariant: Color(scheme.onSurfaceVariant),
    error: Color(scheme.error),
    onError: Color(scheme.onError),
    errorContainer: Color(scheme.errorContainer),
  );
}
