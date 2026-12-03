import 'dart:io';

import 'package:authentication/actions/icon_selection_provider.dart';
import 'package:authentication/app.dart';
import 'package:authentication/main.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/main_navigation_screen.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_swipe_action_cell/core/cell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'ui_contract.dart';

class _UnavailableStorage extends FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw StateError('private detail');
}

void main() {
  test('application sources avoid disallowed component libraries', () {
    final forbidden = RegExp(
      r'''\b(?:import|export)\s+['"]package:(?:flutter/(?:material\.dart['"]|src/material/)|(?:material_ui|cupertino_ui)/)''',
    );
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      expect(
        forbidden.hasMatch(file.readAsStringSync()),
        false,
        reason: file.path,
      );
    }
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('uses-material-design: true')),
    );
  });

  testWidgets('startup failure uses a Cupertino retry surface', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      AppBootstrap(
        database: db,
        storage: _UnavailableStorage(),
        applyScreenProtection: (_) async {},
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Unable to open the app securely'),
      findsOneWidget,
    );
    expect(find.textContaining('private detail'), findsNothing);
    expectNoMaterialWidgets(tester);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });

  testWidgets('all routes and native dialogs mount without Material widgets', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    db.encryption = await EncryptionService.initialize(db);
    await db.addConfig(
      const OtpAccount(
        type: 'hotp',
        issuer: 'Example',
        account: 'user',
        secret: 'JBSWY3DPEHPK3PXP',
      ),
    );
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          allIconsProvider.overrideWith((ref) async => []),
          externalLinksProvider.overrideWithValue(const Stream.empty()),
          screenProtectionApplyProvider.overrideWithValue((_) async {}),
        ],
        child: const AuthApp(),
      ),
    );
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    final navigator = Navigator.of(
      tester.element(find.byType(MainNavigationScreen)),
    );
    await tester.drag(
      find.byType(SwipeActionCell).first,
      const Offset(-220, 0),
    );
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    await tester.drag(find.byType(SwipeActionCell).first, const Offset(220, 0));
    await tester.pumpAndSettle();
    for (final route in [
      AppRoutes.form,
      AppRoutes.add,
      AppRoutes.backupHub,
      AppRoutes.importFile,
      AppRoutes.exportFile,
      AppRoutes.settings,
      AppRoutes.settingsHideCodeAfter,
      AppRoutes.settingsCodeGrouping,
      AppRoutes.settingsTheme,
      AppRoutes.settingsAccent,
      AppRoutes.settingsLanguage,
      AppRoutes.settingsAccountView,
      AppRoutes.categories,
      AppRoutes.icons,
      AppRoutes.password,
      AppRoutes.automaticBackup,
      AppRoutes.userGuide,
      AppRoutes.migrationGuides,
      AppRoutes.about,
      '/unavailable',
    ]) {
      navigator.pushNamed(route);
      await tester.pumpAndSettle();
      expectNoMaterialWidgets(tester);
      for (final bar in tester.widgetList<GlassAppBar>(
        find.byType(GlassAppBar),
      )) {
        expect(bar.title, isNull);
        expect(bar.surfaceStyle, GlassAppBarSurfaceStyle.transparent);
      }
      if (route == AppRoutes.categories) {
        await tester.tap(find.byIcon(CupertinoIcons.add).hitTestable().last);
        await tester.pumpAndSettle();
        expect(find.byType(AppTextField), findsOneWidget);
        expectNoMaterialWidgets(tester);
        await tester.tapAt(const Offset(8, 8));
        await tester.pumpAndSettle();
        expect(find.byType(AppTextField), findsNothing);
      }
      if (route == AppRoutes.migrationGuides) {
        final label = find.text('Google Authenticator');
        final googleGuide = find.ancestor(
          of: label,
          matching: find.byType(GlassDisclosureGroup),
        );
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(
          tester.state<GlassDisclosureGroupState>(googleGuide).isExpanded,
          isTrue,
        );
        expectNoMaterialWidgets(tester);
      }
      if (route == AppRoutes.about) {
        await tester.tap(find.text('Open-source licenses'));
        await tester.pumpAndSettle();
        expectNoMaterialWidgets(tester);
        navigator.pop();
        await tester.pumpAndSettle();
      }
      navigator.pop();
      await tester.pumpAndSettle();
    }
    final context = tester.element(find.byType(MainNavigationScreen));
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: 'Review',
        content: const AppTextField(label: 'Note'),
        actions: [
          GlassDialogAction(
            label: 'Cancel',
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    await tester.enterText(find.byType(AppTextField), 'Public note');
    await tester.longPress(
      find.descendant(
        of: find.byType(AppTextField),
        matching: find.byType(EditableText),
      ),
    );
    await tester.pumpAndSettle();
    expectNoMaterialWidgets(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const AppDialog(content: GlassProgressIndicator.circular()),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expectNoMaterialWidgets(tester);
    navigator.pop();
    await tester.pumpAndSettle();
    showAppToast(context, 'Saved');
    await tester.pump(const Duration(milliseconds: 200));
    expectNoMaterialWidgets(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('selection menus and touch hints stay Cupertino on Android', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        localizationsDelegates: [
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: CupertinoPageScaffold(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSelectableText('Public selectable information'),
                SizedBox(height: 24),
                AppTooltip(message: 'More information', child: Text('Help')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.longPress(find.text('Public selectable information'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAdaptiveTextSelectionToolbar), findsOneWidget);
    expectNoMaterialWidgets(tester);
    await tester.longPress(find.text('Help'));
    await tester.pumpAndSettle();
    expect(find.text('More information'), findsOneWidget);
    expectNoMaterialWidgets(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
