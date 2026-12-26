import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/account_search_screen.dart';
import 'package:authentication/screens/main_navigation_screen.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Future<void> openSearch(WidgetTester tester) async {
  await tester.tap(find.byIcon(CupertinoIcons.search).hitTestable().first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(CupertinoTextField).hitTestable().first);
  await tester.pumpAndSettle();
}

Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
}) async {
  FlutterSecureStorage.setMockInitialValues({});
  final db = AppDatabase(NativeDatabase.memory());
  db.encryption = await EncryptionService.initialize(db);
  await db.addConfig(
    const OtpAccount(
      type: 'hotp',
      issuer: 'Example',
      account: 'Alice',
      secret: 'JBSWY3DPEHPK3PXP',
    ),
  );
  await db.addConfig(
    const OtpAccount(
      type: 'hotp',
      issuer: 'Other',
      account: 'Bob',
      secret: 'JBSWY3DPEHPK3PXP',
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: CupertinoApp(
        locale: locale,
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        onGenerateRoute: onGenerateRoute,
        home: const MainNavigationScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

Future<List<String>> savedQueries(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.watchRecentSearches().first))!;

void main() {
  testWidgets(
    'tabs float over the scroll view and clear its last row',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 640);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final db = await pumpApp(tester);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });

      await tester.tap(find.byIcon(CupertinoIcons.gear).hitTestable().first);
      await tester.pumpAndSettle();
      final settings = find.byType(SettingsScreen);
      final viewport = find.descendant(
        of: settings,
        matching: find.byType(CustomScrollView),
      );
      final bar = tester.getRect(find.byType(GlassTabBar));
      expect(tester.getRect(viewport).bottom, 640);
      expect(tester.getRect(viewport).bottom, greaterThan(bar.top));

      final scrollable = find.descendant(
        of: viewport,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final lastRow = find.text('About');
      expect(tester.getRect(lastRow).bottom, lessThan(bar.top));

      position.jumpTo(position.maxScrollExtent - bar.height);
      await tester.pumpAndSettle();
      expect(tester.getRect(lastRow).bottom, greaterThan(bar.top));
      expect(find.byIcon(CupertinoIcons.gear).hitTestable(), findsOneWidget);

      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(lastRow.hitTestable(), findsOneWidget);
      await tester.tap(lastRow);
      await tester.pumpAndSettle();
      expect(find.text('Open-source licenses'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'bottom search submits, remembers, repeats and deletes a local query',
    (tester) async {
      final db = await pumpApp(tester);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      await tester.tap(find.byIcon(CupertinoIcons.gear).hitTestable().first);
      await tester.pumpAndSettle();
      await openSearch(tester);
      expect(find.byType(AccountSearchScreen), findsOneWidget);
      final emptyHistory = find.widgetWithText(
        AppPageStatus,
        'No recent searches',
      );
      expect(emptyHistory, findsOneWidget);
      expect(
        find.descendant(
          of: emptyHistory,
          matching: find.byType(GlassContainer),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(of: emptyHistory, matching: find.byType(GlassContainer)),
        findsNothing,
      );
      await tester.enterText(
        find.byType(CupertinoTextField).hitTestable().first,
        '  EXAMPLE  ',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsNothing);
      expect(find.byType(GlassTabBar), findsNothing);
      expect(await savedQueries(tester, db), ['EXAMPLE']);
      await tester.tap(find.byIcon(CupertinoIcons.back).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('EXAMPLE'));
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(await savedQueries(tester, db), ['EXAMPLE']);
      await tester.tap(find.byIcon(CupertinoIcons.back).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No recent searches'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets(
    'history clear can be cancelled and category browse does not record empty searches',
    (tester) async {
      final db = await pumpApp(tester);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      await db.rememberSearch('Example');
      await db.rememberSearch('Other');
      await openSearch(tester);
      await tester.tap(find.bySemanticsLabel('Clear history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect((await savedQueries(tester, db)).length, 2);
      await tester.tap(find.bySemanticsLabel('Clear history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear history').last);
      await tester.pumpAndSettle();
      expect(await savedQueries(tester, db), isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(CupertinoIcons.search).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('All accounts').last);
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(await savedQueries(tester, db), isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets('a separating hinge keeps tabs and search in one pane', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(860, 640);
    tester.view.displayFeatures = const [
      DisplayFeature(
        bounds: Rect.fromLTWH(420, 0, 20, 640),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDisplayFeatures);
    final db = await pumpApp(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });

    expect(tester.getRect(find.byType(GlassTabBar)).right, 420);
    final addButton = find.byIcon(CupertinoIcons.add).hitTestable().last;
    expect(tester.getRect(addButton).right, lessThan(420));
    await openSearch(tester);
    final searchField = find.byType(CupertinoTextField).hitTestable().first;
    expect(tester.getRect(searchField).right, lessThan(420));
    await tester.enterText(searchField, 'Example');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final back = find.byIcon(CupertinoIcons.back).hitTestable().first;
    final title = find.text('Search results').hitTestable().last;
    expect(tester.getRect(back).right, lessThan(420));
    expect(tester.getRect(title).right, lessThan(420));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets(
    'native search stays above the keyboard on a narrow scaled screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await pumpApp(tester, locale: const Locale('zh'));
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      await openSearch(tester);
      final emptyHistory = find.widgetWithText(AppPageStatus, '暂无最近搜索');
      final centerWithoutKeyboard = tester.getCenter(emptyHistory).dy;
      expect(centerWithoutKeyboard, closeTo(320, 60));
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      final tabBar = tester.getRect(find.byType(GlassTabBar));
      expect(tabBar.bottom, lessThanOrEqualTo(390));
      expect(
        tester.getCenter(emptyHistory).dy,
        lessThan(centerWithoutKeyboard),
      );

      // The large text remains reachable with the keyboard taking most of
      // this viewport, even when the status cannot fit on one screen.
      final searchScroll = find.descendant(
        of: find.byType(AccountSearchScreen),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(searchScroll).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(emptyHistory).bottom,
        lessThanOrEqualTo(tabBar.top),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );
}
