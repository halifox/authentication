import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/screens/qr_scanner_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'ui_contract.dart';

void main() {
  testWidgets(
    'covered scanner ignores detections and cancel returns no result',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: key,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CupertinoPageScaffold(child: Text('Origin')),
        ),
      );
      final result = key.currentState!.push<BarcodeCapture>(
        CupertinoPageRoute(builder: (_) => const QrScannerScreen()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expectNoMaterialWidgets(tester);
      final detect = tester
          .widget<MobileScanner>(find.byType(MobileScanner))
          .onDetect!;
      key.currentState!.push<void>(
        CupertinoPageRoute(
          builder: (_) => const CupertinoPageScaffold(child: Text('Cover')),
        ),
      );
      await tester.pumpAndSettle();
      detect(const BarcodeCapture(barcodes: [Barcode(rawValue: 'code')]));
      await tester.pumpAndSettle();
      expect(find.text('Cover'), findsOneWidget);
      key.currentState!.pop();
      // The camera may still be starting when the scanner is revealed.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(QrScannerScreen), findsOneWidget);
      key.currentState!.pop();
      await tester.pumpAndSettle();
      expect(await result, isNull);
      expect(find.text('Origin'), findsOneWidget);
      expectNoMaterialWidgets(tester);
    },
  );
}
