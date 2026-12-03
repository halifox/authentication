import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/screens/categories_screen.dart';
import 'package:authentication/screens/token_form_screen.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'ui_contract.dart';

Widget app(AppDatabase db, Widget child) => ProviderScope(
  overrides: [appDatabaseProvider.overrideWithValue(db)],
  child: CupertinoApp(
    locale: const Locale('en'),
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const alice = OtpAccount(
    type: 'hotp',
    issuer: 'Example',
    account: 'alice',
    secret: 'JBSWY3DPEHPK3PXP',
  );
  const bob = OtpAccount(
    type: 'hotp',
    issuer: 'Example',
    account: 'bob',
    secret: 'JBSWY3DPEHPK3PXP',
  );
  testWidgets('manage categories and assign accounts in bulk', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    await tester.pumpWidget(app(db, const CategoriesScreen()));
    await tester.pumpAndSettle();
    final empty = find.widgetWithText(AppPageStatus, 'No categories yet.');
    expect(empty, findsOneWidget);
    final viewport = tester.getRect(find.byType(CustomScrollView));
    expect(
      tester.getCenter(empty).dy,
      closeTo(viewport.center.dy, viewport.height / 8),
    );
    expect(find.text('Create category'), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(AppTextField), 'Work');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Work'), findsOneWidget);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assign accounts'));
    await tester.pumpAndSettle();
    final emptyPicker = find.widgetWithText(
      AppPageStatus,
      'Nothing to select.',
    );
    expect(emptyPicker, findsOneWidget);
    final pickerScroll = find.ancestor(
      of: emptyPicker,
      matching: find.byType(SingleChildScrollView),
    );
    expect(
      tester.getCenter(emptyPicker).dy,
      closeTo(tester.getCenter(pickerScroll.first).dy, 1),
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await db.addConfig(alice);
    await db.addConfig(bob);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    expect(find.byType(GlassModalSheet), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is GlassMenuItem &&
            widget.title == 'Delete category' &&
            widget.isDestructive,
      ),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Rename category'), findsNothing);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set as default'));
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsOneWidget);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assign accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Example · alice'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final category = (await db.getCategories()).single;
    final accounts = await db.getAllConfigs();
    expect((await db.getCategoryMemberships())[accounts.first.id], {
      category.id,
    });
    expect((await db.getCategoryMemberships())[accounts.last.id], isNull);
    expect(find.text('1 accounts'), findsOneWidget);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear default'));
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsNothing);

    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(AppTextField), 'Team');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect((await db.getCategories()).single.name, 'Team');
    expect((await db.getCategories()).single.id, category.id);

    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Team'), findsOneWidget);
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('No categories yet.'), findsOneWidget);
    expect(await db.getCategoryMemberships(), isEmpty);
    expect(await db.getAllConfigs(), hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
  testWidgets('dragging a category row persists its new order', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    await db.createCategory('Work');
    await db.createCategory('Home');
    await tester.pumpWidget(app(db, const CategoriesScreen()));
    await tester.pumpAndSettle();

    final handles = find.byType(ReorderableDragStartListener);
    await tester.drag(handles.first, const Offset(0, 320));
    await tester.pumpAndSettle();

    expect((await db.getCategories()).map((item) => item.name), [
      'Home',
      'Work',
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
  testWidgets('a held category drag scrolls and persists beyond the viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 520);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    for (var index = 0; index < 80; index++) {
      await db.createCategory('Category number $index');
    }
    await tester.pumpWidget(app(db, const CategoriesScreen()));
    await tester.pumpAndSettle();

    final handles = find.byType(ReorderableDragStartListener);
    expect(handles.evaluate().length, lessThan(20));
    await tester.tap(handles.first);
    await tester.pumpAndSettle();
    expect(find.byType(GlassMenuItem), findsNothing);
    await tester.tap(find.text('Category number 0'));
    await tester.pumpAndSettle();
    final actions = find.byType(GlassMenuItem);
    expect(actions, findsNWidgets(4));
    for (final action in tester.widgetList<GlassMenuItem>(actions)) {
      final bounds = tester.getRect(find.byWidget(action));
      expect(bounds.height, greaterThanOrEqualTo(55));
      expect(bounds.left, greaterThanOrEqualTo(12));
      expect(bounds.right, lessThanOrEqualTo(308));
      expect(bounds.top, greaterThanOrEqualTo(12));
      expect(bounds.bottom, lessThanOrEqualTo(508));
    }
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(actions, findsNothing);

    final viewport = find.descendant(
      of: find.byType(GlassReorderableList),
      matching: find.byType(Scrollable),
    );
    final scroll = tester.state<ScrollableState>(viewport).position;
    final handle = tester.getRect(handles.first);
    final start = Offset(handle.right - 2, handle.center.dy);
    final end = Offset(start.dx, tester.getRect(viewport).bottom - 3);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    await gesture.moveTo(end);
    for (var frame = 0; frame < 52; frame++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
    expect(scroll.pixels, greaterThan(0));
    expectNoMaterialWidgets(tester);
    await gesture.up();
    await tester.pumpAndSettle();

    final order = (await db.getCategories()).map((item) => item.name).toList();
    expect(order.indexOf('Category number 0'), greaterThan(6));
    expect(order.first, 'Category number 1');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets(
    'account selection and list filters reflect category membership',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      db.encryption = await EncryptionService.initialize(db);
      await db.createCategory('Work');
      await db.createCategory('Home');
      await db.addConfig(alice);
      await db.addConfig(bob);
      final accounts = await db.getAllConfigs();
      await tester.pumpWidget(
        app(db, TokenFormScreen(initialEntry: accounts.first)),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Assign categories'));
      await tester.tap(find.text('Assign categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work').last);
      await tester.tap(find.text('Home').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect((await db.getCategoryMemberships())[accounts.first.id]!.length, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pumpWidget(app(db, const TokenListScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Filter categories'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassModalSheet), findsNothing);
      expect(
        find.ancestor(
          of: find.bySemanticsLabel('Filter categories').first,
          matching: find.byType(GlassMenu),
        ),
        findsOneWidget,
      );
      expect(find.byType(GlassMenuItem), findsWidgets);
      await tester.tap(find.text('Work').last);
      await tester.pumpAndSettle();
      expect(find.text('alice'), findsOneWidget);
      expect(find.text('bob'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Filter categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Uncategorized').last);
      await tester.pumpAndSettle();
      expect(find.text('alice'), findsNothing);
      expect(find.text('bob'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets('category menu scrolls and distinguishes duplicate names', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
    for (var i = 0; i < 16; i++) {
      await db.createCategory('Category $i');
    }
    await db.createCategory('Uncategorized');
    final categories = await db.getCategories();
    await db.addConfig(alice);
    final account = (await db.getAllConfigs()).single;
    await db.setAccountCategories(account.id, {categories.last.id});
    await db.addConfig(bob);
    await tester.pumpWidget(app(db, const TokenListScreen()));
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<GlassPullDownButton>(find.byType(GlassPullDownButton))
          .map((button) => button.semanticLabel),
      ['Filter categories', 'Sort accounts'],
    );
    await tester.tap(find.bySemanticsLabel('Filter categories'));
    await tester.pumpAndSettle();
    final duplicateRows = find.widgetWithText(GlassMenuItem, 'Uncategorized');
    expect(duplicateRows, findsNWidgets(2));
    final item = tester.widget<GlassMenuItem>(duplicateRows.last);
    expect(item.key, ValueKey(categories.last.id));
    final menuScroll = find
        .ancestor(of: duplicateRows.last, matching: find.byType(Scrollable))
        .first;
    final menuBounds = tester.getRect(menuScroll);
    expect(menuBounds.top, greaterThanOrEqualTo(0));
    expect(menuBounds.bottom, lessThanOrEqualTo(600));
    expect(duplicateRows.last.hitTestable(), findsNothing);
    await tester.scrollUntilVisible(
      duplicateRows.last.hitTestable(),
      160,
      scrollable: menuScroll,
    );
    await tester.tap(duplicateRows.last.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('alice'), findsOneWidget);
    expect(find.text('bob'), findsNothing);
    expect(find.byType(GlassMenuItem), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
