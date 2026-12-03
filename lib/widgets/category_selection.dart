import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/category.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Future<Set<int>?> _choose(
  BuildContext context,
  String title,
  Map<int, String> options,
  Set<int> initial, {
  required IconData icon,
}) {
  final selected = {...initial};
  final l10n = AppLocalizations.of(context)!;
  const optionsHeight = 300.0;
  return showCupertinoDialog<Set<int>>(
    barrierDismissible: true,
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AppDialog(
        title: title,
        content: SizedBox(
          width: 360,
          height: optionsHeight,
          child: SingleChildScrollView(
            primary: false,
            child: options.isEmpty
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: optionsHeight),
                    child: Center(
                      child: AppPageStatus(
                        title: l10n.categorySelectionEmpty,
                        icon: icon,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, option)
                          in options.entries.indexed) ...[
                        if (index > 0)
                          const GlassDivider(indent: 16, endIndent: 16),
                        AppGlassListTile(
                          label: option.value,
                          icon: icon,
                          semanticsChecked: selected.contains(option.key),
                          trailing: selected.contains(option.key)
                              ? Icon(
                                  CupertinoIcons.check_mark,
                                  color: AppStyle.of(context)
                                      .colorScheme
                                      .primary,
                                )
                              : null,
                          onTap: () => setState(() {
                            if (!selected.remove(option.key)) {
                              selected.add(option.key);
                            }
                          }),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
        actions: [
          GlassDialogAction(
            onPressed: () => Navigator.pop(dialogContext),
            label: l10n.cancel,
          ),
          GlassDialogAction(
            onPressed: () => Navigator.pop(dialogContext, selected),
            label: l10n.ok,
            isPrimary: true,
          ),
        ],
      ),
    ),
  );
}

Future<void> assignAccountCategories(
  BuildContext context,
  WidgetRef ref,
  int accountId,
) async {
  final l10n = AppLocalizations.of(context)!;
  try {
    final categories = await ref.read(categoriesProvider.future);
    final memberships = await ref.read(categoryMembershipsProvider.future);
    if (!context.mounted) return;
    final initial = memberships[accountId] ?? <int>{};
    final selected = await _choose(
      context,
      l10n.assignCategories,
      {for (final category in categories) category.id: category.name},
      initial,
      icon: CupertinoIcons.folder,
    );
    if (selected == null || !context.mounted) return;
    await ref
        .read(categoryOperationsProvider.notifier)
        .assignAccount(accountId, selected, initial);
  } catch (_) {
    if (context.mounted) {
      showAppToast(context, l10n.categoryOperationFailed);
    }
  }
}

Future<void> assignCategoryAccounts(
  BuildContext context,
  WidgetRef ref,
  AccountCategory category,
) async {
  final l10n = AppLocalizations.of(context)!;
  try {
    final accounts = await ref.read(authEntryListProvider.future);
    final memberships = await ref.read(categoryMembershipsProvider.future);
    if (!context.mounted) return;
    final initial = {
      for (final entry in memberships.entries)
        if (entry.value.contains(category.id)) entry.key,
    };
    final selected = await _choose(
      context,
      l10n.assignAccounts,
      {
        for (final account in accounts)
          account.id: '${account.issuer} · ${account.account}',
      },
      initial,
      icon: CupertinoIcons.shield,
    );
    if (selected == null || !context.mounted) return;
    await ref
        .read(categoryOperationsProvider.notifier)
        .assignCategory(category.id, selected, initial);
  } catch (_) {
    if (context.mounted) {
      showAppToast(context, l10n.categoryOperationFailed);
    }
  }
}
