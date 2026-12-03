import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/otp/search_provider.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class AccountSearchScreen extends ConsumerWidget {
  const AccountSearchScreen({
    required this.showHistory,
    required this.draft,
    required this.onDismiss,
    required this.onQuerySelected,
    required this.onCategorySelected,
    super.key,
  });

  final bool showHistory;
  final String draft;
  final VoidCallback onDismiss;
  final ValueChanged<String> onQuerySelected;
  final ValueChanged<int> onCategorySelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final history = ref.watch(recentSearchesProvider);
    final categories = ref.watch(categoriesProvider);
    final accounts = ref.watch(authEntryListProvider);
    final memberships = ref.watch(categoryMembershipsProvider);
    final busy = ref.watch(searchHistoryOperationsProvider).isLoading;
    final style = AppStyle.of(context);
    final hasVerticalSearchBar = GlassVerticalBar.maybeOf(context) != null;
    final canClearHistory = showHistory && (history.value?.isNotEmpty ?? false);

    Widget state(
      String message, {
      required IconData icon,
      String? detail,
      VoidCallback? retry,
    }) => SliverToBoxAdapter(
      child: AppGlassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: style.colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                message,
                style: style.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (detail != null) ...[
                const SizedBox(height: 4),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: style.textTheme.bodyMedium?.copyWith(
                    color: style.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (retry != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    AppButton(
                      onPressed: retry,
                      child: Text(l10n.screenProtectionRetry),
                    ),
                    if (showHistory)
                      AppButton(
                        prominent: false,
                        onPressed: busy
                            ? null
                            : () => ref
                                  .read(
                                    searchHistoryOperationsProvider.notifier,
                                  )
                                  .clear(),
                        child: Text(l10n.clearSearchHistory),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );

    Widget loading() => const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: GlassProgressIndicator.circular()),
      ),
    );

    Future<void> clearHistory() async {
      final confirmed = await showCupertinoDialog<bool>(
        barrierDismissible: true,
        context: context,
        builder: (dialogContext) => AppDialog(
          title: l10n.clearSearchHistory,
          content: Text(l10n.clearSearchHistoryConfirm),
          actions: [
            GlassDialogAction(
              label: l10n.cancel,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            GlassDialogAction(
              label: l10n.clearSearchHistory,
              isDestructive: true,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        await ref.read(searchHistoryOperationsProvider.notifier).clear();
      }
    }

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(
        // In Duo the native search bar occupies the compact title row.
        title: hasVerticalSearchBar ? '' : l10n.search,
        leftIcon: hasVerticalSearchBar ? null : CupertinoIcons.xmark,
        leftTooltip: l10n.cancel,
        leftOnPressed: (_) => onDismiss(),
        rightIcon: !hasVerticalSearchBar && canClearHistory
            ? CupertinoIcons.trash
            : null,
        rightTooltip: l10n.clearSearchHistory,
        rightOnPressed: busy ? null : (_) => clearHistory(),
      ),
      body: AppPageScrollView(
        maxWidth: 640,
        slivers: [
          if (hasVerticalSearchBar && canClearHistory)
            SliverToBoxAdapter(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AppButton(
                  prominent: false,
                  onPressed: busy ? null : clearHistory,
                  icon: const Icon(CupertinoIcons.trash),
                  child: Text(l10n.clearSearchHistory),
                ),
              ),
            ),
          if (showHistory)
            history.when(
              loading: loading,
              error: (_, _) => state(
                l10n.searchHistoryLoadFailed,
                icon: CupertinoIcons.exclamationmark_circle,
                retry: () => ref.invalidate(recentSearchesProvider),
              ),
              data: (queries) {
                final needle = draft.trim().toLowerCase();
                final matches = queries.where(
                  (query) => query.toLowerCase().contains(needle),
                );
                if (matches.isEmpty) {
                  return state(
                    l10n.recentSearchesEmpty,
                    icon: CupertinoIcons.clock,
                    detail: l10n.searchHistoryHint,
                  );
                }
                return SliverToBoxAdapter(
                  child: AppGlassGroup(
                    header: Text(l10n.recentSearches),
                    children: [
                      for (final query in matches)
                        GlassListTile(
                          title: Text(
                            query,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          leading: Icon(
                            CupertinoIcons.arrow_up_left,
                            color: style.colorScheme.onSurfaceVariant,
                          ),
                          contentPadding: const EdgeInsetsDirectional.only(
                            start: 16,
                            end: 8,
                            top: 4,
                            bottom: 4,
                          ),
                          titleStyle: style.textTheme.bodyLarge,
                          onTap: busy ? null : () => onQuerySelected(query),
                          trailing: AppBarIconButton(
                            inContent: true,
                            icon: CupertinoIcons.xmark,
                            tooltip: l10n.delete,
                            onPressed: busy
                                ? null
                                : () => ref
                                      .read(
                                        searchHistoryOperationsProvider
                                            .notifier,
                                      )
                                      .remove(query),
                          ),
                        ),
                    ],
                  ),
                );
              },
            )
          else if (categories.hasError ||
              accounts.hasError ||
              memberships.hasError)
            state(
              l10n.categoryLoadFailed,
              icon: CupertinoIcons.exclamationmark_circle,
              retry: () {
                ref.invalidate(categoriesProvider);
                ref.invalidate(authEntryListProvider);
                ref.invalidate(categoryMembershipsProvider);
              },
            )
          else if (categories.isLoading ||
              accounts.isLoading ||
              memberships.isLoading)
            loading()
          else
            SliverToBoxAdapter(
              child: AppGlassGroup(
                header: Text(l10n.categories),
                footer: Text(l10n.searchHistoryHint),
                children: [
                  for (final (id, name, icon) in [
                    (-1, l10n.allCategories, CupertinoIcons.square_grid_2x2),
                    (0, l10n.uncategorized, CupertinoIcons.tray),
                    for (final category in categories.value!)
                      (category.id, category.name, CupertinoIcons.folder),
                  ])
                    GlassListTile(
                      leading: Icon(icon, color: style.colorScheme.primary),
                      title: Text(name),
                      titleStyle: style.textTheme.titleMedium,
                      subtitle: Text(
                        l10n.searchAccountCount(
                          accounts.value!.where((account) {
                            final assigned =
                                memberships.value![account.id] ?? <int>{};
                            return id == -1 ||
                                (id == 0
                                    ? assigned.isEmpty
                                    : assigned.contains(id));
                          }).length,
                        ),
                      ),
                      subtitleStyle: style.textTheme.bodySmall?.copyWith(
                        color: style.colorScheme.onSurfaceVariant,
                      ),
                      trailing: GlassListTile.chevron,
                      onTap: () => onCategorySelected(id),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
