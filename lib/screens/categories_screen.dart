import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/category.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/category_selection.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final categories = ref.watch(categoriesProvider);
    final memberships = ref.watch(categoryMembershipsProvider);
    ref.watch(authEntryListProvider);
    final style = AppStyle.of(context);
    final counts = <int, int>{};
    for (final assigned in memberships.value?.values ?? const <Set<int>>[]) {
      for (final id in assigned) {
        counts.update(id, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final busy = ref.watch(categoryOperationsProvider).isLoading;
    Future<void> execute(Future<void> Function() action) async {
      try {
        await action();
      } catch (_) {
        if (context.mounted) {
          showAppToast(context, l10n.categoryOperationFailed);
        }
      }
    }

    Future<void> edit([AccountCategory? category]) async {
      final result = await showCupertinoDialog<String>(
        barrierDismissible: true,
        context: context,
        builder: (_) => _CategoryNameDialog(category: category),
      );
      if (result == null || !context.mounted) return;
      await execute(
        () => category == null
            ? ref.read(categoryOperationsProvider.notifier).create(result)
            : ref
                  .read(categoryOperationsProvider.notifier)
                  .rename(category.id, result),
      );
    }

    Future<void> delete(AccountCategory category) async {
      final confirmed = await showCupertinoDialog<bool>(
        barrierDismissible: true,
        context: context,
        builder: (dialogContext) => AppDialog(
          title: l10n.categoryDelete,
          content: Text(l10n.categoryDeleteWarning),
          actions: [
            GlassDialogAction(
              onPressed: () => Navigator.pop(dialogContext, false),
              label: l10n.cancel,
            ),
            GlassDialogAction(
              onPressed: () => Navigator.pop(dialogContext, true),
              label: l10n.ok,
              isDestructive: true,
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        await execute(
          () =>
              ref.read(categoryOperationsProvider.notifier).delete(category.id),
        );
      }
    }

    final actionLines = {
      for (final label in [
        l10n.categoryRename,
        l10n.categorySetDefault,
        l10n.categoryClearDefault,
        l10n.assignAccounts,
        l10n.categoryDelete,
      ])
        label: appMenuTitleLines(context, label, hasIcon: true),
    };

    Widget categoryActionsTile(AccountCategory category) => GlassMenu(
      menuSemanticLabel: l10n.categoryActions,
      autoAdjustToScreen: true,
      menuPadding: appMenuPadding,
      menuWidth: appMenuWidth(context),
      quality: appGlassQuality,
      triggerBuilder: (context, toggle) => AppGlassListTile(
        label: category.name,
        icon: category.isDefault
            ? CupertinoIcons.folder_fill
            : CupertinoIcons.folder,
        onTap: busy ? null : toggle,
        subtitle: category.isDefault || memberships.hasValue
            ? Wrap(
                spacing: 8,
                children: [
                  if (category.isDefault) Text(l10n.categoryDefault),
                  if (memberships.hasValue)
                    Text(l10n.searchAccountCount(counts[category.id] ?? 0)),
                ],
              )
            : null,
      ),
      items: [
        GlassMenuItem(
          title: l10n.categoryRename,
          icon: const Icon(CupertinoIcons.pencil),
          maxLines: actionLines[l10n.categoryRename]!,
          enabled: !busy,
          onTap: () => edit(category),
        ),
        GlassMenuItem(
          title: category.isDefault
              ? l10n.categoryClearDefault
              : l10n.categorySetDefault,
          icon: Icon(
            category.isDefault
                ? CupertinoIcons.star_slash
                : CupertinoIcons.star,
          ),
          maxLines:
              actionLines[category.isDefault
                  ? l10n.categoryClearDefault
                  : l10n.categorySetDefault]!,
          enabled: !busy,
          onTap: () => execute(
            () => ref
                .read(categoryOperationsProvider.notifier)
                .setDefault(category.isDefault ? null : category.id),
          ),
        ),
        GlassMenuItem(
          title: l10n.assignAccounts,
          icon: const Icon(CupertinoIcons.person_2),
          maxLines: actionLines[l10n.assignAccounts]!,
          enabled: !busy,
          onTap: () => assignCategoryAccounts(context, ref, category),
        ),
        GlassMenuItem(
          title: l10n.categoryDelete,
          icon: const Icon(CupertinoIcons.trash),
          maxLines: actionLines[l10n.categoryDelete]!,
          enabled: !busy,
          isDestructive: true,
          onTap: () => delete(category),
        ),
      ],
    );

    Widget feedback(String message, {Widget? action}) => SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Text(
              message,
              style: style.textTheme.bodyLarge?.copyWith(
                color: style.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );

    Widget categoryList(List<AccountCategory> items) {
      if (items.isEmpty) return feedback(l10n.categoryEmpty);

      Future<void> reorder(int oldIndex, int newIndex) async {
        if (busy || oldIndex == newIndex) return;
        final ids = items.map((item) => item.id).toList();
        ids.insert(newIndex, ids.removeAt(oldIndex));
        await execute(
          () => ref.read(categoryOperationsProvider.notifier).reorder(ids),
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) => AppGlassGroup(
          children: [
            // The group gives children unbounded height. Bound the sole
            // scrollable so that it can auto-scroll during long drags.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight),
              child: GlassReorderableList(
                itemCount: items.length,
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                onReorderItem: reorder,
                itemBuilder: (context, index) {
                  final category = items[index];
                  return ColoredBox(
                    key: ValueKey(category.id),
                    // The dragged row is lifted out of the solid group.
                    color: resolveGlassSolidSurfaceColor(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 16),
                          child: Row(
                            children: [
                              Expanded(child: categoryActionsTile(category)),
                              Semantics(
                                container: true,
                                label: l10n.dragToReorder,
                                enabled: !busy,
                                onDecrease: busy || index == 0
                                    ? null
                                    : () => reorder(index, index - 1),
                                onIncrease: busy || index == items.length - 1
                                    ? null
                                    : () => reorder(index, index + 1),
                                child: ReorderableDragStartListener(
                                  index: index,
                                  enabled: !busy,
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    color: CupertinoColors.transparent,
                                    child: Icon(
                                      CupertinoIcons.line_horizontal_3,
                                      color: style.colorScheme.onSurfaceVariant,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (index < items.length - 1)
                          const GlassDivider(indent: 60, endIndent: 16),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return AppScaffold(
      appBar: CustomAppBar(
        title: l10n.categories,
        rightIcon: CupertinoIcons.add,
        rightTooltip: l10n.add,
        rightOnPressed: busy ? null : (_) => edit(),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints.tightFor(width: 640),
            child: categories.when(
              loading: () =>
                  const Center(child: GlassProgressIndicator.circular()),
              error: (_, _) => feedback(
                l10n.categoryLoadFailed,
                action: AppButton(
                  onPressed: () => ref.invalidate(categoriesProvider),
                  child: Text(l10n.screenProtectionRetry),
                ),
              ),
              data: categoryList,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryNameDialog extends HookWidget {
  const _CategoryNameDialog({this.category});

  final AccountCategory? category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = useTextEditingController(text: category?.name ?? '');
    return AppDialog(
      title: category == null ? l10n.categoryCreate : l10n.categoryRename,
      content: AppTextField(
        controller: controller,
        autofocus: true,
        maxLength: 100,
        label: l10n.categoryName,
      ),
      actions: [
        GlassDialogAction(
          onPressed: () => Navigator.pop(context),
          label: l10n.cancel,
        ),
        GlassDialogAction(
          onPressed: () => Navigator.pop(context, controller.text),
          label: l10n.ok,
          isPrimary: true,
        ),
      ],
    );
  }
}
