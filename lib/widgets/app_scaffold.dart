import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;

import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared page chrome. Scrolling content stays opaque beneath floating controls.
class AppScaffold extends StatelessWidget {
  const AppScaffold({required this.appBar, required this.body, super.key});

  final CustomAppBar appBar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final colors = AppStyle.of(context).colorScheme;
    final page = _PageScope(
      title: appBar.title,
      child: GlassScaffold(
        statusBarStyle: GlassStatusBarStyle.auto,
        backgroundColor: colors.surface,
        topEdgeFade: true,
        appBar: appBar.hasActions ? appBar.buildBar(context) : null,
        body: DefaultTextStyle(
          style: AppStyle.of(context).textTheme.bodyLarge!
              .copyWith(color: colors.onSurface),
          child: SafeArea(
            top: false,
            bottom: TabBarClearance.maybeOf(context) == null,
            child: body,
          ),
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

/// Clearance placed at the end of tab scroll views, below their content.
class TabBarClearance extends InheritedWidget {
  const TabBarClearance({
    required this.height,
    required super.child,
    super.key,
  });

  final double height;

  static double? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabBarClearance>()?.height;

  @override
  bool updateShouldNotify(TabBarClearance oldWidget) =>
      height != oldWidget.height;
}

class _PageScope extends InheritedWidget {
  const _PageScope({required this.title, required super.child});

  final String title;

  @override
  bool updateShouldNotify(_PageScope oldWidget) => title != oldWidget.title;
}

/// The page heading scrolls away under the scaffold's top-edge fade.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({this.inset = 24, this.fontSize = 34, super.key})
    : _includesToolbarInset = true;

  const AppPageHeader._belowToolbar({
    required this.inset,
    required this.fontSize,
  }) : _includesToolbarInset = false;

  final double inset;
  final double fontSize;
  final bool _includesToolbarInset;

  static double _toolbarInset(BuildContext context) {
    final verticalBar = GlassVerticalBar.maybeOf(context);
    return MediaQuery.paddingOf(context).top +
        (verticalBar == null
            ? appToolbarHeight
            : verticalBar.rowTop + GlassVerticalBarMetrics.rowHeight);
  }

  @override
  Widget build(BuildContext context) {
    final title = context
        .dependOnInheritedWidgetOfExactType<_PageScope>()!
        .title;
    final top = _includesToolbarInset ? _toolbarInset(context) : 0.0;
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, top, inset, 16),
        child: Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            title,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// One scroll owner for the large title and page content, with readable width.
class AppPageScrollView extends StatelessWidget {
  const AppPageScrollView({
    required this.slivers,
    this.maxWidth = 760,
    this.titleFontSize = 34,
    super.key,
  });

  final List<Widget> slivers;
  final double maxWidth;
  final double titleFontSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = math.max(24.0, (constraints.maxWidth - maxWidth) / 2);
        final bottomInset = _pageBottomInsetOf(context);
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _NavigationClearance(
                AppPageHeader._toolbarInset(context),
              ),
            ),
            AppPageHeader._belowToolbar(inset: inset, fontSize: titleFontSize),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, bottomInset),
              sliver: SliverMainAxisGroup(slivers: slivers),
            ),
          ],
        );
      },
    );
  }
}

double _pageBottomInsetOf(BuildContext context) =>
    math.max(32.0, (TabBarClearance.maybeOf(context) ?? 0.0) + 8);

/// Keep focus and scroll-to-visible destinations below the floating toolbar.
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

/// A page's final sliver when its collection has no items to show.
class AppPageEmpty extends StatelessWidget {
  const AppPageEmpty({
    required this.title,
    required this.icon,
    this.detail,
    super.key,
  });

  final String title;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final bottomInset = _pageBottomInsetOf(context);
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = math.max(
          0.0,
          constraints.viewportMainAxisExtent -
              constraints.precedingScrollExtent -
              bottomInset,
        );
        return SliverToBoxAdapter(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: availableHeight),
            child: Center(
              child: AppPageStatus(title: title, icon: icon, detail: detail),
            ),
          ),
        );
      },
    );
  }
}

/// Inline feedback for an empty or unavailable content area.
class AppPageStatus extends StatelessWidget {
  const AppPageStatus({
    required this.title,
    required this.icon,
    this.iconColor,
    this.detail,
    this.actions = const [],
    super.key,
  });

  final String title;
  final IconData icon;
  final Color? iconColor;
  final String? detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final secondary = style.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 48, color: iconColor ?? secondary),
          ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: style.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                if (detail case final detail?) ...[
                  const SizedBox(height: 6),
                  Text(
                    detail,
                    style: style.textTheme.bodyLarge?.copyWith(
                      color: secondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}
