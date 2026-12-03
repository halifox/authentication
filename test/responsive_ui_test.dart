import 'package:authentication/app.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/actions/icon_selection_provider.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/screens/token_form_screen.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  for (final (name, size, scale, brightness) in [
    ('compact phone', const Size(320, 640), 2.0, Brightness.light),
    ('wide browser window', const Size(1440, 900), 1.2, Brightness.dark),
  ]) {
    testWidgets('primary routes remain usable in a $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      FlutterSecureStorage.setMockInitialValues({});
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      database.encryption = await EncryptionService.initialize(database);
      await database.addConfig(
        const OtpAccount(
          type: 'hotp',
          issuer: 'Example service',
          account: 'sample@example.test',
          secret: 'JBSWY3DPEHPK3PXP',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            allIconsProvider.overrideWith((ref) async => []),
            externalLinksProvider.overrideWithValue(const Stream.empty()),
            screenProtectionApplyProvider.overrideWithValue((_) async {}),
          ],
          child: const AuthApp(),
        ),
      );
      try {
        await tester.pumpAndSettle();

        final account = find.text('Example service');
        await _reveal(tester, account, find.byType(TokenListScreen));
        expect(account.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _tap(tester, find.byIcon(CupertinoIcons.add));
        await _tap(tester, find.text('Enter Secret Code'));
        final form = find.byType(TokenFormScreen);
        expect(form, findsOneWidget);
        final save = find.text('Save');
        await _reveal(tester, save, form);
        expect(save.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await _tap(tester, find.byIcon(CupertinoIcons.archivebox));
        final backup = find.byType(AddAccountScreen);
        expect(backup, findsOneWidget);
        final export = find.text('Export app backup');
        await _reveal(tester, export, backup);
        expect(export.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _tap(tester, find.byIcon(CupertinoIcons.gear));
        final settings = find.byType(SettingsScreen);
        expect(settings, findsOneWidget);
        if (size.width > 1000) {
          expect(
            tester.getTopLeft(find.text('Appearance')).dx,
            greaterThan(tester.getTopLeft(find.text('Codes')).dx),
          );
        }
        final about = find.text('About');
        await _reveal(tester, about, settings);
        expect(about.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(account.hitTestable(), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.add).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 10));
      }
    });
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  final target = finder.hitTestable();
  expect(target, findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder target, Finder page) async {
  await tester.scrollUntilVisible(
    target,
    160,
    scrollable: find
        .descendant(of: page, matching: find.byType(Scrollable))
        .first,
  );
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
}
