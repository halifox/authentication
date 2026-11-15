import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/migration_guide_screen.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('settings toggle exposes state and a semantic action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var enabled = false;
    const label = 'Advance HOTP after copying the verification code';
    await tester.pumpWidget(
      CupertinoApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 600),
            textScaler: TextScaler.linear(1.5),
          ),
          child: StatefulBuilder(
            builder: (context, setState) => CupertinoPageScaffold(
              child: SettingsSwitchTile(
                option: SettingsItemModel(
                  label: label,
                  value: enabled,
                  onTap: () => setState(() => enabled = !enabled),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
    expect(paragraph.didExceedMaxLines, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
  });

  testWidgets('about page shows source and opens licenses', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initializeSettings(defaultSettings);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const CupertinoApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateRoute: onGenerateRoute,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('About'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('About'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://github.com/halifox/authentication'),
      findsOneWidget,
    );
    await tester.tap(find.text('Open-source licenses'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensesScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('usage guide is accessible from settings at large text sizes', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initializeSettings(defaultSettings);
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: CupertinoApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateRoute: onGenerateRoute,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Using the app'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Using the app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Using the app'));
    await tester.pumpAndSettle();
    expect(find.text('Add an account'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Move existing accounts'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('conflict policy'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('settings changes persist and database changes update the UI', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initializeSettings(defaultSettings);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const CupertinoApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder switchFor(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(AppSwitchTile),
    );
    expect(
      tester.widget<AppSwitchTile>(switchFor('Tap to Reveal Code')).value,
      isFalse,
    );
    await tester.tap(switchFor('Tap to Reveal Code'));
    await tester.pumpAndSettle();
    expect((await db.getSettings())[showCaptchaOnTapKey], isTrue);
    await db.setSetting(copyCaptchaOnTapKey, true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppSwitchTile>(switchFor('Tap to Copy Code')).value,
      isTrue,
    );
    await tester.tap(switchFor('Show account name'));
    await tester.pumpAndSettle();
    expect((await db.getSettings())[showAccountNameKey], isFalse);
    await tester.scrollUntilVisible(
      find.text('Use system font for codes'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(switchFor('Use system font for codes'));
    await tester.pumpAndSettle();
    await tester.tap(switchFor('Use system font for codes'));
    await tester.pumpAndSettle();
    expect((await db.getSettings())[systemCodeFontKey], isTrue);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(hideCodeAfterKey),
      ),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(hideCodeAfterKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(hideCodeAfterKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 seconds').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[hideCodeAfterKey], 10);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(codeGroupingKey),
      ),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(codeGroupingKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(codeGroupingKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Every 3 characters').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[codeGroupingKey], 3);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(themeModeKey),
      ),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(themeModeKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(themeModeKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Black').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[themeModeKey], 3);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(accentColorKey),
      ),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(accentColorKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(accentColorKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[accentColorKey], 5);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(languageKey),
      ),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(languageKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(languageKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[languageKey], 6);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
