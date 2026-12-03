import 'package:authentication/app.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  test(
    'dynamic colors take precedence and black mode changes dark surfaces',
    () {
      final dynamicScheme = appColorScheme(Brightness.dark, null, 4, false);
      expect(
        appColorScheme(Brightness.dark, dynamicScheme, 1, false),
        dynamicScheme,
      );
      final black = appColorScheme(Brightness.dark, dynamicScheme, 1, true);
      expect(black.surface, CupertinoColors.black);
      expect(black.surfaceContainer, CupertinoColors.black);
      expect(black.primary, dynamicScheme.primary);
      expect(
        appColorScheme(Brightness.light, null, 1, false).primary,
        isNot(appColorScheme(Brightness.light, null, 5, false).primary),
      );
    },
  );
  testWidgets('app follows persisted theme mode and switches palettes', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    await db.initializeSettings(defaultSettings);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          screenProtectionApplyProvider.overrideWithValue((_) async {}),
        ],
        child: const AuthApp(),
      ),
    );
    await tester.pumpAndSettle();
    CupertinoApp app() =>
        tester.widget<CupertinoApp>(find.byType(CupertinoApp));
    AppColors colors() =>
        AppStyle.of(tester.element(find.byType(TokenListScreen))).colorScheme;
    void expectThemedBackgrounds() {
      final scaffolds = tester.widgetList<GlassScaffold>(
        find.byType(GlassScaffold),
      );
      expect(scaffolds, isNotEmpty);
      for (final scaffold in scaffolds) {
        expect(scaffold.background, isNull);
        expect(scaffold.backgroundColor, colors().surface);
      }
    }

    expect(app().theme!.brightness, Brightness.light);
    expectThemedBackgrounds();
    await db.setIntegerSetting(themeModeKey, 3);
    await db.setSetting(dynamicColorKey, false);
    await db.setIntegerSetting(accentColorKey, 5);
    await tester.pumpAndSettle();
    expect(app().theme!.brightness, Brightness.dark);
    expect(colors().surface, CupertinoColors.black);
    expectThemedBackgrounds();
    expect(
      colors().primary,
      appColorScheme(Brightness.dark, null, 5, false).primary,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await db.setIntegerSetting(themeModeKey, 4);
    await tester.pumpAndSettle();
    expect(app().theme!.brightness, Brightness.dark);
    expect(colors().surface, CupertinoColors.black);
    expectThemedBackgrounds();
    await db.setIntegerSetting(themeModeKey, 2);
    await tester.pumpAndSettle();
    expect(colors().surface, isNot(CupertinoColors.black));
    expectThemedBackgrounds();
    await db.setIntegerSetting(themeModeKey, 1);
    await tester.pumpAndSettle();
    expect(app().theme!.brightness, Brightness.light);
    await db.setIntegerSetting(languageKey, 10);
    await tester.pumpAndSettle();
    expect(app().locale, const Locale('zh'));
    expect(
      AppLocalizations.of(tester.element(find.byType(TokenListScreen)))!
          .settings,
      '设置',
    );
    await db.setIntegerSetting(languageKey, 0);
    await tester.pumpAndSettle();
    expect(app().locale, isNull);
    expect(
      app().localeResolutionCallback!(
        const Locale('zz'),
        app().supportedLocales,
      ),
      const Locale('en'),
    );
    await expectLater(
      db.setIntegerSetting(languageKey, 11),
      throwsFormatException,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('appearance pages apply choices in place and update settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    final systemLight = colorsFromSeed(0xff64ffda, Brightness.light);
    final systemDark = colorsFromSeed(0xff64ffda, Brightness.dark);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          systemColorsProvider.overrideWith(
            (_) async => (light: systemLight, dark: systemDark),
          ),
          screenProtectionApplyProvider.overrideWithValue((_) async {}),
        ],
        child: const AuthApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').hitTestable().last);
    await tester.pumpAndSettle();

    final page = find.byType(SettingOptionsScreen);
    CupertinoApp app() =>
        tester.widget<CupertinoApp>(find.byType(CupertinoApp));
    Future<void> select(SettingChoice setting, String label, int value) async {
      final entry = find.byWidgetPredicate(
        (widget) =>
            widget is AppGlassListTile && widget.key == ValueKey(setting.key),
      );
      await tester.scrollUntilVisible(
        entry,
        160,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      expect(tester.widget<AppGlassListTile>(entry).showChevron, isTrue);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(ModalRoute.of(tester.element(page))!.settings.name, setting.route);
      expect(find.byType(GlassMenuItem), findsNothing);
      final section = find.descendant(
        of: page,
        matching: find.byType(GlassGroupedSection),
      );
      expect(
        tester.widget<GlassGroupedSection>(section).surfaceStyle,
        GlassSurfaceStyle.glass,
      );

      final option = find.descendant(
        of: page,
        matching: find.widgetWithText(GlassListTile, label),
      );
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      if (setting == SettingChoice.accent) {
        final swatch = tester.widget<GlassListTile>(option).leading! as Icon;
        expect(
          swatch.color,
          appColorScheme(app().theme!.brightness!, null, value, false).primary,
        );
      }
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect((await db.getIntegerSettings())[setting.key], value);
      expect(tester.widget<SettingOptionsScreen>(page).setting, setting);
      expect(tester.widget<GlassListTile>(option).semanticsChecked, isTrue);
      final row = tester.widget<GlassListTile>(option);
      expect((row.trailing! as Icon).icon, CupertinoIcons.check_mark);

      await tester.tap(find.byIcon(CupertinoIcons.back).hitTestable().first);
      await tester.pumpAndSettle();
      expect(page, findsNothing);
      expect(
        find.descendant(of: entry, matching: find.text(label)),
        findsOneWidget,
      );
    }

    await select(SettingChoice.theme, 'Dark', 2);
    expect(app().theme!.brightness, Brightness.dark);
    expect(app().theme!.primaryColor, systemDark.primary);
    await select(SettingChoice.accent, 'Blue', 5);
    expect((await db.getSettings())[dynamicColorKey], isFalse);
    expect(
      app().theme!.primaryColor,
      appColorScheme(Brightness.dark, null, 5, false).primary,
    );
    await select(SettingChoice.accountView, 'Compact', 1);
    await select(SettingChoice.language, '中文', 10);
    expect(app().locale, const Locale('zh'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
