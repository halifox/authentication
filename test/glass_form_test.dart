import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/screens/token_form_screen.dart';
import 'package:authentication/storage/database.dart';
import 'package:authentication/storage/database_provider.dart';
import 'package:authentication/storage/encryption.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('wide form follows catalog dimensions', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    db.encryption = await EncryptionService.initialize(db);
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const CupertinoApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: TokenFormScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final save = find.widgetWithText(GlassButton, 'Save');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    final bounds = tester.getRect(save);
    final button = tester.widget<GlassButton>(save);
    final canTap = save.hitTestable().evaluate().length == 1;
    final form = find.byType(AppFormFields);
    final formBounds = tester.getRect(form);
    expect(find.ancestor(of: save, matching: form), findsOneWidget);
    final card = tester.widget<GlassContainer>(
      find.ancestor(of: save, matching: find.byType(GlassContainer)).first,
    );
    expect(card.padding, const EdgeInsets.all(24));
    final buttonSurface =
        button.surfaceStyle ??
        InheritedGlassSurfaceStyle.maybeOf(tester.element(save));
    final issuer = find.descendant(
      of: find.widgetWithText(AppTextField, 'Issuer'),
      matching: find.byType(GlassTextField),
    );
    final inputSurface = tester.widget<GlassTextField>(issuer).surfaceStyle;
    final issuerBounds = tester.getRect(issuer);
    final account = find.descendant(
      of: find.widgetWithText(AppTextField, 'Account'),
      matching: find.byType(GlassTextField),
    );
    final accountHeight = tester.getSize(account).height;
    final iconPicker = find.descendant(
      of: find.widgetWithText(AppTextField, 'Issuer'),
      matching: find.byType(GlassButton),
    );
    expect(tester.getSize(iconPicker), const Size(44, 44));
    final password = tester.widget<GlassPasswordField>(
      find.byType(GlassPasswordField),
    );
    final passwordSurface =
        password.surfaceStyle ??
        InheritedGlassSurfaceStyle.maybeOf(
          tester.element(find.byType(GlassPasswordField)),
        );
    final picker = find.byType(GlassPicker).first;
    final pickerSurface =
        tester.widget<GlassPicker>(picker).surfaceStyle ??
        InheritedGlassSurfaceStyle.maybeOf(tester.element(picker));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    expect(bounds.height, 56);
    expect(bounds.bottom, lessThanOrEqualTo(900));
    expect(bounds.center.dx, 640);
    expect(canTap, isTrue);
    expect(issuerBounds.left - formBounds.left, 24);
    expect(formBounds.right - issuerBounds.right, 24);
    expect(bounds.width, issuerBounds.width);
    expect(formBounds.bottom - bounds.bottom, 24);
    expect(issuerBounds.height, accountHeight);
    expect(inputSurface, GlassSurfaceStyle.solid);
    expect(passwordSurface, GlassSurfaceStyle.solid);
    expect(pickerSurface, GlassSurfaceStyle.solid);
    expect((button.shape as LiquidRoundedSuperellipse).borderRadius, 12);
    expect(buttonSurface, GlassSurfaceStyle.solid);
    expect(button.style, GlassButtonStyle.filled);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'key form remains usable with keyboard and large text in $brightness',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        FlutterSecureStorage.setMockInitialValues({});
        final db = AppDatabase(NativeDatabase.memory());
        db.encryption = await EncryptionService.initialize(db);
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox());
          await db.close();
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: CupertinoApp(
              theme: CupertinoThemeData(brightness: brightness),
              locale: const Locale('en'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const TokenFormScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.widgetWithText(AppTextField, 'Secret');
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, 'JBSWY3DPEHPK3PXP');
        tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        await tester.pumpAndSettle();
        final editable = find.descendant(
          of: field,
          matching: find.byType(EditableText),
        );
        expect(tester.widget<EditableText>(editable).obscureText, true);
        final reveal = find.bySemanticsLabel('Show password').hitTestable();
        await tester.ensureVisible(reveal);
        await tester.pumpAndSettle();
        await tester.tap(reveal);
        await tester.pumpAndSettle();
        expect(tester.widget<EditableText>(editable).obscureText, false);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus?.hasFocus, true);
        expect(tester.takeException(), isNull);
        expect(await db.getAllConfigs(), isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 10));
      },
    );
  }
}
