import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/screens/migration_guide_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  test('untranslated guide text falls back to English', () {
    final english = lookupAppLocalizations(const Locale('en'));
    for (final language in ['de', 'es', 'fr', 'it', 'ja', 'ko', 'pt', 'ru']) {
      final localized = lookupAppLocalizations(Locale(language));
      expect(localized.migrationGuides, english.migrationGuides);
      expect(localized.migrationGuideIntro, english.migrationGuideIntro);
      expect(localized.authyGuide, english.authyGuide);
      expect(localized.googleGuide, english.googleGuide);
    }
    expect(lookupAppLocalizations(const Locale('de')).add, 'Hinzufügen');
  });

  for (final size in [const Size(390, 844), const Size(1280, 900)]) {
    testWidgets('user guide presents four static chapters at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final english = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        CupertinoApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => GlassNavigationShell(child: child!),
          home: const UserGuideScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final title = find.text(english.userGuide);
      expect(find.byType(GlassLargeTitle), findsNothing);
      expect(tester.widget<Text>(title).style?.fontSize, 34);
      expect(tester.widget<Text>(title).style?.fontWeight, FontWeight.w700);
      expect(
        tester.widget<GlassAppBar>(find.byType(GlassAppBar)).title,
        isNull,
      );
      expect(
        find.ancestor(of: title, matching: find.byType(CustomScrollView)),
        findsOneWidget,
      );

      final group = find.byType(GlassGroupedSection);
      final section = tester.widget<GlassGroupedSection>(group);
      expect(section.surfaceStyle, GlassSurfaceStyle.glass);
      expect(section.children, hasLength(4));
      expect(find.byType(GlassDivider), findsNWidgets(3));
      expect(find.byType(GlassDisclosureGroup), findsNothing);
      expect(find.byType(GlassListTile), findsNothing);

      final chapters = [
        (english.guideAddTitle, english.guideAddBody),
        (english.guideCodesTitle, english.guideCodesBody),
        (english.guideBackupTitle, english.guideBackupBody),
        (english.guideMigrationTitle, english.guideMigrationBody),
      ];
      double previousBodyTop = 0;
      for (final (heading, body) in chapters) {
        final headingText = find.descendant(
          of: group,
          matching: find.text(heading),
        );
        final bodyText = find.descendant(of: group, matching: find.text(body));
        final headingTop = tester.getTopLeft(headingText).dy;
        final bodyTop = tester.getTopLeft(bodyText).dy;
        expect(headingTop, greaterThan(previousBodyTop));
        expect(bodyTop, greaterThan(headingTop));
        previousBodyTop = bodyTop;
      }

      for (final (heading, body) in chapters) {
        await tester.ensureVisible(find.text(heading));
        await tester.pumpAndSettle();
        expect(
          tester.semantics.simulatedAccessibilityTraversal().map(
            (node) => (node.label, node.headingLevel),
          ),
          containsAllInOrder([(heading, 2), (body, 0)]),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('guides explain manual steps without importing accounts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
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
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const AddAccountScreen(),
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tapVisibleLabel(String label) async {
      final finder = find.text(label);
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      expect(finder.hitTestable(), findsOneWidget);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tapVisibleLabel('Migration guides');
    final migrationTitle = find.text('Migration guides');
    expect(migrationTitle.hitTestable(), findsOneWidget);
    expect(find.byType(GlassLargeTitle), findsNothing);
    expect(
      find.textContaining('Keep your existing access and recovery options'),
      findsOneWidget,
    );
    await tapVisibleLabel('Google Authenticator');
    expect(
      find.textContaining('Scan every code from the same export'),
      findsOneWidget,
    );
    expect(
      find.textContaining('QR codes contain account secrets'),
      findsOneWidget,
    );
    await tapVisibleLabel('Google Authenticator');
    await tapVisibleLabel('Authy');
    expect(
      find.textContaining('does not provide token export'),
      findsOneWidget,
    );
    final steamGroup = find.ancestor(
      of: find.text('Steam'),
      matching: find.byType(GlassDisclosureGroup),
    );
    final steamDisclosure = tester.state<GlassDisclosureGroupState>(steamGroup);
    expect(steamDisclosure.isExpanded, isFalse);
    await tapVisibleLabel('Steam');
    expect(steamDisclosure.isExpanded, isTrue);
    expect(find.textContaining('does not export its secret'), findsOneWidget);
    await tapVisibleLabel('Blizzard');
    final guideScrollView = find.byType(CustomScrollView);
    await tester.drag(guideScrollView, const Offset(0, -150));
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.pixels, greaterThan(0));
    expect(migrationTitle.hitTestable(), findsNothing);
    final back = find.byIcon(CupertinoIcons.back).hitTestable();
    expect(back, findsOneWidget);
    expect(
      find.textContaining('does not extract or import its secret'),
      findsOneWidget,
    );
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byType(AddAccountScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
