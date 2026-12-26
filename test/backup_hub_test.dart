import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('settings and backup share row layout and open backup formats', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database.initializeSettings(defaultSettings);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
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
    final settingsLabel = find.text('Backup & restore');
    await tester.scrollUntilVisible(
      settingsLabel,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(settingsLabel);
    await tester.pumpAndSettle();

    void checkNavigationRow(Finder label) {
      final row = find.ancestor(
        of: label,
        matching: find.byType(GlassListTile),
      );
      final section = find.ancestor(
        of: row,
        matching: find.byType(GlassGroupedSection),
      );
      expect(
        tester.widget<GlassGroupedSection>(section).surfaceStyle,
        GlassSurfaceStyle.glass,
      );
      final dividers = tester.widgetList<GlassDivider>(
        find.descendant(of: section, matching: find.byType(GlassDivider)),
      );
      expect(dividers, isNotEmpty);
      expect(dividers.map((divider) => divider.indent), everyElement(16));
      final tile = tester.widget<GlassListTile>(row);
      expect((tile.trailing as Icon).icon, CupertinoIcons.chevron_forward);
      expect(tile.leading, isA<Icon>());
      expect(tester.getSize(find.byWidget(tile.leading!)), const Size(28, 22));
      expect(
        tile.contentPadding,
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
    }

    checkNavigationRow(settingsLabel);
    await tester.tap(settingsLabel.hitTestable());
    await tester.pumpAndSettle();
    checkNavigationRow(find.text('Export app backup'));
    expect(find.text('Export app backup'), findsOneWidget);
    expect(find.text('Restore app backup'), findsOneWidget);
    await tester.tap(find.text('Import other formats'));
    await tester.pumpAndSettle();
    expect(find.text('Import URI list'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.back).hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All export formats'));
    await tester.pumpAndSettle();
    expect(find.text('Export HTML backup'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.back).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Restore app backup'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
  testWidgets('import labels wrap at large text sizes', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: CupertinoApp(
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
          home: const AddAccountScreen(page: AccountActionPage.importFile),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final label = find.text('Import TOTP Authenticator backup');
    await tester.scrollUntilVisible(
      label,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(label);
    await tester.pumpAndSettle();
    expect(
      tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
