import 'package:authentication/app.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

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
    Color background() => AppPageBackground.baseColorOf(
      tester.element(find.byType(AppPageBackground)),
    );
    expect(app().theme!.brightness, Brightness.light);
    expect(find.byType(AppPageBackground), findsOneWidget);
    expect(background(), const Color(0xfff5f0fa));
    await db.setIntegerSetting(themeModeKey, 3);
    await db.setSetting(dynamicColorKey, false);
    await db.setIntegerSetting(accentColorKey, 5);
    await tester.pumpAndSettle();
    expect(app().theme!.brightness, Brightness.dark);
    expect(colors().surface, CupertinoColors.black);
    expect(background(), CupertinoColors.black);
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
    expect(background(), CupertinoColors.black);
    await db.setIntegerSetting(themeModeKey, 2);
    await tester.pumpAndSettle();
    expect(background(), const Color(0xff020715));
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
}
