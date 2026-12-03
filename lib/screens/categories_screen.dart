import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/category.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/category_selection.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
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

    Widget feedback(IconData icon, String message, Widget action) =>
        SliverToBoxAdapter(
          child: AppGlassCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(icon, size: 30, color: style.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    style: style.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  action,
                ],
              ),
            ),
          ),
        );

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(
        title: l10n.categories,
        rightIcon: CupertinoIcons.add,
        rightTooltip: l10n.add,
        rightOnPressed: busy ? null : (_) => edit(),
      ),
      body: AppPageScrollView(
        maxWidth: 640,
        slivers: [
          categories.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: GlassProgressIndicator.circular()),
            ),
            error: (_, _) => feedback(
              CupertinoIcons.exclamationmark_circle,
              l10n.categoryLoadFailed,
              AppButton(
                onPressed: () => ref.invalidate(categoriesProvider),
                child: Text(l10n.screenProtectionRetry),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return feedback(
                  CupertinoIcons.folder,
                  l10n.categoryEmpty,
                  AppButton(
                    onPressed: busy ? null : () => edit(),
                    child: Text(l10n.categoryCreate),
                  ),
                );
              }
              return SliverReorderableList(
                itemCount: items.length,
                onReorderItem: (oldIndex, newIndex) async {
                  if (busy) return;
                  final ids = items.map((item) => item.id).toList();
                  ids.insert(newIndex, ids.removeAt(oldIndex));
                  await execute(
                    () => ref
                        .read(categoryOperationsProvider.notifier)
                        .reorder(ids),
                  );
                },
                itemBuilder: (context, index) {
                  final category = items[index];
                  return Padding(
                    key: ValueKey(category.id),
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppGlassCard(
                      padding: EdgeInsets.zero,
                      child: Row(
                        children: [
                          Expanded(
                            child: GlassListTile(
                              leading: Icon(
                                category.isDefault
                                    ? CupertinoIcons.folder_fill
                                    : CupertinoIcons.folder,
                                color: style.colorScheme.primary,
                              ),
                              title: Text(category.name),
                              titleStyle: style.textTheme.titleMedium,
                              subtitle:
                                  category.isDefault || memberships.hasValue
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (category.isDefault)
                                          Text(l10n.categoryDefault),
                                        if (memberships.hasValue)
                                          Text(
                                            l10n.searchAccountCount(
                                              counts[category.id] ?? 0,
                                            ),
                                          ),
                                      ],
                                    )
                                  : null,
                            ),
                          ),
                          AppMenuButton<int>(
                            inContent: true,
                            icon: CupertinoIcons.ellipsis,
                            tooltip: l10n.categoryActions,
                            onSelected: busy
                                ? null
                                : (action) async {
                                    switch (action) {
                                      case 0:
                                        await edit(category);
                                      case 1:
                                        await execute(
                                          () => ref
                                              .read(
                                                categoryOperationsProvider
                                                    .notifier,
                                              )
                                              .setDefault(
                                                category.isDefault
                                                    ? null
                                                    : category.id,
                                              ),
                                        );
                                      case 2:
                                        await delete(category);
                                      case 3:
                                        await assignCategoryAccounts(
                                          context,
                                          ref,
                                          category,
                                        );
                                    }
                                  },
                            options: {
                              0: l10n.categoryRename,
                              1: category.isDefault
                                  ? l10n.categoryClearDefault
                                  : l10n.categorySetDefault,
                              3: l10n.assignAccounts,
                              2: l10n.categoryDelete,
                            },
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            enabled: !busy,
                            child: AppTooltip(
                              message: l10n.dragToReorder,
                              child: SizedBox(
                                width: 48,
                                height: 48,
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
                  );
                },
              );
            },
          ),
        ],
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
