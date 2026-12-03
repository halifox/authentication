import 'dart:async';
import 'dart:io';

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/main.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_contract.dart';

Future<void> waitFor(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 250 && !condition(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    expectNoMaterialWidgets(tester);
  }
  expect(condition(), isTrue);
  expectNoMaterialWidgets(tester);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'auto lock hides accounts and requires the password after timeout',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final folder = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('auth-lock-test-'),
      ))!;
      addTearDown(() => folder.delete(recursive: true));
      final path = File('${folder.path}/db.sqlite');
      await tester.runAsync(() async {
        final setup = AppDatabase(NativeDatabase(path));
        setup.encryption = await EncryptionService.initialize(setup);
        await setup.addConfig(
          const OtpAccount(
            type: 'totp',
            issuer: 'Example',
            account: 'alice',
            secret: 'JBSWY3DPEHPK3PXP',
          ),
        );
        await setup.setIntegerSetting(autoLockKey, 60);
        await setup.setSetting(screenProtectionKey, false);
        await setup.encryption.changePassword(newPassword: 'first-password');
        await setup.close();
      });
      var now = DateTime(2026);
      final protection = <bool>[];
      var failProtection = false;
      Completer<void>? delayDisable;
      var disableStarted = false;
      final reopened = AppDatabase(NativeDatabase(path));
      await tester.pumpWidget(
        AppBootstrap(
          database: reopened,
          applyScreenProtection: (enabled) async {
            protection.add(enabled);
            if (enabled && failProtection) throw StateError('Unavailable');
            if (!enabled && delayDisable != null) {
              disableStarted = true;
              await delayDisable.future;
            }
          },
          now: () => now,
        ),
      );
      await waitFor(
        tester,
        () => find.widgetWithText(GlassButton, 'Unlock').evaluate().isNotEmpty,
      );
      await tester.enterText(find.byType(AppTextField), 'first-password');
      await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
      await tester.pump();
      await waitFor(tester, () => find.text('alice').evaluate().isNotEmpty);
      await tester.tap(find.byIcon(CupertinoIcons.search).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoTextField).hitTestable().first);
      await tester.pump();
      final searchFocus = FocusManager.instance.primaryFocus!;
      expect(searchFocus.hasFocus, true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('alice'), findsNothing);
      expect(searchFocus.hasFocus, false);
      now = now.add(const Duration(seconds: 30));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await waitFor(
        tester,
        () => find.byType(GlassTabBar).evaluate().isNotEmpty,
      );
      expect(protection.last, false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      now = now.add(const Duration(seconds: 60));
      failProtection = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await waitFor(
        tester,
        () => find
            .textContaining('Unable to open the app securely')
            .evaluate()
            .isNotEmpty,
      );
      expect(find.text('alice'), findsNothing);
      failProtection = false;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await waitFor(
        tester,
        () => find.widgetWithText(GlassButton, 'Unlock').evaluate().isNotEmpty,
      );
      expect(protection.last, true);
      expect(find.text('alice'), findsNothing);
      await tester.enterText(find.byType(AppTextField), 'wrong');
      await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
      await tester.pump();
      await waitFor(
        tester,
        () => find.textContaining('Unable to unlock').evaluate().isNotEmpty,
      );
      expect(find.text('alice'), findsNothing);
      await tester.enterText(find.byType(AppTextField), 'first-password');
      await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
      await tester.pump();
      await waitFor(
        tester,
        () => find.byType(GlassTabBar).evaluate().isNotEmpty,
      );
      expect(protection.last, false);
      await tester.runAsync(() => reopened.setIntegerSetting(autoLockKey, -1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await waitFor(
        tester,
        () => find.widgetWithText(GlassButton, 'Unlock').evaluate().isNotEmpty,
      );
      delayDisable = Completer<void>();
      await tester.enterText(find.byType(AppTextField), 'first-password');
      await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
      await tester.pump();
      for (var i = 0; i < 250 && !disableStarted; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump();
      }
      expect(disableStarted, true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      delayDisable.complete();
      delayDisable = null;
      await waitFor(
        tester,
        () => find.widgetWithText(GlassButton, 'Unlock').evaluate().isNotEmpty,
      );
      expect(find.text('alice'), findsNothing);
      await tester.enterText(find.byType(AppTextField), 'first-password');
      await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
      await tester.pump();
      await waitFor(
        tester,
        () => find.byType(GlassTabBar).evaluate().isNotEmpty,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('alice'), findsOneWidget);
      await tester.runAsync(
        () => reopened.encryption.changePassword(
          currentPassword: 'first-password',
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await waitFor(tester, () => find.text('alice').evaluate().isNotEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
      debugDefaultTargetPlatformOverride = null;
    },
  );
  testWidgets('settings creates, changes and removes password', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    db.encryption = await EncryptionService.initialize(db);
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
          home: PasswordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final form = find.byType(AppFormFields);
    final submit = find.widgetWithText(GlassButton, 'Set password');
    expect(find.ancestor(of: submit, matching: form), findsOneWidget);
    expect(
      tester.widget<GlassButton>(submit).surfaceStyle,
      GlassSurfaceStyle.solid,
    );
    expect(
      find.ancestor(of: submit, matching: find.byType(GlassContainer)),
      findsNothing,
    );
    final fields = tester.widgetList<GlassTextField>(
      find.byType(GlassTextField),
    );
    expect(fields, hasLength(2));
    expect(
      fields.map((field) => field.surfaceStyle),
      everyElement(GlassSurfaceStyle.solid),
    );
    await tester.enterText(
      find.widgetWithText(AppTextField, 'New password'),
      'first-password',
    );
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Confirm new password'),
      'first-password',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Set password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set password'));
    await tester.pump();
    await waitFor(
      tester,
      () => find.text('Change password').evaluate().isNotEmpty,
    );
    expect(await db.encryption.passwordEnabled, true);
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppChoiceTile<int> &&
            widget.key == const ValueKey(autoLockKey),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Immediately').last);
    await tester.pumpAndSettle();
    expect((await db.getIntegerSettings())[autoLockKey], -1);
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Current password'),
      'first-password',
    );
    await tester.enterText(
      find.widgetWithText(AppTextField, 'New password'),
      'second-password',
    );
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Confirm new password'),
      'second-password',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Change password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change password'));
    await tester.pump();
    await waitFor(
      tester,
      () =>
          find
              .widgetWithText(AppTextField, 'New password')
              .evaluate()
              .isNotEmpty &&
          tester
              .widget<AppTextField>(
                find.widgetWithText(AppTextField, 'New password'),
              )
              .controller!
              .text
              .isEmpty,
    );
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Current password'),
      'second-password',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Remove password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove password').last);
    await tester.pump();
    await waitFor(
      tester,
      () => find.text('Set password').evaluate().isNotEmpty,
    );
    expect(await db.encryption.passwordEnabled, false);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('startup requires correct password before opening accounts', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final folder = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('auth-password-test-'),
    ))!;
    addTearDown(() => folder.delete(recursive: true));
    final path = File('${folder.path}/db.sqlite');
    await tester.runAsync(() async {
      final setup = AppDatabase(NativeDatabase(path));
      setup.encryption = await EncryptionService.initialize(setup);
      await setup.addConfig(
        const OtpAccount(
          type: 'totp',
          issuer: 'Example',
          account: 'alice',
          secret: 'JBSWY3DPEHPK3PXP',
        ),
      );
      await setup.encryption.changePassword(newPassword: 'first-password');
      await setup.close();
    });
    final reopened = AppDatabase(NativeDatabase(path));
    await tester.pumpWidget(
      AppBootstrap(database: reopened, protectScreen: () async {}),
    );
    await waitFor(tester, () => find.text('Unlock').evaluate().length >= 2);
    expect(find.text('alice'), findsNothing);
    await tester.enterText(find.byType(AppTextField), 'wrong-password');
    await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
    await tester.pump();
    await waitFor(
      tester,
      () => find.textContaining('Unable to unlock').evaluate().isNotEmpty,
    );
    expect(find.text('alice'), findsNothing);
    await tester.enterText(find.byType(AppTextField), 'first-password');
    await tester.tap(find.widgetWithText(GlassButton, 'Unlock'));
    await tester.pump();
    await waitFor(tester, () => find.text('alice').evaluate().isNotEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    debugDefaultTargetPlatformOverride = null;
  });
}
