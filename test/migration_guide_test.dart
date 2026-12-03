import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/screens/migration_guide_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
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
    testWidgets('short user guide collapses and restores its title at $size', (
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
      final title = tester.widget<GlassLargeTitle>(
        find.byType(GlassLargeTitle),
      );
      final scrollView = find.byType(CustomScrollView);
      Iterable<SemanticsNode> pageHeadings() =>
          tester.semantics.simulatedAccessibilityTraversal().where(
            (node) => node.label == english.userGuide && node.headingLevel == 1,
          );

      expect(title.controller.collapseProgress, 0);
      expect(pageHeadings(), hasLength(1));
      expect(
        tester.semantics.simulatedAccessibilityTraversal().map(
          (node) => (node.label, node.headingLevel),
        ),
        containsAllInOrder([
          (english.guideAddTitle, 2),
          (english.guideAddBody, 0),
        ]),
      );
      final largeTitle = find.descendant(
        of: find.byType(GlassLargeTitle),
        matching: find.text(english.userGuide),
      );
      expect(
        tester.getTopLeft(largeTitle).dx,
        tester.getTopLeft(find.text(english.guideAddTitle)).dx,
      );

      await tester.drag(scrollView, const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(title.controller.collapseProgress, 1);
      expect(pageHeadings(), hasLength(1));

      await tester.drag(scrollView, const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(title.controller.collapseProgress, 0);
      expect(pageHeadings(), hasLength(1));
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
    final titleCenter = tester.getCenter(migrationTitle);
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
    expect(tester.getCenter(migrationTitle), titleCenter);
    expect(
      find.textContaining('does not extract or import its secret'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
