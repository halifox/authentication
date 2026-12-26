import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Future<bool?> showActionResultDialog({
  required BuildContext context,
  required String title,
  required String message,
  bool showCancel = false,
  bool isDestructive = false,
}) {
  final l10n = AppLocalizations.of(context)!;
  final navigator = Navigator.of(context, rootNavigator: true);
  return GlassDialog.show<bool>(
    context: context,
    title: title,
    message: message,
    quality: appGlassQuality,
    barrierDismissible: true,
    actions: [
      if (showCancel)
        GlassDialogAction(
          label: l10n.cancel,
          onPressed: () => navigator.pop(false),
        ),
      GlassDialogAction(
        label: l10n.ok,
        isDestructive: isDestructive,
        onPressed: () => navigator.pop(true),
      ),
    ],
  );
}
