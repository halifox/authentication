import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared page chrome. Scrolling content stays opaque beneath floating controls.
class AppScaffold extends HookWidget {
  const AppScaffold({
    required this.appBar,
    required this.body,
    this.largeTitle = false,
    this.scrollUnder = false,
    super.key,
  });

  final CustomAppBar appBar;
  final Widget body;
  final bool largeTitle;
  final bool scrollUnder;

  @override
  Widget build(BuildContext context) {
    final controller = useMemoized(GlassLargeTitleController.new);
    useEffect(() => controller.dispose, [controller]);
    final colors = AppStyle.of(context).colorScheme;
    final page = _PageScope(
      title: appBar.title,
      controller: largeTitle ? controller : null,
      scrollUnder: scrollUnder,
      child: GlassScaffold(
        statusBarStyle: GlassStatusBarStyle.auto,
        backgroundColor: colors.surface,
        extendBody: largeTitle || scrollUnder,
        edgeFade: largeTitle || scrollUnder,
        appBar: appBar.buildBar(
          context,
          titleController: largeTitle ? controller : null,
        ),
        body: DefaultTextStyle(
          style: AppStyle.of(context).textTheme.bodyLarge!
              .copyWith(color: colors.onSurface),
          child: SafeArea(top: false, child: body),
        ),
      ),
    );
    final screen = MediaQuery.of(context);
    if (!screen.displayFeatures.any(
      (feature) =>
          feature.type == DisplayFeatureType.hinge && !feature.bounds.isEmpty,
    )) {
      return page;
    }
    return DisplayFeatureSubScreen(
      anchorPoint: Offset(screen.size.width / 2, screen.size.height / 2),
      child: GlassNavigationShell(enabled: false, child: page),
    );
  }
}

class _PageScope extends InheritedWidget {
  const _PageScope({
    required this.title,
    required this.controller,
    required this.scrollUnder,
    required super.child,
  });

  final String title;
  final GlassLargeTitleController? controller;
  final bool scrollUnder;

  @override
  bool updateShouldNotify(_PageScope oldWidget) =>
      title != oldWidget.title ||
      controller != oldWidget.controller ||
      scrollUnder != oldWidget.scrollUnder;
}

/// One scroll owner for the large title and page content, with readable width.
class AppPageScrollView extends StatelessWidget {
  const AppPageScrollView({
    required this.slivers,
    this.maxWidth = 760,
    super.key,
  }) : fillContent = null;

  /// A short article still scrolls far enough to collapse its large title.
  const AppPageScrollView.filling({
    required Widget content,
    this.maxWidth = 760,
    super.key,
  }) : slivers = const [],
       fillContent = content;

  final List<Widget> slivers;
  final double maxWidth;
  final Widget? fillContent;

  @override
  Widget build(BuildContext context) {
    final page = context.dependOnInheritedWidgetOfExactType<_PageScope>()!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = math.max(16.0, (constraints.maxWidth - maxWidth) / 2);
        final verticalBar = page.scrollUnder || fillContent != null
            ? GlassVerticalBar.maybeOf(context)
            : null;
        final hasClearance =
            page.scrollUnder ||
            (page.controller != null && verticalBar == null);
        final clearance = hasClearance
            ? MediaQuery.paddingOf(context).top +
                  (verticalBar == null
                      ? appToolbarHeight
                      : verticalBar.rowTop + GlassVerticalBarMetrics.rowHeight)
            : 0.0;
        const bottomInset = 32.0;
        return CustomScrollView(
          controller: page.controller?.scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (hasClearance)
              SliverPersistentHeader(
                pinned: true,
                delegate: _NavigationClearance(clearance),
              ),
            if (page.controller != null)
              GlassLargeTitle(
                text: page.title,
                controller: page.controller!,
                color: AppStyle.of(context).colorScheme.onSurface,
                padding: EdgeInsets.fromLTRB(
                  inset,
                  8,
                  inset,
                  fillContent == null ? 24 : 16,
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, bottomInset),
              sliver: fillContent == null
                  ? SliverMainAxisGroup(slivers: slivers)
                  : SliverToBoxAdapter(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            constraints.maxHeight - clearance - bottomInset,
                          ),
                        ),
                        child: fillContent,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Tell scrolling and focus reveal calculations about the floating toolbar.
class _NavigationClearance extends SliverPersistentHeaderDelegate {
  const _NavigationClearance(this.extent);

  final double extent;

  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => const SizedBox.expand();
  @override
  bool shouldRebuild(_NavigationClearance oldDelegate) =>
      extent != oldDelegate.extent;
}

class AppPageList extends StatelessWidget {
  const AppPageList({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      AppPageScrollView(slivers: [SliverList.list(children: children)]);
}
