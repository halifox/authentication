import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/search_provider.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/account_search_screen.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class MainNavigationScreen extends HookConsumerWidget {
  const MainNavigationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = useState(0);
    final visited = useState({0});
    final searching = useState(false);
    final historyFocused = useState(false);
    final searchVisited = useState(false);
    final viewportKey = useMemoized(GlobalKey.new);
    final controller = useTextEditingController();
    final focus = useFocusNode();
    useListenable(controller);
    final l10n = AppLocalizations.of(context)!;
    final colors = AppStyle.of(context).colorScheme;
    final showingResults = useRef(false);
    ref.listen(searchHistoryOperationsProvider, (_, next) {
      if (next.hasError && context.mounted) {
        showAppToast(context, l10n.searchHistoryFailed);
      }
    });

    void dismissSearch() {
      focus.unfocus();
      searching.value = false;
      historyFocused.value = false;
      controller.clear();
    }

    void select(int index) {
      dismissSearch();
      visited.value = {...visited.value, index};
      selected.value = index;
    }

    Future<void> results(String text, [int? categoryId]) async {
      final query = text.trim();
      if (showingResults.value ||
          ref.read(searchHistoryOperationsProvider).isLoading ||
          (query.isEmpty && categoryId == null)) {
        return;
      }
      showingResults.value = true;
      try {
        if (query.isNotEmpty) {
          final saved = await ref
              .read(searchHistoryOperationsProvider.notifier)
              .remember(query);
          if (!context.mounted || !saved || !searching.value) return;
        }
        focus.unfocus();
        controller.clear();
        historyFocused.value = true;
        await Navigator.pushNamed(
          context,
          AppRoutes.searchResults,
          arguments: (query: query, categoryId: categoryId ?? -1),
        );
      } finally {
        showingResults.value = false;
      }
    }

    final activePage = searching.value ? 3 : selected.value;
    final textGrowth =
        MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0) - 1;
    final verticalBar = GlassVerticalBar.maybeOf(context);
    final pages = [
      const TokenListScreen(embedded: true),
      if (visited.value.contains(1))
        const AddAccountScreen(page: AccountActionPage.backupHub, root: true)
      else
        const SizedBox.shrink(),
      if (visited.value.contains(2))
        const SettingsScreen(root: true)
      else
        const SizedBox.shrink(),
      if (searchVisited.value)
        AccountSearchScreen(
          showHistory: historyFocused.value,
          draft: controller.text,
          onDismiss: dismissSearch,
          onQuerySelected: results,
          onCategorySelected: (category) => results('', category),
        )
      else
        const SizedBox.shrink(),
    ];

    final viewport = LayoutBuilder(
      key: viewportKey,
      builder: (context, constraints) {
        final tabBar = GlassTabBar.searchable(
          selectedIndex: selected.value,
          onTabSelected: select,
          isSearchActive: searching.value,
          quality: appGlassQuality,
          backgroundQuality: appGlassQuality,
          barHeight: 64 + textGrowth * 16,
          searchBarHeight: 50 + textGrowth * 16,
          verticalPadding: 16,
          horizontalPadding: math.max(20, (constraints.maxWidth - 560) / 2),
          spacing: 8,
          iconSize: 28,
          labelFontSize: 10,
          iconLabelSpacing: 0,
          interactionBehavior: GlassInteractionBehavior.full,
          selectedIconColor: colors.primary,
          unselectedIconColor: CupertinoColors.label.resolveFrom(context),
          selectedLabelColor: colors.primary,
          unselectedLabelColor: CupertinoColors.label.resolveFrom(context),
          searchConfig: GlassSearchBarConfig(
            controller: controller,
            focusNode: focus,
            hintText: l10n.searchAccounts,
            autoFocusOnExpand: false,
            autocorrect: false,
            enableSuggestions: false,
            showsCancelButton: true,
            textInputAction: TextInputAction.search,
            clearButtonSemanticLabel: l10n.clearSearch,
            cancelButtonSemanticLabel: l10n.cancel,
            trailingBuilder: (_) => const SizedBox.shrink(),
            onSubmitted: results,
            onSearchToggle: (active) {
              if (active) {
                searchVisited.value = true;
                searching.value = true;
                historyFocused.value = false;
              } else {
                dismissSearch();
              }
            },
            onSearchFocusChanged: (focused) {
              if (searching.value && focused) historyFocused.value = true;
            },
          ),
          tabs: [
            GlassTab(
              icon: const Icon(CupertinoIcons.shield),
              activeIcon: const Icon(CupertinoIcons.shield_fill),
              label: l10n.accountsTab,
            ),
            GlassTab(
              icon: const Icon(CupertinoIcons.archivebox),
              activeIcon: const Icon(CupertinoIcons.archivebox_fill),
              label: l10n.backupTab,
            ),
            GlassTab(
              icon: const Icon(CupertinoIcons.gear),
              label: l10n.settings,
            ),
          ],
        );
        final safeBottom = MediaQuery.paddingOf(context).bottom;
        final inStrip = verticalBar != null && tabBar.followsVerticalBar;
        final clearance = inStrip
            ? safeBottom
            : tabBar.preferredSize.height +
                  (defaultTargetPlatform == TargetPlatform.android
                      ? safeBottom
                      : 0);

        return GlassScaffold(
          backgroundColor: AppPageBackground.baseColorOf(context),
          background: const AppPageBackground(),
          statusBarStyle: GlassStatusBarStyle.auto,
          bottomBar: tabBar,
          // Visited tabs share a route and keep their state. Render their pinned
          // bars in-route so retained tabs cannot overwrite its shell chrome.
          body: TabBarClearance(
            height: clearance,
            child: GlassNavigationShell(
              enabled: false,
              child: IndexedStack(
                index: activePage,
                children: [
                  for (final (index, page) in pages.indexed)
                    TickerMode(
                      enabled: activePage == index,
                      child: ExcludeFocus(
                        excluding: activePage != index,
                        child: GlassVerticalBar(
                          data: activePage == index ? verticalBar : null,
                          child: page,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    final separatesViewport = MediaQuery.displayFeaturesOf(context).any(
      (feature) =>
          feature.type == DisplayFeatureType.hinge &&
          feature.bounds.shortestSide > 0,
    );
    final stripOnRight =
        verticalBar != null &&
        (verticalBar.edge == GlassVerticalBarEdge.trailing) ==
            (Directionality.of(context) == TextDirection.ltr);
    return PopScope(
      canPop: selected.value == 0 && !searching.value,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (searching.value) {
            dismissSearch();
          } else {
            select(0);
          }
        }
      },
      child: separatesViewport
          ? DisplayFeatureSubScreen(
              anchorPoint: verticalBar == null
                  ? null
                  : Offset(stripOnRight ? double.maxFinite : 0, 0),
              child: viewport,
            )
          : viewport,
    );
  }
}
