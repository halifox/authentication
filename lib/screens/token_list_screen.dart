import 'package:authentication/backup/automatic_backup.dart';
import 'package:authentication/backup/backup_provider.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/otp/sorting.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:authentication/widgets/token_list_item.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 令牌列表主页面，展示所有已保存的身份验证令牌。
class TokenListScreen extends HookConsumerWidget {
  /// 创建令牌列表主页面。
  const TokenListScreen({
    super.key,
    this.searchQuery,
    this.initialCategory = -1,
    this.embedded = false,
  });
  final String? searchQuery;
  final int initialCategory;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = searchQuery ?? '';
    final categoryFilter = useState(initialCategory);
    final l10n = AppLocalizations.of(context)!;

    // 监听列表 Provider。每当数据库发生变化时，此流都会更新。
    final authListAsync = ref.watch(authEntryListProvider);
    final categories = ref.watch(categoriesProvider);
    final memberships = ref.watch(categoryMembershipsProvider);
    final backupNeeded = ref.watch(backupNeededProvider).value ?? false;
    final autoBackupStatus = ref.watch(automaticBackupProvider);
    final autoBackupFailed =
        autoBackupStatus == AutomaticBackupStatus.failed ||
        autoBackupStatus == AutomaticBackupStatus.configurationFailed;
    final backupReminders =
        ref.watch(settingsProvider).value?[backupRemindersKey] ?? true;
    final categoryList = categories.value ?? [];
    final selectedCategory =
        categoryFilter.value == 0 ||
            categoryList.any((c) => c.id == categoryFilter.value)
        ? categoryFilter.value
        : -1;
    final isUnfilteredHome = searchQuery == null && selectedCategory == -1;
    final showListControls =
        !isUnfilteredHome || authListAsync.value?.isNotEmpty == true;
    final sortMode =
        ref.watch(integerSettingsProvider).value?[sortModeKey] ?? 0;
    final view = ref.watch(integerSettingsProvider).value?[accountViewKey] ?? 0;
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final itemHeight = (view == 1 ? 120.0 : 140.0) + (textScale - 1) * 72;
    final compactCode = view != 0;
    final sortLocked =
        ref.watch(settingsProvider).value?[sortLockedKey] ?? true;
    final busy =
        ref.watch(settingsOperationsProvider).isLoading ||
        ref.watch(accountOperationsProvider).isLoading;
    ref.listen(settingsOperationsProvider, (previous, next) {
      if (next.hasError && context.mounted) {
        showAppToast(context, l10n.saveFailed);
      }
    });

    final style = AppStyle.of(context);
    final categoryOptions = {
      -1: l10n.allCategories,
      0: l10n.uncategorized,
      for (final category in categoryList) category.id: category.name,
    };

    Widget loadError(String message, {required VoidCallback retry}) =>
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: AppGlassCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.exclamationmark_circle,
                      color: style.colorScheme.primary,
                      size: 28,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: style.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      onPressed: retry,
                      child: Text(l10n.screenProtectionRetry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    return AppScaffold(
      embedded: embedded,
      appBar: CustomAppBar(
        title: searchQuery == null ? l10n.accountsTab : l10n.searchResults,
        leftIcon: searchQuery == null ? null : CupertinoIcons.back,
        leftOnPressed: (context) => Navigator.pop(context),
        rightIcon: CupertinoIcons.add,
        rightTooltip: l10n.add,
        rightOnPressed: (_) => Navigator.pushNamed(context, AppRoutes.add),
      ),
      body: AppPageScrollView(
        maxWidth: 1400,
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (autoBackupFailed || (backupReminders && backupNeeded)) ...[
                  AppGlassGroup(
                    children: [
                      if (autoBackupFailed)
                        AppGlassListTile(
                          icon: CupertinoIcons.exclamationmark_circle,
                          iconColor: style.colorScheme.error,
                          label:
                              autoBackupStatus ==
                                  AutomaticBackupStatus.configurationFailed
                              ? l10n.autoBackupConfigFailed
                              : l10n.autoBackupFailed,
                          showChevron: true,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.automaticBackup,
                          ),
                        ),
                      if (backupReminders && backupNeeded)
                        AppGlassListTile(
                          icon: CupertinoIcons.arrow_down_doc,
                          label: l10n.backupReminderMessage,
                          showChevron: true,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.exportFile,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (query.isNotEmpty) ...[
                  AppGlassGroup(
                    children: [
                      AppGlassListTile(
                        label: query,
                        icon: CupertinoIcons.search,
                        iconColor: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                        muted: false,
                        maxLines: 2,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (showListControls)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          categoryOptions[selectedCategory]!,
                          style: style.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selectedCategory != -1)
                        AppBarIconButton(
                          tooltip: l10n.allCategories,
                          icon: CupertinoIcons.xmark,
                          onPressed: () => categoryFilter.value = -1,
                        ),
                      AppMenuButton<int>(
                        tooltip: l10n.categoryFilter,
                        icon: selectedCategory == -1
                            ? CupertinoIcons.line_horizontal_3_decrease
                            : CupertinoIcons
                                  .line_horizontal_3_decrease_circle_fill,
                        options: categoryOptions,
                        maxMenuHeight: appChoiceMenuMaxHeight,
                        value: selectedCategory,
                        onSelected: (selection) =>
                            categoryFilter.value = selection,
                      ),
                      const SizedBox(width: 8),
                      AppMenuButton<int>(
                        tooltip: l10n.sortAccounts,
                        icon: CupertinoIcons.sort_down,
                        value: sortMode,
                        onSelected: busy
                            ? null
                            : (value) => ref
                                  .read(settingsOperationsProvider.notifier)
                                  .updateInteger(sortModeKey, value),
                        options: {
                          0: l10n.sortCustom,
                          1: l10n.sortNameAscending,
                          2: l10n.sortNameDescending,
                          3: l10n.sortCopiesAscending,
                          4: l10n.sortCopiesDescending,
                        },
                      ),
                      if (sortMode == 0) ...[
                        const SizedBox(width: 8),
                        AppBarIconButton(
                          tooltip: sortLocked
                              ? l10n.unlockSorting
                              : l10n.lockSorting,
                          icon: sortLocked
                              ? CupertinoIcons.lock
                              : CupertinoIcons.lock_open,
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(settingsOperationsProvider.notifier)
                                    .update(sortLockedKey, !sortLocked),
                        ),
                      ],
                    ],
                  ),
                if (sortMode == 0 &&
                    !sortLocked &&
                    (query.trim().isNotEmpty || selectedCategory != -1))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      selectedCategory == -1
                          ? l10n.clearSearchToReorder
                          : l10n.clearFilterToReorder,
                      style: style.textTheme.bodyMedium?.copyWith(
                        color: style.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (showListControls) const SizedBox(height: 16),
              ],
            ),
          ),
          authListAsync.when(
            data: (data) {
              if (categories.hasError || memberships.hasError) {
                return loadError(
                  l10n.categoryLoadFailed,
                  retry: () {
                    ref.invalidate(categoriesProvider);
                    ref.invalidate(categoryMembershipsProvider);
                  },
                );
              }
              if (categories.isLoading || memberships.isLoading) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: GlassProgressIndicator.circular()),
                );
              }
              if (data.isEmpty && isUnfilteredHome) {
                return const SliverToBoxAdapter();
              }
              final search = query.trim().toLowerCase();
              final filtered = sortAccounts(data, sortMode).where((entry) {
                final matchesSearch =
                    entry.issuer.toLowerCase().contains(search) ||
                    entry.account.toLowerCase().contains(search);
                final assigned = memberships.value?[entry.id] ?? <int>{};
                final matchesCategory =
                    selectedCategory == -1 ||
                    (selectedCategory == 0
                        ? assigned.isEmpty
                        : assigned.contains(selectedCategory));
                return matchesSearch && matchesCategory;
              }).toList();
              if (filtered.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.noSearchResults,
                        style: style.textTheme.bodyMedium?.copyWith(
                          color: style.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              }
              if (sortMode == 0 &&
                  !sortLocked &&
                  search.isEmpty &&
                  selectedCategory == -1) {
                return SliverReorderableList(
                  itemCount: filtered.length,
                  onReorderItem: (oldIndex, newIndex) async {
                    if (busy) return;
                    final ids = filtered.map((e) => e.id).toList();
                    ids.insert(newIndex, ids.removeAt(oldIndex));
                    try {
                      await ref
                          .read(accountOperationsProvider.notifier)
                          .reorder(ids);
                    } catch (_) {
                      if (context.mounted) {
                        showAppToast(context, l10n.reorderFailed);
                      }
                    }
                  },
                  itemBuilder: (context, index) {
                    final config = filtered[index];
                    return Padding(
                      key: ValueKey(config.id),
                      padding: const EdgeInsets.only(bottom: 16),
                      child: SizedBox(
                        height: itemHeight,
                        child: Row(
                          children: [
                            Expanded(
                              child: TokenListItem(
                                key: ValueKey('token_${config.id}'),
                                config: config,
                                compact: compactCode,
                              ),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              enabled: !busy,
                              child: AppTooltip(
                                message: l10n.dragToReorder,
                                child: SizedBox(
                                  width: 48,
                                  height: itemHeight,
                                  child: const Icon(
                                    CupertinoIcons.line_horizontal_3,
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
              }
              return SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: view == 2 ? 350 : 700,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  mainAxisExtent: itemHeight,
                ),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final config = filtered[index];
                  return TokenListItem(
                    key: ValueKey(config.id),
                    config: config,
                    compact: compactCode,
                  );
                },
              );
            },
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: GlassProgressIndicator.circular()),
            ),
            error: (_, _) => loadError(
              l10n.accountLoadFailed,
              retry: () => ref.invalidate(authEntryListProvider),
            ),
          ),
        ],
      ),
    );
  }
}
