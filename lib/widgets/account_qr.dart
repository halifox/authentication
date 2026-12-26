import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:flutter/cupertino.dart';
import 'package:qr/qr.dart';

/// The symbol contains an unencrypted account secret; callers must warn first.
class AccountQr extends StatelessWidget {
  const AccountQr({required this.account, super.key});

  final OtpAccount account;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    try {
      account.validate();
      if (account.type.toLowerCase() != 'totp' &&
          account.type.toLowerCase() != 'hotp') {
        return Text(l10n.qrUnsupportedAccount);
      }
      final uri = toStandardOtpQrUri(account);
      if (uri.length > 2048) return Text(l10n.qrTooLarge);
      final image = QrImage(QrCode(payload: QrPayload.fromString(uri)));
      return LayoutBuilder(
        builder: (context, constraints) {
          final minimum = (image.moduleCount + 8) * 2.0;
          final inset = constraints.maxWidth >= minimum + 16 ? 8.0 : 0.0;
          final size = (constraints.maxWidth - inset * 2).clamp(0.0, 320.0);
          if (size < minimum) {
            return Text(l10n.qrTooLarge);
          }
          return Center(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: AppStyle.of(context).colorScheme.surfaceContainer,
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(inset),
                child: RepaintBoundary(
                  key: const ValueKey('account_qr'),
                  child: Semantics(
                    image: true,
                    label: l10n.qrSecretSemantics,
                    child: CustomPaint(
                      size: Size.square(size),
                      painter: _QrPainter(image),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    } on FormatException {
      return Text(l10n.qrUnsupportedParameters);
    } catch (_) {
      return Text(l10n.qrTooLarge);
    }
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);
  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final total = image.moduleCount + 8;
    final module = (size.shortestSide / total).floorToDouble();
    final left = ((size.width - total * module) / 2).floorToDouble();
    final top = ((size.height - total * module) / 2).floorToDouble();
    canvas.drawRect(Offset.zero & size, Paint()..color = CupertinoColors.white);
    final black = Paint()
      ..color = CupertinoColors.black
      ..isAntiAlias = false;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var column = 0; column < image.moduleCount; column++) {
        if (image.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTWH(
              left + (column + 4) * module,
              top + (row + 4) * module,
              module,
              module,
            ),
            black,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.image != image;
}
