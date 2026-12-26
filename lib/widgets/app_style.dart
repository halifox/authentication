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
